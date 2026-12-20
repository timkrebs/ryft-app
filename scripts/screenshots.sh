#!/bin/sh
# Builds the app, runs it in the simulator with mock data and captures one
# screenshot per tab (dark; the app is dark-only) into docs/screenshots/. Screens demo mode
# never reaches (the onboarding steps, Profile → Sign-in methods) are opened
# directly with the Debug launch argument `-RyftScreen` (RyftApp → DebugScreen).
#
#   scripts/screenshots.sh ["iPhone 17 Pro"] [tab, screen or scenario ...]
#   screens: notifications invite consent aboutYou aboutYouSaved accountHint signInMethods syncDetails baselineSleepNeed sleepNeed bedtime tonight
#            report-problem report-problem-details report-problem-sent report-problem-queued report-problem-rate-limited
#            report-problem-included
#            refresh-details-send
#   scenarios (Today in one in-between state, `-RyftScenario`): import pending calibrating watch
#     waitingForSleep pendingNoPrevious recalculating recalculatingYesterday needsVitals needsVitalsBaselines
#     (Today's rows, ui.md §1.6); nightGap scoringSlow (the night hint and "Taking longer than usual")
#     blockedHRV blockedNoNight blockedOura learningHRV (honest calibration: N1, N2, N1 both signals, S2; design.md §7 rev. 2)
#     learningRestingHR learningRestingHRScored blockedEarly (F3: S1 counting resting HR, S2 with it, N1 early)
#   debug screens of the Ryft light system (ADR 0031): ryft-light ryft-light-type feature-flags
# These screenshot fixtures use US English text and the 12-hour clock.
#
# RYFT_DESIGN=ryft: the Figma comparison mode (ADR 0031 §8). `-RyftFlags app.design_ryft,app.structure_v2` for each
# launch (never saved), German (`de_DE`, the frames' language), the 393 pt wide iPhone 16 by default, and a width check
# (1179 px at 3x) before a capture is kept; files end in `-ryft-de`. RYFT_FLAGS_OFF=app.structure_v2 adds
# `-RyftFlagsOff` (the old navigation).
set -eu
cd "$(dirname "$0")/.."

MODE=${RYFT_DESIGN:-nocturne}
case $MODE in
  nocturne) DEFAULT_DEVICE="iPhone 17 Pro" ;;
  ryft) DEFAULT_DEVICE="iPhone 16" ;;
  *) echo "RYFT_DESIGN must be nocturne or ryft, not $MODE" >&2; exit 2 ;;
esac
DEVICE=${1:-$DEFAULT_DEVICE}
shift 2>/dev/null || true
TABS=${*:-"today sleep strain insights profile"}
BUNDLE=dev.timkrebs.ryft
DD=build/DerivedData   # shared with make build / make strings
OUT=docs/screenshots

# Names can repeat across runtimes; pin the first available match by UDID.
UDID=$(xcrun simctl list devices available | grep -E "^ +$DEVICE \(" | head -1 \
  | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
[ -n "$UDID" ] || { echo "No simulator named $DEVICE" >&2; exit 1; }
DEVICE=$UDID

for c in Debug Release; do [ -f "Config/$c.xcconfig" ] || cp "Config/$c.xcconfig.example" "Config/$c.xcconfig"; done
xcodebuild -scheme Ryft -destination "platform=iOS Simulator,id=$DEVICE" \
  -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO build >/dev/null
APP="$DD/Build/Products/Debug-iphonesimulator/Ryft.app"

xcrun simctl boot "$DEVICE" 2>/dev/null || true
xcrun simctl bootstatus "$DEVICE" -b >/dev/null
# Clean status bar like the board (9:41, full battery).
xcrun simctl status_bar "$DEVICE" override --time "9:41" --batteryState charged --batteryLevel 100 \
  --cellularBars 4 --wifiBars 3 >/dev/null 2>&1 || true
xcrun simctl install "$DEVICE" "$APP"
mkdir -p "$OUT"

# The width of a PNG in pixels (its IHDR), without sips. macOS `od` ends with a blank line: only the 4-byte record counts.
png_width() {
  od -An -tu1 -j16 -N4 "$1" | awk 'NF == 4 { print $1 * 16777216 + $2 * 65536 + $3 * 256 + $4; exit }'
}

# The new navigation (`app.structure_v2`) unless RYFT_FLAGS_OFF turns it off for the capture.
structure_v2() {
  case ",${RYFT_FLAGS_OFF:-}," in *,app.structure_v2,*) return 1 ;; *) return 0 ;; esac
}

