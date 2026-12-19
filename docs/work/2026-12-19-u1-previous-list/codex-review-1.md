# U1 earlier exercises · adversarial review 1

Reviewed the working tree against `74cb1a2e`, including both untracked Swift files. **Request changes.** One blocker, two should-fixes and one nit. The two summary failures affect both the visible tile and VoiceOver.

## Standards

### Blocker — An unchecked set can supply the weight of a completed set

`Ryft/Direction/Screens/Workout/DirectionWorkoutEarlier.swift:27–41` · `Ryft/DirectionLive/DirectionLiveWorkout.swift:233–240` · `Ryft/Features/Train/Session/SessionController.swift:201–205`

In a newly added exercise without history or targets, enter 8 reps on set 2 and check it with no weight. Now type 80 kg on set 1, leave it unchecked and move to the next exercise. The tile says **“1 × 8 · 80 kg”**. The only completed set has no recorded weight. Changing the unchecked weight changes the claimed lift.

The filter correctly selects set 2, but the adapter has already filled its missing fields from `ghost`. That lookup can use any populated preceding row. It can also use the plan or last workout after a user clears a checked field with backspace (`SessionController.swift:381–385,436–445`). This violates class 10 and the requirement to summarize **done** sets. Preserve recorded reps and kg separately for the summary, leaving the card's suggestions intact. Add a live-adapter regression that edits the unchecked row and verifies that neither summary changes.

## Spec

### Should-fix — One added load is attributed to every completed set

`Ryft/Direction/Screens/Workout/DirectionWorkoutEarlier.swift:38–44` · `RyftTests/Direction/DirectionWorkoutEarlierTests.swift:122–128`

Start fresh with two sets of pull-ups. Check 8 reps without added weight, then 8 reps with 10 kg. The first set has no earlier row to borrow from. Even with perfectly accurate inputs, `compactMap` reduces `[nil, 10]` to `[10]` and the tile reports **“2 × 8 · 10 kg”** with a check. Only the second set used 10 kg. Omit the unqualified weight unless every done set has one, or describe the mixed loads explicitly. Retain the check.

The bodyweight fixture sets `showsWeight: false`. The real adapter sets it to **true** for both weight and bodyweight (`DirectionLiveWorkout.swift:246`). Cover unweighted, weighted and mixed bodyweight sets with that live configuration. In List mode a suggested bodyweight load can also remain unlogged on check (`SessionController.swift:269–274`), making the blocker relevant here too.

### Should-fix — A jump can leave the entire selected card below the viewport at AX5

`Ryft/Direction/Screens/Workout/DirectionWorkoutEarlier.swift:92` · `Ryft/Direction/Screens/Workout/DirectionWorkout.swift:88–109,164–171,221–224`

At 393 × 852 in German AX5, start at the top of exercise 6. Give exercises 1 and 2 long names like “Schulterdrücken mit Kurzhanteln im Stehen” and exercise 3 a short name. Tap exercise 3 just below the overflow button. Selection changes correctly, but now the two tall earlier tiles precede the card. The scroll view stays at the top. The user sees the older exercises and must scroll to find the one they just opened.

The existing `build/scratch/earlier-shots/earlier-ax5-de.png` shows the geometry for one such tile, approximately y425–638 pt, with the footer beginning around y649. Two take the card beyond the screen. This is a layout inference from the capture and selection path. T1 records a UUID in an array and never renders the destination. Bring an offscreen card header into view after a tile jump, without sliding under Reduce Motion. Verify with a stateful host that the selected counter is inside the unobscured scroll area.

### Nit — A long German compound can lose its distinguishing suffix

`Ryft/Direction/Screens/Workout/DirectionWorkoutEarlier.swift:101–104,138–140,162–164` · `Ryft/Direction/Screens/Workout/DirectionWorkoutPicker.swift:243–254`

