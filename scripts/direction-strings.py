#!/usr/bin/env python3
"""Build the Direction table from the Figma export and reviewed format decisions."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs/work/2026-12-12-direction-ui"
CATALOG = ROOT / "Ryft/Direction/Resources/Direction.xcstrings"
FORMATS = Path(__file__).with_name("direction-strings-formats.json")
# D-L18, rows whose proposed German fits within the exported text length.
GERMAN = {
    "couldn_t_load_this_page": "Seite nicht geladen",
    "recovery_is_ready": "Erholung bereit",
    "none": "Keine",
    "continue_with_google": "Mit Google anmelden",
    "outdoor_ride": "Outdoor-Rad",
    "outdoor_run": "Outdoor-Lauf",
    "unlocks_everything_above": "Umfasst alles oben",
    "nothing_logged_yet": "Noch nichts erfasst",
}
# Not applied yet: row 20 (`english`) waits for its use in Figma and row 14 for a German device (D-L18).


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def localized(key, lang, literal, formats):
    if key not in formats:
        return unit(literal)
    spec = formats[key]
    result = unit(spec[lang])
    for position, arg in enumerate(spec["arguments"], 1):
        if "plural" in arg:
            variants = arg["plural"][lang]
            if set(variants) != {"one", "other"} or arg["type"] != "lld":
                raise ValueError(f"{key}: incomplete {lang} plural for {arg['name']}")
            marker = f"%#@{arg['name']}@"
            result.setdefault("substitutions", {})[arg["name"]] = {
                "argNum": position, "formatSpecifier": arg["type"],
                "variations": {"plural": {category: unit(value) for category, value in variants.items()}},
            }
        else:
            marker = f"%{position}${arg['type']}"
        if marker not in spec[lang]:
            raise ValueError(f"{key}: missing {marker} in {lang}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    source = json.loads((DOCS / "strings.json").read_text())["strings"]
    extra = json.loads(Path(__file__).with_name("direction-strings-extra.json").read_text())["strings"]
    duplicates = source.keys() & extra.keys()
    if duplicates:
        raise ValueError(f"Prototype keys duplicate the Figma export: {', '.join(sorted(duplicates))}")
    source.update(extra)
    formats = json.loads(FORMATS.read_text())
    overlap = GERMAN.keys() & formats.keys()
    if overlap:
        raise ValueError(f"German literal overrides collide with format keys: {', '.join(sorted(overlap))}")
    for key, spec in formats.items():
        if spec["sample"] != source[key]:
            raise ValueError(f"Review the format for the changed sample {key!r}")
    for key, replacement in GERMAN.items():
        if len(replacement) > len(source[key]["de"]):
            raise ValueError(f"{key}: German correction exceeds the source length")
    entries = {}
    for key, pair in sorted(source.items()):
        entries[key] = {"extractionState": "manual", "localizations": {
            lang: localized(key, lang, text, formats)
            for lang, text in [("de", GERMAN.get(key, pair["de"])), ("en", pair["en"])]
        }}
    catalog = {"sourceLanguage": "en", "strings": entries, "version": "1.0"}
    if args.check:
        try:
            current = json.loads(CATALOG.read_bytes())
        except (FileNotFoundError, UnicodeDecodeError, json.JSONDecodeError):
            current = None
        if current != catalog:
            parser.exit(1, "Stale Direction.xcstrings. Run make direction-strings.\n")
    else:
        expected = (json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : ")) + "\n").encode()
        if not CATALOG.exists() or CATALOG.read_bytes() != expected:
            CATALOG.parent.mkdir(parents=True, exist_ok=True)
            CATALOG.write_bytes(expected)
    print(f"Direction strings are current ({len(entries)} keys).")


if __name__ == "__main__":
    main()
