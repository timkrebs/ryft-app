#!/bin/sh
# Run the scoped Direction gate from the strict Unit build, retaining the plan's in-process parallelism.
set -eu
cd "$(dirname "$0")/.."
if [ "$#" -ne 2 ]; then
    echo "Usage: scripts/direction-unit.sh <Unit.xctestrun> <simulator-udid>" >&2
    exit 2
fi
plan=$1
device=$2
test -f "$plan"
mkdir -p build/scratch
work=$(mktemp -d "$PWD/build/scratch/direction-unit.XXXXXX")
export TMPDIR="$work"
xcrun simctl bootstatus "$device" -b
# Include suites sharing a source file, including the entry-point controls.
sed -nE 's/^[[:space:]]*(final )?(struct|class) ([[:alnum:]_]+Tests)([[:space:]:{].*)$/\3/p' \
    RyftTests/Direction/*.swift | sort -u > "$work/suites"
test -s "$work/suites"
set -- -only-testing:RyftTests/AppIconTests -only-testing:RyftTests/PresentedRootTests \
    -only-testing:RyftTests/ReduceMotionScanTests -only-testing:RyftTests/HostedWindowTests
while IFS= read -r suite; do set -- "$@" "-only-testing:RyftTests/$suite"; done < "$work/suites"
exec xcodebuild test-without-building -xctestrun "$plan" -destination "platform=iOS Simulator,id=$device" \
    -derivedDataPath build/DerivedData -parallel-testing-enabled YES -parallel-testing-worker-count 1 \
    -resultBundlePath "$work/Unit.xcresult" RYFT_STRICT_WARNINGS=YES "$@"
