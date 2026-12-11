# Rime

Personal Rime configuration layered on top of **rime-frost** (macOS **Squirrel** & Windows **Weasel**).

The rime-frost repository remains the upstream source for schemas, dictionaries, Lua logic, bundled symbol tables, and other runtime resources. This directory tracks personal configuration decisions and reproducible source files that should survive machine migration and upstream updates.

## Architecture

```text
~/.config/.dotfiles/rime/              # personal source of truth
├── default.custom.yaml                # global Rime behavior overrides
├── squirrel.custom.yaml               # macOS Squirrel appearance overrides
├── weasel.custom.yaml                 # Windows Weasel appearance & app overrides
├── rime_frost.custom.yaml             # rime-frost language / symbol overrides
├── melt_eng.custom.yaml               # melt_eng dictionary override (personal_melt_eng)
├── symbols_slash.schema.yaml          # minimal dependency schema for slash-symbol prefix completion
├── dictionaries/
│   ├── personal_words.dict.yaml       # personal CN extension dictionary (translator/packs)
│   ├── personal_en.dict.yaml          # personal incremental EN professional vocabulary
│   └── personal_melt_eng.dict.yaml    # aggregated EN dictionary (personal_en + upstream en_dicts)
├── opencc/
│   ├── personal_terms.json            # OpenCC config for CN->EN/unit term conversion
│   └── personal_terms.txt             # personal professional term mapping table
├── lua/
│   ├── personal_en_rank.lua           # local ranker for personal_en exact matches
│   └── smart_spacer.lua               # smart CN/EN auto-space filter & raw-key tracker
├── symbols/
│   └── symbols-master.yaml            # canonical personal symbol catalog
├── tools/
│   ├── generate_symbols.py            # validate + generate runtime symbol files
│   └── test_symbols.py                # symbol regression tests
├── generated/
│   ├── symbols_prefixed.yaml          # generated /code symbol preset (single-letter & numeric + overlay)
│   ├── symbols_direct.txt             # generated bare-code stabledb table
│   └── symbols_slash.dict.yaml        # generated 2+ letter merged slash-symbol completion dictionary
├── FEATURES.md                        # rime-frost native & personal feature quick reference
└── README.md

~/Library/Rime/ (macOS) or %APPDATA%\Rime\ (Windows)  # active Rime user directory / rime-frost
├── default.custom.yaml                -> dotfiles
├── squirrel.custom.yaml               -> dotfiles (macOS only)
├── weasel.custom.yaml                 -> dotfiles (Windows only)
├── rime_frost.custom.yaml             -> dotfiles
├── melt_eng.custom.yaml               -> dotfiles
├── symbols_slash.schema.yaml          -> dotfiles
├── personal_words.dict.yaml           -> dotfiles/dictionaries
├── personal_en.dict.yaml              -> dotfiles/dictionaries
├── personal_melt_eng.dict.yaml        -> dotfiles/dictionaries
├── symbols_prefixed.yaml              -> dotfiles/generated
├── symbols_direct.txt                 -> dotfiles/generated
├── symbols_slash.dict.yaml            -> dotfiles/generated
├── opencc/personal_terms.json         -> dotfiles/opencc
├── opencc/personal_terms.txt          -> dotfiles/opencc
├── lua/personal_en_rank.lua           -> dotfiles/lua
├── lua/smart_spacer.lua               -> dotfiles/lua
├── wanxiang-lts.gram                  # external language model; not tracked here
├── *.userdb/                          # runtime learning data; not tracked here
├── build/                             # generated deployment output
└── ...                                # rime-frost upstream files
```

The design rule is:

> Track personal intent and canonical source data, not upstream source or runtime state.

For a quick lookup of enabled upstream capabilities, shortcuts, and personal extensions, see [FEATURES.md](FEATURES.md).

Generated files under `generated/` are derived artifacts. Do not edit them manually; regenerate them from `symbols/symbols-master.yaml`.

## Verified baseline & upstream

Official upstream sources:

- **rime-frost** (schemas, dictionaries, Lua): `https://github.com/gaboolic/rime-frost`
- **Squirrel** (macOS frontend + bundled librime): `https://github.com/rime/squirrel/releases`
- **Weasel** (Windows frontend + bundled librime): `https://github.com/rime/weasel/releases`
- **Wanxiang grammar model (LMDG)**: `https://github.com/amzxyz/RIME-LMDG/releases`

### Verified baseline (exact tested versions)

The table below records the exact component revisions verified on both platforms. It serves as a reproducible known-good baseline, distinct from the ongoing update policy below:

| Component | macOS (Squirrel) | Windows (Weasel) |
| --- | --- | --- |
| Frontend & bundled engine | Squirrel `1.1.2` (`librime 1.16.0`) | Weasel `0.17.4` (`librime 1.13.1`) |
| `rime-frost` revision | `7dacb0ca864863b082f8e5f553cfa6dac5eb5d51` (`1.0.4-84-g7dacb0c`) | Tag `1.0.6` (`ef60dadd8bec975279adc13407bb7642472dffce`) |
| Grammar model | `wanxiang-lts.gram` (`201082924` bytes, SHA-256 below) | Identical `wanxiang-lts.gram` |
| Active user directory | `~/Library/Rime` | `%APPDATA%\Rime` |

