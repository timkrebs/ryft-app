#!/bin/sh
# CI simulators on the Mac: who owns which, and deleting them (ios.yml; docs/CI.md → Runners).
#   --lock    (ci-test.sh devices, before it creates a device): this run's lock, held for the job's lifetime.
#   --before  (Earlier simulators step): devices that earlier CI jobs left behind, before this job adds its own.
#   (no flag) (`if: always()` step at the end): exactly this job's devices, then its lock goes.
# Both deleting modes print what they delete and a closing count of what is left, so every run log shows the cleanup.
#
# Which devices:
# - at the end, exactly the devices this job created, as ci-test.sh devices recorded them (UDID and name) in
#   $CI_TEST_OUT/simulators.tsv, and the clones XCTest made of them ("Clone <n> of <recorded name>"; the names carry
#   the run id, so no other job's clone has one);
# - before, another run's "RYFT CI <run>-<attempt>[ unit-k|ui-k]" devices and their clones only when that run holds
#   no live lock: a job that died before its cleanup left six booted devices on 2026-12-02, but a second job on the
#   Mac (another runner, or a re-run) must keep its devices;
# - "RYFT CI" and "RYFT CI local*" (local sessions reuse them) only after max_age_days unused;
# - never a device whose name (or whose clone's source name) doesn't start with "RYFT CI".
# The lock is a directory per run under $lock_root (machine-wide, so every runner on the Mac sees it) holding the PID
# and start time of the job's Runner.Worker, the process that lives exactly as long as the job. A lock whose worker is
# gone (or another process now has its PID) is stale and is removed. A lock without a readable owner counts as live
# for 3 hours (the job's limit is 75 min).
# Clones live in a second device set, ~/Library/Developer/XCTestDevices. 277 of them had piled up by 2026-10-30, 382
# by 2026-12-02. Never fails the job.
set -u
mode=after
case "${1:-}" in
  --before) mode=before ;;
  --lock) mode=lock ;;
  --self-test|"") ;;
  *) echo "usage: sh scripts/ci-simulator-cleanup.sh [--lock|--before|--self-test]" >&2; exit 0 ;;
esac
if [ -n "${CI_SIM_NAME:-}" ]; then name="$CI_SIM_NAME"
elif [ -n "${GITHUB_RUN_ID:-}" ]; then name="RYFT CI ${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT:-1}"
else name="RYFT CI local"; fi
prefix="RYFT CI"
max_age_days="${CI_SIM_MAX_AGE_DAYS:-1}"
record="${CI_TEST_OUT:-build}/simulators.tsv"
lock_root="${CI_SIM_LOCK_DIR:-$HOME/Library/Caches/ryft-ci-simulator-locks}"
run_key=
if [ -n "${GITHUB_RUN_ID:-}" ]; then run_key="${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT:-1}"; fi

