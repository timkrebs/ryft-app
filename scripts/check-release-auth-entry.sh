#!/bin/sh
# Release is `social` (RFT-195: Continue with Apple and Continue with Google only), whatever local
# Config/Release.xcconfig a Mac has. The value comes from the committed Config/Production.xcconfig, keyed on the
# configuration, and Ryft/App/ReleaseAuthEntryGuard.swift stops any non-Debug build, and any archive in any
# configuration (Organizer, a direct `xcodebuild archive`), that resolves to something else.
#
#   sh scripts/check-release-auth-entry.sh                    # make check-auth-entry (part of make lint)
#   sh scripts/check-release-auth-entry.sh --archive <path>   # after `xcodebuild archive`, before export or upload
#
# The first form copies the project file and Config/ into a fresh temporary directory, puts stale and wrong
# Release.xcconfig fixtures there, and reads the copy's resolved build settings: the developer's own Config/ is never
# written, so parallel runs can't trade fixtures, and the run checks that it is byte-for-byte the same at the end. The
# second reads the archived app's Info.plist: anything but `social` fails, so that archive can't be exported or uploaded.
set -eu
cd "$(dirname "$0")/.."

if [ "${1:-}" = "--archive" ]; then
    plist="${2:?usage: --archive <path to .xcarchive>}/Products/Applications/Ryft.app/Info.plist"
    value=$(plutil -extract RyftAuthEntry raw -o - "$plist" 2>/dev/null || true)
    if [ "$value" != "social" ]; then
        echo "error: the archive's Info.plist has RyftAuthEntry='$value', Release must be 'social' (docs/AUTH_ROLLOUT.md)." >&2
        exit 1
    fi
    echo "archive: RyftAuthEntry = social"
    exit 0
fi

# The developer's Config/ as it is now; compared at the end.
config_sum() { find Config -type f -name '*.xcconfig*' -exec cksum {} + | sort; }
before=$(config_sum)
started=$(date +%s)

work=$(mktemp -d "${TMPDIR:-/tmp}/ryft-auth-entry.XXXXXX")
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
cp -R Ryft.xcodeproj Config "$work/"
fixture="$work/Config/Release.xcconfig"
# Debug as committed (a candidate's own local value wouldn't change what an archive must say).
printf '#include "Production.xcconfig"\n' > "$work/Config/Debug.xcconfig"

# xcodebuild writes nothing outside $work. Without -derivedDataPath every run (a new project path each time) left a new
# ~/Library/Developer/Xcode/DerivedData/Ryft-<hash>/ of 3.9 GB behind, the resolved packages included (2026-12-11).
# The packages: the checkout's own, when a build has resolved them at exactly Package.resolved's pins
# (build/SourcePackages as on CI, or build/DerivedData/SourcePackages from `make build`). Nothing is copied or fetched
# then; SwiftPM only rewrites that folder's workspace-state.json. Otherwise they're resolved from scratch into $work
# (3.9 GB, removed with it), so a stale folder is never updated by this check. -disableAutomaticPackageResolution keeps
# Package.resolved's versions either way. An APFS clone into $work doesn't help: workspace-state.json holds absolute
# paths, and a run with the clone took 48 s. Measured on 2026-12-11: before, each run left 4,047,516 KiB in the global
# DerivedData; now 24 s and about 4.6 MB with the packages reused, 35 s from scratch, nothing left behind.
resolved=Ryft.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved
pins=$(grep -o '"revision" *: *"[0-9a-f]*"' "$resolved" | grep -o '[0-9a-f]\{40\}' || true)
at_pins() {
    [ -n "$pins" ] && [ -f "$1/workspace-state.json" ] || return 1
    for pin in $pins; do grep -q "$pin" "$1/workspace-state.json" || return 1; done
}
packages="$work/SourcePackages"
for dir in build/SourcePackages build/DerivedData/SourcePackages; do
    if at_pins "$dir"; then packages="$PWD/$dir"; break; fi
done

# One resolved build setting of the copy's app target, for a build or (with a third argument) an archive. -scheme, not
# -target: xcodebuild takes -derivedDataPath only with a scheme. The awk reads only the app target's section.
setting() {
    if [ -n "${3:-}" ]; then
        xcodebuild -project "$work/Ryft.xcodeproj" -derivedDataPath "$work/DerivedData" \
            -clonedSourcePackagesDirPath "$packages" -disableAutomaticPackageResolution \
            -scheme Ryft -configuration "$1" -destination 'generic/platform=iOS' archive -showBuildSettings 2>/dev/null
    else
        xcodebuild -project "$work/Ryft.xcodeproj" -derivedDataPath "$work/DerivedData" \
            -clonedSourcePackagesDirPath "$packages" -disableAutomaticPackageResolution \
            -scheme Ryft -configuration "$1" -showBuildSettings 2>/dev/null
    fi | awk -v key="$2" '
        /^Build settings for / { app = ($NF == "Ryft:") }
        app && $1 == key && $2 == "=" { sub(/^[^=]*= ?/, ""); print; exit }'
}

