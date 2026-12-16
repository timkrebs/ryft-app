#!/bin/sh
# `make lint`'s cases for scripts/ci-test.sh and scripts/ci-simulator-cleanup.sh. Each runs in a temp dir, with
# scripts/ci-fake-xcrun.sh first on PATH as `xcrun` and scripts/ci-test-fake-xcodebuild.py as CI_TEST_XCODEBUILD, so
# no case touches a real simulator, result bundle or lock, or the checkout's build/. Every case runs; the exit status
# says whether all passed.
set -u
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
mkdir -p "$root/bin"
cp scripts/ci-fake-xcrun.sh "$root/bin/xcrun"
chmod +x "$root/bin/xcrun"
PATH="$root/bin:$PATH"
export PATH
failed=0
tab=$(printf '\t')

check() {
  if [ "$2" = ok ]; then
    echo "ci-lint-cases: ok   $1"
  else
    echo "ci-lint-cases: FAIL $1"
    sed 's/^/    /' "$dir/out.txt"
    failed=1
  fi
}

# ci-test.sh run with the fake xcodebuild; the output in $dir/out.txt, the exit status in $status.
run_tests() {
  dir=$(mktemp -d "$root/run.XXXXXX")
  touch "$dir/Ryft_Unit_x.xctestrun" "$dir/Ryft_UISmoke_x.xctestrun"
  env FAKE_XCODEBUILD_DIR="$dir" CI_TEST_XCODEBUILD="python3 scripts/ci-test-fake-xcodebuild.py" \
    CI_TEST_PRODUCTS="$dir" CI_TEST_OUT="$dir/build" GITHUB_STEP_SUMMARY= GITHUB_ENV= POOL=lint CI_RAM_GIB=48 "$@" \
    sh scripts/ci-test.sh run > "$dir/out.txt" 2>&1
  status=$?
}

retries() { grep -c 'starting it once more' "$dir/out.txt"; }
listing_retries() { grep -c 'trying once more' "$dir/out.txt"; }

# 1. Every assigned test must run: a zero exit with a test missing from the bundle, or without a bundle, is red.
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2"
[ "$status" -eq 0 ] && grep -q 'ci-shard-check: unit-1 [0-9]*, unit-2 [0-9]* of [0-9]* tests, each exactly once' \
  "$dir/out.txt" && grep -q 'Unit-2.xcresult: [0-9]* of [0-9]* assigned tests ran' "$dir/out.txt" \
  && grep -q 'ci-test: | ui-2 | 1 / 1 | passed' "$dir/out.txt" && r=ok || r=bad
check "two unit and two UI shards, every test ran: green" "$r"
run_tests UNIT_SHARDS=1 UI_WORKERS=2 UI_MODE=clones UNIT_DEVICES=u1 UI_DEVICE=m
[ "$status" -eq 0 ] && grep -q 'ci-test: | ui | 1 / 2 | passed' "$dir/out.txt" && r=ok || r=bad
check "one unit shard, UI on clones (both plans listed on one device): green" "$r"
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" FAKE_XCODEBUILD_RESULT=drop
[ "$status" -ne 0 ] && grep -q 'not every assigned test ran' "$dir/out.txt" && r=ok || r=bad
check "exit 0 with an assigned test missing from the bundle: red" "$r"
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" FAKE_XCODEBUILD_RESULT=nobundle
[ "$status" -ne 0 ] && grep -q 'no result bundle' "$dir/out.txt" && r=ok || r=bad
check "exit 0 without a result bundle: red" "$r"
# Equal counts must not hide a missing test: matched by target-qualified identifier.
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" FAKE_XCODEBUILD_RESULT=swap
[ "$status" -ne 0 ] && grep -q 'Unit-1.xcresult: missing RyftTests/' "$dir/out.txt" \
  && grep -q 'Unit-1.xcresult: unexpected RyftTests/NotAssigned/test' "$dir/out.txt" && r=ok || r=bad
