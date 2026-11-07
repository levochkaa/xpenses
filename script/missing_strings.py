#!/usr/bin/env python3
"""List localization keys that are missing or broken per language, target and table.

Xcode extracts the keys: the script runs `xcodegen generate` and
`xcodebuild -exportLocalizations` (or reads an XLIFF you pass), then compares
every table in the export (Localizable, AppShortcuts, InfoPlist, ...) with the
`<lang>.lproj/<table>.strings` files under that table's target folder.

It also checks every present translation: printf specifiers (%@, %lld, %1$@ ...)
must match the source, and App Shortcuts phrases must keep every ${...} token.

Usage:
  script/missing_strings.py                      # export, then report
  script/missing_strings.py --xliff path/en.xliff
  script/missing_strings.py --emit ru            # missing keys as .strings lines for ru
  script/missing_strings.py --json               # machine-readable report

Exit code: 0 when nothing is missing or broken, 1 otherwise.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NS = {"x": "urn:oasis:names:tc:xliff:document:1.2"}
# Languages the app ships: every lproj of the app's main table.
LANGUAGE_SOURCE = ROOT / "xpenses" / "Localization"
# Keys that stay the same in every language and need no .strings entry
# (keys without letters, like "%@ / %@", are skipped too).
IGNORED = {
    "InfoPlist": {"CFBundleName", "CFBundleDisplayName"},
}

PRINTF = re.compile(
    r"%(?:(\d+)\$)?[-+ #0']*(?:\d+|\*)?(?:\.(?:\d+|\*))?(hh|h|ll|l|q|L|z|t|j)?([@dDiuUxXoOfFeEgGcCsSpaA%])"
)
TOKEN = re.compile(r"\$\{[A-Za-z_][A-Za-z0-9_]*\}")


def needs_translation(key: str, source: str) -> bool:
    """Keys like "%@ / %@" or "0" have no words; the runtime falls back to the key."""
    return any(ch.isalpha() for ch in TOKEN.sub("", PRINTF.sub("", source)))


def export_xliff(derived_data: Path) -> Path:
    subprocess.run(["xcodegen", "generate", "--quiet", "--spec", str(ROOT / "project.yml")], check=True, cwd=ROOT)
    out = Path(tempfile.mkdtemp(prefix="xpenses-l10n-"))
    cmd = [
        "xcodebuild", "-exportLocalizations",
        "-project", str(ROOT / "xpenses.xcodeproj"),
        "-scheme", "xpenses",
        "-localizationPath", str(out),
        "-exportLanguage", "en",
        "-derivedDataPath", str(derived_data),
    ]
    log = out / "export.log"
    with log.open("w") as handle:
        result = subprocess.run(cmd, cwd=ROOT, stdout=handle, stderr=subprocess.STDOUT)
    if result.returncode != 0:
        sys.exit(f"error: xcodebuild -exportLocalizations failed, see {log}")
    return out / "en.xcloc" / "Localized Contents" / "en.xliff"


def read_xliff(path: Path) -> dict[tuple[str, str], dict[str, str]]:
    """(target folder, table) -> {key: source}."""
    tables: dict[tuple[str, str], dict[str, str]] = defaultdict(dict)
    for file in ET.parse(path).getroot().findall("x:file", NS):
        original = Path(file.get("original"))
        target = original.parts[0]
        table = original.stem
        for unit in file.iter(f"{{{NS['x']}}}trans-unit"):
            source = unit.find("x:source", NS)
            tables[(target, table)][unit.get("id")] = (source.text or "") if source is not None else ""
    return tables


def read_strings(path: Path) -> dict[str, str]:
    result = subprocess.run(
        ["plutil", "-convert", "json", "-o", "-", str(path)], capture_output=True, text=True
    )
    if result.returncode != 0:
        raise ValueError(f"{path}: {result.stderr.strip() or result.stdout.strip()}")
    return json.loads(result.stdout)


def specifiers(text: str) -> list[tuple[int | None, str]]:
    found = []
    for match in PRINTF.finditer(text):
        position, length, conversion = match.groups()
        if conversion == "%":
            continue
        found.append((int(position) if position else None, (length or "") + conversion))
    return found


def by_position(specs: list[tuple[int | None, str]]) -> dict[int, str] | None:
    """Position -> type. None when positional and plain specifiers are mixed or clash."""
    if all(position is None for position, _ in specs):
        return {index + 1: kind for index, (_, kind) in enumerate(specs)}
    if any(position is None for position, _ in specs):
        return None
    mapping: dict[int, str] = {}
    for position, kind in specs:
        if mapping.setdefault(position, kind) != kind:
            return None
    return mapping


def problems(source: str, translation: str, table: str) -> list[str]:
    issues = []
    expected = by_position(specifiers(source))
    actual = by_position(specifiers(translation))
    if actual is None or expected != actual:
        issues.append(f"format specifiers differ: source {sorted(expected.items()) if expected else []}, "
                      f"translation {sorted(actual.items()) if actual else 'invalid'}")
    if table == "AppShortcuts" or TOKEN.search(source):
        if sorted(TOKEN.findall(source)) != sorted(TOKEN.findall(translation)):
            issues.append(f"${{...}} tokens differ: {TOKEN.findall(source)} vs {TOKEN.findall(translation)}")
        if table == "AppShortcuts" and "${applicationName}" not in translation:
            issues.append("phrase lacks ${applicationName}")
    return issues


def languages() -> list[str]:
    return sorted(p.stem for p in LANGUAGE_SOURCE.glob("*.lproj"))


def localized_files(target: str, table: str) -> dict[str, Path]:
    files: dict[str, Path] = {}
    for path in sorted((ROOT / target).rglob(f"*.lproj/{table}.strings")):
        files.setdefault(path.parent.stem, path)
    return files


def escape(text: str) -> str:
    return text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--xliff", type=Path, help="use this en.xliff instead of exporting")
    parser.add_argument("--derived-data", type=Path, default=ROOT / ".build" / "DerivedData" / "l10n-export",
                        help="DerivedData for the export build (default: .build/DerivedData/l10n-export)")
    parser.add_argument("--languages", nargs="+", help="check only these languages")
    parser.add_argument("--emit", metavar="LANG", help="print the missing keys of LANG as .strings lines, per table")
    parser.add_argument("--json", action="store_true", help="print the report as JSON")
    args = parser.parse_args()

    xliff = args.xliff or export_xliff(args.derived_data)
    tables = read_xliff(xliff)
    langs = args.languages or languages()

    report: dict[str, dict] = {}
    failed = False
    for (target, table), units in sorted(tables.items()):
        keys = {
            k: v for k, v in units.items()
            if k not in IGNORED.get(table, set()) and needs_translation(k, v)
        }
        if not keys:
            continue
        files = localized_files(target, table)
        entry: dict = {"keys": len(keys), "languages": {}}
        for lang in langs:
            path = files.get(lang)
            info: dict = {"file": str(path.relative_to(ROOT)) if path else None, "missing": [], "invalid": {}}
            try:
                strings = read_strings(path) if path else {}
            except ValueError as error:
                info["error"] = str(error)
                strings = {}
            for key, source in keys.items():
                if key not in strings:
                    info["missing"].append(key)
                    continue
                issues = problems(source, strings[key], table)
                if issues:
                    info["invalid"][key] = issues
            if info["missing"] or info["invalid"] or "error" in info:
                failed = True
            entry["languages"][lang] = info
        report[f"{target}/{table}"] = entry

    if args.emit:
        for name, entry in report.items():
            info = entry["languages"].get(args.emit)
            if not info or not info["missing"]:
                continue
            target, table = name.split("/")
            print(f"// {name} ({info['file'] or 'no file yet'})")
            for key in info["missing"]:
                print(f'"{escape(key)}" = "{escape(tables[(target, table)][key])}";')
            print()
        return 1 if failed else 0

    if args.json:
        json.dump(report, sys.stdout, ensure_ascii=False, indent=2)
        print()
        return 1 if failed else 0

    for name, entry in report.items():
        langs_info = entry["languages"]
        missing_total = sum(len(i["missing"]) for i in langs_info.values())
        invalid_total = sum(len(i["invalid"]) for i in langs_info.values())
        print(f"{name}: {entry['keys']} keys, {missing_total} missing, {invalid_total} invalid across {len(langs_info)} languages")
        # Group languages that miss the same keys so the list prints once.
        groups: dict[tuple[str, ...], list[str]] = defaultdict(list)
        for lang, info in langs_info.items():
            if info.get("error"):
                print(f"  {lang}: {info['error']}")
            if info["missing"]:
                groups[tuple(info["missing"])].append(lang)
            for key, issues in info["invalid"].items():
                for issue in issues:
                    print(f"  {lang}: {key!r}: {issue}")
        for missing, group in groups.items():
            where = "no file" if all(langs_info[l]["file"] is None for l in group) else "missing"
            print(f"  {len(missing)} {where} in {' '.join(group)}:")
            for key in missing:
                print(f"    {key!r}")
    print("OK: nothing missing" if not failed else "FAIL: missing or invalid strings")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
