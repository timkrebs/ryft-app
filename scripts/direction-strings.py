#!/usr/bin/env python3
"""Build the Direction table from the Figma export and reviewed format decisions."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs/work/2026-12-12-direction-ui"
CATALOG = ROOT / "Ryft/Direction/Resources/Direction.xcstrings"
FORMATS = Path(__file__).with_name("direction-strings-formats.json")
OVERRIDES = Path(__file__).with_name("direction-strings-overrides.json")
# Export keys with no remaining Swift consumer after the view data migration.
DROPPED = {
    "activity_search_sample",
    "ai_log",  # Fuel's AI tile had no function (owner D12, 21 Dec)
    "avatar_initials",
    "profile_device_id",
    "profile_name",
    "profile_sources",
    "sample_email",
    "sample_time_zone",
    "sat_dec_12",
    "sign_in_providers",
}
# Reviewed German replacements. D-L18 uses source length until a frame fit is verified.
GERMAN = {
    "couldn_t_load_this_page": "Seite nicht geladen",
    "none": "Keine",
    "continue_with_google": "Mit Google anmelden",
    "outdoor_ride": "Outdoor-Rad",
    "outdoor_run": "Outdoor-Lauf",
    "nothing_logged_yet": "Noch nichts erfasst",
    "by_continuing_you_agree_to_the_terms_and_the": "Mit der Anmeldung stimmst du den Bedingungen und der Datenschutzerklärung zu.",
    "max_heart_rate_188_bpm_sleep_need_7h_45m": "Max. Puls %1$@ bpm · Schlafbedarf %2$@",
}
# D-L58 checks these against their rendered boxes instead of the export's character counts.
FRAME_FIT_VERIFIED = {"by_continuing_you_agree_to_the_terms_and_the", "max_heart_rate_188_bpm_sleep_need_7h_45m"}
# Not applied yet: row 20 (`english`) waits for its use in Figma and row 14 for a German device (D-L18).


def unique_fields(pairs):
    # json.loads would otherwise silently keep only the last occurrence.
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"Duplicate override field {key!r}")
        result[key] = value
    return result


def apply_overrides(source, formats, text):
    for key, changes in json.loads(text, object_pairs_hook=unique_fields).items():
        if key not in source or key in DROPPED:
            raise ValueError(f"Unknown Figma override key {key!r}")
        if key in GERMAN or key in formats:
            raise ValueError(f"{key}: override conflicts with GERMAN or a format")
        if changes.keys() != {"de", "en"}:
            raise ValueError(f"{key}: expected before values for both de and en")
        for lang, change in changes.items():
            if source[key][lang] != change.get("before"):
                raise ValueError(f"{key}: stale {lang} override")
            if "after" in change:
                if change["after"] == change["before"]:
                    raise ValueError(f"{key}: redundant {lang} override")
                source[key][lang] = change["after"]


def test_overrides():
    from unittest import TestCase

    change = {"de": {"before": "alt"}, "en": {"before": "old", "after": "new"}}
    field = json.dumps({"sample": change})[1:-1]
    for text, error in [
        (json.dumps({"unknown": change}), "Unknown"),
        ("{" + field + "," + field + "}", "Duplicate"),
        (json.dumps({"none": change}), "conflicts"),
        (json.dumps({"formatted": change}), "conflicts"),
        (json.dumps({"sample": {"en": change["en"]}}), "both de and en"),
        (json.dumps({"sample": {**change, "de": {}}}), "stale de"),
        (json.dumps({"sample": {**change, "en": {"before": "older", "after": "new"}}}), "stale en"),
        (json.dumps({"sample": {**change, "de": {"before": "älter"}}}), "stale de"),
        (json.dumps({"sample": {**change, "de": {"before": "alt", "after": "alt"}}}), "redundant de"),
    ]:
        source = {key: {"en": "old", "de": "alt"} for key in ("sample", "none", "formatted")}
        with TestCase().assertRaisesRegex(ValueError, error):
            apply_overrides(source, {"formatted": {}}, text)
    source = {"sample": {"en": "old", "de": "alt"}}
    apply_overrides(source, {}, json.dumps({"sample": change}))
    TestCase().assertEqual(source["sample"], {"en": "new", "de": "alt"})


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
    formats = json.loads(FORMATS.read_text())
    if args.check:
        test_overrides()
    apply_overrides(source, formats, OVERRIDES.read_text())
    source.update(extra)
    for key, spec in formats.items():
        if spec["sample"] != source[key]:
            raise ValueError(f"Review the format for the changed sample {key!r}")
    for key, replacement in GERMAN.items():
        if key not in FRAME_FIT_VERIFIED:
            if key in formats:
                raise ValueError(f"{key}: German literal override collides with a format key")
            if len(replacement) > len(source[key]["de"]):
                raise ValueError(f"{key}: German correction exceeds the source length")
        if key in formats:
            formats[key]["de"] = replacement
        else:
            source[key]["de"] = replacement
    if unknown := DROPPED - source.keys():
        raise ValueError(f"Dropped keys missing from the sources: {', '.join(sorted(unknown))}")
    entries = {}
    for key, pair in sorted(source.items()):
        if key in DROPPED:
            continue
        emitted_key = formats.get(key, {}).get("key", key)
        if emitted_key in entries:
            raise ValueError(f"Duplicate catalog key {emitted_key!r} (from {key!r})")
        comment = {"comment": pair["comment"]} if pair.get("comment") else {}
        entries[emitted_key] = {**comment, "extractionState": "manual", "localizations": {
            lang: localized(key, lang, pair[lang], formats) for lang in ("de", "en")
        }}
    catalog = {"sourceLanguage": "en", "strings": dict(sorted(entries.items())), "version": "1.0"}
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
