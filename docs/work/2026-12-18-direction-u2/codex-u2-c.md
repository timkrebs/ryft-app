# U2-C: Direction Add activity sheet and sport picker

Read `docs/work/2026-12-18-direction-u2/codex-common.md` first and follow it. U2-D (the confirm sheet and three
dialogs) is already in the tree, uncommitted; don't change it.

## Frames
- `Add activity` 253:3094 — sheet: × close, title, Sport row (icon tile, sport name, chevron), card Start / End /
  Duration, Distance (optional) field, Perceived effort (optional) 1–10 bar picker with "7 of 10", Notes, Save.
- `Add activity · Strength` 253:3208 (with `Strength hint` 253:3275) — the Train suggestion: "Log in Train" and
  "Add here anyway".
- `Add activity · Change sport` 253:3281 — pushed picker: back, "Sport", filter chips, Recent section with a check on
  the current sport, sections by family, floating search field at the bottom.
- `Add activity · Change sport · No results` 253:3429.
- `Add activity · Invalid time` 255:3148 — a dot + sentence under the times card, Save disabled.
- `Add activity · Too fast` 255:3230 — dot + sentence under Distance, Save still enabled.
- `Add activity · Measured` 255:3312 — lock line under Sport, times and distance read-only.

## Build
1. `Ryft/Direction/Screens/Activity/` (or the folder the Direction screens use for this): the sheet and the picker as
   plain-input views with closures. All rules stay in `Ryft/Features/Activities/AddActivityModel.swift` as it is
   (`issues`, `message(_:)`, `isTooFast`, `measured`, `sportLocked`, `showsDistance`, `suggestsTrain`,
   `addsStrengthHere`, `sports`, `recents`, `earliest`, `canSave`, `save()`), and `SportPicker.swift` /
   `AddActivitySheet.swift` show which strings, pickers (date/time ranges: `earliest` … `now`), distance input
   (`ActivityFormat`), effort and notes limits they use. Read both fully and keep every behaviour: what Save does,
   what "Log in Train" does, what happens when the save fails (the input stays; the existing message), the edit title
   and edit locks, the sport family limit for recorded activities, search in the picker.
2. A live adapter in `Ryft/DirectionLive/` maps `AddActivityModel` to the view. In `DirectionLiveRoot.swift`
   `.sheet(item: $activity)` presents the Direction sheet instead of `AddActivitySheet`, with `presentedRoot()`.
   Every other caller of `AddActivitySheet` (flag-off) stays as it is.
3. Strings: reuse the existing localized strings for the same meaning; the frame's wording where it differs. The
   Invalid-time and Too-fast sentences come from `AddActivityModel.message(_:)` and the existing too-fast string.
4. Sweep: move "DirectionLiveShell log activity" and "AddActivitySheet: Change sport" to Direction (your view types).
   Update the `previewViews` / `sharedPresenters` lists in the sweep test only as far as the change requires.

## Tests
- A test per state: default, Strength suggestion (Add here anyway reveals the form; Log in Train calls its closure),
  Invalid time (end before start and end in the future: sentence shown, Save disabled), Too fast (sentence shown, Save
  enabled), Measured (times/distance not editable, lock line), Change sport (choice returns to the sheet and the Recent
  check moves), No results.
- Failure path: a save that returns false keeps every field and shows the existing failure message; a double tap on
  Save writes once.
- Account switch: the Save closure checks the account binding like the code around it.
- AX5 German: the sheet (default, and Too fast), the picker; no label the frame shows in full truncates or breaks
  mid-word.
- A UI test (RyftUITests, demo mode, flag on — see `RyftUITests/DirectionWorkoutAddExercisesUITests.swift` for how
  U1 launches) that walks Quick Add → Add activity → Change sport → pick → back, sets the end before the start and sees
  Save disabled.