> For any **new** macOS or Windows installation, use the latest reviewed official stable release tag of `rime-frost` (e.g. `1.0.6`) and the latest official stable Squirrel/Weasel release rather than reproducing the historical macOS `7dacb0c` commit.

rime-frost should be updated independently of this dotfiles repository.

### Maintenance policy: stable leading edge

- Actively track the latest officially released, mutually compatible stable versions of rime-frost, Squirrel/Weasel (including bundled librime and plugins), and the simplified-Chinese Wanxiang grammar model. Stable releases are the target, not merely the newest commits or largest model.
- Exclude Alpha, Beta, RC, Nightly, unreleased branch heads and experimental model releases. For rolling release assets such as LTS, verify the publisher's stability designation and record the exact asset identity, date and checksum; a release tag alone does not establish stability.
- Treat Squirrel/Weasel and their bundled engine/plugins as a compatible release unit. Do not replace the bundled engine independently just to acquire a new feature.
- Prefer upstream-native functionality and keep personal patches limited to personal intent. Actively adopt useful stable features and remove obsolete overrides when equivalent upstream behavior is available. Preserve full-pinyin input and personal vocabulary, symbol and appearance behavior; implementation details may evolve.
- Before updating, compare the actual installed state with official stable releases, inspect compatibility and patch conflicts, and establish a rollback path. Do not downgrade a working installation merely to conform to this policy; if it is ahead of the latest stable release, assess the deviation explicitly and await an eligible upgrade or a deliberate rollback decision.
- Protect user learning data, personal files and symlinks. Record the selected upstream revision and external model identity for reproducibility. After each changed component is deployed, perform the applicable validation checklist and check actual runtime loading; revert the changed component if regressions occur.

For rime-frost, fetch and inspect official release tags rather than blindly pulling the default branch (run in `~/Library/Rime` on macOS or `%APPDATA%\Rime` on Windows):

```sh
git fetch origin --tags
git status --short
git describe --tags --always
```

Resolve the intended stable release to its exact revision and review the transition before checking it out. Preserve local changes and untracked runtime assets. Do **not** use `git clean -fd` in the Rime user directory without reviewing the result first. Personal symlinks, `*.userdb/`, and external model files may be untracked by the rime-frost repository.

After updating rime-frost, also check whether upstream `melt_eng.dict.yaml` changed its `import_tables` sub-table list (if so, keep `dictionaries/personal_melt_eng.dict.yaml` synchronized because `librime` does not recursively expand nested `import_tables`), and re-run `python3 tools/generate_symbols.py` + `python3 tools/test_symbols.py` whenever upstream `symbols_v.yaml` changes so `generated/symbols_slash.dict.yaml` stays in sync.

## Configuration files

### `default.custom.yaml`

Global behavior overrides currently include:

- enable only `rime_frost` in the schema list;
- six candidates per page;
- `Control+grave` and `F4` for the schema/options menu;
- Right Shift uses the same `commit_code` behavior as Left Shift;
- `Shift+Space` toggles full-width / half-width mode.

Everything else is inherited from the current upstream `default.yaml`.

### `squirrel.custom.yaml`

macOS Squirrel appearance configuration:

- horizontal candidate list;
- inline preedit;
- personal font and font sizes;
- Catppuccin color scheme;
- current Squirrel layout keys for border, spacing, corners, and shadow.

The file intentionally avoids old Squirrel layout keys that are no longer supported.

### `weasel.custom.yaml`

Windows Weasel (小狼毫) appearance and app-level configuration (independent from `squirrel.custom.yaml`):