check "exit 0, as many test cases as assigned, one of them not assigned: red" "$r"
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" FAKE_XCODEBUILD_RESULT=duplicate
[ "$status" -ne 0 ] && grep -q 'UISmoke-1.xcresult: RyftUITests/[^ ]* 2 times' "$dir/out.txt" \
  && grep -q 'UISmoke-1.xcresult: missing RyftUITests/' "$dir/out.txt" && r=ok || r=bad
check "exit 0, as many test cases as assigned, one test twice and one missing: red" "$r"
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" FAKE_XCODEBUILD_RESULT=nested
[ "$status" -eq 0 ] && grep -q 'Unit-2.xcresult: [0-9]* of [0-9]* assigned tests ran, each once' "$dir/out.txt" \
  && r=ok || r=bad
check "parameterisations and repetitions count under their test: green" "$r"
# Evidence without the fields the check reads is unknown, not "nothing ran".
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" FAKE_XCODEBUILD_RESULT=noids
[ "$status" -ne 0 ] && grep -q 'unknown xcresulttool schema (a test case in RyftTests without nodeIdentifier)' \
  "$dir/out.txt" && r=ok || r=bad
check "exit 0, test cases without identifiers: unknown, red" "$r"
# Weights with a suite nested in another: with three shards its tests land in two of them.
dir=$(mktemp -d "$root/weights.XXXXXX")
printf '{"suites": {"RyftTests/A": 2, "RyftTests/A/Inner": 1}}\n' > "$dir/weights.json"
weights="$dir/weights.json"
run_tests UNIT_SHARDS=3 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2 u3" UI_DEVICES="i1 i2" CI_TEST_WEIGHTS="$weights"
[ "$status" -ne 0 ] && grep -q 'RyftTests/A/Inner/test() is in unit-1 and unit-2' "$dir/out.txt" \
  && ! grep -q 'passed after' "$dir/out.txt" && r=ok || r=bad
check "a test in two shards: red before any test runs" "$r"
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" FAKE_XCODEBUILD_ENUMERATE=fail-once
[ "$status" -eq 0 ] && [ "$(listing_retries)" = 2 ] && r=ok || r=bad
check "a listing whose simulator start fails is tried once more" "$r"
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" FAKE_XCODEBUILD_ENUMERATE=crash-once
[ "$status" -ne 0 ] && [ "$(listing_retries)" = 0 ] && grep -q 'without a simulator-start error; not tried again' \
  "$dir/out.txt" && ! grep -q 'passed after' "$dir/out.txt" && r=ok || r=bad
check "a listing that crashes in discovery: red, not tried again" "$r"
run_tests UNIT_SHARDS=1 UI_WORKERS=2 UI_MODE=clones UNIT_DEVICES=u1 UI_DEVICE=m FAKE_XCODEBUILD_ENUMERATE=hang-once \
  CI_ENUMERATE_TIMEOUT=2
[ "$status" -ne 0 ] && [ "$(listing_retries)" = 0 ] && grep -q 'listing the unit plan timed out after 2 s' "$dir/out.txt" \
  && r=ok || r=bad
check "a listing that hangs silently is stopped by its watchdog: red, not tried again (one device)" "$r"
run_tests UNIT_SHARDS=1 UI_WORKERS=2 UI_MODE=clones UNIT_DEVICES=u1 UI_DEVICE=m \
  FAKE_XCODEBUILD_ENUMERATE=hang-startup-once CI_ENUMERATE_TIMEOUT=2
[ "$status" -eq 0 ] && [ "$(listing_retries)" = 2 ] && grep -q 'timed out after 2 s' "$dir/out.txt" && r=ok || r=bad
check "a listing that hangs after a failed simulator start: stopped, tried once more" "$r"
# Two devices: the UI listing finishes at once, the unit one hangs; the UI watchdog expires while the unit one is
# still waited for, and must not mark the finished listing as timed out.
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" \
  FAKE_XCODEBUILD_ENUMERATE=hang-startup-once FAKE_XCODEBUILD_ENUMERATE_PLAN=Unit CI_ENUMERATE_TIMEOUT=2
[ "$status" -eq 0 ] && [ "$(listing_retries)" = 1 ] && grep -q 'listing the unit plan timed out' "$dir/out.txt" \
  && ! grep -q 'listing the ui plan' "$dir/out.txt" && r=ok || r=bad
