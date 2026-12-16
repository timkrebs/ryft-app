#!/bin/sh
set -eu

# Avrea's compilation cache stays off (docs/CI.md → Runners).
unset XCODE_XCCONFIG_FILE

unit_shards=${UNIT_SHARDS:-1}
ui_workers=${UI_WORKERS:-1}
ui_mode=${UI_MODE:-clones}
# with-unit: UI smoke starts next to the unit shards. after-unit: once every unit shard has its result (passed or
# not), so the hosted unit tests don't share the CPU with the UI apps (the Mac, docs/CI.md → Tests).
ui_start=${UI_START:-with-unit}
dry_run=${CI_TEST_DRY_RUN:-0}
# One process of the run on this machine: unit-<k> (of UNIT_SHARDS) or ui-<k> (of UI_WORKERS, UI_MODE=shards). ios.yml's
# free pool runs each in a job of its own, one simulator per runner (two on one 3-core macos-26 hung, run 47481280668):
# `devices` makes only the main device, `run` lists only that process's plan and starts only it. Empty: every process.
only=${CI_ONLY:-}
# Overridden only by `make lint` ("python3 scripts/ci-test-fake-xcodebuild.py", split into words where it's used;
# scripts/ci-lint-cases.sh) to test the shard checks and the retry without a simulator.
xcodebuild=${CI_TEST_XCODEBUILD:-xcodebuild}
# Where the logs, shard lists, result bundles and unit.status go. ios.yml's later steps read them from build/; only
# `make lint` points it elsewhere, so its runs never touch a checkout's own results.
out=${CI_TEST_OUT:-build}

fail() {
  printf '::error::ci-test: %s\n' "$*" >&2
  exit 1
}

print_command() {
  separator=
  for arg do
    printf '%s' "$separator"
    case "$arg" in
      ''|*[!a-zA-Z0-9_./:=,+-]*)
        quoted=$(printf '%s' "$arg" | sed "s/'/'\\\\''/g")
        printf "'%s'" "$quoted" ;;
      *) printf '%s' "$arg" ;;
    esac
    separator=' '
  done
  printf '\n'
}

run_command() {
  if [ "$dry_run" = 1 ]; then print_command "$@"; else "$@"; fi
}

cpu_memory() {
  hardware=$(sysctl -n hw.ncpu hw.perflevel0.physicalcpu hw.memsize 2>/dev/null) || hardware=
  set -- $hardware
  if [ "$#" -eq 3 ]; then
    printf '%s CPUs, %s performance cores, %s bytes RAM\n' "$@"
  else
    printf 'CPU and memory capacity unavailable\n'
  fi
}

# "name:pid:offset[:result:wall]" into those variables. Field splitting, not `read <<EOF`: a here-document needs a
# temporary file, and on a full disk (2026-12-02, run 46894197133) the step then died without a word.
parse_process() {
  old_ifs=$IFS
  IFS=:
  set -f
  set -- $1
  set +f
  IFS=$old_ifs
  name=$1 pid=$2 offset=$3 result=${4:-} wall=${5:-}
}

# Free GB on the volume that holds the simulators and the workspace.
disk_free_gb() {
  df -g "$HOME" 2>/dev/null | awk 'NR == 2 {print $4}'
}

# The disk filled twice on 2026-12-02. Every simulator this job boots needs a few GB, so refuse to start below the
# floor rather than fill the disk the runner itself writes its logs to.
check_disk() {
  free=$(disk_free_gb)
  floor=${CI_MIN_FREE_GB:-30}
  printf 'ci-test: %s GB free on the data volume (floor %s GB)\n' "${free:-?}" "$floor"
  if [ -n "$free" ] && [ "$free" -lt "$floor" ]; then
    fail "only $free GB free, below the $floor GB floor: free disk space on the runner (docs/CI.md → Runners)"
  fi
}

boot_device() {
  # A reused local simulator may already be booted. Check readiness in either case.
  run_command xcrun simctl boot "$1" || true
  run_command xcrun simctl bootstatus "$1" -b
}

