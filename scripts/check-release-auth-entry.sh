#!/bin/sh
# Release is `social` (RFT-195: Continue with Apple and Continue with Google only), whatever local
# Config/Release.xcconfig a Mac has. The value comes from the committed Config/Production.xcconfig, keyed on the
# configuration, and Ryft/App/ReleaseAuthEntryGuard.swift stops any non-Debug build that resolves to something else.
#
#   sh scripts/check-release-auth-entry.sh                    # make check-auth-entry (part of make lint)
#   sh scripts/check-release-auth-entry.sh --archive <path>   # after `xcodebuild archive`, before export or upload
#
# The first form swaps Config/Release.xcconfig for a stale copy (as copied before RFT-195, and one that says `legacy`),
# reads the resolved build settings, and puts the original back on exit. The second reads the archived app's
# Info.plist: anything but `social` fails, so that archive can't be exported or uploaded.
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

local_config=Config/Release.xcconfig
work=build/auth-entry-check
mkdir -p "$work"
had_local=0
if [ -f "$local_config" ]; then
    cp "$local_config" "$work/Release.xcconfig.saved"
    had_local=1
fi
restore() {
    if [ "$had_local" = 1 ]; then cp "$work/Release.xcconfig.saved" "$local_config"; else rm -f "$local_config"; fi
}
trap restore EXIT
trap 'exit 1' INT TERM

# One resolved build setting of the app target.
setting() {
    xcodebuild -project Ryft.xcodeproj -target Ryft -configuration "$1" -showBuildSettings 2>/dev/null \
        | awk -v key="$2" '$1 == key && $2 == "=" { sub(/^[^=]*= ?/, ""); print; exit }'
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

# 1. A Release.xcconfig copied before RFT-195: just the include.
printf '#include "Production.xcconfig"\n' > "$local_config"
expect "stale Release.xcconfig: RYFT_AUTH_ENTRY" "$(setting Release RYFT_AUTH_ENTRY)" social
expect "stale Release.xcconfig: the guard's condition" \
    "$(has_condition "$(setting Release SWIFT_ACTIVE_COMPILATION_CONDITIONS)" RYFT_AUTH_ENTRY_social)" yes
# The committed Debug default; a local Debug.xcconfig may set a candidate's own value (docs/AUTH_ROLLOUT.md).
expect "Debug defaults to legacy" "$(setting Debug RYFT_AUTH_ENTRY_Debug)" legacy

# 2. A Release.xcconfig that says something else: the guard's condition is missing, so the build fails.
printf '#include "Production.xcconfig"\nRYFT_AUTH_ENTRY = legacy\n' > "$local_config"
expect "Release.xcconfig saying legacy: the guard's condition" \
    "$(has_condition "$(setting Release SWIFT_ACTIVE_COMPILATION_CONDITIONS)" RYFT_AUTH_ENTRY_social)" no

# 3. The guard compiles only for Debug or social.
guard=Ryft/App/ReleaseAuthEntryGuard.swift
typechecks() { if xcrun swiftc -typecheck "$@" "$guard" > /dev/null 2>&1; then echo yes; else echo no; fi; }
expect "guard, Release without social" "$(typechecks)" no
expect "guard, Release with legacy" "$(typechecks -D RYFT_AUTH_ENTRY_legacy)" no
expect "guard, Release with social" "$(typechecks -D RYFT_AUTH_ENTRY_social)" yes
expect "guard, Debug" "$(typechecks -D DEBUG)" yes

if [ "$failures" -gt 0 ]; then
    echo "$failures check(s) failed: Release must resolve to social (docs/AUTH_ROLLOUT.md)." >&2
    exit 1
fi
