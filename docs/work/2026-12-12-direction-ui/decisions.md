# Decisions: the Direction prototype

Every open point the owner prompt asks us to decide is written down here, with the reason. D-A = head architect,
D-L = ios-lead, D-S = from the security-privacy review of `entry.md`. **Look first:** D-A0, D-L6, D-L9, D-L10, D-L12,
D-L14.

## Head architect (2026-12-12)

- **D-A0. The owner's change to the prompt's "Git" section.** Verbatim: "Wir pausieren alle aktuellen workloads und
  konzentrieren uns auf das redesign. Wir pushen nichts, du baust bitte die UI 1:1 nach damit wir es lokal auf meinem
  iPhone komplett testen können. Erst wenn auf meinem iPhone alles funktioniert werden wir pushen und es auf main
  übernehmen." (In English: "We are pausing all current workloads and focusing on the redesign. We push nothing; please
  rebuild the UI 1:1 so that we can test it fully on my iPhone, locally. Only when everything works on my iPhone will we
  push and take it to main.")
  - No push and no PR until the owner says so: no `git push` of any branch, no draft PR, no CI run. This overrides the
    prompt's "push when the slice passes" and its draft-PR rule.
  - Commit locally per slice. Bring `main` in with a merge commit, only from the local `origin/main` after `git fetch`.
  - The local gate replaces CI on every slice commit: `make lint`, `make style`, a build for testing with
    `RYFT_STRICT_WARNINGS=YES`, and the Unit test plan.
  - The device is the acceptance test. The head architect installs each finished slice on the owner's iPhone from the
    local commit, so every slice commit must build and run on a device in Debug.
- **D-A1. One lead session per slice.** The head architect queues the next slice when one returns. The owner prompt
  lives in this folder on the branch, so later briefs name only the slice.
- **D-A2. The worktree.** All work happens in `app/.worktrees/direction-ui`. The main checkout is never touched.
- **D-A3. Writers.** Codex (`codex-companion.mjs task --write --fresh`) or the ios-developer writes the code; the
  lead chooses per slice (D-L8).
  - A Codex diff is never committed before the gate passes.
  - Figma reads are done by whichever agent holds the Figma MCP (D-L2).
- **D-A4. Reviews.** Only the prompt's reviews: the code-reviewer and the ui-validator on every slice, and the
  security-privacy-reviewer on `entry.md` and on slice 1's seam tests. There is no Codex adversarial review, because
  the branch is never merged.
- **D-A5. Shared files.** No line in `CHANGELOG.md`, `docs/STATUS.md` or `docs/DECISIONS.md`. Status goes to
  `docs/status/2026-12-12-direction-ui.md`.

