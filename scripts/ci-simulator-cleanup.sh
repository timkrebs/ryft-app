#!/bin/sh
# After a CI job (ios.yml, `if: always()`): shuts down and deletes the job's simulators and
# the clones parallel testing made, then sweeps "RYFT CI*" devices that a crashed job
# left behind (unused for over a day). Same name rule as ci-simulator.sh.
#
# Clones live in a second device set, ~/Library/Developer/XCTestDevices, named
# "Clone <n> of <source name>". On 2026-10-30 that set held 277 of them (since 2026-10-21),
# nothing ever deleted them. Only devices named after our own are touched.
# Never fails the job.
set -u
if [ -n "${CI_SIM_NAME:-}" ]; then name="$CI_SIM_NAME"
elif [ -n "${GITHUB_RUN_ID:-}" ]; then name="RYFT CI ${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT:-1}"
else name="RYFT CI local"; fi
prefix="${CI_SIM_PREFIX:-RYFT CI}"   # overridden only to test this script
max_age_days="${CI_SIM_MAX_AGE_DAYS:-1}"

scan_devices() {
  python3 -c '
import json, os, re, sys, time

def owner(device_name, name, prefix):
    base = re.sub(r"^Clone \d+ of ", "", device_name)
    if base == name or base.startswith(name + " "):
        return "mine"
    if re.fullmatch(re.escape(prefix) + r"( (\d+-\d+|local)( [a-z]+-\d+)?)?", base):
        return "ours-old"
    return "not ours"

if sys.argv[1:] == ["--self-test"]:
    for device, expected in {
        "RYFT CI 12-1": "mine",
        "RYFT CI 12-1 unit-3": "mine",
        "RYFT CI 12-1 ui-2": "mine",
        "Clone 2 of RYFT CI 12-1": "mine",
        "Clone 1 of RYFT CI 12-1 unit-2": "mine",
        "RYFT CI": "ours-old",
        "RYFT CI 99-2 unit-1": "ours-old",
        "RYFT CI 99-2 ui-3": "ours-old",
        "Clone 3 of RYFT CI 99-2 unit-1": "ours-old",
        "RYFT CI local unit-1": "ours-old",
        "RYFT CI local ui-2": "ours-old",
        "RYFT CI 12-10": "ours-old",
        "RYFT CIX": "not ours",
        "RYFT CI 99-2 unit-1 extra": "not ours",
        "RYFT CI 99-2 ui-3 extra": "not ours",
        "iPhone 17 Pro": "not ours",
        "Clone 1 of iPhone 17 Pro": "not ours",
    }.items():
        assert owner(device, "RYFT CI 12-1", "RYFT CI") == expected, device
    print("ci-simulator-cleanup: self-test passed")
    sys.exit(0)

set_path, name, max_age, prefix = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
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
        if ownership == "mine" or age > max_age:
            print(d["udid"], set_path, n, sep="\t")
' "$@"
}

if [ "${1:-}" = "--self-test" ]; then
  scan_devices --self-test
  exit $?
fi

# Select this job's devices, including clones, and stale devices from earlier jobs.
doomed() {
  for set in "$HOME/Library/Developer/CoreSimulator/Devices" "$HOME/Library/Developer/XCTestDevices"; do
    [ -d "$set" ] || continue
    xcrun simctl --set "$set" list -j devices | scan_devices "$set" "$name" "$max_age_days" "$prefix"
  done
}

tab=$(printf '\t')
doomed | while IFS="$tab" read -r udid set dname; do
  echo "ci-simulator-cleanup: deleting $dname ($udid)"
  xcrun simctl --set "$set" shutdown "$udid" 2>/dev/null || true
  xcrun simctl --set "$set" delete "$udid" || true
done
exit 0