# Under 32 GiB of RAM every shard runs on the one main device, one after the other (serial=true); 32 GiB or more, as
# before: a device per shard, the shards at once. On a 24 GB EC2 Mac two unit shards at once swapped 19.9 GB and a test
# ran out of time (run 49614652245, docs/CI.md → Runners). CI_RAM_GIB replaces the machine's RAM for `make lint`; CI
# never sets it. Not with CI_ONLY: one process per runner already.
select_mode() {
  serial=false
  [ -z "$only" ] || return 0
  ram_source=
  if [ -n "${CI_RAM_GIB:-}" ]; then
    case "$CI_RAM_GIB" in ''|*[!0-9]*) fail "CI_RAM_GIB must be a whole number of GiB" ;; esac
    ram_gib=$CI_RAM_GIB
    ram_source=' (CI_RAM_GIB)'
  else
    ram_bytes=$(sysctl -n hw.memsize 2>/dev/null) || ram_bytes=
    case "$ram_bytes" in
      ''|*[!0-9]*) ram_gib= ;;
      *) ram_gib=$((ram_bytes / 1073741824)) ;;
    esac
  fi
  if [ -z "$ram_gib" ]; then
    printf 'ci-test: RAM unknown: shards run in parallel\n'
  elif [ "$ram_gib" -lt 32 ]; then
    serial=true
    printf 'ci-test: %s GiB RAM%s, under 32 GiB: shards run one at a time on one simulator\n' "$ram_gib" "$ram_source"
  else
    printf 'ci-test: %s GiB RAM%s: shards run in parallel\n' "$ram_gib" "$ram_source"
  fi
}

# "repeat_word m 3" → "m m m".
repeat_word() {
  words=
  count=0
  while [ "$count" -lt "$2" ]; do
    words="${words:+$words }$1"
    count=$((count + 1))
  done
  printf '%s' "$words"
}

# Every device this job creates, as "<UDID><tab><name>": the job's cleanup deletes exactly these and their clones
# (scripts/ci-simulator-cleanup.sh). Written as each device appears, so a step that dies halfway still leaves a record.
record_device() {
  [ "$dry_run" = 1 ] || printf '%s\t%s\n' "$1" "$2" >> "$out/simulators.tsv"
}

