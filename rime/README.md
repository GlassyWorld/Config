# Rime

Personal Rime / Squirrel configuration layered on top of **rime-frost**.

The rime-frost repository remains the upstream source for schemas, dictionaries, Lua logic, bundled symbol tables, and other runtime resources. This directory tracks personal configuration decisions and reproducible source files that should survive machine migration and upstream updates.

## Architecture

```text
~/.config/.dotfiles/rime/              # personal source of truth
├── default.custom.yaml                # global Rime behavior overrides
├── squirrel.custom.yaml               # Squirrel appearance overrides
├── rime_frost.custom.yaml             # rime-frost language / symbol overrides
├── melt_eng.custom.yaml               # melt_eng dictionary override (personal_melt_eng)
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
│   ├── symbols_prefixed.yaml          # generated /code symbol preset
│   └── symbols_direct.txt             # generated bare-code stabledb table
├── FEATURES.md                        # rime-frost native & personal feature quick reference
└── README.md

~/Library/Rime/                        # active Rime user directory / rime-frost repo
├── default.custom.yaml                -> dotfiles
├── squirrel.custom.yaml               -> dotfiles
├── rime_frost.custom.yaml             -> dotfiles
├── melt_eng.custom.yaml               -> dotfiles
├── personal_words.dict.yaml           -> dotfiles/dictionaries
├── personal_en.dict.yaml              -> dotfiles/dictionaries
├── personal_melt_eng.dict.yaml        -> dotfiles/dictionaries
├── symbols_prefixed.yaml              -> dotfiles/generated
├── symbols_direct.txt                 -> dotfiles/generated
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

## Upstream

The active Rime directory is also the rime-frost Git repository:

```text
~/Library/Rime
```

Upstream repository:

```text
https://github.com/gaboolic/rime-frost
```

rime-frost should be updated independently of this dotfiles repository.

### Maintenance policy: stable leading edge

- Actively track the latest officially released, mutually compatible stable versions of rime-frost, Squirrel (including its bundled librime and plugins), and the simplified-Chinese Wanxiang grammar model. Stable releases are the target, not merely the newest commits or largest model.
- Exclude Alpha, Beta, RC, Nightly, unreleased branch heads and experimental model releases. For rolling release assets such as LTS, verify the publisher's stability designation and record the exact asset identity, date and checksum; a release tag alone does not establish stability.
- Treat Squirrel and its bundled engine/plugins as a compatible release unit. Do not replace the bundled engine independently just to acquire a new feature.
- Prefer upstream-native functionality and keep personal patches limited to personal intent. Actively adopt useful stable features and remove obsolete overrides when equivalent upstream behavior is available. Preserve full-pinyin input and personal vocabulary, symbol and appearance behavior; implementation details may evolve.
- Before updating, compare the actual installed state with official stable releases, inspect compatibility and patch conflicts, and establish a rollback path. Do not downgrade a working installation merely to conform to this policy; if it is ahead of the latest stable release, assess the deviation explicitly and await an eligible upgrade or a deliberate rollback decision.
- Protect user learning data, personal files and symlinks. Record the selected upstream revision and external model identity for reproducibility. After each changed component is deployed, perform the applicable validation checklist and check actual runtime loading; revert the changed component if regressions occur.

For rime-frost, fetch and inspect official release tags rather than blindly pulling the default branch:

```sh
cd ~/Library/Rime
git fetch origin --tags
git status --short
git describe --tags --always
```

Resolve the intended stable release to its exact revision and review the transition before checking it out. Preserve local changes and untracked runtime assets. Do **not** use `git clean -fd` in this directory without reviewing the result first. Personal symlinks and external model files may be untracked by the rime-frost repository.

After updating rime-frost, also check whether upstream `melt_eng.dict.yaml` changed its `import_tables` sub-table list; if so, keep `dictionaries/personal_melt_eng.dict.yaml` synchronized because `librime` does not recursively expand nested `import_tables`.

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
- keep slash-symbol recognition compatible with rime-frost's pure-letter codes;
- change `radical_lookup` prefix from `u` to case-sensitive `uU` so lowercase `u`-prefixed English words (`usb`, `user`, `unit`, `update`) work normally;
- remove `recognizer/patterns/calculator` (`~`) so `v`/`V`-prefixed English words (`vision`, `version`, `Vision`) work normally with number-key selection without coupling to upstream `engine/translators` order;
- append a `table_translator@symbols_direct` translator for the reviewed bare-code subset.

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
- **Exact distinction**: inspects `rime_frost`'s `［pinyin］` spelling hint comment before `corrector` strips it — if rank 1 is complete Chinese pinyin (`comment_pinyin == preedit`, e.g. `na`→`那`) or a 2-letter Chinese jianpin (`nm`→`那么`, `cm`→`层面`, `ms`→`模式`), Chinese stays rank 1 and the personal English match moves to rank 2; for 3+ letter personal abbreviations/terms conflicting only with Chinese jianpin (`cmos`, `pcb`, `llm`, `mpa`, `opencv`, `obsidian`, `pytorch`), the personal English match moves to rank 1 (while `reduce_english_filter` still applies downstream, e.g. `led`→`1. 了点 2. LED`).
- **Scope & decoupling**: fast O(1) passthrough for all non-target inputs; preserves original candidate userdata objects and learning behavior; decoupled from dictionary mounting (`import_tables` vs `packs`).
- **Native replacement condition (Stable Leading Edge)**: if a future official release of `librime` / `rime-frost` provides native per-pack/per-entry quality control or native full-pinyin vs jianpin precedence that equivalently satisfies these ranking goals, adopt the native mechanism and remove `lua/personal_en_rank.lua`.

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

### Prefixed symbols

The generator produces:

```text
generated/symbols_prefixed.yaml
```

It inherits rime-frost's existing `symbols_v:/symbols` table and overlays the catalog's `/code` mappings.

Examples:

```text
/alpha      -> α Α
/pi         -> π ϖ Π
/vartheta   -> ϑ
/sqrt       -> √ ∛ ∜
/angstrom   -> Å
```

Existing rime-frost symbol entry points such as `/xl`, `/sx`, and `/jt` remain available through the inherited `symbols_v` table.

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
151 symbol codes
23 direct codes
all symbol regression tests: OK
```

