# Rime / rime-frost Native Feature Quick Reference

Quick reference for **rime-frost** (macOS `7dacb0c` / Windows `1.0.6`, full pinyin) combined with personal overrides in this directory.

## 1. Enabled Native Features

| Feature | Trigger / Usage | Key Config / Notes |
| --- | --- | --- |
| **Full-pinyin + grammar** | Normal pinyin input | `rime_frost` dictionary + `wanxiang-lts.gram` (`contextual_suggestions: true`) |
| **Inline English** | Type English directly in Chinese mode | `melt_eng` (`en.dict.yaml` + `en_ext.dict.yaml`); `initial_quality: 1.0` |
| **Mixed CN/EN phrases** | e.g. `Upan` → `U盘`, `Txu` → `T恤` | `table_translator@cn_en` (`en_dicts/cn_en.txt`, `initial_quality: 0.1`) |
| **Auto-capitalization** | `Hello` → `Hello`; `HEllo` → `HELLO` | `lua_filter@*autocap_filter` (capitalized commits do not adjust userdb freq) |
| **Short English demotion** | e.g. `rug` → `1.如果 2.rug` | `lua_filter@*reduce_english_filter` (`mode: custom`, `idx: 2`) |
| **Select first/last char** | `[` selects first char, `]` selects last char | `lua_processor@*select_character` |
| **Error pronunciation hint** | e.g. `hun dun` shows `hún tun` comment | `lua_filter@*corrector` |
| **Date / time / lunar** | `rq`, `sj`, `xq`, `dt`, `ts`, `nl`, `N20261210` | `date_translator` / `lunar` |
| **Amount / Unicode** | `R123.45`, `U4e00` | `number_translator`, `unicode` (`calculator` disabled to free `v`/`V`) |
| **Radical reverse lookup** | `uU` + component pinyin (e.g. `uUhuohuo`) | `radical_lookup/prefix: "uU"` (personal override freeing lowercase `u` English words) |
| **Moqi aux lookup** | Backtick `` ` `` during composition | `frost_aux` + `aux_lookup_filter`; `chaifen` switch in `F4` menu |
| **Candidate pinning** | Toggle `固顶开/关` in `F4` menu | `lua_filter@*pin_cand_filter` |
| **Native OpenCC switches** | Toggle in `F4` menu | `emoji`, `traditionalization`, `chinese_english` (comment-only), `mars` |
| **Native custom phrases** | Upstream `custom_phrase.txt` (empty by default) | `table_translator@custom_phrase` (`stabledb`, `initial_quality: 99`) |

## 2. Personal Extensions (Layered in `rime_frost.custom.yaml`)

| Feature | Trigger / Usage | Source |
| --- | --- | --- |
| **Personal CN vocabulary** | Normal pinyin (e.g. `xinqi` → `芯碁`), sentence & learning | `dictionaries/personal_words.dict.yaml` (`translator/packs`) |
| **Personal EN vocabulary** | Lowercase abbreviations/terms (`cmos`→`CMOS`, `na`→`2.NA`, `nm`→`2.nm`, `um`→`μm`, `opencv`→`OpenCV`) | `dictionaries/personal_en.dict.yaml` + `personal_melt_eng.dict.yaml` + `melt_eng.custom.yaml` + `lua/personal_en_rank.lua` |
| **Professional term conversion** | Chinese term expands to abbreviation/unit (e.g. `nami` → `1.纳米 2.nm`) | `opencc/personal_terms.json` + `opencc/personal_terms.txt` (`simplifier@personal_terms`, default ON) |
| **Smart CN/EN auto-space** | Spaces EN↔EN and CN↔EN; keeps digits/units, models, punct, paths, symbols compact | `lua/smart_spacer.lua` (`auto_space` switch in `F4` menu, default ON) |
| **Prefixed symbols & completion** | Exact `/d`, `/1`, `/10`; 2+ letter prefix completion (`/de`, `/deg`, `/sq`, `/du` with `~suffix` hints), plus upstream `/xl`, `/sx`, `/jt` | `symbols/symbols-master.yaml` + upstream `symbols_v.yaml` → `generated/symbols_prefixed.yaml`, `generated/symbols_slash.dict.yaml`, `symbols_slash.schema.yaml` |
| **Direct Greek symbols** | 23 bare codes (`alpha`, `lambda`, `omega`, …) | `symbols/symbols-master.yaml` → `generated/symbols_direct.txt` (`stabledb`) |

## 3. Shortcuts & Switches

| Key | Action |
| --- | --- |
| `F4` or `Control+\`` | Open schema/options menu (switches: 中文/英文, 简体/繁体, 半角/全角, 中英标点, Emoji, 翻译, 火星文, 拆分, 固顶, 空格开/关) |
| `Left Shift` / `Right Shift` | Commit raw code and switch to ASCII mode |
| `Shift+Space` | Toggle full-width / half-width mode |
| `;` (with menu) | Select 2nd candidate |
| `[` / `]` (with menu) | Commit first / last character of highlighted candidate |

## 4. Bundled Upstream Features (Not Enabled)

- `lua/calculator.lua` (`recognizer/patterns/calculator` removed in `rime_frost.custom.yaml` to free `v`/`V` for normal English input)
- `lua/en_spacer.lua` (EN→EN only; superseded by `lua/smart_spacer.lua`)
- `lua/cn_en_spacer.lua` (intra-candidate spacing; aggressive around digits/punctuation)
- `lua/long_word_filter.lua` (long-word promotion)
- `lua/cold_word_drop/` (manual cold-word demotion)
- Fuzzy pinyin rules in `rime_frost.schema.yaml` (`speller/algebra`, commented out)
