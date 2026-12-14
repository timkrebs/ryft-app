#!/usr/bin/env python3
"""Brings Localizable.xcstrings in line with the code, as Xcode does on build.

Xcode syncs a string catalog when it builds; `xcodebuild` from the command line
(VS Code sessions, CI) doesn't. This reads the `.stringsdata` files the last build
wrote into DerivedData (one per source file, every `String(localized:)`, `Text("…")`
and `LocalizedStringKey`), then:

- adds keys the code uses that the catalog lacks (English is the key itself), and
- removes keys no source uses any more, unless marked `extractionState: manual`
  (Info.plist and push loc-keys are).

Then `make lint` checks the result. A new key's English is the key itself, unless the code gives a `defaultValue`:
then the English is that default, as the stringsdata records it, and is written as the key's `en` (the key itself
would otherwise be shown). An `en` is written only when that value differs from the key. A plain key (`Text("…")`,
`String(localized: "…")`) has no `value` in its stringsdata at all (Xcode 27.2: 2,790 plain entries, none with one;
every keyed `defaultValue` has one, its interpolations as format specifiers, "Strain · %@"), so it gets an empty entry,
as Xcode writes it. A manual key (push loc-keys, Info.plist) needs its `en` written by hand. Usage (after a build into
the same DerivedData, as `make build` does):

    python3 scripts/sync-strings.py [--derived-data build/DerivedData]
        [--configuration Debug] [--platform iphonesimulator] [--check]

Only that configuration and platform are read, so an older Release or device build in
the same DerivedData can't stand in for the current one. `--check` changes nothing and
exits 1 if the catalog is out of date.
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import sys

TARGETS = {
    "Ryft": "Ryft/Resources/Localizable.xcstrings",
    "RyftWidgetsExtension": "RyftWidgets/Localizable.xcstrings",
}


def skipped_lines(source: str) -> set[int]:
    """Lines whose strings the catalog leaves out, as Xcode's sync does: inside
    `#if DEBUG` (up to its `#else` / `#endif`), Debug-only UI; and the `#Preview` line.

    The `#Preview` line alone is enough for a preview's body: Xcode reports every string
    in the body at the line of the `#Preview` macro (checked on Xcode 27.2: every entry in
    the preview blocks of Ryft/, 77 of 77, sits on a `#Preview` line). This function does
    not parse the body. A helper a preview calls (a private func, not a `#Preview`) is not
    skipped: its strings are catalogued like any other code's, as the sample VoiceOver
    values in RulerScale's `rulersAtSize` are."""
    lines: set[int] = set()
    stack: list[bool] = []  # per open #if: is this branch Debug-only?
    try:
        with open(source) as f:
            text = f.read().splitlines()
    except OSError:
        return lines
    for number, line in enumerate(text, start=1):
        t = line.strip()
        if t.startswith("#if"):
            stack.append(t == "#if DEBUG")
        elif t.startswith("#else") or t.startswith("#elseif"):
            if stack:
                stack[-1] = False
        elif t.startswith("#endif"):
            if stack:
                stack.pop()
        elif any(stack) or t.startswith("#Preview"):
            lines.add(number)
    return lines


def extracted_keys(derived: str, configuration: str, platform: str, target: str) -> dict[str, str | None]:
    objects = os.path.join(derived, "Build/Intermediates.noindex/Ryft.build",
                           f"{configuration}-{platform}", f"{target}.build/Objects-normal")
    archs = sorted(d for d in glob.glob(os.path.join(objects, "*")) if glob.glob(os.path.join(d, "*.stringsdata")))
    if not archs:
        sys.exit(f"No .stringsdata for {target} in {objects}: build first (make build).")
    # Every architecture of one build extracts the same keys; take the first.
    # key -> the defaultValue's English, when the code gives one; a plain key's entry has no "value" (None here).
    keys: dict[str, str | None] = {}
    for path in glob.glob(os.path.join(archs[0], "*.stringsdata")):
        with open(path) as f:
            data = json.load(f)
        source = data.get("source", "")
        localizable = data.get("tables", {}).get("Localizable", [])
        if localizable and "/Ryft/Direction/" in "/" + os.path.normpath(source):
            sys.exit(f'{source}: Direction string without table: "Direction" ({localizable[0]["key"]!r})')
        skipped = skipped_lines(source)
        for entry in localizable:
            if entry.get("location", {}).get("startingLine") not in skipped:
                if entry["key"] not in keys or keys[entry["key"]] is None:
                    keys[entry["key"]] = entry.get("value")
    return keys


def english_entry(key: str, default: str | None) -> dict:
    """The entry for a new key: empty when its English is the key (a plain key, or a default equal to it); the code's
    defaultValue as `en` only when it differs from the key."""
    if not default or default == key:
        return {}
    return {"localizations": {"en": {"stringUnit": {"state": "translated", "value": default}}}}


def merged(strings: dict, added: list[str], removed: set[str], fresh: dict) -> dict:
    """Existing keys keep their place; a new key goes before the first one that sorts
    after it, case-insensitively (close to Xcode's order, which it restores on its
    next sync), so the diff shows only what changed."""
    out: dict = {}
    pending = sorted(added, key=str.lower)
    for key, value in strings.items():
        while pending and pending[0].lower() < key.lower():
            new_key = pending.pop(0)
            out[new_key] = fresh.get(new_key, {})
        if key not in removed:
            out[key] = value
    for key in pending:
        out[key] = fresh.get(key, {})
    return out


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--derived-data", default="build/DerivedData")
    parser.add_argument("--configuration", default="Debug")
    parser.add_argument("--platform", default="iphonesimulator")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    stale = False
    # Validate both targets before writing either catalog.
    extracted = {target: extracted_keys(args.derived_data, args.configuration, args.platform, target)
                 for target in TARGETS}
    for target, path in TARGETS.items():
        keys = extracted[target]
        with open(path) as f:
            catalog = json.load(f)
        strings = catalog["strings"]
        added = sorted(k for k in keys if k not in strings)
        removed = sorted(k for k, v in strings.items()
                         if k not in keys and v.get("extractionState") != "manual")
        fresh = {k: english_entry(k, keys[k]) for k in added}
        for k in added:
            print(f"{path}: + {k!r}")
        for k in removed:
            print(f"{path}: - {k!r}")
        if added or removed:
            stale = True
            if not args.check:
                catalog["strings"] = merged(strings, added, set(removed), fresh)
                with open(path, "w") as f:
                    json.dump(catalog, f, ensure_ascii=False, indent=2, separators=(",", " : "))
                    f.write("\n")
    if args.check and stale:
        print("\nThe catalog is out of date: run python3 scripts/sync-strings.py after a build.")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
