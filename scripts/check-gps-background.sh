#!/bin/bash
# A dedicated simulator is mandatory. Never change permissions on a developer's existing device.
# Pass the Unit plan's .xctestrun from a simulator build-for-testing and a matching iOS runtime.
set -euo pipefail
run=${1:?Pass the Ryft_Unit_iphonesimulator xctestrun path}
runtime=${2:?Pass an installed iOS simulator runtime identifier}
sport=${3:-walking}
case "$sport" in
  walking|hiking) speed=1.6 ;;
  running|trail_running) speed=3 ;;
  cycling|mountain_biking|gravel) speed=8 ;;
  *) echo "Unsupported GPS test profile" >&2; exit 1 ;;
esac
mode=${4:-short}
steps=240
limit=120
case "$mode" in
  short|--revoke) ;;
  --relocate)
    steps=360
    limit=180
    ;;
  --reference)
    # 3 km at the simulator's prescribed speed. Keep both legs over 20 minutes.
    case "$sport" in
      walking) speed=1.6 ;;
      running) speed=2.4 ;;
      *) echo "Reference runs support walking and running only" >&2; exit 1 ;;
    esac
    steps=4320
    limit=2160
    ;;
  *) echo "Expected short, --reference, --relocate or --revoke" >&2; exit 1 ;;
esac
products=$(cd "$(dirname "$run")" && pwd)
app=dev.timkrebs.ryft
bundle="$products/Debug-iphonesimulator/Ryft.app"
test -f "$run" && test -d "$bundle" || { echo "Missing simulator test build" >&2; exit 1; }
scratch=$(mktemp -d)
config=$(mktemp "$products/GPS-XXXXXXXX")
configRun="$config.xctestrun"
deniedRun="$config-denied.xctestrun"
device=
cleanup() {
  if [[ -n "$device" ]]; then
    xcrun simctl shutdown "$device" >/dev/null 2>&1 || true
    xcrun simctl delete "$device"
  fi
  rm -f "$config" "$configRun" "$deniedRun" "$scratch/run.log" "$scratch/denied.log"
  rmdir "$scratch"
}
trap cleanup EXIT

# Keep __TESTROOT__ relative to the products and opt in only this invocation.
python3 - "$run" "$configRun" "$deniedRun" "$sport" "$mode" <<'PY'
import plistlib
import sys

with open(sys.argv[1], "rb") as source:
    spec = plistlib.load(source)
for configuration in spec["TestConfigurations"]:
    for target in configuration["TestTargets"]:
        env = target.setdefault("EnvironmentVariables", {})
        env["RYFT_GPS_SWITCH_TEST"] = "1"
        env["RYFT_GPS_SWITCH_SPORT"] = sys.argv[4]
        env["RYFT_GPS_SWITCH_MODE"] = sys.argv[5]
        env["RYFT_GPS_SWITCH_DENIED"] = "0"
with open(sys.argv[2], "xb") as destination:
    plistlib.dump(spec, destination)
for configuration in spec["TestConfigurations"]:
    for target in configuration["TestTargets"]:
        target["EnvironmentVariables"]["RYFT_GPS_SWITCH_DENIED"] = "1"
with open(sys.argv[3], "xb") as destination:
    plistlib.dump(spec, destination)
PY

device=$(xcrun simctl create "RYFT GPS switch" com.apple.CoreSimulator.SimDeviceType.iPhone-17e "$runtime")
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$bundle"
run_phase() {
  xcodebuild -derivedDataPath "build/GPS-switch-$sport" -xctestrun "$1" -destination "id=$device" -parallel-testing-enabled NO \
    -default-test-execution-time-allowance "$limit" -maximum-test-execution-time-allowance "$limit" \
    -only-testing:RyftTests/ActivityBackgroundSwitchTests test-without-building
}
xcrun simctl privacy "$device" revoke location "$app"
if ! run_phase "$deniedRun" >"$scratch/denied.log" 2>&1 || ! grep -q 'GPS_DENIED_TIMER_ONLY' "$scratch/denied.log"; then
  tail -40 "$scratch/denied.log" >&2
  exit 1
fi
echo "Denied location kept the timer without a route for $sport."
xcrun simctl privacy "$device" grant location "$app"
xcrun simctl location "$device" start --speed="$speed" --interval=1 37.330,-122.030 37.370,-122.030

log="$scratch/run.log"
run_phase "$configRun" >"$log" 2>&1 &
job=$!
switched=false
returned=false
for ((i=0; i<steps; i++)); do
  kill -0 "$job" 2>/dev/null || break
  if [[ $switched == false ]] && grep -q 'GPS_SWITCH_READY' "$log"; then
    xcrun simctl launch "$device" com.apple.Preferences
    switched=true
    echo "Switched to Settings for $sport ($mode)."
  elif [[ $switched == true && $returned == false ]] && grep -q 'GPS_SWITCH_RETURN' "$log"; then
    if [[ "$mode" == --revoke ]]; then
      xcrun simctl privacy "$device" revoke location "$app"
    fi
    xcrun simctl launch "$device" "$app"
    returned=true
    echo "Returned to RYFT for $sport ($mode)."
    if [[ "$mode" != --relocate ]]; then break; fi
  elif [[ $returned == true && "$mode" == --relocate ]] && grep -q 'GPS_SWITCH_PAUSED' "$log"; then
    # A parallel leg more than 1 km away. The pause must never count the transfer.
    xcrun simctl location "$device" clear
    xcrun simctl location "$device" start --speed="$speed" --interval=1 37.330,-122.010 37.370,-122.010
    break
  fi
  sleep 0.5
done
if ! wait "$job" || [[ $returned != true ]]; then
  tail -40 "$log" >&2
  exit 1
fi
if [[ "$mode" == --reference ]]; then
  grep 'GPS_REFERENCE_RESULT' "$log"
elif [[ "$mode" == --revoke ]]; then
  grep 'GPS_REVOKED_TIMER_ONLY' "$log"
elif [[ "$mode" == --relocate ]]; then
  grep 'GPS_RELOCATION_VERIFIED' "$log"
fi
grep 'Test run with' "$log"