scan_devices() {
  python3 -c '
import json, os, re, sys, time

RUN = re.compile(r"RYFT CI (\d+-\d+)( [a-z]+-\d+)?")
LOCAL = re.compile(r"RYFT CI( local( [a-z]+-\d+)?)?")

def base(device_name):
    return re.sub(r"^Clone \d+ of ", "", device_name)

def owner(device_name):
    """("run", "<run>-<attempt>"), ("local", None) or ("not ours", None)."""
    b = base(device_name)
    if m := RUN.fullmatch(b):
        return "run", m.group(1)
    if LOCAL.fullmatch(b):
        return "local", None
    return "not ours", None

def doomed(device_name, udid, mode, recorded, active, age, max_age):
    kind, run = owner(device_name)
    if kind == "not ours":
        return False
    if mode == "after":
        is_clone = device_name != base(device_name)
        return recorded.get(udid) == device_name or (is_clone and base(device_name) in recorded.values())
    if kind == "run":
        return run not in active
    return age > max_age

if sys.argv[1:] == ["--self-test"]:
    for device, expected in {
        "RYFT CI 12-1": ("run", "12-1"),
        "RYFT CI 12-1 unit-3": ("run", "12-1"),
        "Clone 2 of RYFT CI 12-1 ui-2": ("run", "12-1"),
        "RYFT CI 12-10": ("run", "12-10"),
        "RYFT CI": ("local", None),
        "RYFT CI local": ("local", None),
        "Clone 1 of RYFT CI local unit-1": ("local", None),
        "RYFT CIX": ("not ours", None),
        "RYFT CI 99-2 unit-1 extra": ("not ours", None),
        "iPhone 17 Pro": ("not ours", None),
        "Clone 1 of iPhone 17 Pro": ("not ours", None),
    }.items():
        assert owner(device) == expected, (device, owner(device))
    mine = {"U1": "RYFT CI 12-1", "U2": "RYFT CI 12-1 unit-1"}
    young, old = 0.1, 2.0
    # The end: exactly the recorded devices and the clones of their names.
    assert doomed("RYFT CI 12-1", "U1", "after", mine, set(), young, 1)
    assert doomed("Clone 1 of RYFT CI 12-1 unit-1", "C1", "after", mine, set(), young, 1)
    assert not doomed("RYFT CI 12-1", "OTHER", "after", mine, set(), young, 1)       # same name, not the recorded UDID
    assert not doomed("RYFT CI 12-1 unit-2", "U3", "after", mine, set(), old, 1)     # not recorded
    assert not doomed("RYFT CI 40-1", "X", "after", mine, set(), old, 1)             # another run, even without a lock
    assert not doomed("RYFT CI local", "L", "after", mine, set(), old, 1)
    # Before: another run only without a live lock; local devices by age; never what isn"t ours.
    assert doomed("RYFT CI 40-1 unit-1", "X", "before", {}, {"50-1"}, young, 1)
    assert not doomed("RYFT CI 50-1 unit-1", "X", "before", {}, {"50-1"}, old, 1)
    assert not doomed("Clone 1 of RYFT CI 50-1", "X", "before", {}, {"50-1"}, old, 1)
    assert doomed("RYFT CI local", "L", "before", {}, set(), old, 1)
    assert not doomed("RYFT CI local", "L", "before", {}, set(), young, 1)
    assert not doomed("iPhone 17 Pro", "P", "before", {}, set(), old, 1)
    assert not doomed("Clone 1 of iPhone 17 Pro", "P", "after", {"P": "Clone 1 of iPhone 17 Pro"}, set(), old, 1)
    print("ci-simulator-cleanup: self-test passed")
    sys.exit(0)

set_path, max_age, mode, record_path, active = sys.argv[1:6]
max_age = float(max_age)
active = set(active.split())
recorded = {}
if mode == "after":
    try:
        with open(record_path, encoding="utf-8") as f:
            for line in f:
                udid, _, device_name = line.rstrip("\n").partition("\t")
                if udid and device_name:
                    recorded[udid] = device_name
    except OSError:
        pass
for devices in json.load(sys.stdin)["devices"].values():
    for d in devices:
        n = d["name"]
        try:
            age = (time.time() - os.stat(os.path.join(set_path, d["udid"])).st_mtime) / 86400
        except OSError:
            age = max_age + 1   # no data directory: broken, remove
        if doomed(n, d["udid"], mode, recorded, active, age, max_age):
            print(d["udid"], set_path, n, d.get("state", "?"), sep="\t")
' "$@"
}

if [ "${1:-}" = "--self-test" ]; then
  scan_devices --self-test
  exit $?
fi

# The Runner.Worker that runs this job: the nearest such ancestor. CI_SIM_LOCK_PID stands in for it in `make lint`.
worker_pid() {
  if [ -n "${CI_SIM_LOCK_PID:-}" ]; then echo "$CI_SIM_LOCK_PID"; return 0; fi
  pid=$$
  while [ "${pid:-0}" -gt 1 ]; do
    case "$(ps -o command= -p "$pid" 2>/dev/null)" in
      *Runner.Worker*) echo "$pid"; return 0 ;;
    esac
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
  done
  return 1
}

# A process's start time in one fixed form: ps formats it by locale and time zone, which two runner services on the
# Mac needn't share.
started_at() {
  LC_ALL=C TZ=UTC0 ps -o lstart= -p "$1" 2>/dev/null
}

