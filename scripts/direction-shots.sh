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
for lang in en de; do
    for size in default ax3; do
        image="$work/images/specimen-$lang-$size.png"
        [ -s "$image" ] || { echo "Missing $image" >&2; exit 1; }
    done
done
python3 - "$work/images" <<'PYTHON'
from pathlib import Path
import struct
import sys

for path in sorted(Path(sys.argv[1]).glob("*.png")):
    with path.open("rb") as stream:
        header = stream.read(24)
    if header[:8] != b"\x89PNG\r\n\x1a\n" or struct.unpack(">II", header[16:24]) != (1179, 2556):
        sys.exit(f"{path.name}: expected a 1179 × 2556 PNG")
PYTHON
mkdir -p "$out"
# Replace only the named attachments, after both languages succeeded.
cp "$work/images/"*.png "$out/"
echo "Direction screenshots exported to $out"
