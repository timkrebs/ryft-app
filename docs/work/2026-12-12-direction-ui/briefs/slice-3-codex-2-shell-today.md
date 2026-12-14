# Slice 3 · Codex task 2: the app shell, Today and Quick Add

Read `briefs/slice-3-common.md` first (it points you to `slice-2-common.md`). Then `plan.md` → "Slice 3 · Tabs",
`handover.md` §0, §3–§5, and `decisions.md` D-L6, D-L7, D-L14, D-L21, D-L22, D-L27, D-L29, D-A7, D-A9.

Frames (read the `.tsx`, `.md` and look at the `.png` of each):
- Today `figma/frames/116-494.*`, German `148-1649.*`
- Quick Add `125-483.*`, German `148-2092.*`
(The German frames are for the copy and the fit; the layout is the English frame's.)

## Build

1. **Fixtures** `Ryft/Direction/Mock/DirectionDeviceFixtures.swift` (or one file per tab): every number, time, date and
   series Today and Quick Add draw, taken from the frames, in typed values (no strings with numbers baked in). The
   `device` scenario selects them. Frozen day: the frame's date; no `Date()` anywhere.
2. **The app shell** `Ryft/Direction/Screens/DirectionAppShell.swift`: the four tabs with slice 2's `DirectionTabBar`
   (glass, the four active states) and its Volt Quick Add button, at the frame's position over the content. Tab
   switching holds each tab's scroll position. Quick Add opens as a **system sheet** over any tab, with the
   `Direction/Sheet` look and the drawn height (a `.presentationDetents([.height(…)])` from the frame), and ends in
   `.directionPresented()`. Train, Fuel and Health are placeholders in this task (an empty `DirectionTheme` ground,
   no text); task 3 builds them.
3. **Today** `Ryft/Direction/Screens/Today/`: exactly frame `116:494`, top to bottom, at 393 × 852 with the device safe
   area (59 / 34). Header with the wordmark `Shape` (D-A7) and the avatar; everything the frame draws, with slice 2's
   components. Deltas and states follow D-L6 (Carbon with a 6 pt dot). The avatar and every card are **inert** in this
   slice (Profile is slice 5, details slice 4), with 44 pt hit areas.
   - Under the status bar the frame shows `cloud`. If the capture shows `#F3F3F5` there (D-L27), use
     `.scrollEdgeEffectStyle(.hard, for: .top)` behind `if #available(iOS 26, *)`, or whatever makes the band `cloud`;
     say what you chose.
4. **Quick Add** `Ryft/Direction/Screens/QuickAdd/`: exactly frame `125:483` (the sheet content and its header with
   close). Close dismisses. The six actions and the Plus free-text field are inert (their targets are slice 4 and 5);
   list them.
5. **Root** (`Ryft/Direction/Root/DirectionRoot.swift`): the prototype root now shows the app shell on Today in the
   scenario the store holds (`device` by default). Onboarding comes in slice 6: until then `start = onboarding` also
   opens the app (say so in a Debug note in `Controls/`). Scenarios other than `device` show `device`'s content for now.
6. **Controls sheet** (`Ryft/Direction/Controls/DirectionControlsSheet.swift`): add a row "Specimen" that pushes or
   presents `DirectionSpecimen` (Debug text, verbatim, as the other rows). Keep scenario, start, typeface, "Reset the
   prototype" and "Open the current app" as they are.
7. **Captures** (`RyftTests/Direction/DirectionScreenshotTests.swift` and whatever it drives): add the screens
   `today` and `quick-add` (Quick Add presented over Today, as the frame draws it), in English and German, Inter, at
   393 × 852 at 3x; `today` also at AX3. Follow the existing naming (`<screen>-<lang>-<size>.png`) so
   `scripts/direction-compare.py` pairs `today-en-default.png` with `figma/frames/116-494.png`, `today-de-default.png`
   with `148-1649.png`, and Quick Add with `125-483.png` / `148-2092.png`. If the compare script needs a screen → node
   map, add it there.
8. **Tests**: a hosted or pure test that the shell has four tabs and Quick Add opens over each; that the root shows the
   shell (not the specimen) by default; and that the specimen row exists in the controls. Update any test that pinned
   the specimen as the root (trap 7).
9. **Previews**: Today, Quick Add and the shell, light, fixture data.

## Report
As `slice-2-common.md` → Report, plus: the sheet height you read and used, the frame values you could not take from the
read, every inert control, every new string key, and what Today's German frame needed (truncation, wrapping).