`generate_symbols.py` uses only the Python standard library. It validates the constrained master format, rejects duplicate codes, and regenerates both runtime symbol files atomically.

`test_symbols.py` currently checks:

- total catalog count;
- local engineering extension set;
- exact direct subset;
- ASCII alphabetic-only codes;
- representative mappings across major categories;
- exact generated-file equivalence with the master catalog;
- prefixed output contains every `/code` entry;
- direct output contains the expected number of candidate rows.

## External language model

The current grammar model is:

```text
wanxiang-lts.gram
```

It lives in:

```text
~/Library/Rime/wanxiang-lts.gram
```

The model binary is intentionally not stored in the dotfiles repository because it is a large external dependency.

`rime_frost.custom.yaml` records the dependency by name:

```yaml
grammar:
  language: wanxiang-lts
```

A restored machine therefore needs a compatible `wanxiang-lts.gram` file before redeployment.

## Active symlinks

From `~/Library/Rime`:

```sh
ln -s ../../.config/.dotfiles/rime/default.custom.yaml default.custom.yaml
ln -s ../../.config/.dotfiles/rime/squirrel.custom.yaml squirrel.custom.yaml
ln -s ../../.config/.dotfiles/rime/rime_frost.custom.yaml rime_frost.custom.yaml
ln -s ../../.config/.dotfiles/rime/melt_eng.custom.yaml melt_eng.custom.yaml
ln -s ../../.config/.dotfiles/rime/dictionaries/personal_words.dict.yaml personal_words.dict.yaml
ln -s ../../.config/.dotfiles/rime/dictionaries/personal_en.dict.yaml personal_en.dict.yaml
ln -s ../../.config/.dotfiles/rime/dictionaries/personal_melt_eng.dict.yaml personal_melt_eng.dict.yaml
ln -s ../../.config/.dotfiles/rime/generated/symbols_prefixed.yaml symbols_prefixed.yaml
ln -s ../../.config/.dotfiles/rime/generated/symbols_direct.txt symbols_direct.txt
ln -s ../../../.config/.dotfiles/rime/opencc/personal_terms.json opencc/personal_terms.json
ln -s ../../../.config/.dotfiles/rime/opencc/personal_terms.txt opencc/personal_terms.txt
ln -s ../../../.config/.dotfiles/rime/lua/personal_en_rank.lua lua/personal_en_rank.lua
ln -s ../../../.config/.dotfiles/rime/lua/smart_spacer.lua lua/smart_spacer.lua
```

Because the active Rime files are symbolic links, editing source files through the dotfiles path immediately changes what the next deployment will consume.

## Restore on a new Mac

1. Restore the main dotfiles repository.
2. Install Squirrel.
3. Clone rime-frost into `~/Library/Rime` and select the reviewed official stable release according to the maintenance policy above.
4. Obtain `wanxiang-lts.gram` separately and place it in `~/Library/Rime`.
5. Generate and test the symbol artifacts.
6. Create the thirteen symbolic links shown above.
7. Use **Squirrel → Deploy**.
8. Verify Chinese input, personal extension words, professional term conversion, smart auto-space, symbol input, appearance, shortcuts, and long-sentence contextual suggestions.

Example upstream clone (replace `<stable-release-tag>` with the verified official release tag):

```sh
git clone --branch <stable-release-tag> https://github.com/gaboolic/rime-frost ~/Library/Rime
```

Symbol generation after restoring dotfiles:

```sh
cd ~/.config/.dotfiles/rime
python3 tools/generate_symbols.py
python3 tools/test_symbols.py
```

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

## Repository boundary

Canonical personal source files maintained here include:

```text
default.custom.yaml
squirrel.custom.yaml
rime_frost.custom.yaml
melt_eng.custom.yaml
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