failures=0
expect() {
    if [ "$2" = "$3" ]; then
        echo "ok: $1 ($3)"
    else
        echo "FAIL: $1: expected '$3', got '$2'" >&2
        [ -n "$2" ] || echo "  (empty: unset, or xcodebuild -showBuildSettings failed; run it by hand to see why)" >&2
        failures=$((failures + 1))
    fi
}
has_condition() {
    case " $1 " in *" $2 "*) echo yes ;; *) echo no ;; esac
}

# The guard compiles (yes) or stops the build (no) under these -D flags.
guard=Ryft/App/ReleaseAuthEntryGuard.swift
typechecks() { if xcrun swiftc -typecheck "$@" "$guard" > /dev/null 2>&1; then echo yes; else echo no; fi; }
# The guard under the Swift flags an archive of the copy resolves to: the conditions and OTHER_SWIFT_FLAGS' -D's.
archive_typechecks() {
    conditions=$(setting "$1" SWIFT_ACTIVE_COMPILATION_CONDITIONS archive)
    other=$(setting "$1" OTHER_SWIFT_FLAGS archive)
    flags=""
    for c in $conditions; do flags="$flags -D $c"; done
    for f in $other; do case "$f" in -D*) flags="$flags $f" ;; esac; done
    # shellcheck disable=SC2086 # one word per flag
    typechecks $flags
}

# 1. A Release.xcconfig copied before RFT-195: just the include.
printf '#include "Production.xcconfig"\n' > "$fixture"
expect "stale Release.xcconfig: RYFT_AUTH_ENTRY" "$(setting Release RYFT_AUTH_ENTRY)" social
expect "stale Release.xcconfig: the guard's condition" \
    "$(has_condition "$(setting Release SWIFT_ACTIVE_COMPILATION_CONDITIONS)" RYFT_AUTH_ENTRY_social)" yes
expect "stale Release.xcconfig: a Release archive compiles" "$(archive_typechecks Release)" yes
# The committed Debug default; a local Debug.xcconfig may set a candidate's own value (docs/AUTH_ROLLOUT.md).
expect "Debug defaults to social" "$(setting Debug RYFT_AUTH_ENTRY_Debug)" social
# 2. A direct Debug archive (Codex r2) resolves to social too, so it compiles; a legacy one stops (section 5).
expect "a Debug archive compiles as social" "$(archive_typechecks Debug)" yes

# 3. A Release.xcconfig that says something else: the guard's condition is missing, so the build fails.
printf '#include "Production.xcconfig"\nRYFT_AUTH_ENTRY = legacy\n' > "$fixture"
expect "Release.xcconfig saying legacy: the guard's condition" \
    "$(has_condition "$(setting Release SWIFT_ACTIVE_COMPILATION_CONDITIONS)" RYFT_AUTH_ENTRY_social)" no
# 4. The same that also adds DEBUG (Codex r2): its archive still stops.
# shellcheck disable=SC2016 # $(inherited) is the xcconfig's, written as is
printf '#include "Production.xcconfig"\nRYFT_AUTH_ENTRY = legacy\nSWIFT_ACTIVE_COMPILATION_CONDITIONS = $(inherited) DEBUG\n' \
    > "$fixture"
expect "Release.xcconfig saying legacy and DEBUG: a Release archive stops" "$(archive_typechecks Release)" no

# 5. The guard itself: builds compile only for Debug or social, archives only for social (ACTION install, or archive
# as -showBuildSettings reports it).
expect "guard, Release without social" "$(typechecks)" no
expect "guard, Release with legacy" "$(typechecks -D RYFT_AUTH_ENTRY_legacy)" no
expect "guard, Release with social" "$(typechecks -D RYFT_AUTH_ENTRY_social -D RYFT_ENTRY_social)" yes
expect "guard, Debug build" "$(typechecks -D DEBUG -D RYFT_ENTRY_legacy -D RYFT_ACTION_build)" yes
for action in install archive; do
    expect "guard, Debug $action, legacy" "$(typechecks -D DEBUG -D RYFT_ENTRY_legacy -D RYFT_ACTION_$action)" no
    expect "guard, Release $action, legacy with DEBUG" \
        "$(typechecks -D DEBUG -D RYFT_AUTH_ENTRY_legacy -D RYFT_ENTRY_legacy -D RYFT_ACTION_$action)" no
    expect "guard, Release $action, social" \
        "$(typechecks -D RYFT_AUTH_ENTRY_social -D RYFT_ENTRY_social -D RYFT_ACTION_$action)" yes
done

# 6. The developer's Config/ is as it was.
expect "Config/ untouched" "$([ "$(config_sum)" = "$before" ] && echo yes || echo no)" yes

if [ "$failures" -gt 0 ]; then
    echo "$failures check(s) failed: Release must resolve to social (docs/AUTH_ROLLOUT.md)." >&2
    exit 1
fi
case "$packages" in "$work"/*) from="resolved from scratch" ;; *) from="reused from ${packages#"$PWD/"}" ;; esac
echo "auth entry: passed in $(($(date +%s) - started)) s; $(du -sk "$work" | cut -f1) KiB written to the temporary" \
    "directory (removed now); packages $from"