check "one listing hangs after a failed simulator start, the other finished: only the hung one is tried again" "$r"
run_tests UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="u1 u2" UI_DEVICES="i1 i2" \
  FAKE_XCODEBUILD_ENUMERATE=hang-exit0-once CI_ENUMERATE_TIMEOUT=2
[ "$status" -ne 0 ] && grep -q 'listing the unit plan timed out after 2 s (stopped by its watchdog, exit 0)' \
  "$dir/out.txt" && ! grep -q 'passed after' "$dir/out.txt" && r=ok || r=bad
check "a timed-out listing that exits 0 with a list: red" "$r"

# 3. A retry only for a start without any test, by log and bundle; the first attempt's bundle stays.
run_tests UNIT_SHARDS=1 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES=u1 UI_DEVICES="i1 i2" FAKE_XCODEBUILD_FIRST=unstarted
[ "$status" -eq 0 ] && [ "$(retries)" = 3 ] && grep -q 'ci-test: | ui-2 | 1 / 1 | passed' "$dir/out.txt" \
  && [ -d "$dir/build/retries/unit-1-try1.xcresult" ] && [ -d "$dir/build/retries/ui-2-try1.xcresult" ] && r=ok || r=bad
check "a start without tests is started once more, its first bundle kept" "$r"
run_tests UNIT_SHARDS=3 UI_WORKERS=1 UI_MODE=shards CI_ONLY=unit-2 UNIT_DEVICES=m1 UI_DEVICES=m1 FAKE_XCODEBUILD_FIRST=unstarted
[ "$status" -eq 0 ] && [ "$(retries)" = 1 ] && grep -q '^Destination: platform=iOS Simulator,id=m1$' \
  "$dir/build/logs/unit-2-try1.log" && grep -q '^Destination: platform=iOS Simulator,id=m1$' \
  "$dir/build/logs/unit-2.log" && r=ok || r=bad
check "unit-2 alone retries on the same simulator" "$r"
run_tests UNIT_SHARDS=1 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES=u1 UI_DEVICES="i1 i2" FAKE_XCODEBUILD_FIRST=started
[ "$status" -ne 0 ] && [ "$(retries)" = 0 ] && r=ok || r=bad
check "a test started (log): red, no retry" "$r"
run_tests UNIT_SHARDS=1 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES=u1 UI_DEVICES="i1 i2" FAKE_XCODEBUILD_FIRST=ran
[ "$status" -ne 0 ] && [ "$(retries)" = 0 ] && [ -d "$dir/build/Unit.xcresult" ] && r=ok || r=bad
check "a failed test in the bundle, none in the log: red, no retry, bundle kept" "$r"
run_tests UNIT_SHARDS=1 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES=u1 UI_DEVICES="i1 i2" FAKE_XCODEBUILD_FIRST=nobundle
[ "$status" -ne 0 ] && [ "$(retries)" = 0 ] && r=ok || r=bad
check "no bundle after a failed start (can't show no test ran): red, no retry" "$r"
run_tests UNIT_SHARDS=1 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES=u1 UI_DEVICES="i1 i2" FAKE_XCODEBUILD_FIRST=unknown
[ "$status" -ne 0 ] && [ "$(retries)" = 0 ] && grep -q "unknown xcresulttool schema (no testNodes); can't show no test ran" \
  "$dir/out.txt" && r=ok || r=bad
check "a bundle without the expected fields after a failed start: unknown, red, no retry" "$r"

# 4. Under 32 GiB of RAM every shard runs on the main device, each after the one before has its result; every test
# still exactly once. 32 GiB or more: a device per shard, as before.
devices_dry() {
  dir=$(mktemp -d "$root/devices.XXXXXX")
  env CI_TEST_DRY_RUN=1 UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards GITHUB_ENV= GITHUB_RUN_ID= CI_SIM_NAME= "$@" \
    sh scripts/ci-test.sh devices > "$dir/out.txt" 2>&1
  status=$?
}
devices_dry CI_RAM_GIB=24
[ "$status" -eq 0 ] && grep -q '^ci-test: 24 GiB RAM (CI_RAM_GIB), under 32 GiB: shards run one at a time' "$dir/out.txt" \
  && grep -q '^UNIT_DEVICES=dry-main dry-main$' "$dir/out.txt" && grep -q '^UI_DEVICES=dry-main dry-main$' "$dir/out.txt" \
  && ! grep -qE ' (unit|ui)-[0-9]' "$dir/out.txt" && [ "$(grep -c 'simctl boot ' "$dir/out.txt")" = 1 ] && r=ok || r=bad