# Nocturne (ADR 0016): the files keep their `-dark` suffix so existing links still resolve.
for tab in $TABS; do
  xcrun simctl terminate "$DEVICE" "$BUNDLE" 2>/dev/null || true
  case $tab in
    notifications|invite|consent|aboutYou|aboutYouSaved|accountHint|signInMethods|syncDetails|baselineSleepNeed|sleepNeed|bedtime|tonight|report-problem*|refresh-details*|ryft-light|ryft-light-type|ryft-components|feature-flags) set -- -RyftScreen "$tab" ;;
    import|pending|calibrating|watch|waitingForSleep|pendingNoPrevious|recalculating|recalculatingYesterday|needsVitals|needsVitalsBaselines|nightGap|scoringSlow|blockedHRV|blockedNoNight|blockedOura|learningHRV|learningRestingHR|learningRestingHRScored|blockedEarly)
      set -- -RyftTab today -RyftScenario "$tab" ;;
    *) set -- -RyftTab "$tab" ;;
  esac
  if [ "$MODE" = ryft ]; then
    name="$tab-ryft-de"
    case $tab in
      # Profile is a sheet with the new tabs, a tab with the old ones; the diary isn't Demo data, so its fixture.
      profile) if structure_v2; then set -- -RyftTab today -RyftProfileSheet YES; fi ;;
      nutrition)
        # The fixture always shows Nutrition as a tab (the new navigation); with the old one, Profile is that tab.
        structure_v2 || { echo "nutrition: only with the new navigation (RYFT_FLAGS_OFF has app.structure_v2)" >&2; exit 2; }
        set -- -RyftScreen nutrition -RyftNutritionTab ;;
    esac
    # Without the first-run coach marks over Today: the frames show the screen itself.
    set -- "$@" -coachMarks.today.done YES
    set -- "$@" -RyftFlags app.design_ryft,app.structure_v2 -AppleLanguages '(de)' -AppleLocale de_DE
    [ -z "${RYFT_FLAGS_OFF:-}" ] || set -- "$@" -RyftFlagsOff "$RYFT_FLAGS_OFF"
  else
    name="$tab-dark"
    set -- "$@" -AppleLanguages '(en)' -AppleLocale en_US
  fi
  xcrun simctl launch "$DEVICE" "$BUNDLE" -RyftDirection 0 -demoMode YES "$@" -AppleICUForce12HourTime NO >/dev/null
  sleep "${SHOT_DELAY:-3}"
  # Into a temporary file first: a capture that fails the check leaves the previous image in place.
  xcrun simctl io "$DEVICE" screenshot --type=png "$OUT/.$name.tmp.png" >/dev/null 2>&1
  if [ "$MODE" = ryft ]; then
    # The Figma frames are 393 pt wide: anything else isn't comparable, so it isn't kept.
    width=$(png_width "$OUT/.$name.tmp.png")
    if [ "$width" != 1179 ]; then
      rm -f "$OUT/.$name.tmp.png"
      echo "$tab: the capture is $width px wide, not 1179 (393 pt at 3x); use an iPhone 16" >&2
      exit 1
    fi
  fi
  mv "$OUT/.$name.tmp.png" "$OUT/$name.png"
  echo "$OUT/$name.png"
done