- **D-A6. The Figma vectors are saved (answers slice 0's Needs-you 1).**
  - The head architect downloaded the 78 SVG asset URLs of `figma/assets-batch-*.md` before they expired. He also
    outlined the wordmark from Unbounded (OFL 1.1) at weight 700 and 17 pt, kerned with HarfBuzz, at 56.08 × 21.08 pt
    with the line box of Figma's "leading normal".
  - Slice 1 copied his folder byte for byte with Codex (`cp -p`, then `cmp` on each file) to `figma/assets/`.
  - The folder held **82 files, not 81**: `index.md` and `Unbounded-OFL.txt`, `wordmark-ryft.svg`, the 78 node SVGs,
    and `urls.txt`, his download list. `urls.txt` repeats the asset URLs already in `figma/assets-batch-*.md`; it is kept,
    because the copy is byte for byte.
  - `wordmark-ryft.svg` starts with `<svg` and is 56.08 wide.
- **D-A7. Vectors become generated `Shape`s, not an asset catalog.**
  - The wordmark, the two body figures (`133-1129`, `133-1188`) and the glyphs outside `icons.json` go through the same
    generator as the icons, `scripts/direction-icons.py`.
  - They become template `Shape`s, or a filled path for the multi-colour body figures, and keep their viewBox.
  - So the prototype needs no asset catalog and no resource that Xcode's interface might have to add.
  - Charts and instruments stay drawn in code; their downloaded SVGs are references only.
  - This closes plan.md criterion 4 (the wordmark) in slice 1.
- **D-A8. The device runs the head architect's Debug build `c9e26e4e`, not TestFlight.**
  - Its SwiftData models are those of `3514b601`: the only change under `Persistence/` is a removed helper function.
  - So "Open the current app" opens the owner's existing store. There is no schema downgrade, which entry.md R3 feared.

- **D-A9. The Direction prototype uses variable Inter 4.** The static 18 pt optical cut makes small text narrower
  than the Figma runs. When Inter is selected in Debug, the prototype registers `DirectionInterVariable.ttf` for
  the process and uses the descriptor from that file. The weight follows the style and optical size follows the
  Dynamic Type point size, clamped to 14–32. The static cuts remain bundled for the app, and the prototype uses
  the existing 18 pt cuts if the variable font is unavailable. The variable font's license is bundled verbatim as
  `DirectionInter-OFL.txt` so both it and the app's `Inter-OFL.txt` have distinct bundle paths.
  - **Refined by D-L33:** optical size is fixed at 14, not the point size.

## Lead (slice 1, 2026-12-12)

- **D-L19. One file names `UserDefaults`.**
  - T4 allows `UserDefaults` in `DirectionDefaults.swift` only. So `DirectionSwitch.isOn` and `DirectionRoot` take a
    `DirectionDefaults` (a wrapper over a `UserDefaults`), not the `UserDefaults` that entry.md §2.2 wrote.
  - The launcher passes `.standard`, which now means `DirectionDefaults.standard`.
  - The closed key list is `direction.prototype` and `direction.onboarded`. Scenario, start and typeface are held in
    memory only, as plan criterion 7 says.
- **D-L20. Four writers in parallel.**
  - The ios-developer was split in two: A on Design, B on Entry.
  - Codex wrote the scripts and the generated Swift; the test-engineer wrote the tests.
  - Their contract is `slice-1-interfaces.md`.
  - Codex wrote where D-L8 named the ios-developer, because only Codex may run `python3` and the new `make direction-*`
    targets in this harness (D-A3).
- **D-L21. Glass, shadows and effects (writer A, refining D-L7).**
  - The tokens store Figma's values: background blur Glass 24, Sheet 30, and shadow blur. SwiftUI takes half of each,
    the same CSS convention as D-L7, so it renders blur radius 12 / 15 and shadow radius 14 / 18 / 9.
  - Opacities use the handover's round values (72 / 90 / 14 / 94 / 16 %). The export's 72.16 % and the like are 8-bit
    roundings of the same values.
  - The shadow is drawn only outside the shape, as CSS box-shadow is, so a translucent fill never darkens over its own
    shadow.
  - The 1 pt glass edge lies inside the shape.
  - `Direction/Float` takes the notification layer's exported values: pure 90 %, shadow y 6, blur 18, 10 %.
  - Two extra shadow tokens:
    - `DirectionShadow.searchPill`: y 8, blur 24, 12 %;
    - `DirectionShadow.segmentedActive`: y 1, blur 4, 10 %.
  - The active tab fill `#E9E9ED` waits for slice 2's tab-bar read.
  - Whether the blur matches Figma's is measured in slice 2, against the tab-bar and circle-button component
    screenshots. Slice 1 has no Figma reference with glass in it.
- **D-L22. Type scaling (writer A).**
  - Each style scales with the nearest `Font.TextStyle` by default size: Score and Title/Screen → largeTitle, Score/S
    and Title/Large → title, Title/Sheet → title2, Title/Section → title3, Headline → headline, Button → callout, 15
    and 14 pt → subheadline, 13 → footnote, 12 → caption, and 11, 10 and 9 → caption2.
  - Two sizes tie, and the larger style wins: 18 pt → headline (which is semibold), and 14 pt → subheadline.
  - Fixed line heights put the extra leading between lines and half of it above the first line and below the last,
    so every line box is 34, 22 or 18 pt. On iOS 26 and later, `.lineHeight(.exact(points:))` does it, as
    `Typography.swift` does.
  - 13 of the 31 Figma style names were not seen in a read (Body/M medium, Caption/strong, Micro, Tiny and others).
    They follow the pattern of the read names, and `DirectionTypeTests` marks them as inferred.
  - D-L16's width check (Title/Screen 32 and Score/XL 52 in the 18 pt faces) moves to slice 3, the first slice with a
    frame that sets them.
- **D-L23. The launch switch's edges (writer B).**
  - A `-RyftDirection` with a missing or unknown value decides nothing, and it is not counted as a harness argument.
  - `-Direction…` values must match exactly (`inter`, not `Inter`). The first occurrence of an argument wins.
  - The shake responder takes first responder only while no `UIKeyInput` view in its window holds it. So a text field
    later keeps its keyboard, and a shake while typing goes to the system's Undo.
  - The Debug notes, including the "started before unlock" note, live in `Controls/`. That is where T5 allows verbatim
    text.
  - Logger categories are `controls` and `root`, not the app's `launch`.
- **D-L24. Strings (Codex).**
  - Of the 527 keys, 60 became format strings and 18 have plural variations (`one`/`other` in both languages).
  - A count that decides the grammar is `%lld` with variations. A locale-formatted number, time, date or duration is
    `%@`, fed from a formatter. The decisions are data in `scripts/direction-strings-formats.json`, and the
    non-obvious ones are in `strings-formats.md`.
  - D-L18 is applied for 9 corrections, each key with the old and new German. `bedtime_within_35_min_on_5_of_7_nights`
    is a format key, so its correction lives in its German format.

    | Key | Old | New |
    |---|---|---|
    | `couldn_t_load_this_page` | Seite konnte nicht laden | Seite nicht geladen |
    | `recovery_is_ready` | Erholung ist da | Erholung bereit |
    | `none` | Keiner | Keine |
    | `continue_with_google` | Mit Google fortfahren | Mit Google anmelden |
    | `outdoor_ride` | Radfahrt draußen | Outdoor-Rad |
    | `outdoor_run` | Lauf draußen | Outdoor-Lauf |
    | `unlocks_everything_above` | Schaltet alles oben frei | Umfasst alles oben |
    | `bedtime_within_35_min_on_5_of_7_nights` | Bettzeit in 5 von 7 Nächten auf 35 min genau | Bettzeit in 5 von 7 Nächten ±35 min |
    | `nothing_logged_yet` | Noch nichts geloggt | Noch nichts erfasst |

  - `build_42_december_2026` ("Build 42 · Dez. 2026") is a format, `Build %1$@ · %2$@`. Its month comes from a date
    formatter with the abbreviated German month, so the correction needs no override.
  - Codex also applied row 20 (`english` → "English"), because it keeps the length. The lead reverted it: D-L18 holds
    rows 14 and 20 until they are checked in Figma and on a German device. The 18 corrections that lengthen a string
    wait for their screens' German captures.
- **D-L25. Vectors (Codex).**
  - All 61 icons are stroked, and none has a filled element.
  - The body figures keep the SVG's silhouette mask as a clip to its filled path, and the per-group opacity by
    compositing each group.
  - Two fills are not tokens: `#D6D6DC` and `#E7E7EC`. They stay literal in `Design/Generated/` and are compared in
    slice 4.
  - Duplicate glyph nodes in other frames share one drawing.
- **D-L26. Captures (Codex).**
  - The capture simulator is an iPhone 15 Pro (1179 × 2556). It is the newest installed Pro type with that screen: the
    iPhone 17 Pro and 18 Pro simulators on this Mac are broken or cannot be targeted by Xcode 27.2.
  - `direction-compare.py` leaves out 48 pt at the top (status bar) and 20 pt at the bottom (home indicator). Both
    are flags.

- **D-L27. Running the captures in this harness.**
  - `make direction-shots` can't run in a delegated session: the lead may not run new `make` targets, and Codex's
    sandbox can't reach CoreSimulator.
  - So the lead runs the script's steps by hand:
    1. Create a throwaway iPhone 15 Pro, and set its language with `simctl spawn … defaults write`.
    2. Run `xcodebuild test-without-building -xctestrun` with `RYFT_DIRECTION_SHOTS`, `RYFT_SHOT_LANG` and the test
       language written into the built `.xctestrun`. An environment prefix on the command is refused.
    3. Codex exports and compares from the `.xcresult`.
  - On the owner's Mac, `make direction-shots` does all of this in one step.
  - The capture host renders 8-bit sRGB under exactly the device's safe area (59 / 34 pt). `DirectionShotFormatTests`
    pins both.
  - **Open for slice 2/3:** on iOS 27.2 the rows under the status bar come out `#F3F3F5`, not `cloud`. That is probably
    the scroll view's top edge effect. The compare script leaves that band out. If a frame needs it exactly `cloud`,
    `.scrollEdgeEffectStyle(.hard, for: .top)` is the switch.
- **D-L28. The Unit plan's device type.**
  - On an iPhone 15 Pro simulator the full Unit plan ran 11,993 passed and 6 failed. The failures were
    `TodaySheetsRyftTests.fitsAndReaches`, `RyftNavigationTests.theKeyboardLeavesTheDockedBarAlone`,
    `NocturneGateSweepHostedTests.promptAnswersPinnedOrInline` and `ImportNocturneTests.targets`.
  - The first three fail alone on the iPhone 15 Pro, and all 26 tests of those suites pass on an iPhone 17 Pro with
    the same build. `ImportNocturneTests` passed when run alone.
  - None of these reads anything this branch changed. They are device-type dependent, class `toolchain`, not code.
  - The full plan runs on an iPhone 17 Pro from slice 2 on.

## Lead (slice 2, 2026-12-12)

- **D-L29. Prototype-only strings.** The owner's `strings.json` has no key for the circle buttons' VoiceOver labels
  (Back, Close, Share, …), for "Step n of 6", or for sample labels that Figma draws but doesn't bind (Protein, REM).
  Codex first used stand-ins ("Carbs" for Protein, "Not now" for Close), which misstate what the user reads (class 10).
  - Decision: `scripts/direction-strings-extra.json` holds the prototype's own keys, in the same shape. The generator
    merges it after `strings.json` and refuses a key that is in both files. `strings.json` stays as the owner exported
    it.
  - 16 keys were added, so the table now has 543. Each key is listed in the slice 2 report.
- **D-L30. Figma budget, slice 2.** Calls #179–#198 on 2026-12-12: one `create_session` and 19 component screenshots,
  read at 1x with no border. The sleep dial's PNG is 254 × 252, because its handle shadows reach 4 px to the right and
  2 px above the node. The other 12 screenshots are read under 2026-12-13's budget: list-row-two-lines, stage-row,
  macro-row, notification, ruler, trend, bars, week-day, sheet-header, empty-state, announcement-card and feature-row.
  Their components are built from the `get_design_context` reads and stay "reference unread" in `compare.md`.
- **D-L31. Component captures.**
  - `DirectionComponentCatalog` lays out each set's variants at their Figma positions, on Figma's ground.
  - `DirectionScreenshotTests` captures each set at its own size at 3x, in English, at the default size, in Inter.
  - `direction-compare.py --component` compares a capture with the Figma PNG. It has no status-bar band.
  - Components are compared in English only, because their text is fixture text; the screens of slices 3–9 carry the
    German check.
- **D-L32. The chip's hit area.** It measured 43.99999999999997 pt, a floating-point remainder of 44. Codex added one
  display pixel to the hit frame, so the 44 pt minimum holds without loosening the test; the drawn capsule stays 32.

## Lead (slice 3, 2026-12-12)

- **D-L33. Inter's optical size is fixed at 14 (refines D-A9).**
  - D-A9 as briefed set `opsz` to the point size, clamped to 14–32. The first slice 3 capture showed that this fixes
    small text but narrows large text against Figma: the ring's "82" went from 42 to 39 pt (Figma 42), the dial's "17"
    from 34 to 31 (Figma 34), and Today's title from 90 to 84 (Figma 90). The static 18 pt cut had matched those.
  - Codex measured 48 runs (glyph-path width with the style's tracking against Figma ink at 1x;
    `build/scratch/optical-fit/report.md`) under six models. Max / mean absolute error in pt:
    `opsz` = size 6.47 / 1.43; **`opsz` fixed 14: 3.62 / 1.07**; `opsz` 18: 4.24 / 1.69; static 18 pt cut: 4.22 / 1.69;
    `opsz` = min(size, 18): 4.04 / 1.18; min(size, 20): 4.23 / 1.22. An Inter 3.015 control fits best (1.60 / 0.86),
    but it is not the font the head architect staged.
  - Decision: `opsz` 14, the variable font's default instance, at every size; `wght` from the style. This is most
    likely what Figma does: it uses the default instance unless optical size is set by hand.
  - No Inter 4 model fits every run within 1 pt (e.g. "Option title" 16 pt is 83.4 against 86). The residuals stay
    "unexplained, accepted" in `compare.md`; Figma's ink measure includes more antialiased edge than Core Text's
    glyph bounds, so part of the gap is the measure.
  - For the head architect: if the residual matters, the Inter revision Figma renders with is the open question
    (3.x has no `opsz` axis and fits better).
- **D-L34. Quick Add stays a system sheet.** On iOS 26 and later, a system sheet at a custom height floats with 8 pt
  side and bottom insets and draws the system dim. The detent puts the sheet's top edge at y 290, as drawn. The insets,
  the dim and the material are system chrome, and `compare.md` records them as accepted. The owner prompt asks for the
  system sheet, so no custom overlay.
- **D-L35. The tab bar at accessibility sizes.** It stays one glass bar. The labels are capped at `.xxxLarge` and
  never break inside a word, and the bar takes two rows at most (German at AX3). The content's bottom inset follows
  the bar's measured height.
- **D-L36. Taps of slice 3** come from the tab reads (#212–#216): tab switches and Quick Add, and Quick Add's "Log meal"
  opens Fuel. The avatar (Profile, slice 5), the cards (detail pages, slice 4), Start workout and Add activity (Select
  activity, slice 4) and Add sleep (slice 7) stay inert until their slices. Quick Add's Dim and Close lead to Today in
  Figma; the prototype closes the sheet over the tab it opened from, as the owner prompt asks ("Quick Add as a sheet
  over any tab").

## Lead (slice 4, 2026-12-13)

- **D-L37. Three of the nine detail pages are covers, not pushes.** The brief says "each pushed from its card". The
  interaction reads of batch 8 (#218–#226) say otherwise for three of them, and the plan's rule is that the read wins.
  - Figma's `SLIDE_IN` (Recovery detail, Sleep detail, Train · Load, RYFT Age, Nutrition score, Nutrition · Quality,
    and Effort inside Select activity) is a push in the tab's own `NavigationStack(path:)`. The system back swipe works,
    and the drawn Back circle button pops. Train · Load's left button is named "Calendar" in Figma but goes back to
    Train with `SLIDE_IN RIGHT`, so it pops too.
  - Figma's `MOVE_IN TOP` on a full-height frame with a Close button (Muscle groups, Select activity, and Effort from
    Train's activity card) is a `.fullScreenCover`, which is what the frames draw: no sheet chrome, no dimmed page
    behind. Close dismisses; there is no back swipe there, as in the frame.
  - Effort's Close, Save and Skip lead to Train in Figma from both entry paths, so they dismiss the cover and select the
    Train tab at its root.
  - Quick Add's Start workout and Add activity dismiss the sheet first and present Select activity after the dismissal,
    so there is never a sheet and a cover at once.
  - The pushed pages show the tab bar, as drawn. A tab tap selects the tab; a tap on the current tab pops it to its root
    (Figma: "Hit Today" → Today).
- **D-L38. Every number follows the current locale.** The first RYFT Age capture showed German decimals in English, and
  the German Recovery and Sleep pages showed "14.2" as their German frames still draw it. The owner prompt's "Numbers
  and dates" rule wins over the German frames' sample values, so English shows "28.4" and German "28,4" and "14,2".
  - It also gives German percentages their locale's space ("82 %"), so the German tab captures of slice 3 changed
    there. Every German capture still fits.
- **D-L42. Today's dock glass after slice 4.** Slice 4 moved Today's glow into the page and keyed the dock's cutout on
  geometry, so a push and a back swipe no longer drop them. The dock's blurred backdrop now samples slightly different
  pixels (9,652 of the 1x pixels around the dock against slice 3 round 5). The layout is unchanged and the Focus card is
  white again. The difference is in the accepted glass class (D-L21).
- **D-L39. Effort labels.** The `Direction` table has a label and a line only for 7 ("Hard", the drawn value). At other
  values the page shows the number and "of 10" and no label, rather than an invented one. VoiceOver names the value at
  every step. Filled steps 8–10 take step 7's opacity, the last one the frame draws.
- **D-L40. The body figures' two greys stay literal.** `#D6D6DC` and `#E7E7EC` (D-L25) are the SVGs' own fills for the
  figure's outline and inactive groups, not tokens in the Figma collection. They stay in `Design/Generated/`, which the
  literal scan allows. The three state colours are the tokens Recovery `#24A567` (Fresh), Sleep `#7862E9`
  (Recovering) and Strain `#FF6334` (Loaded), read from `133:1231/1234/1237`, each at the group opacity of the SVG.
- **D-L41. Figma budget, slice 4.** Ten calls, #217–#226 on 2026-12-13: one `create_session` and nine
  `get_interaction_context` reads, one per detail frame. Together with #199–#216 that makes 28 calls today, which
  leaves about 172 for the slices after this one.

## Lead (slice 5, 2026-12-13)

- **D-L43. Profile is a full-screen cover, as the tap reads say.** All four avatars go to Profile with `MOVE_IN TOP`
  (#212–#215), and Profile is a full-height frame with a Close button and no sheet chrome. That is D-L37's cover case,
  so the owner prompt's "as a sheet" is met by the read, which wins (plan, Rules). Profile owns a
  `NavigationStack(path:)`; its 16 pages are pushed (`SLIDE_IN`, batch 9, #228–#246) and keep the back swipe.
  - Close goes to Today in Figma. The prototype dismisses the cover over the tab it opened from, as D-L36 did for Quick
    Add's Close, because the avatar sits on every tab.
  - RYFT Plus (`MOVE_IN TOP` from the Plus banner) is a second cover over Profile; Close, Continue and Restore purchases
    return to Profile, as read.
  - Advanced's Back reads `SLIDE_IN LEFT` to Devices and sync: a slip in the file. It pops, like every other Back.
  - Log out goes to 1 · Welcome. Onboarding is slice 6, so Log out is inert until then (README), and it never touches
    the real account.
- **D-L44. Profile and Profile · More are one scrolling page.** Profile · More (`134:1384`) has Profile's header, no
  Back button, and continues Profile's list (Data, Resources, Legal, Log out). Figma links the two with `SLIDE_IN`
  from the "General" heading and a "Hit More" strip, and back from the "Data" heading: a stand-in for scrolling in a
  fixed 852 pt frame. The prototype builds one scroll view under a pinned header. "General" and the More strip scroll
  to the Data section; "Data" scrolls back to the top (no animation with Reduce Motion). The `profile-more` capture is
  the page at the scroll position that puts the Data heading where `134:1384` draws it.
- **D-L45. One Legal text page for three rows.** Figma's "Hit Legal text" (`140:1562`) covers all three Legal rows,
  and the page itself says it stands for Privacy policy, Terms and Licences. All three rows open it.
- **D-L46. Profile settings live in memory, for the run.** One `@Observable` store, owned by the shell, holds every
  toggle, select row, segmented switch, the plan choice and the bedtime and wake times. It survives closing and
  reopening Profile, and "Reset the prototype" returns it to the frames' values. Rows that would change the system
  (Language, Units, the account, Apple Health) are drawn and hold their state; they never reach iOS settings, the
  account or HealthKit.
- **D-L47. The sleep dial snaps to 5 minutes.** Dragging a handle moves bedtime or wake in 5-minute steps; the
  duration is wake minus bedtime across midnight. Profile's "Bedtime and wake" value and the page's two rows follow the
  dial. This is the user's own entry, not a score.
- **D-L48. Profile's sync caption stays Carbon.** The ui-validator asked for Muted, as `134:1268` draws it. "Synced
  07:12" is a state, and D-L6 makes states Carbon with a dot; splitting the line into a Carbon state and a Muted source
  list would build a sentence from fragments. `compare.md` lists it under D-L6.
- **D-L49. Figma budget, slice 5.** Twenty calls, #227–#246 on 2026-12-13: one `create_session` and nineteen
  `get_interaction_context` reads, one per slice 5 frame (batch 9). With #199–#226 that makes 48 calls today, which
  leaves about 152 for the slices after this one. No frame was read twice.

## Lead (slice 6, 2026-12-13)

- **D-L50. The onboarding sequence is the batch 10 read; the branch picks the scenario.** The brief and the owner
  prompt say 7a → Today (`device`) and 7b → Today (`noDevice`). The tap reads (#248–#259) say 7b → 10 · Notifications
  → 11 · All set → Today, the same end as 7a. Both hold: the screens follow the read, and the branch taken sets the
  scenario that "Open Today" lands in (7a: `device`, 7b: `noDevice`). The No device Today (`139:1231`) is slice 7, so
  until then `noDevice` shows the shell as it renders that scenario today (the `device` fixtures, `DirectionDeviceFixtures`
  falls back), and the README lists it.
  - `SLIDE_IN` is a push in the onboarding's own `NavigationStack(path:)`, with the back swipe; Welcome is its root and
    has no Back. 11's `DISSOLVE` to Today swaps the root to the shell with an opacity transition, none with Reduce
    Motion.
- **D-L51. Back follows the path taken.** A static frame can name only one Back target: 10 · Notifications reads
  Back → 9, but after 7b the user came from 7b, and 8's Back → 7a is only reachable from 7a. Every Back and the swipe pop
  the stack, so they return to the screen the user actually saw. 9's "Connect another device" (→ 6) pops back to 6
  rather than pushing a second 6 onto the stack.
- **D-L52. First start, reset and Log out.**
  - "Open Today" is the user's action that writes `direction.onboarded = true` (the only new write); later launches
    open the app (the slice 1 rule). The scenario chosen by the branch lives in memory, like every control (D-L46).
  - "Reset the prototype" removes the key, and the root shows Welcome at once, with a fresh onboarding state.
  - "Start: Onboarding" in the controls shows Welcome at once, with a fresh onboarding state; "App" shows the tabs.
    Neither writes a key.
  - Profile → Log out reads → 1 · Welcome (#229, D-L43). Now that Welcome exists it is wired: it closes Profile and
    shows Welcome, in memory only. It never touches the real account and writes no key.
  - The owner's phone has run slices 2–5 and never stored `direction.onboarded`, so its first launch of slice 6 opens
    Welcome anyway; the device checklist still starts with "Reset the prototype", so the result doesn't depend on that.
- **D-L53. Onboarding choices live in memory, for the run.** Consent's two checkboxes, Goal's single choice and What do
  you wear's multiple choice hold their state in one `@Observable` onboarding state, starting at the frames' values;
  Back and forward keep it, and Reset or "Start: Onboarding" returns it to the frames'. The choices don't feed Profile
  (its pages draw their own values) and change no button: the frames draw no disabled Continue, so none is invented.
  About you's four fields are drawn values with no editor in the file (no keyboard, no picker), so they are inert, as
  Body and baselines' are (README). No text field exists in the twelve frames.
- **D-L54. Stand-ins, never the system.** 8 · Apple Health is the frame's drawing of the Health sheet; its Turn On All
  and toggles are part of the drawing and inert. "Turn on notifications" asks iOS for nothing. "Continue to Garmin
  Connect" opens nothing. Sign in with Apple and Continue with Google are replicas (D-L9) that advance to Consent and
  touch no account. "Read the privacy policy", the Terms and Privacy Policy line and the Welcome page dots have no read
  tap and are inert.
- **D-L55. Figma budget, slice 6.** Thirteen calls, #247–#259 on 2026-12-13: one `create_session` and twelve
  `get_interaction_context` reads, one per onboarding frame (batch 10). With #199–#246 that makes 61 calls today, which
  leaves about 139 for the slices after this one. No frame was read twice.
- **D-L56. Three device names get prototype keys (D-L29).** What do you wear (`132:898`) draws "Suunto", "Oura" and
  "Polar" as live text with no binding, so neither `strings.json` nor the table has them. They go into
  `scripts/direction-strings-extra.json` with the same English and German text (brand names aren't translated,
  handover §3). They are the frame's device list, not a comparison, so the "no other wearable brand as a comparison"
  rule doesn't apply; they are drawn as the owner accepted the frame.
- **D-L57. In this session the lead runs `xcodebuild` and `make lint`.** Codex's sandbox can't write the SwiftPM
  manifest cache (`~/Library/Caches/org.swift.swiftpm`, "Operation not permitted"), so its builds stop at package
  resolution and `check-auth-entry` gets empty build settings. Codex writes and runs `make style`; the lead runs the
  strict builds, `make lint` and the tests, and sends each failure back to Codex in the same task (D-A3).
- **D-L58. Two German corrections on onboarding (D-L18 rule).** Both follow the ui-validator's review of slice 6 and are
  applied only because the German captures still fit:
  - `by_continuing_you_agree_to_the_terms_and_the` (Account): „Mit „Weiter“ stimmst du …“ names a button the screen
    doesn't have (its buttons are „Mit Apple anmelden“ and „Mit Google anmelden“). New: „Mit der Anmeldung stimmst du
    den Bedingungen und der Datenschutzerklärung zu.“ (class 10).
  - `max_heart_rate_188_bpm_sleep_need_7h_45m` (About you): the German drops the unit of 188. New: „Max. Puls 188 bpm ·
    Schlafbedarf 7 h 45“, so the number keeps its unit as in English.
  - In German, the onboarding headings and subtitles take their natural height: a heading that needs one line fewer
    than in English doesn't leave an empty line behind it. English is unchanged.

## Slice 7 · No device

- The six outgoing tap reads are in `figma/frames/139-*.interactions.md` (calls #261–266). Both entry forms are full-height covers under D-L37. Their Save buttons target checked-in Today. Both Close buttons and Skip today target morning Today, including from a reopened entry or Quick Add over another journal.
- Morning Today’s own Today tab and Health’s Today tab both target checked-in Today. Selecting the no-device scenario in the debug controls starts its Today surface with a fresh navigation stack. Onboarding 7b still passes through Notifications and All set under D-L50.
- Entry selections live in the scenario store. Switching tabs or reopening an entry retains them. Reset restores the drawn selections. Readiness, its range, and all figures after Save come directly from the destination fixture.
- Bedtime and Wake in Add sleep are readouts. The frame mentions typing a time but supplies no interaction or editor. The existing dial takes the 260 pt diameter drawn in 139:1395 and retains its 30 pt stroke and 44 pt handle targets.

- **D-L59. Morning Readiness keeps the card padding (UV-a).** In 139:1258 the English explanation uses 334 pt of ink inside a 329 pt content area. Keep the 18 pt side insets and let the sentence wrap to two lines.

## Lead (slice 0, 2026-12-12)

- **D-L1. Inputs and setup.**
  - The four inputs had already been copied into the worktree by the session that was stopped earlier. Each copy is
    byte-identical to the owner's original: `git diff --no-index --quiet` exited 0 for all four.
  - The sha256 values could not be recomputed in this session, because `shasum` and `openssl` were refused. Byte
    identity with the originals proves the same thing.
  - `make config` and `make fonts` were refused, but their results were already present in the worktree:
    `Config/Debug.xcconfig`, `Config/Release.xcconfig` and the Satoshi fonts.
  - **Inter is bundled**, tracked and listed in `UIAppFonts`: `Inter_18pt-Regular`, `-Medium` and `-SemiBold`, plus
    `Inter_28pt-Medium` and `-SemiBold`.
- **D-L2. Figma goes through Codex.**
  - The lead's Figma MCP was refused ("permissions … not granted"), as on 2026-12-09. Codex holds the MCP and does
    every read, from the briefs in `briefs/codex-figma-*.md`.
  - Every call is logged in `figma/calls.md`.
  - Codex's sandbox has no network. Hosted screenshot and asset URLs therefore cannot be downloaded (call #8: `curl`
    exit 6, DNS). Screenshots are saved from the inline base64 of the same call instead, as on 2026-12-09.
- **D-L3. One read per component.** The Components page has no frame or section around its 25 standalone masters. The
  headings are loose text layers. So each of the 6 sets and 25 masters got its own `get_design_context` (#9–#39).
  - The page-level screenshot (#8) returned only a URL, which could not be downloaded.
  - The component screenshots (31 calls) are read in the slice 2 session, before the components are built.
- **D-L4. Read order is slice order.** Each German frame is read with its English frame's slice, because that slice
  compares both. Today's budget ends at about call #180 (owner prompt: about 200 a day; head architect: stop at about
  180).
- **D-L5. Screenshots are 1x.**
  - Every inline PNG so far is 409 × 868 px: the 393 × 852 frame at 1x, with an 8 pt border.
  - The owner prompt asks for 3x (`maxDimension` 2556). Batch 4 passed `maxDimension` 2556 explicitly. Figma itself
    reports `width` 409 and `original_width` 409 (call #87), so `maxDimension` only caps the size and never upscales.
    The Figma MCP renders frames at 1x, and no route through it gives 3x.
  - Decision: the Figma reference is 1x. `scripts/direction-compare.py` compares at 1 px = 1 pt:
    - it crops the 8 pt border;
    - it downsamples the 3x capture;
    - it checks exact colour on sampled flat fills, because antialiased edges and text differ between renderers;
    - it checks positions and sizes within 1 pt from detected element edges.
    Both of the owner's tolerances can be checked at 1x. Type rendering is judged by eye on the 3x capture next to
    the 1x frame.
- **D-L6. The contrast rule overrides the drawing for deltas and states.**
  - Figma draws several deltas and states as muted or white small text with no dot. They are listed per frame in
    `figma/contrast-findings.md`. Examples: the metric tile's `+2% vs. 7d`, My Focus `+9%`, `Stable`, `In range`,
    `Deficit`, the muscle-state subtitles.
  - The owner prompt's Quality section says: "States and deltas are Carbon with a coloured dot, never coloured small
    text (handover §0.2)". Its reading rule says Figma wins over the handover.
  - Decision: **the explicit Quality rule wins for deltas and states.** It is the owner's own rule and names this exact
    case. Each such element is built in Carbon with a 6 pt state dot, and `compare.md` lists it as a known difference.
  - Not changed: what handover §0.3 accepts as drawn (white 10–14 pt labels on the green Recovery card, the unselected
    checkbox outline).
- **D-L7. Effect values.**
  - The variable reads (#6, #41, #42) return no effect styles, and the circle button's and the Quick Add's glass are
    baked SVGs.
  - So `Direction/Glass` and `Direction/Sheet` come from handover §1. Figma's export confirms the tab bar's fill (72 %),
    edge (90 %) and shadow (y 10, blur 28, 14 %).
  - The CSS `backdrop-blur 12` in the export is Figma's background blur 24: CSS takes the standard deviation, Figma
    takes the radius.
  - Exceptions are taken from the frame. For example, the search pill on Select activity uses shadow y 8, blur 24,
    12 %.
  - `Direction/Float` is not named by any read. The floating surfaces found (the notification, the active segment, the
    Quick Add button) take the values exported on their own layers.
  - Slice 1 builds glass as a blurred copy of the content behind the bar: a Gaussian blur, radius 12 pt in SwiftUI,
    with the fill and edge on top. It uses no system material (owner prompt). The remaining difference is measured in
    slice 1 and recorded here.
- **D-L8. Writers per slice.**
  - **Slice 1:** the ios-developer, because it touches the app's root, the seam tests and the scripts, where care beats
    speed.
  - **Slices 2–9:** Codex writes from the saved reads (`figma/frames/<node>.tsx` / `.md`) and runs the gate itself.
    The ios-developer fixes what Codex cannot.
  - **Slice 10:** the lead.
  - The test-engineer writes the slice 1 seam tests (T1–T7, T9) from `entry.md` §3, in parallel with the
    implementation.
- **D-L9. Sign in with Apple is drawn, not the system button (D-S1).**
  - The owner prompt allows the system `SignInWithAppleButton`. But a tap on it starts a real Apple ID authorisation
    for the real bundle ID, on the owner's phone, while his account is signed in.
  - The prompt also says an account on the device is "neither used nor changed".
  - Decision: an inert replica drawn to the frame (`Button/Dark`, which Figma draws without the logo). A tap advances
    the onboarding as the prototype connection shows. `AuthenticationServices` stays banned in `Ryft/Direction/`.
- **D-L10. The Resume workout intent (security finding B1).**
  - The finding: `ResumeWorkoutIntent` reaches `TrainCoordinator.shared` before its guard (`TrainCoordinator.swift:418`),
    so the app's train store opens if Siri or Shortcuts runs it while the prototype is shown.
  - The reviewer proposed fixing it on `main`. Not taken: nothing is pushed (D-A0), and `Features/` is off limits.
  - Answer (architect, `entry.md` → Security and privacy review → B1, and R12):
    - In the Debug build, `TrainStore.shared`'s launch-order `assert` (`TrainStore.swift:70-72`) traps first, before
      the store, a Live Activity or the network is touched.
    - What remains is two defaults reads, a path monitor for a few milliseconds, and a local crash log. The app does
      crash.
    - The system runs App Intents in-process whichever `App` type runs, and the intent lives in `Features/`, so there
      is no fix inside the allowed paths.
  - **Accepted as a bounded risk** that only occurs if the owner says "Resume my RYFT workout" while the prototype is
    on. The README says so. T9 pins every entry point the system calls and every assumption of this trace.
- **D-L11. The architect's open points O1–O7 (`entry.md` §5) are accepted as recommended.**
  - O1: any non-Direction launch argument turns the prototype off, so UI tests stay on the normal app.
  - O2: `PresentedRootTests` excludes `Ryft/Direction/` and is mirrored by `DirectionPresentedRootTests`
    (`.directionPresented()`). This is the one gate exclusion. The comment names the owner prompt → "Where you may
    write".
  - O3: `check-rounding.py` is obeyed with `served(digits:)` / `servedPrecision(_:)` from `Ryft/App/Rounding.swift`.
    They are pure functions, not views; this is T4's one allowlist entry.
  - O4: `NocturneGateTests` is obeyed through a named colour-scheme value (`DirectionTheme.colorScheme`), following
    the app's own precedent in `RyftDesignScope.swift`. There is no fallback exclusion: `PresentedRootTests` stays the
    only one. Obeying is always possible by spelling: no "· light" preview names, no `.accentColor`.
  - O5: "Close now" (`exit(0)`) on the prototype side only. The Profile row only sets the key and explains.
  - O6: every file in `Ryft/Direction/` is wrapped whole in `#if DEBUG` (T7).
  - O7: the Debug network tripwire in `DirectionHostApp` is built: `assertionFailure` on any `URLSession.shared`
    request. It lives in the `#if DEBUG` block of `RyftApp.swift`, so T2's identifier allowlist names `URLProtocol`,
    `URLRequest` and `assertionFailure` for it. T4's bans in `Ryft/Direction/` are unchanged.
  - T4 also bans `Image(systemName:` and `systemImage:`, because the owner prompt allows no SF Symbols in the
    prototype's UI.
- **D-L12. Volt does not trip `check-accent-use.py`.**
  - The prototype's Volt (`#D1FA38`) is its own token in `Ryft/Direction/Design/`. It is not the app's `Signal` asset
    (`#D8FF4F`), and it never uses the app's names for it.
  - The script cannot be changed (not on the allowed list). This is not a dodge: owner exception 1 grants the
    prototype Volt. If the script ever trips, that is a stop reason.
- **D-L13. Resources in Release.** The synchronized folder copies `Direction.xcstrings` and any Direction asset catalog
  into every configuration's bundle. Nothing reads them in Release, and the branch is never archived. Excluding them
  per configuration would be a build setting in Xcode, a stop reason. Accepted (entry.md R8).
- **D-L14. The wordmark and other vectors.**
  - The wordmark is live text in Figma (Unbounded Bold 17). It is no vector layer, so no read returns it as an asset.
    The owner prompt says it is an asset, not a bundled font.
  - The body figures of Muscle groups (`133:1129`, `133:1188`, 150 × 360), three glyphs outside `icons.json` (the
    briefing sunrise, the add-food bag, the SpO₂ lungs and its measurement glyph) and the chart artwork exist as SVG
    asset URLs in `figma/assets-batch-*.md`. Nothing here can download them, and they expire after seven days (about
    2026-12-19).
  - Decision:
    - Charts, rings, dials and stage bars are drawn in code from the frame's values (owner prompt), so their SVGs are
      reference only.
    - The body figures, the extra glyphs and the wordmark need files. They are on the Needs-you list: either allow the
      lead `curl` to `https://www.figma.com/api/mcp/asset/*`, or the owner exports them.
    - Until then, slice 1 builds everything else. The captures known to differ until the files exist are the
      wordmark's (every tab header) and the body figures' (Muscle groups). Each is listed in `compare.md`.
- **D-L15. Instruction drift.** The `ryft-app-conventions` skill (dark only, "only supabase-swift") contradicts the
  worktree's `CLAUDE.md` (ADR 0031, light; PostHog and Sentry allowed). The prototype follows the owner prompt's
  exceptions and, otherwise, `CLAUDE.md`. Reported, not fixed: the skill is outside the write paths.
- **D-L16. Typeface faces.**
  - Figma sets the styles in Inter. The bundle has the 18 pt optical size in all three weights and the 28 pt optical
    size in Medium and Semi Bold.
  - Slice 1 uses the 18 pt faces for every style, and measures text widths of Title/Screen (32) and Score/XL (52)
    against the frame.
  - If they differ by more than 1 pt, the styles of 28 pt and up switch to the 28 pt faces, and that is recorded here.
- **D-L18. The German review.**
  - The localization-editor reviewed all 527 German strings and proposes 29 corrections, in
    `strings-review.md` with key, old, new, reason and length change.
  - Slice 1 applies them when it generates `Direction.xcstrings`. `strings.json` itself stays as the owner exported it.
  - The 11 corrections that keep a string the same length or shorten it are applied in slice 1.
  - The 18 that lengthen a string are applied only after the German capture of its screen shows that it still fits.
    Otherwise the current wording stays. That covers 12 corrections longer by 1 to 3 characters and 6 longer by 5 or
    more.
  - Rows 14 (the Health app's tab label) and 20 (the `english` key) are checked first, on a German device and in Figma.
  - Rows 22–29 replace the verb "loggen" with "erfassen". **Decided: "erfassen".** It is the German verb, and the
    owner's tone rule asks for calm, precise German.
    - The noun "Log" stays (Schnell-Log, KI-Log), because the handover's glossary fixes it.
    - These rows lengthen strings by about 2 characters, so they follow the frame-check rule above.
  - Every correction that is applied is listed here, with its key, in the slice that applies it.
- **D-L17. Read-day plan.** The rest of the reads (states, announcements, their German frames and the 31 component
  screenshots) fall on the next Figma day; the exact list is in `plan.md` → Figma. No screen is built before its frame
  is read.

## From the security-privacy review of `entry.md` (D-S)

The findings and answers are in `entry.md` → "Security and privacy review". The lead's calls:
- D-S1 → D-L9.
- B1 → D-L10.
- S2, S3, S4, S5, N1, N2 and N3 are accepted as the reviewer proposed.

## Slice 1–5 review corrections

- Train’s `12_vs_prior_7d` now reads “%1$@ ggü. %2$@ T. davor” in German. The fixture supplies the day count,
  so the caption also describes comparisons longer or shorter than the original “Vorwoche”.

## Slice 8 · State frames

- D-L6 applies to the complete updating, calibrating, offline and sync-error status lines. Each keeps its localized sentence together and uses Carbon text with a state dot. The source values and dots for the first seven loading frames are recorded in [batch 5](figma/batch-5.md).
- Loading deadlines start when the corresponding screen first becomes visible in a scenario. Each uses 1,600 milliseconds of monotonic time. The glass backdrop and inactive tab stacks draw the same frame without starting its deadline. A retry starts a fresh deadline for the named destination.
- The Figma screenshots define the resting placeholders. Live loading moves a highlight across the measured shapes for the loading interval. Reduce Motion and injected capture clocks use the resting drawing. The typography uses the shared D-L33 optical size and the sheets use the D-L37 full-height presentation.
- Details is the name of the card in the Recovery error and Busy reads. It contains Request ID and Copy details. Neither interaction read assigns Copy details an action. The Busy read has no retry target. At zero the prototype retries Today through the same loading path as the sync-error banner, keeping the signed-in shell. [Recovery](figma/frames/144-3250.interactions.md) · [Busy](figma/frames/144-3306.interactions.md)

## Owner follow-up · 2026-12-13

- **Missing v7 inputs.** The available handover and string export were v6 (527 keys), and the prompt was v1. The [owner’s follow-up](owner-followup-2026-12-13.md) supplies the launch timing and icon strings. The [second Welcome read and two new pages](figma/frames.md) supply the fixture pictures, measurements, English copy and headline breaks. The four German carousel translations in `scripts/direction-strings-extra.json` are **to be replaced by strings.json v7**. When the owner delivers the revised inputs, commit v7 and the v2 prompt, reconcile duplicate extra keys, and regenerate `Direction.xcstrings`.
- **App icon page and artwork.** The owner authorized one undrawn page under Profile → Units and display → Display. It uses the Profile back header, three one-line Radio select rows with 40 pt previews and one muted Label/paragraph. The head architect rendered the three opaque PNGs from the SVGs for frames `168:2327`, `168:2332` and `168:2337`. All six originals are pinned in the [checksum manifest](figma/app-icon/SHA256SUMS). The OS owns the active choice, including after a refusal. [Owner’s verification steps](README.md#app-icon)
- **Integration before main — update ADR 0031 §5.** The owner’s 2026-12-13 follow-up replaces the pixel R with the three wordmark exports on this branch. `make icon` now validates and copies those exports to the three sets and their previews. The pixel-R renderer and the mark SVG check remain available. `AppIconTests` replaces the pixel-grid assertions with export hashes and appearance mapping, retaining dimension, opacity and sRGB checks. The owner enables Include All App Icon Assets for both configurations in Xcode.
- **v7 inputs committed (slice 10, 2026-12-13).** Codex copied the owner's `handover.md` v7, `strings.json` (531
  keys) and `owner-prompt.md` v2 from the main checkout with `cp -p`; `cmp` passed for all four inputs. sha256:
  - `8e0e321b65f58acfa5a2b3bbf27093b57bf64be8f1c35e41626364dbe055fa68  handover.md`
  - `1df2fadc1c92a739fced879853a01d6a099c34179e94e898bd9b76a44b1df94a  strings.json`
  - `3916599a9dc5ceaedd5f92d1181c312b239e2ff22a6158da5a6070eb560b155f  owner-prompt.md`
  - `cb001abb515dc7a3c5afb9ff544b5bfe8fbea91cd066dabdaef68728ffa923c7  icons.json` (unchanged)
  - The four carousel keys left `scripts/direction-strings-extra.json`, so the owner's table wins. Three German values
    changed in `Direction.xcstrings` (`understand_your_nights` already matched); no key added or removed, no English
    change. The five app-icon strings stay in the extra file: they are not in Figma.
- **D-L60. Launch curves follow v7 §5.** Codex had built the launch before v7 was on disk, with linear curves. The
  appearance now eases out over 0.35 s and the hand-off eases in and out over 0.5 s; durations, sides (64 → 112 → 56),
  radius 25 and the 74 pt wordmark already matched. `DirectionLaunchSequenceTests.animationCurves` fails on the linear
  curves. The overlay takes taps and hides the root from VoiceOver for the 1.45 s it plays; the root is mounted from the
  first frame, so it is not delayed. Kept.
- The carousel uses a 44 pt horizontal swipe threshold. A predominantly vertical gesture can scroll larger text. The 220 ms page transition cross-fades with Reduce Motion. The launch uses the existing wordmark outline and the bounds of the mounted Quick Add button, including on loading Today. The root and its loading clock start independently of the overlay.
- The launch screen test was re-pinned to the Direction Cloud token for this branch. Before merging to `main`, the launch colour must match the app’s first frame again. [Owner follow-up §3](owner-followup-2026-12-13.md#3-launch-sequence) Done 2026-12-14 (slice 11).

## Ready for main · 2026-12-14

- **Lead, slice 11.** The system launch colour is back to `Background` and the launch test matches `main`. The unused
  `DirectionCloud` colour set was removed. The prototype now shows `Background` before the Direction Cloud overlay.
- **ADR 0031 §5.** The amendment records the owner's wordmark app icons, the artwork checks and when the icon ships.
  [ADR 0031 §5](../../adr/0031-ryft-light-system.md#5-logo-the-pixel-r-and-the-wordmark-ryft-owner-decision-5)
- **D-L61. The branch default stays on for the merge.** The PR review pointed out that on `main`, `DirectionSwitch.branchDefault = true`
  makes a Debug build without launch arguments, including Xcode Run and background launches, open the prototype. Its
  inert host runs no refresh and no silent push. Kept, because the owner set it (entry.md §2, step 5), tested the app
  in that state on 2026-12-14 and decided that Direction becomes the only UI. Release has no prototype code. The
  changelog fragment says so. Turning it off is a one-line change plus test T1, and it is the owner's call.
- **D-L62. The Figma file key leaves the logged JSON.** The secret scan reads `"fileKey":"…"` as an API key (32
  findings in slice 0's commit). The key is public on `main` in 50+ docs. Those 32 findings go into `.gitleaksignore` by
  fingerprint, and `figma/calls.md` and the batch-4 brief no longer carry the JSON form. That keeps the squash commit
  on `main` clean.
