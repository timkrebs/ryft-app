#!/bin/bash
# Run only against a new simulator. Never terminate the developer's installed app.
set -euo pipefail
run=${1:?Pass the Ryft Unit simulator xctestrun}
runtime=${2:?Pass an installed iOS simulator runtime identifier}
products=$(cd "$(dirname "$run")" && pwd)
key=$(uuidgen)
prepare="$products/prepare-$key.xctestrun"
recover="$products/recover-$key.xctestrun"
logs=$(mktemp -d)
device=
cleanup() {
  if [[ -n "$device" ]]; then
    xcrun simctl shutdown "$device" >/dev/null 2>&1 || true
    xcrun simctl delete "$device"
  fi
  rm -f "$prepare" "$recover" "$logs/prepare.log" "$logs/recover.log"
  rmdir "$logs"
}
trap cleanup EXIT
python3 - "$run" "$prepare" "$recover" "$key" <<'PY'
import plistlib
import sys

with open(sys.argv[1], "rb") as source:
    spec = plistlib.load(source)
for phase, path in zip(("prepare", "recover"), sys.argv[2:4]):
    for configuration in spec["TestConfigurations"]:
        for target in configuration["TestTargets"]:
            env = target.setdefault("EnvironmentVariables", {})
            env["RYFT_TIMER_TEST_ID"] = sys.argv[4]
            env["RYFT_TIMER_PHASE"] = phase
            env["RYFT_TIMER_WAIT_FOR_TERMINATION"] = "1"
    with open(path, "xb") as destination:
        plistlib.dump(spec, destination)
PY
device=$(xcrun simctl create "RYFT timer recovery" com.apple.CoreSimulator.SimDeviceType.iPhone-17e "$runtime")
xcrun simctl bootstatus "$device" -b
run_phase() {
  xcodebuild -derivedDataPath "build/Timer-relaunch" -xctestrun "$1" -destination "id=$device" \
    -parallel-testing-enabled NO -only-testing:RyftTests/TimerRelaunchTests test-without-building
}
run_phase "$prepare" >"$logs/prepare.log" 2>&1 &
job=$!
terminated=false
for ((i=0; i<480; i++)); do
  kill -0 "$job" 2>/dev/null || break
  if grep -q 'TIMER_CHECKPOINTS_COMMITTED' "$logs/prepare.log"; then
    xcrun simctl terminate "$device" dev.timkrebs.ryft
    terminated=true
    break
  fi
  sleep 0.25
done
# Only the first host is expected to report an interrupted test.
wait "$job" || true
if [[ $terminated != true ]]; then tail -35 "$logs/prepare.log"; exit 1; fi
if ! run_phase "$recover" >"$logs/recover.log" 2>&1 || ! grep -q 'TIMER_RECOVERY_VERIFIED' "$logs/recover.log"; then
  tail -35 "$logs/recover.log"
  exit 1
fi
echo "Recovered running yoga and paused treadmill, reopened a measured walk, discarded a separate draft after forced termination."
