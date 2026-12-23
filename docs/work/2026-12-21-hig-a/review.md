# HIG-A review (21 Dec)

Reviewers: code-reviewer (Claude), Codex adversarial review (read-only), lead. Unit run 1 on a fresh simulator.

## Lead decisions before review
- **A16.** Codex darkened the whole `inactive` token (#C9C9CF → #888890). It is also used for tracks, bars, the toggle's
  off track, the body outline, dial ticks and page dots, so it stays #C9C9CF. Navigation chevrons use the new alias
  `DirectionColor.chevron` = `muted` (#6C6C73, 5.21:1 on pure, 4.66:1 on cloud), an existing Figma variable. The
  skeleton's disabled pager arrow stays `inactive`.
- **Bug 2 cache.** It is keyed by `AccountBinding` (account, demo, change count) and cleared when the owner changes;
  test `displayCacheIsKeyedByAccountAndClearedOnChange`. (The shell's `.id(owner)` already recreated it; the key no
  longer relies on that.)

## Blocking (fix round 1)
| # | Finding | Source | Fix |
|---|---|---|---|
| B1 | A12: escape sits on the cover header only; VoiceOver focus on a body control can't close the cover | both | Escape on the cover root (the presenting modifier / cover surface), hosted test from a content element |
| B2 | Bug 1: Train rows now present legacy `WorkoutDetailView` / `SessionDetailView` / `ActivityDetailView` (dark Nocturne, `Theme.background`) inside Direction, which main never does; the Strength activity's "Log this in Train" bypasses the Train flag; Train's own cover bypasses the shell's single cover | both | A row opens only a Direction destination (its own effort); a row without one is not a button and has no chevron. Presentation through the shell's existing cover path |
| B3 | Bug 2: "newest computedAt wins forever" masks an authoritative correction with an older `computed_at` and the unscored reset (`0001-01-01`); history now ends yesterday, so today goes missing when the day detail fails, and `.ifStale` never short-circuits; equal timestamps keep a stale load band | Codex | See the brief to Codex |
| B4 | `DarkOnlyTests.infoPlistForcesDark` fails after A6 | unit run | Expect Light; assert the flag-off path forces dark itself |
| B5 | `DirectionHigATests.baselineEditorsKeepUnitsAndValidateHours` fails (DirectionHigATests.swift:148) | unit run | Fix the cause, not the expectation |

## Should fix (same round)
- Sleep: the new total is labelled "Time in bed" but is the staged sum (478 vs served `in_bed_min` 492 in API.md's
  example); unstaged nights with awake minutes show 100 % awake.
- A2: Bedtime & wake goes blank after the last reminder/alarm is turned off.
- A2: Garmin/Suunto advertise "Direct connection available" when it isn't; the next screen has no primary action.
- A15: Finish and the summary transition still use 280 ms.
- A16: `DirectionSportPicker` unselected chevron still on `inactive`.
- A4: Training load's "Edit" text has a 44 pt target and no action; the Muscle groups skeleton still draws the sort icon.
- Tests that don't prove their claim: bug 3, A4, A12 are source-substring checks; Train identity tests seed one workout
  per row by hand; hosted tests assert absence of identifiers that no longer exist (`wear.connect.comingSoon`,
  `direction.quick.activity.comingSoon`).
- Orphaned `"Minutes"` key in `Ryft/Resources/Localizable.xcstrings` (its only `Text` was removed).
- Duration picker: VoiceOver reads a bare "h".

## Round 1 outcome (Codex fix round, lead re-check)
- B1: escape on the cover roots. B2: rows open only their own effort through the shell's cover (`presentCover(.effort)`
  with the row id); rows without a Direction destination are plain rows without a chevron; no legacy view in Direction.
- B3: history reads through today again; the cache is an in-flight bridge only (`loading`), never against the unscored
  sentinel, cleared on `end`/`finish`, still keyed by `AccountBinding`. No Repository or Sync change.
- B4, B5 and the should-fix list as in Codex's table (tests named there).
- Lead glue: `DirectionProfileEditor.durationPart` didn't typecheck (`Set<Duration.UnitsFormatStyle.Unit>`); the
  Reduce Motion scan's allowlist gets the three `DirectionMotion.workoutChange` calls (nil under Reduce Motion).
- The `Minutes` removal from `Localizable.xcstrings` is the key alone (10 lines), no re-serialisation.

## Round 2 (22 Dec, lead)
- B1 again: escape on the cover root alone isn't reached from inside a ScrollView. Shared modifier
  `directionEscape` (`.accessibilityElement(children: .contain)` + escape) on every cover root and on its scroll content
  (13 covers, Codex). The hosted helper `escape()` now walks SwiftUI nodes' containers and superviews as VoiceOver does.
  Tests: escape from the effort scale, a muscle row, a notification row, Plus, the Journal and Add Sleep's Save.
- Tracker page: `hasOffer` (flag on, provider accepting) picks the direct page; offline, withdrawn consent or an
  existing link only disable its button (`connectionChecksFlagAndConsentAgainBeforeConfirm` was red).
- Tests: Quick Add's no-"Coming soon" check looks at the front screen only (the Fuel tab under the sheet keeps it);
  the Bedtime opt-out test waits for the row to go; Reduce Motion allowlist +1 (Finish sheet, both arms nil);
  `#Preview` for `DirectionEscape.swift`.
- AX5: the duration editor stacked hours over minutes (the minutes menu wrapped and clipped at AX5 in German).

## Fix-only Codex review (22 Dec)
B1, B2, B4, B5 fixed. B3 had one wrong number left: an older detail written after a corrected range keeps the corrected
score but its own `strain.steps` (ReadModelWrite.apply), and Train fell back to them. Train now takes steps from the
shown score only; test `staleStrainStepsNeverStandInForTheShownScore`. Residuals (not blocking): an existing effort
model stays editable after switching to "Just my iPhone"; a slow first discovery shows the Apple Health page before a
direct offer arrives.

## Follow-ups (not this PR)
- AX5 (seen in the captures, rows not touched by this change): Profile's "Mitteilungen" breaks mid-word beside "Aus";
  the avatar initials overflow their circle.
- The capture builds `DirectionLiveSleep` without a locale, so its German shot says "Last night" (the catalog has
  "Letzte Nacht"; the app uses the process language).
- Dead metrics `focusChevronInset`, `pagerLeading`/`pagerTrailing`; orphan keys in `scripts/direction-strings-extra.json`
  (`live_garmin`, `next_day`, `previous_day`, `sort_muscles`, `stage_total_duration`); `DirectionPrimaryButton.comingSoon`
  (dead before this change).
- One blank frame for `case nil` in `DirectionTrain` / `DirectionLiveCheckIn`.

## Verified without finding
A1, A3, A5, A6 (plist Light, flag-off path forces dark via `RyftDesign.colorScheme(false)`), A10, A11 (source; device
pending), A19, bug 3 (behaviour), bug 4 arithmetic, bug 6; Direction purity; 44 pt targets; strings EN + DE.
