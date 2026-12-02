#!/bin/sh
set -eu

# Avrea's compilation cache stays off (docs/CI.md → Runners).
unset XCODE_XCCONFIG_FILE

unit_shards=${UNIT_SHARDS:-1}
ui_workers=${UI_WORKERS:-1}
ui_mode=${UI_MODE:-clones}
dry_run=${CI_TEST_DRY_RUN:-0}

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

boot_device() {
  # A reused local simulator may already be booted. Check readiness in either case.
  run_command xcrun simctl boot "$1" || true
  run_command xcrun simctl bootstatus "$1" -b
}

create_shard_device() {
  if [ "$dry_run" = 1 ]; then
    print_command env "CI_SIM_NAME=$main_name $1" sh scripts/ci-simulator.sh
    shard_device="dry-$1"
  else
    destination=$(CI_SIM_NAME="$main_name $1" sh scripts/ci-simulator.sh)
    shard_device=${destination##*id=}
  fi
}

devices() {
  printf 'ci-test: %s\n' "$(cpu_memory)"
  if [ -n "${GITHUB_RUN_ID:-}" ]; then
    main_name="RYFT CI $GITHUB_RUN_ID-${GITHUB_RUN_ATTEMPT:-1}"
  else
    main_name="RYFT CI local"
  fi
  main_name=${CI_SIM_NAME:-$main_name}

  if [ "$dry_run" = 1 ]; then
    print_command sh scripts/ci-simulator.sh
    main_device=dry-main
  else
    destination=$(sh scripts/ci-simulator.sh)
    main_device=${destination##*id=}
  fi
  unit_devices=$main_device
  ui_devices=
  boot_devices=$main_device
  shutdown_devices=
  if [ "${FULL:-false}" != true ]; then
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
    run_command xcrun simctl shutdown "$udid"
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
  printf '%d:%02d' "$(($1 / 60))" "$(($1 % 60))"
}

cancel_tests() {
  trap '' INT TERM
  # Only the processes this script started belong to this step (never pkill: other jobs and agents share the Mac).
  pids=
  for process in $processes; do
    pid=$(printf '%s' "$process" | cut -d: -f2)
    [ "$pid" -ne 0 ] 2>/dev/null && pids="$pids $pid"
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
  for log in build/logs/*.log; do
    [ -f "$log" ] || continue
    printf '::group::%s (cancelled, last 200 lines)\n' "$(basename "$log" .log)"
    tail -n 200 "$log"
    printf '\n::endgroup::\n'
  done
  exit "$1"
}

launch() {
  name=$1
  shift
  log="build/logs/$name.log"
  offset=$(($(date +%s) - started_at))
  if [ "$dry_run" = 1 ]; then
    print_command "$@"
    : > "$log"
    pid=0
  else
    "$@" > "$log" 2>&1 &
    pid=$!
  fi
  processes="$processes $name:$pid:$offset"
}

launch_unit() {
  shard=$1
  udid=$2
  bundle="build/Unit-$shard.xcresult"
  if [ "$unit_shards" -eq 1 ]; then bundle=build/Unit.xcresult; fi
  set -- xcodebuild test-without-building -xctestrun "$unit_plan" -destination "platform=iOS Simulator,id=$udid" \
    -derivedDataPath "build/DD-unit-$shard" -collect-test-diagnostics never \
    -parallel-testing-worker-count 1 -resultBundlePath "$bundle"
  while IFS= read -r arg; do
    set -- "$@" "$arg"
  done < "build/shards/unit-$shard.args"
  launch "unit-$shard" "$@"
}

launch_ui() {
  set -- xcodebuild test-without-building -xctestrun "$ui_plan" -destination "platform=iOS Simulator,id=$UI_DEVICE" \
    -derivedDataPath build/DD-ui -collect-test-diagnostics never -resultBundlePath build/UISmoke.xcresult
  if [ "$ui_workers" -gt 1 ]; then
    set -- "$@" -parallel-testing-enabled YES -parallel-testing-worker-count "$ui_workers"
  fi
  launch ui "$@"
}

launch_ui_shard() {
  shard=$1
  udid=$2
  set -- xcodebuild test-without-building -xctestrun "$ui_plan" -destination "id=$udid" \
    -derivedDataPath "build/DD-ui-$shard" -collect-test-diagnostics never \
    -parallel-testing-enabled NO -resultBundlePath "build/UISmoke-$shard.xcresult"
  while IFS= read -r arg; do
    set -- "$@" "$arg"
  done < "build/shards/ui-$shard.args"
  launch "ui-$shard" "$@"
}

sample_memory() {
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

merge_units() {
  if [ "$dry_run" = 1 ]; then
    set --
    shard=1
    while [ "$shard" -le "$unit_shards" ]; do
      set -- "$@" "build/Unit-$shard.xcresult"
      shard=$((shard + 1))
    done
  else
    set -- build/Unit-*.xcresult
  fi
  run_command xcrun xcresulttool merge --output-path build/Unit.xcresult "$@"
}

run_tests() {
  products=${CI_TEST_PRODUCTS:-build/DerivedData/Build/Products}
  unit_plan=$(find_xctestrun Unit)
  ui_plan=$(find_xctestrun UISmoke)
  if [ "$ui_mode" = shards ]; then
    set -- ${UI_DEVICES:-}
    [ "$#" -eq "$ui_workers" ] || fail "expected $ui_workers UDIDs in UI_DEVICES, got $#"
  else
    [ -n "${UI_DEVICE:-}" ] || fail "UI_DEVICE is missing"
  fi
  set -- ${UNIT_DEVICES:-}
  [ "$#" -eq "$unit_shards" ] || fail "expected $unit_shards UDIDs in UNIT_DEVICES, got $#"

  if [ "$dry_run" != 1 ]; then
    rm -rf build/Unit.xcresult build/Unit-*.xcresult build/UISmoke.xcresult build/UISmoke-*.xcresult \
      build/DD-* build/unit.status
  fi
  mkdir -p build/logs
  python3 scripts/ci-shards.py --weights scripts/ci-shard-weights.json --shards "$unit_shards" --out build/shards
  if [ "$ui_mode" = shards ]; then
    python3 scripts/ci-shards.py --ui-plan TestPlans/UISmoke.xctestplan --ui-shards "$ui_workers" --out build/shards
  fi

  trap 'cancel_tests 130' INT
  trap 'cancel_tests 143' TERM
  processes=
  started_at=$(date +%s)
  shard=1
  for udid do
    launch_unit "$shard" "$udid"
    shard=$((shard + 1))
  done
  if [ "$ui_mode" = shards ]; then
    shard=1
    for udid in $UI_DEVICES; do
      launch_ui_shard "$shard" "$udid"
      shard=$((shard + 1))
    done
  else
    launch_ui
  fi

  unit_status=passed
  ui_status=passed
  min_free=101
  min_free_at=0
  max_swap_bytes=-1
  max_swap=unavailable
  # Keep launch order for the final log groups, even when jobs finish out of order.
  while :; do
    now=$(($(date +%s) - started_at))
    sample_memory "$now"
    pending=false
    updated=
    for process in $processes; do
      IFS=: read -r name pid offset result wall <<EOF
$process
EOF
      if [ -z "$result" ]; then
        # kill -0 also succeeds for an exited child the shell hasn't reaped yet (a zombie): ask ps for its state too.
        if [ "$pid" -ne 0 ] && kill -0 "$pid" 2>/dev/null \
          && ! ps -o stat= -p "$pid" 2>/dev/null | grep -q Z; then
          pending=true
        else
          wall=$((now - offset))
          if [ "$pid" -eq 0 ] || wait "$pid"; then
            result=passed
            printf 'ci-test: %s passed after %s\n' "$name" "$(elapsed "$wall")"
          else
            status=$?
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
    [ "$pending" = true ] || break
    sleep 5
  done

  for process in $processes; do
    IFS=: read -r name pid offset result wall <<EOF
$process
EOF
    printf '::group::%s — %s, %s\n' "$name" "$result" "$(elapsed "$wall")"
    cat "build/logs/$name.log"
    printf '\n::endgroup::\n'
  done
  if [ "$unit_shards" -gt 1 ] && ! merge_units; then
    printf '::error::ci-test: could not merge unit result bundles\n'
    unit_status=failed
  fi
  printf '%s\n' "$unit_status" > build/unit.status

  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      printf '\n### Test processes\n\n'
      printf '| Process | Source devices / workers | Result | Start offset | Wall time |\n'
      printf '| --- | --- | --- | ---: | ---: |\n'
      for process in $processes; do
        IFS=: read -r name pid offset result wall <<EOF
$process
EOF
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
    } >> "$GITHUB_STEP_SUMMARY"
  fi

  [ "$unit_status" = passed ] && [ "$ui_status" = passed ] || exit 1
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

case "${1:-}" in
  devices) devices ;;
  run) run_tests ;;
  *) fail "usage: sh scripts/ci-test.sh devices|run" ;;
esac
