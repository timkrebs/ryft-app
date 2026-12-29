#!/bin/bash
# A dedicated simulator is mandatory. Never change permissions on a developer's existing device.
# Pass the Unit plan's .xctestrun from a simulator build-for-testing and a matching iOS runtime.
set -euo pipefail
run=${1:?Pass the Ryft_Unit_iphonesimulator xctestrun path}
runtime=${2:?Pass an installed iOS simulator runtime identifier}
products=$(cd "$(dirname "$run")" && pwd)
app=dev.timkrebs.ryft
bundle="$products/Debug-iphonesimulator/Ryft.app"
test -f "$run" && test -d "$bundle" || { echo "Missing simulator test build" >&2; exit 1; }
scratch=$(mktemp -d)
config=$(mktemp "$products/GPS-XXXXXXXX")
configRun="$config.xctestrun"
device=
cleanup() {
  if [[ -n "$device" ]]; then
    xcrun simctl shutdown "$device" >/dev/null 2>&1 || true
    xcrun simctl delete "$device"
  fi
  rm -f "$config" "$configRun" "$scratch/run.log"
  rmdir "$scratch"
}
trap cleanup EXIT

# Keep __TESTROOT__ relative to the products and opt in only this invocation.
python3 - "$run" "$configRun" <<'PY'
import plistlib
import sys

with open(sys.argv[1], "rb") as source:
    spec = plistlib.load(source)
for configuration in spec["TestConfigurations"]:
    for target in configuration["TestTargets"]:
        target.setdefault("EnvironmentVariables", {})["RYFT_GPS_SWITCH_TEST"] = "1"
with open(sys.argv[2], "xb") as destination:
    plistlib.dump(spec, destination)
PY

device=$(xcrun simctl create "RYFT GPS switch" com.apple.CoreSimulator.SimDeviceType.iPhone-17e "$runtime")
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$bundle"
xcrun simctl privacy "$device" grant location "$app"
xcrun simctl location "$device" start --speed=1.6 --interval=1 37.330,-122.030 37.340,-122.030

log="$scratch/run.log"
xcodebuild -derivedDataPath "build/GPS-switch" -xctestrun "$configRun" -destination "id=$device" -parallel-testing-enabled NO \
  -only-testing:RyftTests/ActivityBackgroundSwitchTests test-without-building >"$log" 2>&1 &
job=$!
switched=false
returned=false
for ((i=0; i<240; i++)); do
  kill -0 "$job" 2>/dev/null || break
  if [[ $switched == false ]] && grep -q 'GPS_SWITCH_READY' "$log"; then
    xcrun simctl launch "$device" com.apple.Preferences
    switched=true
  elif [[ $switched == true ]] && grep -q 'GPS_SWITCH_RETURN' "$log"; then
    xcrun simctl launch "$device" "$app"
    returned=true
    break
  fi
  sleep 0.5
done
if ! wait "$job" || [[ $returned != true ]]; then
  tail -40 "$log" >&2
  exit 1
fi
grep 'Test run with' "$log"