check "24 GiB: one device for every shard, one boot" "$r"
grep '^ci-test: .* RAM' "$dir/out.txt" | sed 's/^/    /'
devices_dry CI_RAM_GIB=48
[ "$status" -eq 0 ] && grep -q '^ci-test: 48 GiB RAM (CI_RAM_GIB): shards run in parallel$' "$dir/out.txt" \
  && grep -q '^UNIT_DEVICES=dry-unit-1 dry-unit-2$' "$dir/out.txt" && r=ok || r=bad
check "48 GiB: a device per shard, as before" "$r"
grep '^ci-test: .* RAM' "$dir/out.txt" | sed 's/^/    /'
run_tests CI_RAM_GIB=24 UNIT_SHARDS=2 UI_WORKERS=2 UI_MODE=shards UNIT_DEVICES="m m" UI_DEVICES="m m"
order=$(sed -nE 's/^ci-test: ([a-z0-9-]+) (starts|passed) .*/\1:\2/p' "$dir/out.txt" | tr '\n' ' ')
[ "$status" -eq 0 ] && [ "$order" = "unit-1:starts unit-1:passed unit-2:starts unit-2:passed ui-1:starts ui-1:passed ui-2:starts ui-2:passed " ] \
  && grep -q 'ci-shard-check: unit-1 [0-9]*, unit-2 [0-9]* of [0-9]* tests, each exactly once' "$dir/out.txt" \
  && grep -q 'ci-test: | ui-2 | 1 / 1 | passed' "$dir/out.txt" && r=ok || r=bad
echo "order: $order" >> "$dir/out.txt"
check "24 GiB: unit-1, unit-2, ui-1, ui-2 one after the other, every test exactly once" "$r"

# 5. A shutdown of a device that is already shut down (simctl 405, exit 149) is done; any other failure stays red.
dir=$(mktemp -d "$root/shutdown.XXXXXX")
FAKE_XCRUN_LOG="$dir/simctl.log" FAKE_XCRUN_SHUTDOWN=already sh scripts/ci-simctl-shutdown.sh D1 > "$dir/out.txt" 2>&1
status=$?
[ "$status" -eq 0 ] && grep -q 'D1 was already shut down' "$dir/out.txt" && grep -q '^shutdown D1$' "$dir/simctl.log" \
  && r=ok || r=bad
check "shutdown of a device in state Shutdown (405): done" "$r"
FAKE_XCRUN_LOG="$dir/simctl.log" FAKE_XCRUN_SHUTDOWN=busy sh scripts/ci-simctl-shutdown.sh D2 > "$dir/out.txt" 2>&1
status=$?
[ "$status" -eq 149 ] && grep -q 'current state: Creating' "$dir/out.txt" && r=ok || r=bad
check "shutdown refused in another state: red, simctl's exit and message" "$r"
FAKE_XCRUN_LOG="$dir/simctl.log" sh scripts/ci-simctl-shutdown.sh D3 > "$dir/out.txt" 2>&1
[ "$?" -eq 0 ] && [ ! -s "$dir/out.txt" ] && grep -q '^shutdown D3$' "$dir/simctl.log" && r=ok || r=bad
check "shutdown of a booted device: done, quietly" "$r"

