#!/bin/sh
# Shuts a simulator down: `sh scripts/ci-simctl-shutdown.sh <udid>`. A device that is already shut down counts as done.
# simctl answers that case with "Unable to shutdown device in current state: Shutdown" (CoreSimulator SimError 405,
# exit 149); run 49614652245 attempt 3 failed its Simulator step on it while new devices were still "Waiting on Data
# Migration". Any other failure keeps simctl's message and exit status. `make lint` tests it against
# scripts/ci-fake-xcrun.sh (scripts/ci-lint-cases.sh).
set -u
[ "$#" -eq 1 ] || { echo "usage: sh scripts/ci-simctl-shutdown.sh <udid>" >&2; exit 64; }
status=0
message=$(xcrun simctl shutdown "$1" 2>&1) || status=$?
if [ "$status" -eq 0 ]; then
  exit 0
fi
case "$message" in
  *"current state: Shutdown"*)
    printf 'ci-simctl-shutdown: %s was already shut down\n' "$1"
    exit 0 ;;
esac
printf '%s\n' "$message" >&2
exit "$status"
