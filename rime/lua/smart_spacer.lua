-- Smart auto-space filter for natural-language CN/EN and EN/EN boundaries.
-- Adapts the commit_history approach of rime-ice's en_spacer.lua to cover
-- CN->EN, EN->CN, and EN->EN while keeping digits/units, models, punctuation,
-- brackets, expressions, filenames, paths, and special symbols compact.

local M = {}

local function is_ascii_letter_byte(b)
    return b and ((b >= 65 and b <= 90) or (b >= 97 and b <= 122))
end

local function is_cjk_codepoint(cp)
    if not cp then return false end
    return (cp >= 0x4E00 and cp <= 0x9FFF)
        or (cp >= 0x3400 and cp <= 0x4DBF)
        or (cp >= 0xF900 and cp <= 0xFAFF)
        or (cp >= 0x20000 and cp <= 0x2CEAF)
end

local function first_codepoint(s)
    if not s or #s == 0 then return nil end
    local ok, cp = pcall(utf8.codepoint, s, 1)
    return ok and cp or nil
end

local function last_codepoint(s)
    if not s or #s == 0 then return nil end
    local pos = utf8.offset(s, -1)
    if not pos then return nil end
    local ok, cp = pcall(utf8.codepoint, s, pos)
    return ok and cp or nil
end

local function is_micro_prefix(cp)
    return cp == 0x03BC or cp == 0x00B5 -- Greek μ or micro sign µ
end

local function starts_like_en_or_unit(s)
    local cp1 = first_codepoint(s)
    if not cp1 then return false end
    if is_ascii_letter_byte(cp1) then
        return true
    end
    -- Treat non-ASCII unit prefixes like μm / μs (μ + ASCII letter) as unit tokens
    -- for CN/EN spacing while keeping standalone math symbols (α, μ, °) compact.
    if is_micro_prefix(cp1) then
        local next_pos = utf8.offset(s, 2)
        if next_pos then
            local ok, cp2 = pcall(utf8.codepoint, s, next_pos)
            if ok and is_ascii_letter_byte(cp2) then
                return true
            end
        end
    end
    return false
end

local function is_special_mode_input(code)
    -- Match actual recognizer patterns precisely so ordinary English words like
    -- vision, version, USB, NA, and ROI are not skipped.
    return code:match("^/") ~= nil
        or code:match("^U[0-9a-f]+") ~= nil
        or code:match("^R[0-9]") ~= nil
        or code:match("^N[0-9]") ~= nil
        or code:find("@", 1, true) ~= nil
        or code:match("^[A-Za-z]+://") ~= nil
        or code:match("^[a-z]+%..+") ~= nil
end

local function needs_space(prev_text, cand_text)
    if not prev_text or #prev_text == 0 or not cand_text or #cand_text == 0 then
        return false
    end
    -- Never duplicate spaces.
    if prev_text:sub(-1):match("%s") or cand_text:sub(1, 1):match("%s") then
        return false
    end

    local prev_cp = last_codepoint(prev_text)
    local curr_cp = first_codepoint(cand_text)
    if not prev_cp or not curr_cp then
        return false
    end

    local prev_en = is_ascii_letter_byte(prev_cp)
    local curr_en = starts_like_en_or_unit(cand_text)
    local prev_cn = is_cjk_codepoint(prev_cp)
    local curr_cn = is_cjk_codepoint(curr_cp)

    -- EN -> EN, CN -> EN/unit, EN -> CN only.
    -- Digits (405nm, 10μm), punctuation, brackets, operators (=, ., /), and
    -- standalone symbols (α, μ, °) are neither ASCII letters nor CJK ideographs.
    return (prev_en and curr_en) or (prev_cn and curr_en) or (prev_en and curr_cn)
end

-- Processor hook: when not composing, record direct ASCII punctuation/digits
-- (e.g. 405, (, /, =, .) into env so stale commit_history does not leak across
-- raw keystrokes that bypass Rime's commit_history.
local P = {}

function P.init(env)
    env.engine.context:set_property("smart_spacer_last_raw", "")
end

function P.func(key, env)
    if key:release() then return 2 end
    local ctx = env.engine.context
    if ctx:is_composing() then
        return 2
    end
    local kc = key.keycode
    -- Clear raw tracker on navigation/backspace/return/space/control keys,
    -- or record printable non-letter ASCII (digits, brackets, =, ., /, etc.)
    -- so a subsequent candidate knows a raw non-letter character intervened.
    if key:ctrl() or key:alt() or key:super() then
        ctx:set_property("smart_spacer_last_raw", "RESET")
    elseif kc >= 0x20 and kc <= 0x7E and not is_ascii_letter_byte(kc) then
        ctx:set_property("smart_spacer_last_raw", string.char(kc))
    elseif kc == 0xFF08 or kc == 0xFF0D or kc == 0xFF09 or (kc >= 0xFF50 and kc <= 0xFF57) then
        -- BackSpace, Return, Tab, Home/Left/Up/Right/Down/PageUp/PageDown/End
        ctx:set_property("smart_spacer_last_raw", "RESET")
    end
    return 2
end

M.processor = P

function M.init(env)
    env.last_commit_notifier = env.engine.context.commit_notifier:connect(function(ctx)
        ctx:set_property("smart_spacer_last_raw", "")
    end)
end

function M.fini(env)
    if env.last_commit_notifier then
        env.last_commit_notifier:disconnect()
    end
end

function M.func(input, env)
    local ctx = env.engine.context
    if not ctx:get_option("auto_space") then
        for cand in input:iter() do
            yield(cand)
        end
        return
    end

    -- Skip special recognizer modes (slash symbols, unicode, number, lunar, URL/email).
    local code = ctx.input or ""
    if is_special_mode_input(code) then
        for cand in input:iter() do
            yield(cand)
        end
        return
    end

    local raw = ctx:get_property("smart_spacer_last_raw")
    local prev_text
    if raw == "RESET" then
        prev_text = ""
    elseif raw and #raw > 0 then
        prev_text = raw
    else
        prev_text = ctx.commit_history:latest_text()
    end

    for cand in input:iter() do
        local out = cand
        -- Skip punctuation, symbols, raw text, and calculator candidates (cand.type == code).
        if cand.type ~= "punct" and cand.type ~= "symbol" and cand.type ~= "raw" and cand.type ~= code then
            if needs_space(prev_text, cand.text) then
                out = cand:to_shadow_candidate(cand.type, " " .. cand.text, cand.comment)
            end
        end
        yield(out)
    end
end

return M
