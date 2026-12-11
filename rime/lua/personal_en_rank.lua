-- Lightweight local candidate ranker for personal English vocabulary.
-- Reads personal_en.dict.yaml once at init as the sole source of truth.
-- Decoupled from dictionary mounting (works identically with import_tables or packs).
-- Runs before corrector so script_translator's ［pinyin］ spelling hints are intact,
-- enabling exact distinction between full Chinese pinyin and abbreviated jianpin.

local M = {}

local MAX_SCAN = 1500
local MAX_CN_PEEK = 20

local function load_personal_en(user_dir)
    local map = {}
    local path = user_dir .. "/personal_en.dict.yaml"
    local f = io.open(path, "r")
    if not f then
        return map
    end
    local in_body = false
    for line in f:lines() do
        if not in_body then
            if line:match("^%.%.%.%s*$") then
                in_body = true
            end
        elseif line ~= "" and not line:match("^%s*#") then
            local word, code = line:match("^([^\t]+)\t([^\t]+)")
            if word and code then
                local key = code:lower()
                if not map[key] then
                    map[key] = {}
                end
                map[key][word] = true
            end
        end
    end
    f:close()
    return map
end

-- Exact check using rime_frost's spelling_hints comment (［pinyin］) before corrector:
-- For full Chinese pinyin (e.g. na -> preedit="na", comment="［na］"), the stripped
-- comment equals cand.preedit. For abbreviated jianpin (e.g. cmos -> preedit="c mo s",
-- comment="［ci mo shi］"), they differ.
local function is_full_pinyin(cand)
    local comment = cand.comment
    local preedit = cand.preedit
    if not comment or not preedit or #comment == 0 or #preedit == 0 then
        return false
    end
    local pinyin = comment:match("［([^］]+)］")
    return pinyin ~= nil and pinyin == preedit
end

-- Identify an applicable full-span Chinese candidate (before corrector strips ［pinyin］).
local function is_chinese_cand(cand, code_len)
    if cand.type == "table" or cand.type == "completion" then
        return false
    end
    if cand.start ~= 0 or cand._end ~= code_len then
        return false
    end
    local comment = cand.comment
    return comment ~= nil and comment:find("［", 1, true) ~= nil
end

function M.init(env)
    env.personal_en = load_personal_en(rime_api.get_user_data_dir())
end

function M.func(input, env)
    local code = env.engine.context.input or ""
    local targets = env.personal_en and env.personal_en[code]

    -- Fast passthrough for all non-target inputs (including uppercase input,
    -- completions, sentences, symbols, and ordinary Chinese).
    if not targets or not code:match("^[a-z]+$") then
        for cand in input:iter() do
            yield(cand)
        end
        return
    end

    local code_len = #code
    local buffered = {}
    local matched = nil
    local scanned = 0

    for cand in input:iter() do
        scanned = scanned + 1
        if cand.type == "table" and cand.start == 0 and cand._end == code_len and targets[cand.text] then
            matched = cand
            break
        end
        buffered[#buffered + 1] = cand
        if scanned >= MAX_SCAN then
            break
        end
    end

    if not matched then
        for i = 1, #buffered do
            yield(buffered[i])
        end
        for cand in input:iter() do
            yield(cand)
        end
        return
    end

    -- Already rank 1: for 3+ letter codes keep rank 1 immediately; for 2-letter
    -- codes peek ahead for an applicable Chinese candidate so engines that score
    -- melt_eng ahead of 2-letter jianpin (e.g. librime 1.13.x on nm/cm/ms) still
    -- keep Chinese rank 1 and place the personal English term at rank 2.
    if #buffered == 0 then
        if code_len <= 2 then
            local skipped = {}
            local cn_first = nil
            local peeked = 0
            for cand in input:iter() do
                peeked = peeked + 1
                if is_chinese_cand(cand, code_len) then
                    cn_first = cand
                    break
                end
                skipped[#skipped + 1] = cand
                if peeked >= MAX_CN_PEEK then
                    break
                end
            end
            if cn_first then
                yield(cn_first)
                yield(matched)
            else
                yield(matched)
            end
            for i = 1, #skipped do
                yield(skipped[i])
            end
        else
            yield(matched)
        end
        for cand in input:iter() do
            yield(cand)
        end
        return
    end

    local first = buffered[1]
    -- Keep Chinese rank 1 (place personal EN at rank 2) when:
    -- 1. Rank 1 is complete Chinese pinyin (e.g. na -> 那, ma -> 吗), or
    -- 2. Code is 2 letters and rank 1 is a Chinese candidate (preserves high-freq
    --    2-letter jianpin like nm -> 那么, mm -> 慢慢, ms -> 模式).
    local keep_first = is_full_pinyin(first) or (code_len <= 2 and first.type ~= "table")

    if keep_first then
        yield(first)
        yield(matched)
        for i = 2, #buffered do
            yield(buffered[i])
        end
    else
        yield(matched)
        for i = 1, #buffered do
            yield(buffered[i])
        end
    end

    for cand in input:iter() do
        yield(cand)
    end
end

return M