take_lock() {
  if [ -z "$run_key" ]; then
    echo "ci-simulator-cleanup (lock): not in CI, no lock"
    return
  fi
  mkdir -p "$lock_root" && mkdir -p "$lock_root/$run_key" || { echo "::warning::ci-simulator-cleanup: no lock for $run_key"; return; }
  if pid=$(worker_pid); then
    started=$(started_at "$pid")
    printf '%s\t%s\n' "$pid" "$started" > "$lock_root/$run_key/owner"
    echo "ci-simulator-cleanup (lock): $run_key held by Runner.Worker $pid"
  else
    echo "ci-simulator-cleanup (lock): $run_key held without a Runner.Worker (live for 3 hours)"
  fi
}

# The run keys whose lock is live, space-separated; stale locks are removed on the way.
active_runs() {
  [ -d "$lock_root" ] || return 0
  for lock in "$lock_root"/*; do
    [ -d "$lock" ] || continue
    key=$(basename "$lock")
    live=false
    if [ -f "$lock/owner" ]; then
      owner=$(cat "$lock/owner")
      pid=${owner%%"$tab"*}
      started=${owner#*"$tab"}
      case "$pid" in
        ''|*[!0-9]*) ;;
        *) if [ -n "$started" ] && [ "$(started_at "$pid")" = "$started" ]; then live=true; fi ;;
      esac
    elif [ -n "$(find "$lock" -maxdepth 0 -mmin -180 2>/dev/null)" ]; then
      live=true
    fi
    if [ "$live" = true ]; then
      printf '%s ' "$key"
    else
      rm -rf "$lock"
      echo "ci-simulator-cleanup ($mode): run $key's lock is stale; removed" >&2
    fi
  done
}

tab=$(printf '\t')
newline='
'
if [ "$mode" = lock ]; then
  take_lock
  exit 0
fi

# Devices first, locks second: a job takes its lock before it creates a device, so a listed device whose run has no
# live lock afterwards was left behind (read the other way round, a job starting in between would lose its device).
sims_set="$HOME/Library/Developer/CoreSimulator/Devices"
clones_set="$HOME/Library/Developer/XCTestDevices"
sims_json=
clones_json=
if [ -d "$sims_set" ]; then sims_json=$(xcrun simctl --set "$sims_set" list -j devices); fi
if [ -d "$clones_set" ]; then clones_json=$(xcrun simctl --set "$clones_set" list -j devices); fi
active=
if [ "$mode" = before ]; then
  active="$(active_runs) $run_key"
  echo "ci-simulator-cleanup (before): runs with a live lock: ${active:-none}"
fi
list=
if [ -n "$sims_json" ]; then
  found=$(printf '%s' "$sims_json" | scan_devices "$sims_set" "$max_age_days" "$mode" "$record" "$active")
  list="$list${found:+$found$newline}"
fi
if [ -n "$clones_json" ]; then
  found=$(printf '%s' "$clones_json" | scan_devices "$clones_set" "$max_age_days" "$mode" "$record" "$active")
  list="$list${found:+$found$newline}"
fi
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
if [ "$mode" = after ]; then
  if [ ! -f "$record" ]; then echo "ci-simulator-cleanup (after): no $record, so no device of this job to delete"; fi
  if [ -n "$run_key" ] && [ -d "$lock_root/$run_key" ]; then
    rm -rf "$lock_root/$run_key"
    echo "ci-simulator-cleanup (after): released the lock of $run_key"
  fi
fi

# Prints "<ours> <total>" for a device set: devices named like ours (any run, clones included) and all devices.
count() {
  xcrun simctl --set "$1" list -j devices 2>/dev/null | python3 -c '
import json, re, sys
try:
    names = [d["name"] for ds in json.load(sys.stdin)["devices"].values() for d in ds]
except ValueError:
    names = []
ours = [n for n in names if re.fullmatch(r"(Clone \d+ of )?RYFT CI( .*)?", n)]
print(len(ours), len(names))
'
}
set -- $(count "$HOME/Library/Developer/CoreSimulator/Devices")
devices_ours=${1:-?} devices_all=${2:-?}
set -- $(count "$HOME/Library/Developer/XCTestDevices")
clones_ours=${1:-?} clones_all=${2:-?}
free_gb=$(df -g "$HOME" 2>/dev/null | awk 'NR == 2 {print $4}')
echo "ci-simulator-cleanup ($mode): deleted $deleted; left: $devices_ours \"$prefix*\" of $devices_all devices," \
  "$clones_ours \"$prefix*\" of $clones_all XCTestDevices clones; ${free_gb:-?} GB free"
exit 0
