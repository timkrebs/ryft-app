#!/bin/sh
# Ad-hoc signs an archive built with CODE_SIGNING_ALLOWED=NO, so `xcodebuild -exportArchive` finds each bundle's
# entitlements in its signature and re-signs it for distribution (cloud-managed certificate). Ad-hoc signing ("-")
# needs no certificate, no provisioning profile and no keychain. Used by .github/workflows/_testflight.yml
# (docs/CI.md → Signing).
#
#   sh scripts/adhoc-sign-archive.sh build/Ryft.xcarchive
#
# Entitlements come from the files the targets name in CODE_SIGN_ENTITLEMENTS. A bundle this script doesn't know
# (a new extension) fails the run: add it to entitlements_for, or the export would ship it without entitlements.
set -eu

archive="${1:?usage: adhoc-sign-archive.sh <path to .xcarchive>}"
app="$archive/Products/Applications/Ryft.app"
[ -d "$app" ] || { echo "error: no Ryft.app in $archive" >&2; exit 1; }

entitlements_for() {
    case "$(basename "$1")" in
        Ryft.app) echo Ryft/Ryft.entitlements ;;
        RyftWidgetsExtension.appex) echo RyftWidgetsExtension.entitlements ;;
        RyftNotificationService.appex) echo RyftNotificationService/RyftNotificationService.entitlements ;;
        *) return 1 ;;
    esac
}

sign() { codesign --force --sign - --timestamp=none "$@"; }

# Inside out: `find -depth` lists nested code before the bundle that contains it.
find "$app" -depth -mindepth 1 \( -name '*.framework' -o -name '*.dylib' -o -name '*.appex' \) -print |
while IFS= read -r bundle; do
    case "$bundle" in
        *.appex)
            ent="$(entitlements_for "$bundle")" || { echo "error: no entitlements file for $(basename "$bundle"); add it to scripts/adhoc-sign-archive.sh" >&2; exit 1; }
            echo "ad-hoc: $(basename "$bundle") with $ent"
            sign --entitlements "$ent" "$bundle" ;;
        *)
            echo "ad-hoc: $(basename "$bundle")"
            sign "$bundle" ;;
    esac
done

ent="$(entitlements_for "$app")"
echo "ad-hoc: Ryft.app with $ent"
sign --entitlements "$ent" "$app"
codesign --verify --deep --strict "$app"
