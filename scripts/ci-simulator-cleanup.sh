#!/bin/sh
# Deletes CI simulators on the Mac (ios.yml; docs/CI.md → Runners). Two calls per job:
#   --before  (Simulator step): devices that earlier CI jobs left behind, before this job adds its own.
#   (no flag) (`if: always()` step at the end): this job's devices and their parallel-testing clones too.
# Both print what they delete and a closing count of what is left, so every run log shows the cleanup.
#
# Which devices:
# - this job's ("RYFT CI <run>-<attempt>", its shards "… unit-<k>"/"… ui-<k>", and clones of any of them);
# - in CI, every other run's devices whatever their age: the Mac runs one job at a time, so a device of
#   another run is a leftover of a job that died before its cleanup (2026-12-02: a job that never reached
#   its cleanup left six booted devices behind);
# - "RYFT CI" and "RYFT CI local*" (local sessions reuse them) only after max_age_days unused.
# Clones live in a second device set, ~/Library/Developer/XCTestDevices, named "Clone <n> of <source>".
# 277 of them had piled up by 2026-10-30, 382 by 2026-12-02. Only devices named after ours are touched.
# Never fails the job.
set -u
mode=after
case "${1:-}" in
  --before) mode=before ;;
  --self-test|"") ;;
  *) echo "usage: sh scripts/ci-simulator-cleanup.sh [--before|--self-test]" >&2; exit 0 ;;
esac
if [ -n "${CI_SIM_NAME:-}" ]; then name="$CI_SIM_NAME"
elif [ -n "${GITHUB_RUN_ID:-}" ]; then name="RYFT CI ${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT:-1}"
else name="RYFT CI local"; fi
prefix="${CI_SIM_PREFIX:-RYFT CI}"   # overridden only to test this script
max_age_days="${CI_SIM_MAX_AGE_DAYS:-1}"
# Other runs' devices go at once only in CI (one job at a time on the Mac), never from a local session.
if [ -n "${GITHUB_RUN_ID:-}" ]; then other_runs=now; else other_runs=aged; fi
other_runs="${CI_SIM_OTHER_RUNS:-$other_runs}"   # overridden only to test this script
sets="$HOME/Library/Developer/CoreSimulator/Devices $HOME/Library/Developer/XCTestDevices"

scan_devices() {
  python3 -c '
import json, os, re, sys, time

def owner(device_name, name, prefix):
    base = re.sub(r"^Clone \d+ of ", "", device_name)
    if base == name or base.startswith(name + " "):
        return "mine"
    if re.fullmatch(re.escape(prefix) + r" \d+-\d+( [a-z]+-\d+)?", base):
        return "other-run"
    if re.fullmatch(re.escape(prefix) + r"( local( [a-z]+-\d+)?)?", base):
        return "local"
    return "not ours"

def doomed(ownership, mode, other_runs, age, max_age):
    if ownership == "mine":
        return mode == "after"
    if ownership == "other-run" and other_runs == "now":
        return True
    return ownership != "not ours" and age > max_age

if sys.argv[1:] == ["--self-test"]:
    for device, expected in {
        "RYFT CI 12-1": "mine",
        "RYFT CI 12-1 unit-3": "mine",
        "RYFT CI 12-1 ui-2": "mine",
        "Clone 2 of RYFT CI 12-1": "mine",
        "Clone 1 of RYFT CI 12-1 unit-2": "mine",
        "RYFT CI": "local",
        "RYFT CI 99-2 unit-1": "other-run",
        "RYFT CI 99-2 ui-3": "other-run",
        "Clone 3 of RYFT CI 99-2 unit-1": "other-run",
        "RYFT CI local": "local",
        "RYFT CI local unit-1": "local",
        "RYFT CI local ui-2": "local",
        "RYFT CI 12-10": "other-run",
        "RYFT CIX": "not ours",
        "RYFT CI 99-2 unit-1 extra": "not ours",
        "RYFT CI 99-2 ui-3 extra": "not ours",
        "iPhone 17 Pro": "not ours",
        "Clone 1 of iPhone 17 Pro": "not ours",
    }.items():
        assert owner(device, "RYFT CI 12-1", "RYFT CI") == expected, device
    young, old = 0.1, 2.0
    assert doomed("mine", "after", "now", young, 1)
    assert not doomed("mine", "before", "now", young, 1)
    assert doomed("other-run", "before", "now", young, 1)
    assert not doomed("other-run", "before", "aged", young, 1)
    assert doomed("other-run", "after", "aged", old, 1)
    assert not doomed("local", "after", "now", young, 1)
    assert doomed("local", "before", "now", old, 1)
    assert not doomed("not ours", "after", "now", old, 1)
    print("ci-simulator-cleanup: self-test passed")
    sys.exit(0)

set_path, name, max_age, prefix, mode, other_runs = sys.argv[1:7]
max_age = float(max_age)
for devices in json.load(sys.stdin)["devices"].values():
    for d in devices:
        n = d["name"]
        ownership = owner(n, name, prefix)
        if ownership == "not ours":
            continue
        try:
            age = (time.time() - os.stat(os.path.join(set_path, d["udid"])).st_mtime) / 86400
        except OSError:
            age = max_age + 1   # no data directory: broken, remove
        if doomed(ownership, mode, other_runs, age, max_age):
            print(d["udid"], set_path, n, d.get("state", "?"), sep="\t")
' "$@"
}