- horizontal candidate list and inline preedit;
- `Noto Sans SC` and `Segoe UI Emoji` fonts;
- Catppuccin color scheme (matching Squirrel's `0xBBGGRR` palette);
- `app_options/windowsterminal.exe: { ascii_mode: true }`.

### `rime_frost.custom.yaml`

rime-frost-specific overrides currently include:

- use `wanxiang-lts` as the grammar language model;
- preserve the current grammar penalties / collocation settings;
- enable contextual suggestions;
- mount `personal_words` via `translator/packs` for personal proper nouns and domain terms;
- point `melt_eng/dictionary` at `personal_melt_eng` (compiled via `melt_eng.custom.yaml`) for incremental English professional vocabulary;
- mount `lua_filter@*personal_en_rank` (`@before 0`, before `corrector`) to locally rank exact lowercase matches from `personal_en.dict.yaml`;
- mount `simplifier@personal_terms` (OpenCC, default ON) for Chinese-to-abbreviation/unit term conversion;
- mount `lua_processor@*smart_spacer*processor` and `lua_filter@*smart_spacer` (default ON, toggleable via `auto_space` in the `F4` menu) for natural-language CN/EN auto-spacing;
- replace `punctuator/symbols` with the generated prefixed symbol preset;
- keep single-letter and numeric slash symbols (`/a`–`/z`, `/A`–`/Z`, `/0`–`/10`) on `punctuator` (`recognizer/patterns/punct: "^/([0-9]|10|[A-Za-z])$"`), exact match only;
- route 2+ letter slash codes (`recognizer/patterns/symbols_prefix: "^/[A-Za-z]{2,}$"`) to `table_translator@symbols_prefix` backed by `symbols_slash.schema.yaml` + `generated/symbols_slash.dict.yaml` (`enable_completion: true`, `enable_sentence: false`, `enable_user_dict: false`) for native prefix completion with `~suffix` hints and `uniquifier` deduplication;
- change `radical_lookup` prefix from `u` to case-sensitive `uU` so lowercase `u`-prefixed English words (`usb`, `user`, `unit`, `update`) work normally;
- remove `recognizer/patterns/calculator` (`~`) so `v`/`V`-prefixed English words (`vision`, `version`, `Vision`) work normally with number-key selection without coupling to upstream `engine/translators` order;
- append `table_translator@symbols_direct` (reviewed bare-code subset) and `table_translator@symbols_prefix` (2+ letter slash-symbol prefix completion).

The main Chinese translator continues to use the upstream `rime_frost` dictionary and `rime_frost.userdb`, and `custom_phrase` keeps rime-frost's upstream defaults. The personal pack extends `translator` without modifying upstream dictionaries; direct symbols do **not** replace the main dictionary.

### `dictionaries/personal_words.dict.yaml`

Personal extension dictionary mounted via librime Dictionary Packs (`translator/packs`):

```text
word<Tab>pinyin<Tab>weight
```

Example:

```text
芯碁	xin qi	50
```

Use this file for personal proper nouns, company names, and domain terms that should participate in normal pinyin lookup, candidate ranking, sentence composition, and dynamic user learning (`rime_frost.userdb`). Set initial weights in line with `rime-frost`'s dictionary frequency scale rather than forcing rank 1.

### `dictionaries/personal_en.dict.yaml`, `dictionaries/personal_melt_eng.dict.yaml`, and `melt_eng.custom.yaml`

Personal incremental English vocabulary integrated via `import_tables` aggregation (reusing upstream `melt_eng` translator and `speller/algebra` without copying upstream dictionaries):

- `dictionaries/personal_en.dict.yaml`: holds only personal English terms/abbreviations missing or case-incomplete in upstream `en_dicts/` (e.g. `CMOS`, `MPa`, `NA`, `LED`, `μm`→`um`, `μs`→`us`).
- `dictionaries/personal_melt_eng.dict.yaml`: aggregates `personal_en`, `en_dicts/en_ext`, and `en_dicts/en` via `import_tables`. Keep its upstream sub-table list synchronized with upstream `melt_eng.dict.yaml` during upstream updates.
- `melt_eng.custom.yaml`: sets `translator/dictionary: personal_melt_eng` so `Squirrel → Deploy` builds `personal_melt_eng.table.bin` and `personal_melt_eng.prism.bin` using upstream `melt_eng.schema.yaml`'s `algebra_rime_frost`.

### `lua/personal_en_rank.lua`

Lightweight local candidate ranker (`engine/filters/@before 0`, before `corrector`):

- **Single source of truth**: reads `personal_en.dict.yaml` once at initialization and caches `code -> {words}`; adding a new English term requires no separate pin list.
- **Exact distinction & cross-platform consistency**: inspects `rime_frost`'s `［pinyin］` spelling hint comment before `corrector` strips it — if rank 1 is complete Chinese pinyin (`comment_pinyin == preedit`, e.g. `na`→`那`) or a 2-letter Chinese jianpin (`nm`→`那么`, `cm`→`层面`, `ms`→`模式`), Chinese stays rank 1 and the personal English match moves to rank 2. When a 2-letter personal English match arrives at rank 1 (as happens on `librime 1.13.1` where some 2-letter jianpin scores sit slightly below `melt_eng`), the filter peeks ahead up to 20 candidates for an applicable Chinese candidate (`is_chinese_cand`) and keeps Chinese at rank 1 and English at rank 2, while preserving rank 1 for non-conflicting codes (`um`, `mv`, `uv`, `ir`, `ic`). For 3+ letter personal abbreviations/terms conflicting only with Chinese jianpin (`cmos`, `pcb`, `llm`, `mpa`, `opencv`, `obsidian`, `pytorch`), the personal English match moves to rank 1 (while `reduce_english_filter` still applies downstream, e.g. `led`→`1. 了点 2. LED`).
- **Scope, boundaries & decoupling**: fast O(1) passthrough for all non-target inputs; preserves original candidate userdata objects and learning behavior; decoupled from dictionary mounting (`import_tables` vs `packs`); no OS- or engine-version-specific branches. Boundaries: relies on `@before 0` placement before `corrector` strips spelling comments, operates only on exact lowercase matches from `personal_en.dict.yaml`, and does not deduplicate repeated candidates.
- **Native replacement condition (Stable Leading Edge)**: if a future official release of `librime` / `rime-frost` provides native per-pack/per-entry quality control or native full-pinyin vs jianpin precedence that equivalently satisfies these ranking goals, adopt the native mechanism and remove `lua/personal_en_rank.lua`.

## Cross-platform compatibility notes

- **Engine scoring differences (`librime 1.13.1` vs `1.16.0`)**: Weasel `0.17.4` (`librime 1.13.1`) and Squirrel `1.1.2` (`librime 1.16.0`) score certain 2-letter Chinese jianpin slightly differently relative to `melt_eng` (`1.0`). The shared `personal_en_rank.lua` peek logic normalizes 2-letter personal English rankings across both engines without platform branches.
- **Upstream dictionary differences**: If two machines run different `rime-frost` revisions (e.g. `1.0.6` vs `7dacb0c`), minor upstream candidate differences are expected (for example, `us` shows `1. μs` on `1.0.6`, whereas `7dacb0c` has a Chinese entry at rank 1 and `μs` at rank 2). Both follow the same rule: Chinese first when an applicable Chinese candidate exists, English first otherwise.
- **Frontend independence**: `squirrel.custom.yaml` and `weasel.custom.yaml` are maintained independently for OS-specific fonts, layout keys, and `app_options`. All language, dictionary, OpenCC, Lua, and symbol layers are shared verbatim.

### `opencc/personal_terms.json` and `opencc/personal_terms.txt`

Independent OpenCC conversion layer (`simplifier@personal_terms`, `tips: none`, default ON) for engineering units and technical abbreviations:

```text
纳米	纳米 nm
微米	微米 μm
```

When a Chinese candidate matches a key exactly (e.g., `纳米`), the corresponding abbreviation/unit (`nm`) is expanded immediately after it without hijacking rank 1, polluting compound words (`纳米技术`) or sentences (`一百纳米`), or modifying upstream OpenCC tables.

### `lua/smart_spacer.lua`

Lightweight auto-space module (`auto_space` switch in `F4` menu, default ON):

- inserts a single space across EN→EN, CN→EN/unit (`μm`, `μs`), and EN/unit→CN natural-language boundaries (covering ordinary English including `vision`/`version`/`USB`/`NA`/`ROI`, personal words, and OpenCC-converted terms);
- keeps digits/units (`405nm`, `10μm`), models (`5G`, `RTX4090`), punctuation (`CMOS。`), brackets (`(NA)`), expressions (`NA=0.25`), filenames/paths (`config.yaml`, `/usr/local/bin`), and standalone math symbols (`α=30°`, `使用α`) compact;
- does not affect ASCII direct mode or actual special recognizer modes (`/code`, `U[0-9a-f]+`, `R[0-9]`, `N[0-9]`, URL/email).

## Symbol system

### Canonical source

The single source of truth is:

```text
symbols/symbols-master.yaml
```

Each entry has only four fields:

```yaml
- { code: alpha, category: greek, symbols: ["α", "Α"], direct: true }
```

Meaning:

- `code`: mnemonic input code;
- `category`: maintenance grouping only;
- `symbols`: ordered candidate list;
- `direct`: whether the same code is also exposed without `/`.

Every catalog entry is available through `/code`. Only entries marked `direct: true` are additionally exposed as bare codes.

### Current catalog baseline

Current master catalog:

```text
151 symbol codes total
├── 146 imported / normalized from wklchris/Rime-latex-symbols
└──   5 local engineering extensions
```

Primary external symbol reference:

```text
wklchris/Rime-latex-symbols
latexmath.yaml
upstream blob: 06448a858534f5ddc089695bd0f08600ec3280fc
```

Local engineering extensions currently are:

```text
degc
degf
ohm
micro
angstrom
```

### Prefixed symbols & prefix completion

The generator produces two slash-symbol artifacts:

```text
generated/symbols_prefixed.yaml   # inherits symbols_v:/symbols + overlays personal /code mappings
generated/symbols_slash.dict.yaml # merged upstream symbols_v + personal catalog for 2+ letter codes
```

- **Single-letter & numeric codes** (`/a`–`/z`, `/A`–`/Z`, `/0`–`/10`): handled by `punctuator` (exact match only; continuing to type a second letter seamlessly transitions into prefix completion).
- **2+ letter alphabetic codes** (`^/[A-Za-z]{2,}$`): handled by compiled `table_translator@symbols_prefix` (`symbols_slash.schema.yaml` + `generated/symbols_slash.dict.yaml`, `enable_completion: true`, `enable_sentence: false`, `enable_user_dict: false`). Exact-match candidates always appear first in their original order, followed by shorter-extension completions with native `~suffix` hints, deduplicated by `uniquifier` and never written to userdb.

Examples:

```text
/d          -> ď ḋ ᵈ đ ƌ ...  (exact single-letter only)
/de         -> ⌦(~l) ℃(~gc) ℉(~gf) δ(~lta) Δ(~lta) °(~gree)
/deg        -> ℃(~c) ℉(~f) °(~ree)
/degree     -> ° ℃ ℉
/du         -> ° °C °F ✓(~i) ✔(~i) ✅(~i) ...
/sq         -> √(~rt) ∛(~rt) ∜(~rt) □(~uare) ■(~uare)
/alpha      -> α Α
/pi         -> π ϖ Π
/angstrom   -> Å
```

Existing rime-frost symbol entry points such as `/xl`, `/sx`, and `/jt` remain available and also participate in 2+ letter prefix completion.

### Direct symbols

The currently reviewed direct subset contains 23 Greek-letter codes:

```text
alpha
beta
gamma
delta
epsilon
varepsilon
theta
vartheta
iota
kappa
varkappa
lambda
omicron
varpi
rho
varrho
sigma
varsigma
tau
upsilon
phi
varphi
omega
```

These entries generate:

```text
generated/symbols_direct.txt
```

The direct table is loaded through a dedicated static translator:

```yaml
symbols_direct:
  dictionary: ""
  user_dict: symbols_direct
  db_class: stabledb
  enable_completion: false
  enable_sentence: false
  initial_quality: 2.0
```

This design intentionally mirrors rime-frost's `custom_phrase` mechanism:

- no standalone `.dict.yaml` compilation dependency;
- no sentence generation;
- no completion from partial codes;
- no dynamic learning / frequency adjustment;
- exact reviewed codes only.

Examples:

```text
alpha     -> α Α
lambda    -> λ Λ
omega     -> ω Ω
```

Codes not reviewed for direct input remain slash-only, for example:

```text
/pi
/mu
/nu
/xi
/chi
/psi
/eta
/zeta
```

### Symbol-code constraint

Custom symbol codes must remain **ASCII alphabetic only**.

Do not introduce codes such as:

```text
sup2
sup3
sub1
sub2
```

Rime uses number keys for candidate selection. Allowing digits inside slash-symbol codes creates ambiguity between "continue typing the code" and "select candidate N".

Use the existing grouped entries instead:

```text
/sup
/sub
```

The generator and regression tests enforce alphabetic symbol codes.

## Generate and test symbols

From the Rime dotfiles directory:

```sh
cd ~/.config/.dotfiles/rime

python3 tools/generate_symbols.py --check
python3 tools/generate_symbols.py
python3 tools/test_symbols.py
```

Current expected validation baseline:

```text
151 master codes (23 direct); 395 upstream codes; 480 merged 2+ letter codes
all symbol regression tests: OK
```

`generate_symbols.py` uses only the Python standard library. It validates the constrained master format, parses upstream `symbols_v.yaml` using a constrained parser tailored to rime-frost's current flat flow-list format (override path via `--upstream-symbols PATH` or `RIME_UPSTREAM_SYMBOLS`), rejects duplicate codes, and regenerates all three runtime symbol files atomically. Note that this parser is not a general-purpose YAML parser and does not guarantee recognizing or rejecting all other YAML syntax.

`test_symbols.py` currently checks:

- total catalog count;
- local engineering extension set;
- exact direct subset;
- ASCII alphabetic-only codes;
- representative mappings across major categories;
- exact generated-file equivalence for `symbols_prefixed.yaml`, `symbols_direct.txt`, and `symbols_slash.dict.yaml`;
- exclusion of single-letter and numeric codes from `symbols_slash.dict.yaml` and personal override precedence (`/cap`, `/pi`, `/xi`);
- rejection of representative unsupported or malformed upstream `symbols_v.yaml` formats (outside the supported flat flow-list format);
- prefixed output contains every `/code` entry;
- direct output contains the expected number of candidate rows.

## External language model

The current grammar model is:

- **Official source**: `https://github.com/amzxyz/RIME-LMDG/releases` (verify the release notes for the official stable simplified-Chinese LTS asset; exclude assets marked public-test / beta)
- **Filename in Rime user directory**: `wanxiang-lts.gram` (`~/Library/Rime/wanxiang-lts.gram` on macOS, `%APPDATA%\Rime\wanxiang-lts.gram` on Windows)
- **Verified size**: `201082924` bytes (~191.8 MiB)
- **Verified SHA-256**: `a68b8f8442cee33598837127e2a27f40b68b96d1ec02cd14c4aa9e63f902ce5e`

The model binary is intentionally not stored in the dotfiles repository because it is a large external dependency. `rime_frost.custom.yaml` references it by name (`grammar/language: wanxiang-lts`). If an upstream download uses a different filename (such as `wanxiang-lts-zh-hans.gram`), either rename it to `wanxiang-lts.gram` or update `grammar/language` accordingly.

Verify model integrity before deploying:

```sh
# macOS
shasum -a 256 ~/Library/Rime/wanxiang-lts.gram
```

```powershell
# Windows (PowerShell)
(Get-FileHash "$env:APPDATA\Rime\wanxiang-lts.gram" -Algorithm SHA256).Hash.ToLower()
```

## Restore & migration

### User data protection: fresh install vs. existing environment

- **Default rule (protect user data)**: Never delete `*.userdb/`, `user.yaml`, `installation.yaml`, or `sync/` by default. Any clean wipe without backup is only performed under an explicit one-off authorization and is **not** standard deployment behavior.
- **Fresh machine**: Install Squirrel/Weasel first, clone `rime-frost` at a reviewed official stable release tag into an empty Rime user directory, place `wanxiang-lts.gram`, generate symbols, create the 15 symlinks, and deploy.
- **Migrating an existing Rime directory**:
  1. Back up the entire existing Rime user directory (especially `*.userdb/`, `user.yaml`, `installation.yaml`, and any custom files) before making changes.
  2. Keep `*.userdb/`, `user.yaml`, and `installation.yaml` in place; only update `rime-frost` upstream files, `wanxiang-lts.gram`, and the 15 personal symlinks.
  3. Never copy `*.userdb/`, `build/`, or `installation.yaml` across different machines or operating systems; each machine compiles its own `build/` artifacts and maintains its own installation identity.

### macOS (Squirrel)

1. Restore the dotfiles repository to `~/.config/.dotfiles`.
2. Install the latest official stable **Squirrel** from `https://github.com/rime/squirrel/releases`.
3. Clone `rime-frost` at a reviewed official stable release tag (e.g. `1.0.6`) into `~/Library/Rime`:
   ```sh
   git clone --branch <stable-release-tag> https://github.com/gaboolic/rime-frost ~/Library/Rime
   ```
4. Place the verified `wanxiang-lts.gram` in `~/Library/Rime` and check its SHA-256.
5. Generate and test the symbol artifacts:
   ```sh
   cd ~/.config/.dotfiles/rime
   python3 tools/generate_symbols.py
   python3 tools/test_symbols.py
   ```
6. Create the 15 symbolic links from `~/Library/Rime`:
   ```sh
   cd ~/Library/Rime
   ln -sf ../../.config/.dotfiles/rime/default.custom.yaml default.custom.yaml
   ln -sf ../../.config/.dotfiles/rime/squirrel.custom.yaml squirrel.custom.yaml
   ln -sf ../../.config/.dotfiles/rime/rime_frost.custom.yaml rime_frost.custom.yaml
   ln -sf ../../.config/.dotfiles/rime/melt_eng.custom.yaml melt_eng.custom.yaml
   ln -sf ../../.config/.dotfiles/rime/symbols_slash.schema.yaml symbols_slash.schema.yaml
   ln -sf ../../.config/.dotfiles/rime/dictionaries/personal_words.dict.yaml personal_words.dict.yaml
   ln -sf ../../.config/.dotfiles/rime/dictionaries/personal_en.dict.yaml personal_en.dict.yaml
   ln -sf ../../.config/.dotfiles/rime/dictionaries/personal_melt_eng.dict.yaml personal_melt_eng.dict.yaml
   ln -sf ../../.config/.dotfiles/rime/generated/symbols_prefixed.yaml symbols_prefixed.yaml
   ln -sf ../../.config/.dotfiles/rime/generated/symbols_direct.txt symbols_direct.txt
   ln -sf ../../.config/.dotfiles/rime/generated/symbols_slash.dict.yaml symbols_slash.dict.yaml
   ln -sf ../../../.config/.dotfiles/rime/opencc/personal_terms.json opencc/personal_terms.json
   ln -sf ../../../.config/.dotfiles/rime/opencc/personal_terms.txt opencc/personal_terms.txt
   ln -sf ../../../.config/.dotfiles/rime/lua/personal_en_rank.lua lua/personal_en_rank.lua
   ln -sf ../../../.config/.dotfiles/rime/lua/smart_spacer.lua lua/smart_spacer.lua
   ```
7. Run **Squirrel → Deploy** (or `"/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel" --reload`) and complete the validation checklist below.

### Windows (Weasel)

#### Prerequisites

- **Tools**: PowerShell (5.1 or 7+), Git, and Python 3 (standard library only; no third-party packages required).
- **Fonts**: `Noto Sans SC` (install if absent; `Segoe UI Emoji` is built into Windows 10/11).
- **Permissions**: Creating NTFS symbolic links requires either an **elevated PowerShell** (Run as Administrator) or **Windows Developer Mode** enabled.
- **Network**: Reliable HTTPS access to GitHub (`github.com` / `codeload.github.com`) for cloning `rime-frost`, dotfiles, and downloading Weasel and the Wanxiang model. If Git/TLS fails behind a proxy, ensure the system/TUN proxy is active or transfer a release archive / `git bundle` manually.

#### SSH vs. Desktop Session isolation

- Windows OpenSSH sessions run in **Session 0** (non-interactive), whereas the Weasel installer (UAC / TSF text service registration), `WeaselServer.exe`, and system tray run in the interactive **Desktop Session (Session 1+)**.
- Always run the Weasel installer/uninstaller, UAC prompts, Windows input-method selection, and live typing checks on the **interactive Windows desktop**.
- Repository cloning, symbol generation, NTFS symlink creation, and offline dictionary compilation (`WeaselDeployer.exe /deploy`) can be executed from either an elevated local PowerShell or an elevated SSH session. After deploying via SSH, if the active desktop tray service does not immediately pick up the new configuration, trigger **Weasel tray → Deploy** (or restart the Weasel server) on the desktop.

#### Step-by-step deployment (PowerShell)

1. **On the Windows desktop**, install the latest official stable **Weasel** (`0.17.4`+) from `https://github.com/rime/weasel/releases`.
2. **Prepare upstream `rime-frost` and dotfiles** (replace `<stable-release-tag>` with a reviewed official tag such as `1.0.6`, and `<dotfiles-repo-url>` with the dotfiles repository URL; back up `%APPDATA%\Rime` first if migrating an existing installation):
   ```powershell
   $DotfilesRime = Join-Path $env:USERPROFILE ".config\.dotfiles\rime"
   $RimeUserDir  = Join-Path $env:APPDATA "Rime"

   # Fresh install example (clone dotfiles and rime-frost)
   git clone <dotfiles-repo-url> (Join-Path $env:USERPROFILE ".config\.dotfiles")
   git clone --branch <stable-release-tag> https://github.com/gaboolic/rime-frost $RimeUserDir
   ```
3. **Place and verify `wanxiang-lts.gram`** in `%APPDATA%\Rime`, then confirm its SHA-256 matches the verified hash above.
4. **Generate and test symbol artifacts** (set `PYTHONUTF8=1` to avoid GBK console encoding errors):
   ```powershell
   $env:PYTHONUTF8 = "1"
   Push-Location $DotfilesRime
   python tools\generate_symbols.py
   python tools\test_symbols.py
   Pop-Location
   ```
5. **Create all 15 NTFS symbolic links** (in an elevated PowerShell or with Developer Mode enabled):
   ```powershell
   $DotfilesRime = Join-Path $env:USERPROFILE ".config\.dotfiles\rime"
   $RimeUserDir  = Join-Path $env:APPDATA "Rime"

   $Links = @{
       "default.custom.yaml"         = "default.custom.yaml"
       "weasel.custom.yaml"          = "weasel.custom.yaml"
       "rime_frost.custom.yaml"      = "rime_frost.custom.yaml"
       "melt_eng.custom.yaml"        = "melt_eng.custom.yaml"
       "symbols_slash.schema.yaml"   = "symbols_slash.schema.yaml"
       "personal_words.dict.yaml"    = "dictionaries\personal_words.dict.yaml"
       "personal_en.dict.yaml"       = "dictionaries\personal_en.dict.yaml"
       "personal_melt_eng.dict.yaml" = "dictionaries\personal_melt_eng.dict.yaml"
       "symbols_prefixed.yaml"       = "generated\symbols_prefixed.yaml"
       "symbols_direct.txt"          = "generated\symbols_direct.txt"
       "symbols_slash.dict.yaml"     = "generated\symbols_slash.dict.yaml"
       "opencc\personal_terms.json"  = "opencc\personal_terms.json"
       "opencc\personal_terms.txt"   = "opencc\personal_terms.txt"
       "lua\personal_en_rank.lua"    = "lua\personal_en_rank.lua"
       "lua\smart_spacer.lua"        = "lua\smart_spacer.lua"
   }

   foreach ($item in $Links.GetEnumerator()) {
       $linkPath   = Join-Path $RimeUserDir $item.Key
       $targetPath = Join-Path $DotfilesRime $item.Value
       $parentDir  = Split-Path $linkPath -Parent
       if (-not (Test-Path $parentDir)) { New-Item -ItemType Directory -Path $parentDir -Force | Out-Null }
       if (Test-Path $linkPath) { Remove-Item $linkPath -Force }
       New-Item -ItemType SymbolicLink -Path $linkPath -Target $targetPath | Out-Null
   }
   ```
6. **Deploy Weasel** (dynamically locates `WeaselRoot` from the registry without hardcoding a drive letter or version directory, and waits for dictionary compilation to complete):
   ```powershell
   $WeaselRoot = (Get-ItemProperty -Path `
       "HKLM:\SOFTWARE\WOW6432Node\Rime\Weasel", `
       "HKLM:\SOFTWARE\Rime\Weasel" `
       -ErrorAction SilentlyContinue | Select-Object -First 1).WeaselRoot
   Start-Process -FilePath (Join-Path $WeaselRoot "WeaselDeployer.exe") -ArgumentList "/deploy" -Wait
   ```
7. On the Windows desktop, verify input behavior against the validation checklist below. Because active files are symbolic links, future edits in the dotfiles repository take effect on the next deploy.

## Validation checklist

After a configuration change or upstream update, verify:

- normal Chinese candidates appear;
- long-sentence Chinese input works correctly;
- the `wanxiang-lts` contextual model is active;
- personal extension dictionary (`personal_words`) compiles and loads via `translator/packs`;
- personal English aggregated dictionary (`personal_melt_eng`) and `personal_en_rank.lua` work together: lowercase `cmos -> CMOS`, `pcb -> PCB`, `llm -> LLM`, `opencv -> OpenCV`, `obsidian -> Obsidian`, `pytorch -> PyTorch`, `um -> μm`, while `na -> 1. 那 2. NA`, `nm -> 1. 那么 2. nm`, `cm -> 1. 层面 2. cm`, `ms -> 1. 模式 2. ms`, and `led -> 1. 了点 2. LED`;
- `xin` is not hijacked by `芯碁`, while `xinqi` offers `芯碁` in normal candidate ranking and supports sentence composition and dynamic learning;
- `nami` offers `1. 纳米 2. nm` and `weimi` offers `1. 微米 2. μm`, while `namijishu` and `yibainami` stay clean;
- smart auto-space inserts spaces for `Hello World`, `使用 API`, `使用 vision`, `使用 USB`, `使用 nm`, `使用 μm`, `μm 工艺`, `FPGA 传感器` while keeping `405nm`, `10μm`, `5G`, `RTX4090`, `FPGA。`, `(NA)`, `NA=0.25`, `α=30°`, `使用α` compact, and toggles via `F4` (`空格开/关`);
- lowercase `u`-prefixed English words (`usb`, `user`, `unit`, `update`) and `v`/`V`-prefixed English words (`vision`, `version`, `Vision`) appear and select normally, `uUhuohuo` triggers radical lookup with pinyin hints, and `U4e00` / `R123` / `N20261210` still work;
- `/d` shows only exact single-letter candidates (no prefix completion), while `/de`, `/deg`, `/sq` show prefix completions with `~suffix` hints, `/degree` shows `° ℃ ℉` exact first, `/du` keeps `° °C °F` before completions, and `/1` / `/10` stay exact-only;
- `/alpha`, `/pi`, `/sqrt`, `/angstrom` and representative slash symbols work;
- existing rime-frost symbol browsers such as `/xl`, `/sx`, and `/jt` still work;
- direct symbols such as `alpha`, `lambda`, and `omega` appear;
- partial direct codes such as `alph` do not complete to symbols;
- prefixed-only codes such as `pi` do not expose Greek symbols without `/`;
- `/sup` and `/sub` still allow number-key candidate selection;
- candidate layout and Catppuccin appearance are correct;
- six candidates are shown per page;
- `F4` opens the options menu;
- Left Shift and Right Shift behave consistently;
- `Shift+Space` toggles full-width / half-width mode.

## Common failure recovery

| Symptom | Likely cause | Recovery |
| --- | --- | --- |
| Long-sentence grammar degrades or logs report missing grammar | `wanxiang-lts.gram` missing, misnamed, or truncated | Re-verify filename and SHA-256 in the Rime user directory, then redeploy. |
| Windows symlink creation fails with access denied | Non-elevated PowerShell without Developer Mode | Re-run in an elevated PowerShell (Run as Administrator) or enable Windows Developer Mode. |
| Personal English words disappear after updating `rime-frost` | Upstream `melt_eng.dict.yaml` changed its `import_tables` list | Sync `dictionaries/personal_melt_eng.dict.yaml`'s `import_tables` with upstream `melt_eng.dict.yaml`, then redeploy. |
| 2+ letter slash-symbol completion is missing or stale after updating `rime-frost` | `symbols_slash.dict.yaml` not regenerated or `symbols_slash.{table,prism}.bin` not compiled | Re-run `python3 tools/generate_symbols.py` + `test_symbols.py`, verify both `symbols_slash` symlinks, and redeploy (with `-Wait` on Windows). |
| Changes deployed via SSH do not appear in Windows apps | Session 0 vs. Desktop Session isolation | Trigger **Weasel tray → Deploy** (or restart `WeaselServer`) from the interactive Windows desktop. |
| Regression after a config or upstream update | Broken patch or incompatible upstream revision | Revert the dotfiles commit (`git checkout` in dotfiles) or roll back `rime-frost` (`git checkout <previous-tag>`), preserve `*.userdb/`, and redeploy. |

## Repository boundary

Canonical personal source files maintained here include:

```text
default.custom.yaml
squirrel.custom.yaml
weasel.custom.yaml
rime_frost.custom.yaml
melt_eng.custom.yaml
symbols_slash.schema.yaml
dictionaries/personal_words.dict.yaml
dictionaries/personal_en.dict.yaml
dictionaries/personal_melt_eng.dict.yaml
opencc/personal_terms.json
opencc/personal_terms.txt
lua/personal_en_rank.lua
lua/smart_spacer.lua
symbols/symbols-master.yaml
tools/generate_symbols.py
tools/test_symbols.py
FEATURES.md
README.md
```

Derived symbol artifacts:

```text
generated/symbols_prefixed.yaml
generated/symbols_direct.txt
generated/symbols_slash.dict.yaml
```

Runtime / external state not owned by this personal configuration layer includes:

```text
rime-frost upstream source
wanxiang-lts.gram
zh-moqi.gram and other upstream model assets
*.userdb/
build/
user.yaml
installation.yaml
sync/
logs / caches / generated deployment output
```