Custom names accept 80 Unicode scalars. At 393 pt the name has 333 pt after padding. A single token such as `Einarmiges-Kurzhantel-Schulterdrücken-im-Stehen` exceeds that even at half the AX5 font size. The splitter recognizes only ASCII spaces, and one line with a 0.5 scale floor truncates the ending. A variant ending in `im-Sitzen` can look identical. This is truncation, not a mid-word line break. Support legal breaks at existing separators and provide a way to read an overlong token in full. The full name remains in the accessibility label.

## What checked out

- **Order and identity.** `LocalSession.swift:84`, `DirectionLiveWorkout.swift:214–246`, `DirectionWorkoutData.swift:112` and `DirectionWorkoutEarlier.swift:10–16,82–84` agree. The controller sorts by position, the adapter enumerates from one for the counter, and the tiles take the nearest three from the prefix before the resolved current UUID. At 6 of 8 the result is +2 then 3, 4, 5. First or empty gives none. Repeated catalog entries have distinct session UUIDs. The zero-based identifiers track current workout indices. Removal falls back to the controller page, and reorder rebuilds the prefix. A normal add appends and preserves selection, an empty workout selects the first addition, and custom creation selects its new row (`DirectionLiveWorkout.swift:384–413`).
- **Navigation and U1.** The new list is a sibling of the card. The drag and accessibility scroll stay on the card. The counter and overflow both call `open(.reorder)`, which uses the existing rows and closes the keypad (`DirectionWorkout.swift:166–178,366–367,485–500`). Tile taps use the guarded `show` path, clear focus and register manual navigation. The controller's delayed advance respects the manual window. A published advance updates selection and recomputes earlier rows even when it wraps backward (`DirectionLiveWorkout.swift:57–61,350–356`, `SessionAdvance.swift:52–63`). No new competing gesture or selection state.
- **Summary and localization.** Empty or entirely unchecked gives “—”, localized speech and no check. Checked rows alone determine the count. Complete rep and kg inputs produce the expected ranges. Missing reps or a non-nil stored value use the localized set count. Stored time/distance is exposed for read-only Focused rows with no reps, while List supplies no stored marker (`SessionController+Page.swift:166–170`, `SetRow.swift:489–499`). Time/distance hides kg. The standalone timed workout bypasses the hook. I compared the catalog with HEAD and the generator input. All 924 old entries are unchanged and the seven new EN/DE pairs match exactly, for 931 total.
- **VoiceOver and targets.** Both controls are plain buttons with rectangular hit regions and a 44 pt minimum (`DirectionWorkoutEarlier.swift:72–86,111–132`, `DirectionMetrics.swift:47`). The tile label contains the title and spoken summary, including completion when applicable. The hint is “Opens it.” / “Öffnet sie.” The decorative check is hidden. Overflow has its own identifier, localized count and existing list hint. The button retains its default activation.
- **Layout.** The fixed horizontal candidate must fit at ideal width. The stacked fallback lets the summary wrap independently, consistent with [Apple's ViewThatFits contract](https://developer.apple.com/documentation/swiftui/viewthatfits). Both layout passes use the same greedy calculation. Placement uses the actual bounds origin and top-leading anchor. Nil and infinite width use finite ideal text sizes, empty input returns zero, and zero width proposes zero to each oversized word and reports zero width. No division by zero or infinite returned size for these text children. A trailing space is measured on every nonfinal token, even at a line end, so a near-fit can wrap early or shrink slightly. The supplied AX5 capture shows intact words and visible interword spacing. No mid-word line break observed.
- **Tick cost.** `DirectionWorkout.swift:40` ticks once a second. Each list recomputation searches for the current row and materializes the full earlier prefix before taking three. Formatting is limited to the visible exercises. Each layout pass measures each word once, twice for oversized words. No timing evidence of a performance regression.

## Tests and compatibility

The pre-existing `Test-Ryft-2026.12.19_2-25-35-+0100.xcresult` records 75 passes, including all ten earlier tests and all four requested suites. Two older runs failed T1 activation. The latest run passed both activation paths, and the current source leaves the button intact. The newest Swift file timestamps postdate that run. I did not rebuild, rerun tests or exercise the simulator. The opt-in capture marker is present, so running this suite would write screenshots. Reading the result bundles generated local Xcode indexes, which I removed.

| Scan | Expected result for this diff |
|---|---|
| `ReduceMotionScanTests.swift` | Pass. No new animation or slide. Parent rest, focus, confirmation and sheet animations respect Reduce Motion. The existing periodic timeline is outside the animation-clock rule. |
| `PresentedRootTests.swift` | Pass. It excludes `Direction/`. The companion `DirectionPresentedRootTests` has no new presentation to check. The overflow uses the existing overlay. |
| `NocturneGateTests.swift` | Pass. No retired color, button, scheme or preview pattern. |
| `Direction/DirectionLiveSourceTests.swift` | Pass. Plain Direction inputs and closures add no client, account model, live state, legacy route or logging. |

**Regression sensitivity.** Removing the new types makes the direct tests fail to compile. Removing only the hook makes T1, T2, German label and AX5 waits fail. The first-exercise absence test alone would still pass. Reverting the catalog breaks the 931-key assertion and localized expectations. The AX5 checks at `DirectionWorkoutEarlierTests.swift:145–161` only verify tokenization, outer width and height. They cannot detect a clipped word or prove that the summary sits below the name.

**Stability.** No concrete new timing, locale or time-zone flake found. `HostedAccessibility.swift:121–145,338–340` queues windows globally and polls conditions. The suite also serializes, fixes elapsed time and locales, and uses no calendar-dependent assertions. The saved activation failures alone do not establish intermittent behavior on this revision. The existing coordinate-based Next walk (`RyftUITests/DirectionWorkoutAddExercisesUITests.swift:127–131,291–296`) was outside the saved run. With four 44 pt rows and three 6 pt gaps, the extra stack plus its 10 pt gap moves Next down at least 204 pt. Recheck that walk with the fixed footer before relying on its center taps.

**Swift compatibility.** `DirectionWorkoutEarlier.swift:32–37` initializes a mutable variable from two single-expression `String` branches. [SE-0380](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0380-if-switch-expressions.md) shipped in Swift 5.9 and permits this in 5.10 and 6.2. No new compiler-specific defect identified. This is a source review, without a two-toolchain build.

## Review classes

| Class | Applicability and result |
|---|---|
| 1 · Consent | No new collection, export, permission request or tracking. |
| 2 · Stale state | Applies. Rows derive from the current snapshot and taps revalidate identity. The blocker allows unrelated or historical values to appear as completed work. |
| 3 · Account switch | Applies to old callbacks. The cover checks ownership and controller binding, and live selection rechecks `canEdit` and row membership. No account data is retained by the list. |
| 4 · Once-only | No new one-shot side effect. Rendering and repeated navigation do not check sets or enqueue edits. |
| 5 · Offline queue | No new queue operation. Navigation uses the existing local page path and summaries read local rows. |
| 6 · Failure paths | Applies to missing values and vanished rows. Missing targets are ignored. Missing measurements produce the two summary failures above. No new request or retry path. |
| 7 · Flags | No flag changes. The hook is confined to the Direction strength branch. Existing List and Focused behavior matters for the mapped values. |
| 8 · Secrets and logs | No credentials, logging or telemetry added. Optional captures use synthetic test data. |
| 9 · Version numbers | No release, build, schema or protocol version changed. 931 is the catalog key count. |
| 10 · Copy and accessibility | Applies. Both numerical findings reach speech. EN/DE coverage, hit areas and button semantics check out. AX5 visibility and truncation are detailed above. |

**Verdict — Request changes. The tiles can report a lift the user never logged and leave the selected exercise offscreen at AX5.**