create_shard_device() {
  if [ "$dry_run" = 1 ]; then
    print_command env "CI_SIM_NAME=$main_name $1" sh scripts/ci-simulator.sh
    shard_device="dry-$1"
  else
    destination=$(CI_SIM_NAME="$main_name $1" sh scripts/ci-simulator.sh)
    shard_device=${destination##*id=}
    record_device "$shard_device" "$main_name $1"
  fi
}

devices() {
  if [ "$dry_run" != 1 ]; then
    mkdir -p "$out"
    : > "$out/simulators.tsv"
  fi
  printf 'ci-test: %s\n' "$(cpu_memory)"
  # Only on the Mac (and locally): an Avrea VM is thrown away after the job, and its disk isn't ours to free.
  if [ "$dry_run" != 1 ] && [ "${POOL:-mac}" = mac ]; then check_disk; fi
  if [ -n "${GITHUB_RUN_ID:-}" ]; then
    main_name="RYFT CI $GITHUB_RUN_ID-${GITHUB_RUN_ATTEMPT:-1}"
  else
    main_name="RYFT CI local"
  fi
  main_name=${CI_SIM_NAME:-$main_name}

  # The run's lock first, so no other job's start-of-job sweep takes these devices for leftovers.
  run_command sh scripts/ci-simulator-cleanup.sh --lock
  if [ "$dry_run" = 1 ]; then
    print_command sh scripts/ci-simulator.sh
    main_device=dry-main
  else
    destination=$(sh scripts/ci-simulator.sh)
    main_device=${destination##*id=}
    record_device "$main_device" "$main_name"
  fi
  unit_devices=$main_device
  ui_devices=
  boot_devices=$main_device
  shutdown_devices=
  if [ -n "$only" ]; then
    # One process, one simulator: it runs on the main device.
    ui_devices=$main_device
  elif [ "${FULL:-false}" != true ] && select_mode && [ "$serial" = true ]; then
    # One device for every shard, so one simulator is booted at a time; the shards' tests stay as assigned.
    unit_devices=$(repeat_word "$main_device" "$unit_shards")
    if [ "$ui_mode" = shards ]; then ui_devices=$(repeat_word "$main_device" "$ui_workers"); fi
  elif [ "${FULL:-false}" != true ]; then
    # Unit devices of their own even for one shard: UI smoke runs at the same time on the main device.
    if [ "$unit_shards" -ge 1 ]; then
      unit_devices=
      shard=1
      while [ "$shard" -le "$unit_shards" ]; do
        create_shard_device "unit-$shard"
        unit_devices="${unit_devices:+$unit_devices }$shard_device"
        shard=$((shard + 1))
      done
      boot_devices="$main_device $unit_devices"
      shutdown_devices=$unit_devices
    fi
    if [ "$ui_mode" = shards ]; then
      ui_devices=$main_device
      shard=2
      while [ "$shard" -le "$ui_workers" ]; do
        create_shard_device "ui-$shard"
        ui_devices="$ui_devices $shard_device"
        boot_devices="$boot_devices $shard_device"
        shard=$((shard + 1))
      done
    elif [ "$ui_workers" -gt 1 ]; then
      shutdown_devices="${shutdown_devices:+$shutdown_devices }$main_device"
    fi
  fi

  # Pay the first boot once, then free memory on sources that XCTest will clone.
  pids=
  for udid in $boot_devices; do
    if [ "$dry_run" = 1 ]; then
      boot_device "$udid"
    else
      boot_device "$udid" &
      pids="$pids $!"
    fi
  done
  boot_failed=false
  for pid in $pids; do
    wait "$pid" || boot_failed=true
  done
  [ "$boot_failed" = false ] || fail "a simulator did not boot"
  for udid in $shutdown_devices; do
    run_command sh scripts/ci-simctl-shutdown.sh "$udid"
  done

  if [ -n "${GITHUB_ENV:-}" ]; then
    exec >> "$GITHUB_ENV"
  fi
  printf 'DESTINATION=platform=iOS Simulator,id=%s\nUI_DEVICE=%s\nUNIT_DEVICES=%s\n' \
    "$main_device" "$main_device" "$unit_devices"
  if [ -n "$ui_devices" ]; then
    printf 'UI_DEVICES=%s\n' "$ui_devices"
  fi
}

find_xctestrun() {
  plan=$1
  set -- "$products"/Ryft_"$plan"_*.xctestrun
  if [ "$#" -ne 1 ] || [ ! -f "$1" ]; then
    fail "expected exactly one Ryft_${plan}_*.xctestrun in $products"
  fi
  printf '%s\n' "$1"
}

elapsed() {
  # A process cancelled while running has no wall time yet.
  case "$1" in ''|*[!0-9]*) printf 'running'; return ;; esac
  printf '%d:%02d' "$(($1 / 60))" "$(($1 % 60))"
}

cancel_tests() {
  trap '' INT TERM
  # Only the processes this script started belong to this step (never pkill: other jobs and agents share the Mac).
  # Only those still running: a reaped shard's PID may belong to someone else's process by now.
  # The plans' listings too, if the step ends while they run.
  pids=${enumerate_pids:-}
  for process in $processes; do
    parse_process "$process"
    if [ -z "$result" ] && [ "$pid" -ne 0 ] 2>/dev/null; then pids="$pids $pid"; fi
  done
  if [ -n "$pids" ]; then
    kill -TERM $pids 2>/dev/null || true
    sleep 2
    kill -KILL $pids 2>/dev/null || true
    for pid in $pids; do
      wait "$pid" 2>/dev/null || true
    done
  fi
  # A timed-out step would otherwise show no test output at all: the tail of every log (the whole logs are in the
  # Results artifact).
  for log in "$out"/logs/*.log; do
    [ -f "$log" ] || continue
    printf '::group::%s (cancelled, last 200 lines)\n' "$(basename "$log" .log)"
    tail -n 200 "$log"
    printf '\n::endgroup::\n'
  done
  # Once the tests started, the numbers up to here (an abort on disk space should still show the lowest free disk).
  if [ -n "${disk_start:-}" ]; then print_report; fi
  exit "$1"
}

launch() {
  name=$1
  shift
  log="$out/logs/$name.log"
  offset=$(($(date +%s) - started_at))
  if [ "$dry_run" = 1 ]; then
    print_command "$@"
    : > "$log"
    pid=0
  else
    "$@" > "$log" 2>&1 &
    pid=$!
  fi
  launched="$name:$pid:$offset"
  processes="$processes $launched"
}

# The Nth word of a list ("nth 2 a b c" → b), without touching the caller's positional parameters.
nth() {
  index=$1
  shift
  eval "printf '%s' \"\${$index}\""
}

# The result bundle a test process writes.
bundle_of() {
  case "$1" in
    unit-*) if [ "$unit_shards" -eq 1 ]; then printf '%s' "$out/Unit.xcresult"; else printf '%s' "$out/Unit-${1#unit-}.xcresult"; fi ;;
    ui-*) printf '%s' "$out/UISmoke-${1#ui-}.xcresult" ;;
    ui) printf '%s' "$out/UISmoke.xcresult" ;;
  esac
}

# A zero exit isn't enough: the process passes only with a readable bundle that has every test assigned to it
# (scripts/ci-shard-check.py; a missing or unreadable bundle is red).
all_assigned_ran() {
  [ "$dry_run" = 1 ] && return 0
  python3 scripts/ci-shard-check.py verify --bundle "$(bundle_of "$1")" --tests "$out/shards/$1.tests"
}

# A process that couldn't even start its tests is started once more on the same device: run 47016968544's unit-2
# stopped after 34 s with "Failed to install or launch the test runner" (CoreSimulator couldn't create the widget's
# placeholder) while three other devices installed the app at the same moment. Only when no test started, by its log
# and by its result bundle: the bundle must be readable and hold no test case and no failure. A test that crashes the
# host can end with the same words when the runner's restart fails, and that is a test failure; a missing or
# unreadable bundle can't show that no test ran, so it stays red too.
retryable() {
  case " $retried " in *" $1 "*) return 1 ;; esac
  log="$out/logs/$1.log"
  grep -q "Failed to install or launch the test runner" "$log" 2>/dev/null || return 1
  ! grep -qE "Test (Case|case|Suite) '|◇ Test|✔ Test|✘ Test" "$log" || return 1
  [ "$dry_run" = 1 ] || python3 scripts/ci-shard-check.py unstarted --bundle "$(bundle_of "$1")"
}

# The first attempt's log and bundle stay (logs/<name>-try1.log, retries/<name>-try1.xcresult: outside the globs the
# later steps read, inside the Results artifact).
relaunch() {
  mv "$out/logs/$1.log" "$out/logs/$1-try1.log"
  mkdir -p "$out/retries"
  bundle=$(bundle_of "$1")
  if [ -e "$bundle" ]; then mv "$bundle" "$out/retries/$1-try1.xcresult"; fi
  retried="$retried $1"
  if [ -n "$only" ]; then
    launch_only
    return
  fi
  case "$1" in
    unit-*)
      k=${1#unit-}
      launch_unit "$k" "$(nth "$k" $UNIT_DEVICES)" ;;
    ui-*)
      k=${1#ui-}
      launch_ui_shard "$k" "$(nth "$k" $UI_DEVICES)" ;;
    ui)
      launch_ui ;;
  esac
}

# One listing in the background, with a watchdog that stops it after CI_ENUMERATE_TIMEOUT seconds. Its PID goes into
# enumerate_pids (which cancel_tests stops too), "kind:pid:watchdog" into enumerate_jobs.
start_enumeration() {
  if [ "$1" = unit ]; then plan=$unit_plan udid=$unit_udid; else plan=$ui_plan udid=$ui_udid; fi
  # Variables of its own (listing_*): the caller loops over "kind".
  listing_kind=$1
  shift
  set -- $xcodebuild test-without-building -xctestrun "$plan" -destination "platform=iOS Simulator,id=$udid" \
    -derivedDataPath "$out/DD-enumerate-$listing_kind" -enumerate-tests -test-enumeration-style flat \
    -test-enumeration-format json -test-enumeration-output-path "$out/shards/$listing_kind-plan.json"
  if [ "$dry_run" = 1 ]; then
    print_command "$@"
    return
  fi
  rm -f "$out/shards/$listing_kind.timedout"
  "$@" > "$out/logs/enumerate-$listing_kind.log" 2>&1 &
  listing_pid=$!
  # Its own sleep goes with it when wait_enumerations stops it. When the time is up and the listing hasn't written its
  # list (it may have finished while wait_enumerations still waits for the other one), it records the timeout before
  # it stops the listing: a stopped listing can still exit 0 (and write a list), and is red all the same.
  ( trap 'kill "$sleeper" 2>/dev/null; exit 0' TERM
    sleep "${CI_ENUMERATE_TIMEOUT:-300}" & sleeper=$!
    wait "$sleeper" || exit 0
    [ -s "$out/shards/$listing_kind-plan.json" ] && exit 0
    : > "$out/shards/$listing_kind.timedout" || true
    kill -TERM "$listing_pid" 2>/dev/null
  ) > /dev/null 2>&1 &
  enumerate_jobs="$enumerate_jobs $listing_kind:$listing_pid:$!"
  enumerate_pids="$enumerate_pids $listing_pid $!"
}

# Waits for the listings started so far; a failed, timed-out or stopped one leaves no list behind.
wait_enumerations() {
  for listing_job in $enumerate_jobs; do
    listing_kind=${listing_job%%:*}
    listing_pid=${listing_job#*:}
    listing_watchdog=${listing_pid#*:}
    listing_pid=${listing_pid%%:*}
    listing_status=0
    wait "$listing_pid" || listing_status=$?
    kill "$listing_watchdog" 2>/dev/null || true
    wait "$listing_watchdog" 2>/dev/null || true
    if [ -e "$out/shards/$listing_kind.timedout" ]; then
      printf '::error::ci-test: listing the %s plan timed out after %s s (stopped by its watchdog, exit %s)\n' \
        "$listing_kind" "${CI_ENUMERATE_TIMEOUT:-300}" "$listing_status"
      rm -f "$out/shards/$listing_kind-plan.json"
    elif [ "$listing_status" -ne 0 ]; then
      printf 'ci-test: listing the %s plan failed (exit %s)\n' "$listing_kind" "$listing_status"
      rm -f "$out/shards/$listing_kind-plan.json"
    fi
  done
  enumerate_jobs=
  enumerate_pids=
}

# A listing that failed is tried once more only when its log shows the simulator couldn't start the test runner (the
# words a test process's retry looks for, run 47016968544). A crash during discovery, a timeout without those words
# or anything else unclassified stays red: a retry must not turn a discovery failure green.
listing_retryable() {
  grep -q "Failed to install or launch the test runner" "$out/logs/enumerate-$1.log" 2>/dev/null
}

# The unsharded plans' tests as xcodebuild selects them (-enumerate-tests; about 30-55 s, both plans at once on two
# devices), then each process's share by its arguments (scripts/ci-shard-check.py assign). Nothing starts unless
# every test is in exactly one process; the shares are what each process's bundle is checked against.
enumerate_plans() {
  unit_udid=$(nth 1 $UNIT_DEVICES)
  if [ "$ui_mode" = shards ]; then
    ui_udid=$(nth 1 $UI_DEVICES)
  else
    # The clones' source stays shut down; the last unit device has no test running yet.
    set -- $UNIT_DEVICES
    ui_udid=$(nth "$#" "$@")
  fi
  # Listing launches the test runner, so it can hit the same launch flakes as a test process: each listing gets
  # CI_ENUMERATE_TIMEOUT seconds (default 300; it takes 30-55), and one more try only for a simulator start that
  # failed (listing_retryable). CI_ONLY: only its own plan.
  case "$only" in
    unit-*) kinds=unit ;;
    ui-*) kinds=ui ;;
    *) kinds="unit ui" ;;
  esac
  for attempt in 1 2; do
    for kind in $kinds; do
      [ -s "$out/shards/$kind-plan.json" ] && continue
      if [ "$attempt" = 2 ]; then
        if ! listing_retryable "$kind"; then
          printf 'ci-test: listing the %s plan failed without a simulator-start error; not tried again\n' "$kind"
          continue
        fi
        mv "$out/logs/enumerate-$kind.log" "$out/logs/enumerate-$kind-try1.log" 2>/dev/null || true
        printf 'ci-test: listing the %s plan could not start the test runner; trying once more\n' "$kind"
      fi
      # One device: one listing after the other.
      if [ "$kind" = ui ] && [ "$ui_udid" = "$unit_udid" ]; then wait_enumerations; fi
      start_enumeration "$kind"
    done
    wait_enumerations
    [ "$dry_run" = 1 ] && return 0
    listed=true
    for kind in $kinds; do
      [ -s "$out/shards/$kind-plan.json" ] || listed=false
    done
    [ "$listed" = true ] && break
  done
  for kind in $kinds; do
    if [ ! -s "$out/shards/$kind-plan.json" ]; then
      tail -n 30 "$out/logs/enumerate-$kind.log" 2>/dev/null || true
      fail "could not list the $kind plan's tests (xcodebuild -enumerate-tests, log above)"
    fi
  done
  case " $kinds " in *" unit "*) assign_unit ;; esac
  case " $kinds " in *" ui "*) assign_ui ;; esac
}

# Every unit shard's share of the listed Unit plan (all of them, also when CI_ONLY runs one: the check is that they
# split the plan exactly once).
assign_unit() {
  set --
  shard=1
  while [ "$shard" -le "$unit_shards" ]; do
    set -- "$@" "unit-$shard=$out/shards/unit-$shard.args"
    shard=$((shard + 1))
  done
  python3 scripts/ci-shard-check.py assign --enumeration "$out/shards/unit-plan.json" --out "$out/shards" "$@" \
    || fail "the unit shards don't split the Unit plan exactly once (above)"
}

assign_ui() {
  if [ "$ui_mode" = shards ]; then
    set --
    shard=1
    while [ "$shard" -le "$ui_workers" ]; do
      set -- "$@" "ui-$shard=$out/shards/ui-$shard.args"
      shard=$((shard + 1))
    done
  else
    set -- "ui="
  fi
  python3 scripts/ci-shard-check.py assign --enumeration "$out/shards/ui-plan.json" --out "$out/shards" "$@" \
    || fail "the UI shards don't split the UISmoke plan exactly once (above)"
}

launch_unit() {
  shard=$1
  udid=$2
  bundle="$out/Unit-$shard.xcresult"
  if [ "$unit_shards" -eq 1 ]; then bundle="$out/Unit.xcresult"; fi
  set -- $xcodebuild test-without-building -xctestrun "$unit_plan" -destination "platform=iOS Simulator,id=$udid" \
    -derivedDataPath "$out/DD-unit-$shard" -collect-test-diagnostics never \
    -parallel-testing-worker-count 1 -resultBundlePath "$bundle"
  # The free runner (3 cores, ios.yml with MAC_POOL=free): CI_UNIT_SERIAL=1 runs the tests one at a time (in parallel,
  # run 47455804904 had ~19 tests at once and hosted tests ran out of time with no polls); CI_UNIT_TIME_ALLOWANCE
  # replaces Unit.xctestplan's 60 s allowance. Unset on the Mac: the plan's settings.
  if [ "${CI_UNIT_SERIAL:-0}" = 1 ]; then set -- "$@" -parallel-testing-enabled NO; fi
  if [ -n "${CI_UNIT_TIME_ALLOWANCE:-}" ]; then
    set -- "$@" -test-timeouts-enabled YES -default-test-execution-time-allowance "$CI_UNIT_TIME_ALLOWANCE" \
      -maximum-test-execution-time-allowance "$CI_UNIT_TIME_ALLOWANCE"
  fi
  while IFS= read -r arg; do
    set -- "$@" "$arg"
  done < "$out/shards/unit-$shard.args"
  launch "unit-$shard" "$@"
}

launch_ui() {
  set -- $xcodebuild test-without-building -xctestrun "$ui_plan" -destination "platform=iOS Simulator,id=$UI_DEVICE" \
    -derivedDataPath "$out/DD-ui" -collect-test-diagnostics never -resultBundlePath "$out/UISmoke.xcresult"
  # Serial mode: no clones next to the booted main device.
  if [ "$ui_workers" -gt 1 ] && [ "$serial" != true ]; then
    set -- "$@" -parallel-testing-enabled YES -parallel-testing-worker-count "$ui_workers"
  fi
  launch ui "$@"
}

launch_ui_shard() {
  shard=$1
  udid=$2
  set -- $xcodebuild test-without-building -xctestrun "$ui_plan" -destination "id=$udid" \
    -derivedDataPath "$out/DD-ui-$shard" -collect-test-diagnostics never \
    -parallel-testing-enabled NO -resultBundlePath "$out/UISmoke-$shard.xcresult"
  while IFS= read -r arg; do
    set -- "$@" "$arg"
  done < "$out/shards/ui-$shard.args"
  launch "ui-$shard" "$@"
}

# A selected shard uses the one device that listed its tests, even when its shard number is greater than one.
launch_only() {
  case "$only" in
    unit-*) launch_unit "${only#unit-}" "$unit_udid" ;;
    ui-*) launch_ui_shard "${only#ui-}" "$ui_udid" ;;
  esac
}

sample_memory() {
  disk=$(disk_free_gb)
  if [ -n "$disk" ]; then
    if [ "$disk_min" = "?" ] || [ "$disk" -lt "$disk_min" ]; then
      disk_min=$disk
      disk_min_at=$1
    fi
    # Stop before the disk is full, so the steps after this one (results, simulator cleanup) can still run.
    if [ "$dry_run" != 1 ] && [ "${POOL:-mac}" = mac ] && [ "$disk" -lt "${CI_ABORT_FREE_GB:-5}" ]; then
      printf '::error::ci-test: %s GB free on the data volume; stopping the tests before the disk fills\n' "$disk"
      cancel_tests 1
    fi
  fi

  free=$(LC_ALL=C memory_pressure -Q 2>/dev/null | awk '/System-wide memory free percentage/ {sub(/%$/, "", $NF); print $NF}')
  if [ -n "$free" ] && [ "$free" -lt "$min_free" ]; then
    min_free=$free
    min_free_at=$1
  fi

  swap=$(LC_ALL=C sysctl -n vm.swapusage 2>/dev/null | awk '
    {for (i = 1; i < NF - 1; i++) if ($i == "used" && $(i+1) == "=") {print $(i+2); exit}}')
  if [ -n "$swap" ]; then
    swap_bytes=$(awk -v used="$swap" 'BEGIN {
      unit = index("BKMGTPE", substr(used, length(used)))
      printf "%.0f\n", (used + 0) * 1024 ^ (unit ? unit - 1 : 0)
    }')
    if [ "$swap_bytes" -gt "$max_swap_bytes" ]; then
      max_swap_bytes=$swap_bytes
      max_swap="$swap at $(elapsed "$1")"
    fi
  fi
}

launch_uis() {
  if [ "$ui_mode" = shards ]; then
    shard=1
    for udid in $UI_DEVICES; do
      launch_ui_shard "$shard" "$udid"
      shard=$((shard + 1))
    done
  else
    launch_ui
  fi
}

# Serial mode: starts the first process left in the queue on its device (the main device for each).
launch_next() {
  set -- $queue
  next=$1
  shift
  queue=$*
  printf 'ci-test: %s starts (one at a time)\n' "$next"
  case "$next" in
    unit-*)
      k=${next#unit-}
      launch_unit "$k" "$(nth "$k" $UNIT_DEVICES)" ;;
    ui-*)
      k=${next#ui-}
      launch_ui_shard "$k" "$(nth "$k" $UI_DEVICES)" ;;
    ui)
      launch_ui ;;
  esac
}

merge_units() {
  if [ "$dry_run" = 1 ]; then
    set --
    shard=1
    while [ "$shard" -le "$unit_shards" ]; do
      set -- "$@" "$out/Unit-$shard.xcresult"
      shard=$((shard + 1))
    done
  else
    set -- "$out"/Unit-*.xcresult
  fi
  run_command xcrun xcresulttool merge --output-path "$out/Unit.xcresult" "$@"
}

run_tests() {
  products=${CI_TEST_PRODUCTS:-$out/DerivedData/Build/Products}
  unit_plan=$(find_xctestrun Unit)
  ui_plan=$(find_xctestrun UISmoke)
  # The same RAM as the Simulator step's, so the same mode: there, serial gave every shard the main device.
  select_mode
  if [ -n "$only" ]; then
    [ -n "${UNIT_DEVICES:-}" ] && [ -n "${UI_DEVICES:-}" ] || fail "UNIT_DEVICES and UI_DEVICES are missing"
  elif [ "$ui_mode" = shards ]; then
    set -- ${UI_DEVICES:-}
    [ "$#" -eq "$ui_workers" ] || fail "expected $ui_workers UDIDs in UI_DEVICES, got $#"
  else
    [ -n "${UI_DEVICE:-}" ] || fail "UI_DEVICE is missing"
  fi
  if [ -z "$only" ]; then
    set -- ${UNIT_DEVICES:-}
    [ "$#" -eq "$unit_shards" ] || fail "expected $unit_shards UDIDs in UNIT_DEVICES, got $#"
  fi

  if [ "$dry_run" != 1 ]; then
    rm -rf "$out/Unit.xcresult" "$out"/Unit-*.xcresult "$out/UISmoke.xcresult" "$out"/UISmoke-*.xcresult \
      "$out"/DD-* "$out/unit.status" "$out/shards" "$out/retries"
  fi
  mkdir -p "$out/logs"
  python3 scripts/ci-shards.py --weights "${CI_TEST_WEIGHTS:-scripts/ci-shard-weights.json}" --shards "$unit_shards" \
    --out "$out/shards"
  if [ "$ui_mode" = shards ]; then
    python3 scripts/ci-shards.py --ui-plan TestPlans/UISmoke.xctestplan --ui-shards "$ui_workers" --out "$out/shards"
  fi
  trap 'cancel_tests 130' INT
  trap 'cancel_tests 143' TERM
  processes=
  enumerate_jobs=
  enumerate_pids=
  enumerate_plans

  started_at=$(date +%s)
  ui_launched=false
  queue=
  if [ -n "$only" ]; then
    launch_only
    ui_launched=true
  elif [ "$serial" = true ]; then
    # The unit shards, then the UI shards, each started once the one before has its result.
    shard=1
    while [ "$shard" -le "$unit_shards" ]; do
      queue="$queue unit-$shard"
      shard=$((shard + 1))
    done
    if [ "$ui_mode" = shards ]; then
      shard=1
      while [ "$shard" -le "$ui_workers" ]; do
        queue="$queue ui-$shard"
        shard=$((shard + 1))
      done
    else
      queue="$queue ui"
    fi
    launch_next
    ui_launched=true
  else
    shard=1
    for udid do
      launch_unit "$shard" "$udid"
      shard=$((shard + 1))
    done
    if [ "$ui_start" = with-unit ]; then
      launch_uis
      ui_launched=true
    fi
  fi

  retried=
  unit_status=passed
  ui_status=passed
  min_free=101
  min_free_at=0
  max_swap_bytes=-1
  max_swap=unavailable
  disk_start=$(disk_free_gb)
  disk_start=${disk_start:-?}
  disk_min='?'
  disk_min_at=0
  # Keep launch order for the final log groups, even when jobs finish out of order.
  while :; do
    now=$(($(date +%s) - started_at))
    sample_memory "$now"
    pending=false
    updated=
    for process in $processes; do
      parse_process "$process"
      if [ -z "$result" ]; then
        # kill -0 also succeeds for an exited child the shell hasn't reaped yet (a zombie): ask ps for its state too.
        if [ "$pid" -ne 0 ] && kill -0 "$pid" 2>/dev/null \
          && ! ps -o stat= -p "$pid" 2>/dev/null | grep -q Z; then
          pending=true
        else
          wall=$((now - offset))
          status=0
          if [ "$pid" -ne 0 ]; then
            wait "$pid" && status=0 || status=$?
          fi
          if [ "$status" -eq 0 ] && all_assigned_ran "$name"; then
            result=passed
            printf 'ci-test: %s passed after %s\n' "$name" "$(elapsed "$wall")"
          elif [ "$status" -eq 0 ]; then
            result=FAILED
            printf 'ci-test: %s FAILED (exit 0, but not every assigned test ran) after %s\n' "$name" "$(elapsed "$wall")"
            printf '::error::ci-test: %s exited 0 without running every test assigned to it\n' "$name"
            case "$name" in
              ui|ui-*) ui_status=failed ;;
              *) unit_status=failed ;;
            esac
          elif retryable "$name"; then
            printf 'ci-test: %s could not install or launch the test runner after %s; starting it once more\n' \
              "$name" "$(elapsed "$wall")"
            relaunch "$name"
            updated="$updated $launched"
            pending=true
            continue
          else
            result=FAILED
            printf 'ci-test: %s FAILED (exit %s) after %s\n' "$name" "$status" "$(elapsed "$wall")"
            case "$name" in
              ui|ui-*) ui_status=failed ;;
              *)
                unit_status=failed
                printf '::error::ci-test: %s failed (exit %s)\n' "$name" "$status" ;;
            esac
          fi
          process="$process:$result:$wall"
        fi
      fi
      updated="$updated $process"
    done
    processes=$updated
    if [ "$pending" = false ] && [ -n "$queue" ]; then
      launch_next
      pending=true
    fi
    if [ "$ui_launched" = false ] && [ "$pending" = false ]; then
      # Only unit shards were running, and all have their result.
      printf 'ci-test: unit shards done after %s; starting UI smoke\n' "$(elapsed "$now")"
      launch_uis
      ui_launched=true
      pending=true
    fi
    [ "$pending" = true ] || break
    sleep 5
  done

  for process in $processes; do
    parse_process "$process"
    if [ -f "$out/logs/$name-try1.log" ]; then
      printf '::group::%s — first try, could not start (last 50 lines)\n' "$name"
      tail -n 50 "$out/logs/$name-try1.log"
      printf '\n::endgroup::\n'
    fi
    printf '::group::%s — %s, %s\n' "$name" "$result" "$(elapsed "$wall")"
    cat "$out/logs/$name.log"
    printf '\n::endgroup::\n'
  done
  if [ -z "$only" ] && [ "$unit_shards" -gt 1 ] && ! merge_units; then
    printf '::error::ci-test: could not merge unit result bundles\n'
    unit_status=failed
  fi
  printf '%s\n' "$unit_status" > "$out/unit.status"

  print_report

  [ "$unit_status" = passed ] && [ "$ui_status" = passed ] || exit 1
}

# The same table in the log and the job summary: the log is what `gh run view --log` can read later.
print_report() {
  report=$(
    printf '\n### Test processes\n\n'
    printf '| Process | Source devices / workers | Result | Start offset | Wall time |\n'
    printf '| --- | --- | --- | ---: | ---: |\n'
    for process in $processes; do
      parse_process "$process"
      workers=1
      if [ "$name" = ui ]; then workers=$ui_workers; fi
      printf '| %s | 1 / %s | %s | %s | %s |\n' \
        "$name" "$workers" "$result" "$(elapsed "$offset")" "$(elapsed "$wall")"
    done
    if [ "$min_free" -le 100 ]; then
      memory="$min_free % free at $(elapsed "$min_free_at")"
    else
      memory="free percentage unavailable"
    fi
    printf '\nPeak memory: %s, swap %s; %s\n' "$memory" "$max_swap" "$(cpu_memory)"
    printf 'Disk: %s GB free at the start, %s GB at the lowest (%s)\n' \
      "$disk_start" "$disk_min" "$(elapsed "$disk_min_at")"
  )
  printf '%s\n' "$report" | sed 's/^/ci-test: /'
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    printf '%s\n' "$report" >> "$GITHUB_STEP_SUMMARY"
  fi
}

for count in "$unit_shards" "$ui_workers"; do
  case "$count" in
    0*|*[!0-9]*) fail "UNIT_SHARDS and UI_WORKERS must be positive integers" ;;
  esac
done
case "$ui_mode" in
  clones|shards) ;;
  *) fail "UI_MODE must be clones or shards" ;;
esac
case "$ui_start" in
  with-unit|after-unit) ;;
  *) fail "UI_START must be with-unit or after-unit" ;;
esac
case "$only" in
  '') ;;
  unit-*)
    k=${only#unit-}
    case "$k" in ''|0*|*[!0-9]*) fail "CI_ONLY must be unit-<k> or ui-<k>" ;; esac
    [ "$k" -le "$unit_shards" ] || fail "CI_ONLY=$only, but UNIT_SHARDS is $unit_shards" ;;
  ui-*)
    k=${only#ui-}
    case "$k" in ''|0*|*[!0-9]*) fail "CI_ONLY must be unit-<k> or ui-<k>" ;; esac
    [ "$ui_mode" = shards ] || fail "CI_ONLY=$only needs UI_MODE=shards"
    [ "$k" -le "$ui_workers" ] || fail "CI_ONLY=$only, but UI_WORKERS is $ui_workers" ;;
  *) fail "CI_ONLY must be unit-<k> or ui-<k>" ;;
esac

case "${1:-}" in
  devices) devices ;;
  run) run_tests ;;
  *) fail "usage: sh scripts/ci-test.sh devices|run" ;;
esac
