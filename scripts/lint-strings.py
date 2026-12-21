#!/usr/bin/env python3
"""Check the app, push, Direction, Info.plist and widget string catalogs (make lint).

English is the source language and German translations are required for translatable keys.
Manual keys need their English text and plurals in both languages need one and other.
"""
import json
import re
import sys


def string_units(node):
    for key, value in node.items():
        if key == "stringUnit":
            yield value
        elif isinstance(value, dict):
            yield from string_units(value)


def plurals(localization):
    """Find both a primary plural and any plurals attached to substituted arguments."""
    nodes = {"": localization, **localization.get("substitutions", {})}
    return {name: node["variations"]["plural"] for name, node in nodes.items()
            if "plural" in node.get("variations", {})}


def format_signature(text):
    """The same restricted formats as PushVariants, ordered by argument, not appearance."""
    if "\0" in text:
        return None
    types = {}
    positional = None
    offset = 0
    while (start := text.find("%", offset)) != -1:
        if text.startswith("%%", start):
            offset = start + 2
            continue
        match = re.match(r"%(?:([1-9][0-9]*)\$)?(@|lld|d)", text[start:])
        if not match:
            return None
        position, specifier = match.groups()
        if position and len(position) > len(str(len(text))):
            return None
        if positional is not None and positional != bool(position):
            return None
        positional = bool(position)
        index = int(position) if position else len(types) + 1
        if types.setdefault(index, specifier) != specifier:
            return None
        offset = start + match.end()
    if max(types, default=0) != len(types):
        return None
    return [types[index] for index in sorted(types)]


def check_push(strings):
    slots = {}
    signatures = {}
    for key, entry in strings.items():
        match = re.fullmatch(r"(RYFT_COPY_[A-Z0-9_]+)_([A-G])", key)
        if not match:
            problems.append(f"{PUSH}: invalid variant key {key!r}")
            continue
        stem, slot = match.groups()
        slots.setdefault(stem, set()).add(slot)
        if entry.get("extractionState") != "manual":
            problems.append(f"{PUSH}: expected manual key {key!r}")
        for language in ("en", "de"):
            unit = entry.get("localizations", {}).get(language, {}).get("stringUnit", {})
            text = unit.get("value", "")
            if not text.strip():
                problems.append(f"{PUSH}: empty or missing {language} for {key!r}")
                continue
            signature = format_signature(text)
            if signature is None:
                problems.append(f"{PUSH}: invalid format in {language} for {key!r}")
            elif signatures.setdefault(stem, signature) != signature:
                problems.append(f"{PUSH}: different format signature in {language} for {key!r}")
    for stem, found in slots.items():
        missing = sorted(set("ABCDEFG") - found)
        if missing:
            problems.append(f"{PUSH}: missing slots {', '.join(missing)} for {stem!r}")


PUSH = "Ryft/Resources/RYFT-Push.xcstrings"
CATALOGS = ["Ryft/Resources/Localizable.xcstrings", "Ryft/Resources/InfoPlist.xcstrings", PUSH,
            "RyftWidgets/Localizable.xcstrings", "Ryft/Direction/Resources/Direction.xcstrings"]
problems = []
for path in CATALOGS:
    catalog = json.load(open(path, encoding="utf-8"))
    if catalog.get("sourceLanguage") != "en":
        problems.append(f"{path}: sourceLanguage is not en")
    if path == PUSH:
        check_push(catalog["strings"])
    for key, entry in catalog["strings"].items():
        loc = entry.get("localizations", {})
        for lang in sorted(set(loc) - {"en", "de"}):
            problems.append(f"{path}: unsupported {lang} localization for {key!r}")
        if not key.strip() or entry.get("shouldTranslate") is False:
            continue
        if entry.get("extractionState") == "stale":
            problems.append(f"{path}: stale key {key!r}")
            continue
        if entry.get("extractionState") == "manual" and "en" not in loc:
            problems.append(f"{path}: no English for manual key {key!r} (its key is not the English text)")
        de = loc.get("de", {})
        german_units = list(string_units(de))
        if not german_units or any(unit.get("state") != "translated" or not unit.get("value", "").strip()
                                   for unit in german_units):
            problems.append(f"{path}: incomplete German translation for {key!r}")
        english_plurals = plurals(loc.get("en", {}))
        german_plurals = plurals(de)
        for label, entries in (("English", english_plurals), ("German", german_plurals)):
            expected = set(entries) if label == "English" else set(entries) | set(english_plurals)
            for name in sorted(expected):
                if not {"one", "other"} <= entries.get(name, {}).keys():
                    argument = f" ({name})" if name else ""
                    problems.append(f"{path}: {label} plural incomplete for {key!r}{argument}")
if problems:
    print("\n".join(problems))
    print(f"\n{len(problems)} string problem(s).")
    sys.exit(1)
print("Strings: English and German complete.")
