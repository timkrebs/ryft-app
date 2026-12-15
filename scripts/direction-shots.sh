#!/bin/sh
# 1179 × 2556 pixels at 3x. The installed 15 Pro is the newest Pro with that display.
set -eu
cd "$(dirname "$0")/.."
derived=${1:-build/DerivedData}
out=build/direction-shots
mkdir -p build/scratch
work=$(mktemp -d "$PWD/build/scratch/direction-shots.XXXXXX")
export TMPDIR="$work"
sim=
cleanup() {
    if [ -n "$sim" ]; then
        xcrun simctl shutdown "$sim" 2>/dev/null || true
        xcrun simctl delete "$sim" 2>/dev/null || true
    fi
    rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
sim=$(xcrun simctl create "RYFT Direction shots" "iPhone 15 Pro")
screens="specimen today train fuel health quick-add recovery-detail sleep-detail train-load muscle-groups select-activity
effort nutrition-score nutrition-quality ryft-age profile profile-more ryft-plus body-baselines goal account notifications
units-display app-icon training journal bedtime-wake devices-sync advanced apple-health privacy-data whats-new how-ryft-scores help-feedback legal-text
launch-start launch-mark launch-handoff onboarding-welcome onboarding-welcome-sleep onboarding-welcome-strain
onboarding-account onboarding-consent onboarding-goal onboarding-about-you onboarding-wear onboarding-direct
onboarding-no-device onboarding-apple-health onboarding-connected onboarding-notifications onboarding-all-set
no-device-morning morning-check-in add-sleep no-device-checked-in entered-sleep no-device-health
loading-today loading-train loading-fuel loading-health calibrating-today offline-today
loading-recovery loading-sleep loading-train-load loading-nutrition loading-age loading-activity
loading-muscles loading-profile loading-plus empty-train empty-fuel empty-sleep
empty-activity empty-health sync-error page-error busy signed-out
sign-in-error announcement whats-new-sheet"
for lang in en de; do
    case "$lang" in en) region=US ;; de) region=DE ;; esac
    xcrun simctl boot "$sim"
    xcrun simctl bootstatus "$sim" -b
    xcrun simctl spawn "$sim" defaults write -g AppleLanguages -array "$lang"
    xcrun simctl spawn "$sim" defaults write -g AppleLocale "${lang}_${region}"
    TEST_RUNNER_RYFT_DIRECTION_SHOTS=1 TEST_RUNNER_RYFT_SHOT_LANG="$lang" \
        xcodebuild -scheme Ryft -configuration Debug -testPlan Unit -destination "platform=iOS Simulator,id=$sim" \
        -derivedDataPath "$derived" -parallel-testing-enabled NO -only-testing:RyftTests/DirectionScreenshotTests \
        -testLanguage "$lang" -testRegion "$region" -resultBundlePath "$work/$lang.xcresult" RYFT_STRICT_WARNINGS=YES test
    xcrun simctl shutdown "$sim"
done
sh scripts/export-ui-shots.sh "$work/images" "$work/en.xcresult" "$work/de.xcresult"
python3 - "$work/images" "$screens" <<'PYTHON'
from pathlib import Path
import struct
import sys

import runpy

sizes = runpy.run_path("scripts/direction-compare.py")["component_sizes"]()
images = Path(sys.argv[1])
expected = {f"{screen}-{lang}-{size}.png": (1179, 2556)
            for screen in sys.argv[2].split() for lang in ("en", "de")
            for size in (("default", "ax3") if screen in ("specimen", "today", "train", "fuel", "health", "no-device-morning", "no-device-checked-in", "no-device-health", "loading-today", "loading-train", "loading-fuel", "loading-health", "calibrating-today", "offline-today", "empty-train", "empty-fuel", "empty-health", "sync-error", "busy", "announcement") else ("default",))}
expected.update({f"component-{slug}.png": (3*w, 3*h) for slug, (w, h) in sizes.items()})
for name, dimensions in expected.items():
    path = images / name
    with path.open("rb") as stream:
        header = stream.read(24)
    if header[:8] != b"\x89PNG\r\n\x1a\n" or struct.unpack(">II", header[16:24]) != dimensions:
        sys.exit(f"{path.name}: expected a {dimensions[0]} × {dimensions[1]} PNG")
PYTHON
mkdir -p "$out/components"
# Replace only the named attachments, after both languages succeeded.
for screen in $screens; do
    for lang in en de; do
        cp "$work/images/$screen-$lang-default.png" "$out/"
        case "$screen" in specimen|today|train|fuel|health|no-device-morning|no-device-checked-in|no-device-health|loading-today|loading-train|loading-fuel|loading-health|calibrating-today|offline-today|empty-train|empty-fuel|empty-health|sync-error|busy|announcement) cp "$work/images/$screen-$lang-ax3.png" "$out/" ;; esac
    done
done
cp "$work/images/"/component-*.png "$out/components/"
echo "Direction screenshots exported to $out"