if [ "${1:-}" = "--self-test" ]; then
  scan_devices --self-test
  exit $?
fi

doomed() {
  for set in $sets; do
    [ -d "$set" ] || continue
    xcrun simctl --set "$set" list -j devices | scan_devices "$set" "$name" "$max_age_days" "$prefix" "$mode" "$other_runs"
  done
}

# Prints "<ours> <total>" for a device set: devices named like ours (any run, clones included) and all devices.
count() {
  xcrun simctl --set "$1" list -j devices 2>/dev/null | python3 -c '
import json, re, sys
prefix = sys.argv[1]
try:
    names = [d["name"] for ds in json.load(sys.stdin)["devices"].values() for d in ds]
except ValueError:
    names = []
ours = [n for n in names if re.fullmatch(r"(Clone \d+ of )?" + re.escape(prefix) + r"( .*)?", n)]
print(len(ours), len(names))
' "$prefix"
}

tab=$(printf '\t')
newline='
'
list=$(doomed)
deleted=0
# Field splitting, not `read <<EOF`: a here-document needs a temporary file, and this must work on a full disk.
set -f
if [ -n "$list" ]; then
  # Shut down the booted ones in parallel, at most 6 at a time: one after another, a job's six booted devices take
  # most of the step's limit, and hundreds at once would flood the CoreSimulatorService the agents share.
  pids=
  running=0
  IFS=$newline
  for line in $list; do
    IFS=$tab
    set -- $line
    echo "ci-simulator-cleanup ($mode): deleting $3 ($1, $4)"
    if [ "$4" = Booted ]; then
      xcrun simctl --set "$2" shutdown "$1" >/dev/null 2>&1 &
      pids="$pids $!"
      running=$((running + 1))
      if [ "$running" -ge 6 ]; then
        IFS=' '
        for pid in $pids; do wait "$pid" || true; done
        pids=
        running=0
      fi
    fi
    IFS=$newline
  done
  IFS=' '
  for pid in $pids; do wait "$pid" || true; done
  IFS=$newline
  for line in $list; do
    IFS=$tab
    set -- $line
    if xcrun simctl --set "$2" delete "$1"; then deleted=$((deleted + 1)); fi
    IFS=$newline
  done
fi
unset IFS   # default splitting for "<ours> <total>" below
set +f
set -- $(count "$HOME/Library/Developer/CoreSimulator/Devices")
devices_ours=${1:-?} devices_all=${2:-?}
set -- $(count "$HOME/Library/Developer/XCTestDevices")
clones_ours=${1:-?} clones_all=${2:-?}
free_gb=$(df -g "$HOME" 2>/dev/null | awk 'NR == 2 {print $4}')
echo "ci-simulator-cleanup ($mode): deleted $deleted; left: $devices_ours \"$prefix*\" of $devices_all devices," \
  "$clones_ours \"$prefix*\" of $clones_all XCTestDevices clones; ${free_gb:-?} GB free"
exit 0
