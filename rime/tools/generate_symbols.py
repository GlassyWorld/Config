#!/usr/bin/env python3
"""Generate Rime symbol artifacts from symbols-master.yaml and upstream symbols_v.yaml.

This generator intentionally depends only on the Python standard library.  The
master catalog uses a constrained one-entry-per-line YAML form and upstream
symbols_v.yaml is parsed with a strict fail-fast flow-list parser so unsupported
formats raise an explicit error instead of silently dropping entries.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MASTER = ROOT / "symbols" / "symbols-master.yaml"
PREFIXED_OUTPUT = ROOT / "generated" / "symbols_prefixed.yaml"
DIRECT_OUTPUT = ROOT / "generated" / "symbols_direct.txt"
SLASH_DICT_OUTPUT = ROOT / "generated" / "symbols_slash.dict.yaml"

ENTRY_RE = re.compile(
    r"^\s*-\s*\{\s*code:\s*([A-Za-z]+),\s*"
    r"category:\s*([A-Za-z0-9_]+),\s*"
    r"symbols:\s*(\[.*\]),\s*"
    r"direct:\s*(true|false)\s*\}\s*$"
)
UPSTREAM_KEY_RE = re.compile(r"^(?:'([^']+)'|\"([^\"]+)\")\s*:\s*\[(.*)$")
MULTI_ALPHA_CODE_RE = re.compile(r"^/[A-Za-z]{2,}$")


def default_upstream_symbols_path() -> Path:
    env_override = os.environ.get("RIME_UPSTREAM_SYMBOLS")
    if env_override:
        return Path(env_override).expanduser()
    if os.name == "nt":
        appdata = os.environ.get("APPDATA")
        if appdata:
            return Path(appdata) / "Rime" / "symbols_v.yaml"
    if sys.platform == "darwin":
        return Path.home() / "Library" / "Rime" / "symbols_v.yaml"
    return Path.home() / ".local" / "share" / "fcitx5" / "rime" / "symbols_v.yaml"


def _parse_yaml_flow_list(body: str, path: Path, lineno: int) -> list[str]:
    """Strictly parse a flat YAML flow list of strings; fail fast on unsupported syntax."""
    items: list[str] = []
    i = 0
    n = len(body)

    while i < n:
        while i < n and body[i] in " \t":
            i += 1
        if i >= n:
            break

        ch = body[i]
        if ch == "'":
            i += 1
            buf: list[str] = []
            closed = False
            while i < n:
                if body[i] == "'":
                    if i + 1 < n and body[i + 1] == "'":
                        buf.append("'")
                        i += 2
                        continue
                    closed = True
                    i += 1
                    break
                buf.append(body[i])
                i += 1
            if not closed:
                raise ValueError(f"Unclosed single quote in {path}:{lineno}")
            token = "".join(buf)
            while i < n and body[i] in " \t":
                i += 1
            if i < n:
                if body[i] != ",":
                    raise ValueError(f"Expected ',' after quoted item in {path}:{lineno}")
                i += 1
        elif ch == '"':
            start = i
            i += 1
            escaped = False
            closed = False
            while i < n:
                c = body[i]
                if escaped:
                    escaped = False
                elif c == "\\":
                    escaped = True
                elif c == '"':
                    closed = True
                    i += 1
                    break
                i += 1
            if not closed:
                raise ValueError(f"Unclosed double quote in {path}:{lineno}")
            try:
                token = json.loads(body[start:i])
            except json.JSONDecodeError as exc:
                raise ValueError(f"Invalid double-quoted string in {path}:{lineno}: {exc}") from exc
            if not isinstance(token, str):
                raise ValueError(f"Non-string token in {path}:{lineno}")
            while i < n and body[i] in " \t":
                i += 1
            if i < n:
                if body[i] != ",":
                    raise ValueError(f"Expected ',' after quoted item in {path}:{lineno}")
                i += 1
        elif ch in "[]{}":
            raise ValueError(f"Unsupported nested YAML flow syntax in {path}:{lineno}")
        else:
            start = i
            while i < n and body[i] != ",":
                if body[i] in "'\"[]{}":
                    raise ValueError(
                        f"Unsupported character {body[i]!r} inside unquoted token in {path}:{lineno}"
                    )
                i += 1
            token = body[start:i].strip()
            if i < n and body[i] == ",":
                i += 1

        if not token:
            raise ValueError(f"Empty symbol entry in {path}:{lineno}")
        if "\t" in token or "\n" in token or "\r" in token:
            raise ValueError(f"Unsupported control character in symbol {token!r} at {path}:{lineno}")
        items.append(token)

    if not items:
        raise ValueError(f"Empty symbol list in {path}:{lineno}")
    return items


def _extract_flow_list_body(rest: str, path: Path, lineno: int) -> str:
    """Extract flow-list interior up to the closing unquoted ']', allowing trailing '# ...' comments."""
    in_sq = False
    in_dq = False
    escaped = False
    i = 0
    n = len(rest)

    while i < n:
        ch = rest[i]
        if in_sq:
            if ch == "'":
                if i + 1 < n and rest[i + 1] == "'":
                    i += 2
                    continue
                in_sq = False
        elif in_dq:
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == '"':
                in_dq = False
        else:
            if ch == "'":
                in_sq = True
            elif ch == '"':
                in_dq = True
            elif ch == "[":
                raise ValueError(f"Unsupported nested '[' in {path}:{lineno}")
            elif ch == "]":
                trailing = rest[i + 1 :].strip()
                if trailing and not trailing.startswith("#"):
                    raise ValueError(
                        f"Unexpected trailing content after ']' in {path}:{lineno}: {trailing!r}"
                    )
                return rest[:i]
        i += 1

    raise ValueError(f"Missing closing ']' in {path}:{lineno}")


def load_upstream_symbols(path: Path) -> dict[str, list[str]]:
    """Strictly parse upstream symbols_v.yaml; fail fast on any unsupported line."""
    if not path.is_file():
        raise FileNotFoundError(
            f"Upstream symbols_v.yaml not found at {path}. "
            "Pass --upstream-symbols PATH or set RIME_UPSTREAM_SYMBOLS."
        )

    symbols: dict[str, list[str]] = {}
    in_symbols = False

    for lineno, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        stripped = raw.strip()
        if not stripped or stripped.startswith("#"):
            continue
        if stripped == "symbols:":
            if in_symbols:
                raise ValueError(f"Duplicate 'symbols:' header at {path}:{lineno}")
            in_symbols = True
            continue
        if not in_symbols:
            raise ValueError(f"Unexpected content before 'symbols:' header at {path}:{lineno}: {raw}")

        match = UPSTREAM_KEY_RE.match(stripped)
        if not match:
            raise ValueError(f"Unsupported upstream symbol entry format at {path}:{lineno}: {raw}")

        key = match.group(1) if match.group(1) is not None else match.group(2)
        rest = match.group(3)
        if not key or not key.startswith("/"):
            raise ValueError(f"Upstream symbol key must start with '/' at {path}:{lineno}: {key!r}")
        if key in symbols:
            raise ValueError(f"Duplicate upstream symbol key {key!r} at {path}:{lineno}")

        body = _extract_flow_list_body(rest, path, lineno)
        symbols[key] = _parse_yaml_flow_list(body, path, lineno)

    if not in_symbols or not symbols:
        raise ValueError(f"No upstream symbol entries found in {path}")
    return symbols


def load_entries(path: Path) -> list[dict[str, object]]:
    entries: list[dict[str, object]] = []
    seen_codes: set[str] = set()

    for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not line.lstrip().startswith("- {"):
            continue

        match = ENTRY_RE.match(line)
        if not match:
            raise ValueError(f"Unsupported catalog entry format at {path}:{lineno}: {line}")

        code, category, symbols_raw, direct_raw = match.groups()
        if code in seen_codes:
            raise ValueError(f"Duplicate symbol code {code!r} at {path}:{lineno}")

        try:
            symbols = json.loads(symbols_raw)
        except json.JSONDecodeError as exc:
            raise ValueError(f"Invalid symbols list at {path}:{lineno}: {exc}") from exc

        if not isinstance(symbols, list) or not symbols or not all(
            isinstance(item, str) and item for item in symbols
        ):
            raise ValueError(f"symbols must be a non-empty list of strings at {path}:{lineno}")

        seen_codes.add(code)
        entries.append(
            {
                "code": code,
                "category": category,
                "symbols": symbols,
                "direct": direct_raw == "true",
            }
        )

    if not entries:
        raise ValueError(f"No symbol entries found in {path}")

    return entries


def render_prefixed(entries: list[dict[str, object]]) -> str:
    lines = [
        "# GENERATED FILE - DO NOT EDIT MANUALLY",
        "# Source: symbols/symbols-master.yaml",
        "# Regenerate with: python3 tools/generate_symbols.py",
        "#",
        "# This preset inherits the current rime-frost symbols_v table and then",
        "# overlays the curated /code entries from the master catalog.",
        "",
        "symbols:",
        "  __include: symbols_v:/symbols",
    ]

    for entry in entries:
        code = entry["code"]
        symbols = entry["symbols"]
        key = json.dumps(f"/{code}", ensure_ascii=False)
        value = json.dumps(symbols, ensure_ascii=False)
        lines.append(f"  {key}: {value}")

    lines.append("")
    return "\n".join(lines)


def render_direct(entries: list[dict[str, object]]) -> str:
    direct_entries = [entry for entry in entries if bool(entry["direct"])]
    lines = [
        "# Rime table",
        "# coding: utf-8",
        "# GENERATED FILE - DO NOT EDIT MANUALLY",
        "# Source: symbols/symbols-master.yaml",
        "# Regenerate with: python3 tools/generate_symbols.py",
        "# Format: symbol<TAB>code<TAB>weight",
        "",
    ]

    for entry in direct_entries:
        code = str(entry["code"])
        symbols = list(entry["symbols"])
        for index, symbol in enumerate(symbols):
            weight = 1000 - index
            lines.append(f"{symbol}\t{code}\t{weight}")

    lines.append("")
    return "\n".join(lines)


def merge_multi_alpha_symbols(
    upstream_symbols: dict[str, list[str]],
    entries: list[dict[str, object]],
) -> dict[str, list[str]]:
    """Merge upstream symbols_v and personal master entries for 2+ letter codes.

    Personal entries override upstream entries with the same code, matching
    symbols_prefixed.yaml's __include overlay semantics.
    """
    merged: dict[str, list[str]] = {}
    for code, symbols in upstream_symbols.items():
        if MULTI_ALPHA_CODE_RE.match(code):
            merged[code] = list(symbols)

    for entry in entries:
        code = f"/{entry['code']}"
        if MULTI_ALPHA_CODE_RE.match(code):
            merged[code] = list(entry["symbols"])

    return merged


def render_slash_dict(
    upstream_symbols: dict[str, list[str]],
    entries: list[dict[str, object]],
) -> str:
    merged = merge_multi_alpha_symbols(upstream_symbols, entries)
    lines = [
        "# GENERATED FILE - DO NOT EDIT MANUALLY",
        "# Sources: upstream symbols_v.yaml + symbols/symbols-master.yaml",
        "# Regenerate with: python3 tools/generate_symbols.py",
        "#",
        "# Compiled dictionary for 2+ letter slash-symbol prefix completion.",
        "# Single-letter and numeric slash codes remain handled by punctuator.",
        "---",
        "name: symbols_slash",
        'version: "1.0"',
        "sort: original",
        "...",
        "",
    ]

    for code in sorted(merged.keys()):
        symbols = merged[code]
        if len(symbols) >= 10000:
            raise ValueError(f"Too many symbols ({len(symbols)}) for code {code!r}")
        for index, symbol in enumerate(symbols):
            weight = 10000 - index
            lines.append(f"{symbol}\t{code}\t{weight}")

    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--check",
        action="store_true",
        help="validate the master catalog and upstream symbols_v.yaml without writing files",
    )
    parser.add_argument(
        "--upstream-symbols",
        type=Path,
        default=None,
        help="path to upstream symbols_v.yaml (default: active Rime user directory)",
    )
    args = parser.parse_args()

    upstream_path = (
        args.upstream_symbols.expanduser()
        if args.upstream_symbols is not None
        else default_upstream_symbols_path()
    )

    entries = load_entries(MASTER)
    upstream_symbols = load_upstream_symbols(upstream_path)
    merged_multi = merge_multi_alpha_symbols(upstream_symbols, entries)
    direct_count = sum(bool(entry["direct"]) for entry in entries)

    if args.check:
        print(
            f"OK: {len(entries)} master codes ({direct_count} direct); "
            f"{len(upstream_symbols)} upstream codes; "
            f"{len(merged_multi)} merged 2+ letter codes"
        )
        return 0

    PREFIXED_OUTPUT.parent.mkdir(parents=True, exist_ok=True)

    for output_path, content in (
        (PREFIXED_OUTPUT, render_prefixed(entries)),
        (DIRECT_OUTPUT, render_direct(entries)),
        (SLASH_DICT_OUTPUT, render_slash_dict(upstream_symbols, entries)),
    ):
        temp_path = output_path.with_suffix(output_path.suffix + ".tmp")
        temp_path.write_text(content, encoding="utf-8")
        temp_path.replace(output_path)

    print(f"Generated {PREFIXED_OUTPUT}")
    print(f"Generated {DIRECT_OUTPUT}")
    print(f"Generated {SLASH_DICT_OUTPUT}")
    print(
        f"Master: {len(entries)} (direct: {direct_count}); "
        f"upstream: {len(upstream_symbols)}; "
        f"slash dict: {len(merged_multi)} codes"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
