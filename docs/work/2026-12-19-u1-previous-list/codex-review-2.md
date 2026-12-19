# U1 earlier exercises · fix review 2

Reviewed the four fixes since [review 1](codex-review-1.md) in the working tree based on `74cb1a2e`. **No remaining blocker.** The logged-value and mixed-load fixes hold. One should-fix remains in the jump, plus two nits. I read the code, existing result bundles and captures. I ran no builds or tests.

## Findings

### Should-fix — The jump can use the previous card position

`Ryft/Direction/Screens/Workout/DirectionWorkout.swift:169–183,234–237` · `Ryft/DirectionLive/DirectionLiveWorkout.swift:144–148,351–356`

At German AX5, start on exercise 7 with short names for 4–6. Tap 4. Give 1–3 long names so three much taller tiles replace the short ones and overflow disappears. Selection changes synchronously, but SwiftUI still has to lay out the new prefix. [Task.yield()](https://developer.apple.com/documentation/swift/task/yield%28%29) can resume immediately. The same anchor already exists in the old layout, so [scrollTo](https://developer.apple.com/documentation/swiftui/scrollviewproxy/scrollto%28_%3Aanchor%3A%29) can find a valid target at the old Y. If the new prefix grows by a viewport, the selected header can still end up below the footer. A shrinking prefix can leave the header above the viewport. Nothing checks the result or retries. This is a scheduling risk on device. I found no failure recorded against the final Task version.

Keep the stable card ID. Record the tapped UUID as a pending reveal, then consume it once a layout observation reports that UUID and its header frame in the scroll viewport. Include the UUID in the observation so equal-sized replacements also trigger it. Discard superseded requests, check the unobscured bounds and scroll only if needed. This also avoids a delayed scroll of the wrong card if navigation is rejected or superseded. A selection-only `onChange` or another yield provides no geometry signal.

### Nit — Wrapping drops the space after a separator

`Ryft/Direction/Screens/Workout/DirectionWorkoutEarlier.swift:101–106,140–157,186–187`

In the stacked layout, a long custom title beginning `Push / Pull mit Kurzhanteln` produces `["Push ", "/", "Pull ", …]`. When the first three pieces fit together they read **Push /Pull**. The slash flushes the buffer, so the following whitespace sees an empty piece and vanishes. The same happens with `A - B` and U+2010. The horizontal candidate and VoiceOver keep the original spelling. Attach one normalized space to the previous piece when appropriate. Test both spaced and unspaced separators, including U+2010. The original hyphenated example now has useful break points. A single unbroken 80-scalar name can still truncate at the 0.5 scale floor.

### Nit — The new regression cases leave suggested reps untested

`RyftTests/Direction/DirectionWorkoutEarlierTests.swift:141–165` · `Ryft/Direction/Screens/Workout/DirectionWorkoutEarlier.swift:32–38`

Changing only `loggedReps` back to `reps` would leave all five cases green. Both suggestion cases record 8 reps. Clear reps on a checked set with an 8-rep suggestion and the same regression would claim 8 reps again. Add a checked row with displayed 80/8 and `logged: (nil, nil)`, assert the localized set count and completion speech, and keep the card suggestion visible. This also distinguishes a present tuple of nils from the omitted fixture argument.

## What checked out

- **Recorded values and mixed loads.** `DirectionWorkoutData.swift:16–38` unwraps the tuple as a whole, preserving each missing field. `DirectionLiveWorkout.swift:230–249` passes the raw pair even if both are nil. Only the displayed fields fall back to the ghost, as consumed by `DirectionWorkoutControls.swift:135–155`. Omitted tuples keep fixture behavior. `DirectionWorkoutEarlier.swift:27–46` counts only checked rows, falls back to set count for incomplete reps or stored values, and includes kg only when every checked row has a weight and the exercise allows it. Zero is a value. An unchecked blank cannot suppress a completed load. Speech uses the same text and the check still depends on completion alone.
- **Footer and keypad.** No inset change apparent at `DirectionWorkout.swift:76–117,297–318`. The reader wraps one scroll view in the same stack slot. The [indicator preference](https://developer.apple.com/documentation/swiftui/view/scrollindicators%28_%3Aaxes%3A%29) reaches descendants and the [bottom inset](https://developer.apple.com/documentation/swiftui/view/safeareainset%28edge%3Aalignment%3Aspacing%3Acontent%3A%29-4s51l) still reserves the same content height with zero spacing. No second scroller, padding change or safe-area override intervenes. The saved AX5 jump shows the footer at about y649 pt and the counter above it. The raw scroll bounds extend behind the footer, so the test correctly caps them. That capture does not establish last-row reachability with the keypad or rest bar open.
- **Identity and gestures.** `DirectionWorkout.swift:18,179–191` uses one constant [identity](https://developer.apple.com/documentation/swiftui/view/id%28_%3A%29) across exercise changes. There is no per-exercise replacement or push transition. The simultaneous drag, accessibility scroll, counter tap and default accessibility action remain intact (`DirectionWorkoutControls.swift:54–69`). Only earlier-tile taps schedule the reveal. No source evidence of the old dead counter. The physical swipe followed by a tap still needs the UI gate.
- **Reduce Motion.** `DirectionWorkout.swift:57–59,105–117,173–176` still reveals the card with a nil animation when enabled. The 0.28 s ease-out runs only with motion allowed. The focus, rest and confirmation animations are guarded too. The new test does not force both settings.

## Regression sensitivity and stability

These are source-level predictions for reverting each behavior independently. Lines refer to `RyftTests/Direction/DirectionWorkoutEarlierTests.swift`.

| Test | Without its fix | Flake assessment |
|---|---|---|
| `mixedLoadsClaimNoLoad` 131–139 | Fails the first equality. The old summary adds 10 kg to both text and speech for [nil, 10]. The two uniform controls still pass. | Deterministic, fixed locale. |
| `suggestionsAreNotLogged` 141–145 | Fails if the summary reads display weight or the initializer fills the nil weight from 80. Removing the parameter entirely breaks compilation. It cannot catch an adapter-only revert. | Deterministic. |
| `liveAdapterSummarisesOnlyLoggedValues` 147–166 | Fails if the adapter omits the tuple or the summary reads display weight. Set 2 was checked before the unchecked 80 kg entry and still suggests a load. The old text includes kg. | No concrete flake. The in-memory List rig uses a mock source and fixed clock. After opening, edits and snapshot run synchronously on the main actor (`DirectionLiveWorkoutTests.swift:1150–1191`). |
| `wordsStayWhole` 182–187 | The old space splitter fails the second assertion on both hyphens and slash. The first still passes. Neither checks U+2010 or spacing after punctuation. | Deterministic token comparison. |
| `accessibilityFiveJumpRevealsCard` 189–224 | Expected to fail without scrolling at this geometry. The host actually changes 6 → 3 and checks the new prefix and counter against the footer. It does not isolate whether the yield itself is necessary. | Timing-sensitive. A missed one-shot scroll can time out. Conversely a counter passing through the viewport can satisfy the first good poll and settle out of view. Wait for the new selection, then use `window.settle()` and re-read the counter, viewport and footer (`HostedAccessibility.swift:338–354`). Repeat with Reduce Motion and with a shrinking prefix. |

**Saved evidence.** In `build/DerivedData/Logs/Test`, the 02:35:17 run passed 13 of 14, including the other four cases above. The jump failed there and at 02:39:35 and 02:40:38. The latter two recorded the new prefix, offset zero, counter y948.7–1026.7 and footer y649. The 02:43:17 run passed **only the isolated jump** in 0.914 s. `build/scratch/earlier-shots/earlier-ax5-de-jump.png` shows “Übung 3 von 6” above the footer. These are different revisions, so the earlier failures do not establish intermittent failure on the current code.

## Affected suites for the lead

| Target and suite | Relevant coverage |
|---|---|
| `RyftTests/DirectionWorkoutEarlierTests` | Direct set construction, adapter, hosted tiles and AX5 jump (14–29, 131–237). |
| `RyftTests/DirectionLiveWorkoutTests` | Adapter, ghost values, keypad actions, timed and empty layouts, live strength, rest, completion and confirmation (53–99, 128–235, 815–843, 1096–1105). |
| `RyftTests/DirectionWorkoutOnlineAddTests` | Adapter and hosted reorder, add and live cover (77–125, 147–189). Line 124 calls the neighbour action directly, bypassing touch recognition. |
| `RyftTests/DirectionLiveHostedTests` | `quickAddWorkoutUsesHistoryWhenThereIsNoPlan`, no-history branch opens the empty workout (61–92). |
| `RyftTests/DirectionPackageCCaptureTests` | Opt-in `capture` timed and paused frames (69–70, 119–137). The fixture constructs sets even for timed screens (`DirectionWorkoutFixtures.swift:10–15,37`). |
| `RyftUITests/DirectionWorkoutAddExercisesUITests` | Run the full class. Swipe then tap the counter (33–65), repeated/planned Next walks (84–85, 120–132), empty and Keep Going (88–105), replacement (108–118), German AX5 first counter (137–175). |
| `RyftUITests/DirectionLiveTrainCaptureUITests` | Opt-in `testWorkoutEnglish` and `testWorkoutGerman` (31–32, 63–156, 203–216), including set-field, keypad, rest and finish taps. |

**Coordinate risk.** In `DirectionWorkoutAddExercisesUITests.swift:127–131,246–253,292–295`, both Next loops wait for existence and tap the center without scrolling. Four minimum-height tiles move Next down at least 204 pt. In the saved 393 × 852 English six-of-eight capture, the footer starts around y702 and already covers part of set 3. Next is farther down. A center tap can miss or hit the footer. The new reveal runs only on a large-type earlier-tile tap, so it cannot rescue either walk. If these fail, bring the target center into the area above the pinned controls and re-read its frame before tapping. The separate capture helper checks the app frame, which also includes the footer (`DirectionLiveTrainCaptureUITests.swift:255–275`).

**Verdict — Request changes for the layout race in the AX5 jump. The logged-value blocker and mixed-load error are resolved.**
