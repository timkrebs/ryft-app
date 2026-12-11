#!/usr/bin/env python3
"""Every xcodebuild that can build or resolve packages says where its DerivedData goes (make lint).

  python3 scripts/check-derived-data.py            # the Makefile, scripts/**/*.sh, .github/workflows/*.yml
  python3 scripts/check-derived-data.py <file>...  # only these
  python3 scripts/test_check_derived_data.py       # its cases (make lint)

Without -derivedDataPath, Xcode creates ~/Library/Developer/Xcode/DerivedData/<name>-<hash of the project path>/ and
resolves the Swift packages into it (sentry-cocoa's binary alone is 3.4 GB). A project copied to a new temporary path
on every run, as scripts/check-release-auth-entry.sh does, leaves a new folder of about 3.9 GB behind each time: on
2026-12-11 sixteen of them filled this Mac's disk.

Rules, for every xcodebuild call written as a command (comment lines and quoted text don't count, but "$(xcodebuild
…)" does; `$xcodebuild` in scripts/ci-test.sh is a variable and isn't checked here):
- it passes -derivedDataPath, unless it builds nothing (-exportArchive, -version, -help, -showsdks);
- in the Makefile the path is $(DERIVED) or under build/;
- in scripts/check-release-auth-entry.sh the path is under "$work/", which the script's trap removes;
- it doesn't combine -derivedDataPath with -target: xcodebuild refuses that ("-scheme, -testProductsPath, or
  -xctestrun is required"), so a -showBuildSettings would print nothing.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUTH_ENTRY = "scripts/check-release-auth-entry.sh"
EXEMPT = ("-exportArchive", "-version", "-help", "-showsdks")
# xcodebuild as a command: at the start, after a separator, a Makefile recipe prefix (@, -) or a path (/usr/bin/).
COMMAND = re.compile(r"(?:^|[\s;&|(`@/-])xcodebuild(?=\s)")
# Quoted text, which isn't a call: single-quoted strings, and double-quoted ones without a command substitution
# ("$(xcodebuild …)" is a call).
QUOTED = re.compile(r"\"(?:[^\"\\$]|\\.|\$(?!\())*\"|'[^']*'")


def logical_lines(text):
    """Lines with backslash continuations joined, as (first line number, text)."""
    out, buf, start = [], [], None
    for number, line in enumerate(text.splitlines(), 1):
        if start is None:
            start = number
        if line.endswith("\\"):
            buf.append(line[:-1])
            continue
        buf.append(line)
        out.append((start, " ".join(buf)))
        buf, start = [], None
    if buf:
        out.append((start, " ".join(buf)))
    return out


def calls(text):
    """The xcodebuild calls: (line number, the logical line with its quoted text kept)."""
    found = []
    for number, line in logical_lines(text):
        if line.lstrip().startswith("#"):
            continue
        if COMMAND.search(QUOTED.sub('""', line)):
            found.append((number, line))
    return found


def derived_data_path(line):
    match = re.search(r"-derivedDataPath\s+(\"[^\"]*\"|'[^']*'|\S+)", line)
    return match.group(1) if match else None


def check(path, text):
    """Errors for one file; path is relative to the repository root."""
    errors = []
    for number, line in calls(text):
        unquoted = QUOTED.sub('""', line)
        if any(re.search(r"(?:^|\s)" + re.escape(flag) + r"(?=\s|$)", unquoted) for flag in EXEMPT):
            continue
        where = f"{path}:{number}"
        value = derived_data_path(line)
        if value is None:
            errors.append(f"{where}: xcodebuild without -derivedDataPath (it would fill "
                          "~/Library/Developer/Xcode/DerivedData)")
            continue
        if re.search(r"(?:^|\s)-target(?=\s)", unquoted):
            errors.append(f"{where}: -derivedDataPath with -target: xcodebuild refuses it; use -scheme")
        if path == "Makefile" and not (value == "$(DERIVED)" or value.startswith(("build/", "$(abspath build"))):
            errors.append(f"{where}: -derivedDataPath {value}: the Makefile builds into $(DERIVED) or build/")
        if path == AUTH_ENTRY and not value.startswith(('"$work/', "$work/")):
            errors.append(f"{where}: -derivedDataPath {value}: this check's DerivedData goes under \"$work/\", "
                          "which its trap removes")
    return errors


def default_files():
    """The Makefile, every shell script under scripts/ and every workflow (the TestFlight one runs on this Mac)."""
    files = ["Makefile"]
    for folder, suffix in (("scripts", ".sh"), (".github/workflows", ".yml")):
        for top, _, names in os.walk(os.path.join(ROOT, folder)):
            rel = os.path.relpath(top, ROOT)
            files += [os.path.join(rel, name) for name in names if name.endswith(suffix)]
    return sorted(files)


def main(argv):
    files = argv or default_files()
    errors = []
    for path in files:
        with open(os.path.join(ROOT, path), encoding="utf-8") as f:
            errors += check(path, f.read())
    for error in errors:
        print(error, file=sys.stderr)
    if errors:
        return 1
    print(f"check-derived-data: {len(files)} files, every xcodebuild has its own -derivedDataPath")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