# 2. The cleanup deletes exactly its own job's devices at the end, and before, only runs without a live lock.
cleanup_world() {
  dir=$(mktemp -d "$root/cleanup.XXXXXX")
  sims="$dir/home/Library/Developer/CoreSimulator/Devices"
  clones="$dir/home/Library/Developer/XCTestDevices"
  mkdir -p "$sims" "$clones" "$dir/build" "$dir/locks/12-1" "$dir/locks/50-1" "$dir/locks/30-1" "$dir/locks/20-1"
  device() { printf '{"udid": "%s", "name": "%s", "state": "%s"}' "$1" "$2" "$3"; }
  printf '{"devices": {"iOS-27-2": [%s, %s, %s, %s, %s, %s, %s, %s]}}\n' \
    "$(device M1 'RYFT CI 12-1' Booted)" "$(device M2 'RYFT CI 12-1 unit-1' Shutdown)" \
    "$(device L1 'RYFT CI 50-1 unit-1' Booted)" "$(device S1 'RYFT CI 40-1' Booted)" \
    "$(device S2 'RYFT CI 30-1 ui-2' Shutdown)" "$(device N1 'iPhone 17 Pro' Booted)" \
    "$(device N2 'RYFT CIX' Shutdown)" "$(device W1 'RYFT CI 20-1' Booted)" > "$sims/devices.json"
  printf '{"devices": {"iOS-27-2": [%s, %s, %s, %s]}}\n' \
    "$(device C1 'Clone 1 of RYFT CI 12-1 unit-1' Shutdown)" "$(device C2 'Clone 1 of RYFT CI 50-1 unit-1' Shutdown)" \
    "$(device C3 'Clone 2 of RYFT CI 40-1' Shutdown)" "$(device C4 'Clone 1 of iPhone 17 Pro' Shutdown)" \
    > "$clones/devices.json"
  for udid in M1 M2 L1 S1 S2 N1 N2 W1; do mkdir "$sims/$udid"; done
  for udid in C1 C2 C3 C4; do mkdir "$clones/$udid"; done
  printf 'M1\tRYFT CI 12-1\nM2\tRYFT CI 12-1 unit-1\n' > "$dir/build/simulators.tsv"
  # 12-1 and 50-1 are held by this shell (alive); 30-1's PID is alive but started at another time: reused, stale.
  # 20-1 has no owner (no Runner.Worker found) and is fresh: live for 3 hours.
  printf '%s\t%s\n' "$$" "$(started)" > "$dir/locks/12-1/owner"
  cp "$dir/locks/12-1/owner" "$dir/locks/50-1/owner"
  printf '1\tThu Jan  1 00:00:00 1970\n' > "$dir/locks/30-1/owner"
}

started() { LC_ALL=C TZ=UTC0 ps -o lstart= -p $$; }

cleanup() {
  env HOME="$dir/home" CI_TEST_OUT="$dir/build" CI_SIM_LOCK_DIR="$dir/locks" FAKE_XCRUN_LOG="$dir/simctl.log" \
    CI_SIM_NAME= GITHUB_RUN_ATTEMPT=1 "$@" sh scripts/ci-simulator-cleanup.sh "${mode:-}" > "$dir/out.txt" 2>&1
}

deleted() { grep '^delete ' "$dir/simctl.log" 2>/dev/null | cut -d' ' -f2 | sort | tr '\n' ' '; }

cleanup_world
mode= cleanup GITHUB_RUN_ID=12
[ "$(deleted)" = "C1 M1 M2 " ] && [ ! -d "$dir/locks/12-1" ] && [ -d "$dir/locks/50-1" ] && r=ok || r=bad
echo "deleted: $(deleted)" >> "$dir/out.txt"
check "end of job: exactly its recorded devices and their clones, then its lock goes" "$r"
cleanup_world
mode=--before cleanup GITHUB_RUN_ID=60
[ "$(deleted)" = "C3 S1 S2 " ] && [ ! -d "$dir/locks/30-1" ] && [ -d "$dir/locks/12-1" ] && [ -d "$dir/locks/20-1" ] \
  && r=ok || r=bad
echo "deleted: $(deleted)" >> "$dir/out.txt"
check "start of job: only runs without a live lock, never another name" "$r"
cleanup_world
mode=--lock cleanup GITHUB_RUN_ID=70 CI_SIM_LOCK_PID=$$
[ "$(cat "$dir/locks/70-1/owner" 2>/dev/null)" = "$$$tab$(started)" ] && r=ok || r=bad
check "--lock records the job's worker PID and start time" "$r"

exit "$failed"
