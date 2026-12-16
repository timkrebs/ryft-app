#!/bin/sh
# A stand-in for xcrun in `make lint`, first on PATH as "xcrun", so no lint case can touch a real simulator or bundle.
#   simctl [--set <dir>] list -j devices   prints <dir>/devices.json
#   simctl [--set <dir>] shutdown|delete <udid>   logs "<verb> <udid>" to $FAKE_XCRUN_LOG (FAKE_XCRUN_SHUTDOWN below)
#   xcresulttool get test-results tests|summary --path <bundle> [--compact]   prints <bundle>/tests.json or summary.json
#     (fails like an unreadable bundle when the file is missing)
#   xcresulttool merge --output-path <bundle> …   creates <bundle>
# Anything else fails.
set -eu
tool=${1:-}
shift || true
case "$tool" in
  simctl)
    set_dir=
    if [ "${1:-}" = --set ]; then set_dir=$2; shift 2; fi
    case "${1:-}" in
      list) cat "$set_dir/devices.json" ;;
      shutdown|delete)
        printf '%s %s\n' "$1" "$2" >> "$FAKE_XCRUN_LOG"
        # FAKE_XCRUN_SHUTDOWN=already: simctl's answer for a device that is shut down; =busy: another 405.
        case "$1:${FAKE_XCRUN_SHUTDOWN:-}" in
          shutdown:already)
            echo "An error was encountered processing the command (domain=com.apple.CoreSimulator.SimError, code=405):" >&2
            echo "Unable to shutdown device in current state: Shutdown" >&2
            exit 149 ;;
          shutdown:busy)
            echo "An error was encountered processing the command (domain=com.apple.CoreSimulator.SimError, code=405):" >&2
            echo "Unable to shutdown device in current state: Creating" >&2
            exit 149 ;;
        esac ;;
      *) echo "fake xcrun: simctl $*" >&2; exit 64 ;;
    esac ;;
  xcresulttool)
    if [ "${1:-}" = merge ]; then
      mkdir -p "$3"
      exit 0
    fi
    kind= bundle=
    while [ "$#" -gt 0 ]; do
      case "$1" in
        tests|summary) kind=$1 ;;
        --path) bundle=$2; shift ;;
      esac
      shift
    done
    if [ ! -f "$bundle/$kind.json" ]; then
      echo "Error: The file couldn't be opened ($bundle)" >&2
      exit 1
    fi
    cat "$bundle/$kind.json" ;;
  *) echo "fake xcrun: $tool $*" >&2; exit 64 ;;
esac
