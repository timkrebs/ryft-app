# Reviews

## Slice 0 (2026-12-12)

### security-privacy-reviewer on `entry.md`

Folded into `entry.md` → "Security and privacy review": B1, S1–S5 and N1–N3, each with its answer. The lead's calls
are D-L9, D-L10 and D-S in `decisions.md`.

### code-reviewer: consistency of `plan.md`, `decisions.md`, `entry.md` and the owner prompt

| # | Severity | Finding | Resolution |
|---|---|---|---|
| 1 | blocking | The O7 network tripwire could not be built under T2's identifier allowlist. | T2 now allows `URLProtocol`, `URLRequest` and `assertionFailure` for it (entry.md; D-L11 O7). |
| 2 | should | The plan said 16 scenarios; the owner's table has 14. | Fixed in `plan.md`. |
| 3 | should | Sign in with Apple: D-L9 says a tap advances onboarding, `entry.md` said "does nothing". | `entry.md` aligned with D-L9: the button is inert as an auth control, and a tap follows the drawn transition. |
| 4 | should | `NocturneGateTests` was kept as a fallback for a second gate exclusion. | Dropped; the prototype obeys that gate (D-L11 O4). |
| 5 | should | Per-screen requirements were missing from slices 3–9: previews, accessibility, German captures with the truncation check, and fix-and-recapture. | Added to "Rules for every slice". |
| 6 | should | Nothing enforced "No SF Symbols". | T4 bans `Image(systemName:` and `systemImage:`. |
| 7 | should | Slice 1's device checklist lacked T8, the App Privacy Report. | Added. |
| 8 | should | Tap targets are read after the slices that build navigation. | Rule: navigation only from a read tap target; until then the control is inert and listed in the README. |
| 9 | should | D-L18 left "loggen" vs "erfassen" to the owner. | Decided: "erfassen". |
| 10 | not testable | "Exact colour" cannot pass at 1x on antialiased edges. | Exact colour is checked on flat fills; positions within 1 pt from element edges (D-L5, slice 1 AC 9). |
| 11 | not testable | Timed states (1.6 s loading, the Busy countdown) cannot be captured reliably. | Driven by an injected clock and held for captures. |
| nits | | Strings rules missing from slice 1; the wordmark is not the only known difference; "closest text style" was undefined. | All fixed. |

Judged sound by the reviewer: D-L6, D-L9, O3 and D-L5.

## Slice 1 (2026-12-12)

Three reviewers ran, read-only and in parallel: the code-reviewer on the code and scripts, the ui-validator on the
specimen in the simulator, and the security-privacy-reviewer on the seam tests (plan criterion 8).

### code-reviewer: no blocking findings

| # | Severity | Finding | Resolution |
|---|---|---|---|
| 1 | should | `direction-compare.py` never checked a thin rule's colour, so a `#C9C9CF` divider in place of `#E4E4E8` passed. | Fixed (Codex). Paired rules must match colour exactly, and the self-test case catches it. |
| 2 | should | The compare script skipped any blob that touches more than one flat ground (a glass tab bar), with no line in the report. | Fixed (Codex). Their bounding boxes are now compared, every area left out is listed as `Not compared: (x, y, w, h)`, and a self-test case covers it. |
| 3 | should | The shake might not re-arm after the controls sheet closes. | Fixed (writer B). `onDismiss` re-arms the responder. Simulator: the first shake is verified. The second shake after Done or a swipe is on the device checklist. |
| 4 | should | The glass blurred only its own frame, so it repeated the edge pixels. | Fixed (writer B). The backdrop is laid out with an outset of 3 × the blur radius, blurred, then clipped. |
| 5 | should | `12_vs_prior_7d` hard-coded "+" before an integer, so a negative change would read "+-4%". | Fixed (Codex). It is now `%1$@`, fed from a signed percent formatter. |
| 6 | nit | Two German overrides were on format keys and never applied. | Fixed. The overlap is now an error. The "±35 min" correction went into the German format, and "Dez." comes from the month formatter (D-L24). |
| 7 | nit | `--check` compared bytes, so an Xcode re-save in another key order would read as stale. | Fixed. It now compares the parsed JSON. |
| 8 | nit | The root had no Direction tint. | Fixed. The root ends with `.directionPresented(typeface:)`. |
| 9 | nit | The unlock check ran again when iOS re-created the root. | Fixed. It runs once per process for each defaults store. |
| 10 | nit | The compare self-test did not run in `make lint`. | Fixed. |
| 11 | nit | Packed SVG arc flags were read as one number. | Fixed. Each flag is read as a single character, and `--check` covers packed and invalid flags. |
| 12 | nit | `font(_:)` behaved differently from `directionText(_:)`. | Documented as low level. |
| 13 | nit | The two argument parsers disagreed about `argv[0]`. | Fixed. One documented rule: `arguments` always includes `argv[0]`, and both parsers drop it. |
| 14 | nit | Xcode's scheme options (`-AppleLanguages`) count as harness arguments and open the current app. | Not changed. Ignoring them could move a UI test into the prototype. This stays the R7 rule and goes into the README. |
| 15 | nit | After a reboot, prewarming can make R13 (launch before the first unlock) routine, not rare. | README note at Finish. The S3 handling is unchanged. |

### ui-validator: no blocking findings

| # | Severity | Finding | Resolution |
|---|---|---|---|
| 1 | should | The glass, sheet and float samples, the icons and the wordmark were about 2,500 pt down, so neither the validator nor the capture saw them. | Fixed (writer B). They now sit on the first screen, under the strip. |
| 2 | should | The strip's colours were checked by eye only. | `direction-compare.py --specimen` checks the colours exactly: PASS on the capture (gate 6). |
| 3–5 | nit | The cloud square doesn't show on the cloud ground; a long style name breaks mid-word at AX3; the Score styles grow very large at AX3. | The first two are by design (specimen only). Clamping the Score styles is decided in slice 3, with its frames. |
| 6 | nit | The controls sheet uses system controls (the picker chevrons, the Done capsule, system red). | Accepted. The sheet is Debug-only tooling, not the prototype's UI (owner prompt → Strings: "treat its text the way the existing Debug rows do"). |
| 7, 8 | nit | The facts line used a hyphen-minus; the main title had no header trait. | Fixed. |

### security-privacy-reviewer on the seam tests: two blocking gaps in the tests, none in the code

| # | Severity | Finding | Resolution |
|---|---|---|---|
| K1 | blocking | T4 never read `Shared/`, which the Ryft target compiles too. So `ReadinessSnapshot.clear()` and `ReadinessSnapshot.load()` would pass in a Direction file, and the `.clear` exemption hid this. | See the test-engineer's round 2 below. |
| K2 | blocking | A name qualified by the module (`Ryft.TrainStore.shared`) got past T4's main rule. | Round 2. |
| S-a – S-i | should | The write rule was a denylist of places. Suites could be reached without the banned spelling. `UIApplication` was matched by one spelling only. Networking without `URLSession` was not caught. T2's allowlists were too loose. T9's B1 trace was not pinned end to end, and the `-Onone` check couldn't see the xcconfig. T9 didn't scan `Shared/`. Logging could go through `Logger.init`. The Profile row was untested. | Round 2. |
| nits | | Runtime lookups by string; name shadowing; the tripwire message and its body; T5's overlap filter. | Round 2. |

Judged sound: T1, `DirectionDefaults`, T3 (N1), the launcher order and placement, T7, the tripwire as written, the
logging today, T6's stated blind spots, and the presentation gate's single exclusion.

**Round 2 (test-engineer): every finding fixed in the tests.** No new rule flagged real code, so nothing in `Ryft/`
changed except one new probe file.

- **K1:** the scans read `Ryft/` and `Shared/`. The folders come from the Ryft target's synchronized groups in the
  pbxproj. `namesAppleAlsoDeclares` is gone. A test pins that `ReadinessSnapshot` is an app type, and that `clear` and
  `load` are not extension members.
- **K2:** `\bRyft\s*\.` is banned.
- **S-a:** the defaults writers are an allowlist, found from `DirectionDefaults.swift` until nothing new turns up. Every
  call must sit inside a Button action. Controls cover `init`, a property initialiser, `onAppear`, `.task`,
  `.onChange`, `body`, `didSet` and the lifecycle methods.
- **S-b:** `suiteName`, `dictionaryRepresentation` and `CFPreferences` are banned. `DirectionDefaults(store:` may
  appear only in its own file.
- **S-c:** `UIApplication`, `shortcutItems`, `setAlternateIconName` and `.open(` are banned.
- **S-d:**
  - T4 bans `contentsOf:`, `URL(string` and `https?://` literals.
  - T6 watches `figma.com`, asserts three configured hosts, and states that unwatched hosts are not checked.
- **S-e:**
  - T2 no longer allows `UserDefaults` in the host block.
  - `AppLauncher.main()`'s names are allowlisted, and `cancel…(` is banned.
  - The tripwire may interpolate only the scheme and the host. Its body must be exactly the assertion and
    `return false`.
- **S-f:** T9 pins every link of the B1 trace by pattern: the assert is the first statement of
  `TrainStore.init(opening:)`, the escapes in `opensInLaunchOrder` are exact, and only `AuthService` sets
  `resolvedAtLaunch`. A runtime probe in the app module, `Ryft/Direction/Launch/DirectionAssertionProbe.swift`, proves
  assertions are live, which the git-ignored xcconfig could otherwise change.
- **S-g:** T9 scans `Shared/` and follows protocols and typealiases that refine an entry-point protocol. The intent
  bodies are allowlisted. Two more pins:
  - only `RyftApp.swift` assigns `hasAccount` and `isRestoring`;
  - `Info.plist` has no scene manifest, shortcut items or user-activity types.
- **S-h:** only `DirectionLog.swift` builds a `Logger`. `privacy: .public` and interpolation in log calls are banned.
- **S-i:** `DirectionProfileRowTests`: the row writes only `direction.prototype = true`, never exits, and sits inside
  `#if DEBUG`.
- **Nits:**
  - lookups by string are banned;
  - only top-level Direction types shadow app types;
  - T5 checks a closed list of today's eight overlapping keys.

### Captures (lead)

The first real capture run found two faults in the capture host. Both were fixed by the test-engineer, and the
captures were re-run:
- The PNGs were 16-bit Display P3, which the compare script refuses. The host now renders with
  `preferredRange = .standard`: 8-bit sRGB, so a token's hex is the same hex in the PNG. A test pins this.
- The content sat 59 pt too low: the host added the device's safe area on top of the window's own. The host now adds
  only the difference, and a test pins the safe area at 59 / 34.

## Slice 2 · Components (2026-12-12)

Two reviewers, read-only and in parallel, on the uncommitted slice 2 diff. Neither found a blocking issue. Every
review finding is recorded below. Round 4 used the existing English capture for comparison and an isolated render for the Off shadow. The lead runs the hosted gate and recapture.

| # | Reviewer | Finding | Severity | Fix |
|---|---|---|---|---|
| CR1 | code-reviewer | `DirectionSleepDial`: the drag's start time is kept in `@State` and cleared only in `onEnded`. A cancelled gesture leaves it stale, so the next drag jumps. | should-fix | The drag start uses @GestureState and resets on cancellation or completion. |
| CR2 | code-reviewer | `direction-compare.py` erases text runs and compares only their boxes, so the text colour is never checked. | should-fix | Each run compares one core ink colour exactly. The self-test varies antialiasing and then changes one foreground channel. The bundle exposes the D-L6 metric delta. |
| CR3 | code-reviewer | Leftover `#require(nodes.first { … })` in `DirectionSurfaceTests` and `DirectionComponentCatalogTests`. | should-fix | Bound the inventory row, selectable button and accessory nodes before #require in both suites. |
| CR4 | code-reviewer | The sleep dial's handle test doesn't check that the two hit targets don't overlap. | should-fix | Separated overlapping square hit frames. Checked 1,728 time pairs and added hosted frame assertions across midnight and at coincidence. |
| CR5 | code-reviewer | `instrumentLabels` passes if any one node has a label. | nit | The hosted test checks every specimen’s expected localized label and value presence, including all three sleep-dial labels and the formatted weekday. |
| CR6 | code-reviewer | The bars' VoiceOver value lists bar heights in points. | nit | Bars accept an optional domain value. The sample announces Sleep alone. |
| UV1 | ui-validator | Text runs are 2–4 pt narrower. No bundled Inter face reproduces Figma, so "face metrics" isn't proven. | should-fix | Retested Figma tracking 0, +0.10/+0.15/+0.20 pt, and the available bundled faces. Recorded each width as unexplained, accepted. |
| UV2 | ui-validator | tab-bar: 59 differences, but `compare.md` explains 3 (paint extent, pill geometry, the glyph edges). | should-fix | Reconciled all 59 diagnostics by variant and category in compare.md, including the three set-level diagnostics and the exact report excerpt. |
| UV3 | ui-validator | sleep-dial: the arc was offset (y 137 against 134) and filed as accepted. | should-fix | Round 3 fixed Wake shadow coverage. The rebuilt column in compare.md uses the earlier supplied bundle. |
| UV4 | ui-validator | toggle Off: thumb shadow `#BFBFC5` against `#B4B4BC`; the PNG gives the value. | should-fix | Fitted the Off thumb shadow to the saved PNG. The isolated native render now samples #B4B4BC at (110, 49), previously #BFBFC5. |
| UV5 | ui-validator | The announcement card's VoiceOver drops "New" and the link text. | should-fix | Combined badge, title, detail and link inside the open button label. The hosted test checks those texts and both open and dismiss actions. |
| L1 | lead | Round 3 hand-traced the Train glyph inside `DirectionTabBar`, against D-A7. | should-fix | Train SVG 6ebaa4c07ba70e6b is absent from the saved assets. direction-icons.py generates DirectionGlyph.trainTab from the round 3 trace with nodes 131:547 and 131:566 named in the output. |

## Slice 3 · Tabs (2026-12-12/13)

Two reviewers, read-only and in parallel, on the uncommitted slice 3 diff (code-reviewer) and on the round 3 captures
(ui-validator). Neither found a blocking issue. Fixes by Codex (tasks 5 and 6), verified by the lead's build, hosted
tests and recapture.

| # | Reviewer | Finding | Severity | Fix |
|---|---|---|---|---|
| CR1 | code-reviewer | After Quick Add opens and closes, the shake responder has lost first responder, so a shake does nothing and Reset / "Open the current app" are unreachable. A shake while Quick Add is open sets `showsControls` under a presented sheet. | should-fix | Root and shell share one sheet presenter: a shake replaces Quick Add with the controls, and every dismissal re-arms the responder. Hosted test `DirectionShellTests.quickAddShakeResponder()`. |
| CR2 | code-reviewer | `DirectionShellTests` built a scenario store on `.standard` defaults. | should-fix | A throwaway defaults suite. |
| CR3 | code-reviewer | `NSArray` cache keys hash by count, so every key shares a bucket. | nit | String keys (`weight/size`). |
| CR4 | code-reviewer | `DirectionInterVariable` lacks a `Sendable` story for strict concurrency. | nit | `@unchecked Sendable`, with the reason. |
| CR5 | code-reviewer | Hidden tabs keep scroll views live, so the status-bar tap-to-top does nothing. | nit | Hidden tabs are `scrollDisabled`; position is kept. |
| CR6 | code-reviewer | `journalHeadlines` compared fixture constants with themselves. | nit | Removed; `deviceReadoutFormats()` checks the formatted values. |
| CR7 | code-reviewer | The glass backdrop renders a second copy of the content. | nit | Not changed: it is how D-L7/D-L21 build glass without a system material; drawing cost only. |
| UV1 | ui-validator | AX3: Train's goal/target lines and Today's HRV line sit on the card's bottom edge (fixed heights). | should-fix | Text-holding heights are minimums with the frame's padding. |
| UV2 | ui-validator | AX3: Fuel's Daily balance columns sit 3 pt left of the title; the title nearly touches "Eaten". | should-fix | Columns align to the 18 pt content edge. |
| UV3 | ui-validator | AX3: Train's Active time bars fill about 40% of the card. | should-fix | Bars span the inner width. |
| UV4 | ui-validator | AX3 German: the tab bar stacks four capsules over about 40% of the screen. | should-fix | One bar, label size capped at accessibility sizes, at most two rows. |
| UV5 | ui-validator | AX3: delta dots sit below the text midline and touch the digits. | nit | Centred on the first line with a 4 pt gap. |
| UV6 | ui-validator | Quick Add: the frame's divider between the two Recent rows is missing. | nit | Drawn from the read if present (task 6 report). |
| C1 | compare | Today's Sleep `%` clipped and the duration 7 pt left; Fuel's kcal pills 2 pt right; Health's chevrons 2 pt off; AX3 avatar initials overhang. | should-fix | Fixed from the reads; initials capped at `.xxxLarge` inside the 38 pt avatar. |
| L1 | lead | D-A9's `opsz` = size narrowed titles and scores by up to 6.5 pt. | should-fix | D-L33: `opsz` fixed 14. |
| L2 | lead (Unit plan) | `ReduceMotionScanTests` failed: "Log meal"'s tab switch used `withTransaction(transaction)` with a prebuilt transaction, which the scan can't read. | blocking | `withTransaction(\.disablesAnimations, reduceMotion) { … }`; the scan and every Direction suite pass (104 tests). |

## Slice 4 · Details (2026-12-13)

Two reviewers, read-only and in parallel: the code-reviewer on the uncommitted slice 4 diff, the ui-validator on the
first capture round (`build/scratch/s4-{en,de}-images`). Codex's compare (`compare.md` → Slice 4) found the same
items and more. Neither reviewer found a blocking code issue; the ui-validator found three visible ones. All were sent
to Codex in one task (`briefs/slice-4-codex-3-fixes.md`) and verified by the lead's gate, hosted tests and recapture.

| # | Reviewer | Finding | Severity | Fix |
|---|---|---|---|---|
| CR1 | code-reviewer | Today's glow, focus cutout and dock backdrop keyed on an empty Today path: they vanish during a push and jump back after a back swipe. | should-fix | Today owns its glow; cutout and backdrop follow page geometry (task 3). The Focus shadow regressed to `#F8F8F8` and is restored in task 4. |
| CR2 | code-reviewer | The new tests had not been run (trap 8). | should-fix | The lead ran them on the simulator: `DirectionDetailNavigationTests`, `DirectionPresentedRootTests` and the scans pass. |
| CR3 | code-reviewer | The Effort push inside Select activity animates with Reduce Motion on. | nit | `withTransaction(\.disablesAnimations, reduceMotion)`. |
| CR4 | code-reviewer | A shell-wide `.transaction` changed slice 3's Quick Add and tab animations. | nit | Limited to path changes. |
| CR5 | code-reviewer | Effort's `paths[.train] = []` branch untested. | nit | `saveFromLoadReturnsToTrainRoot`. |
| CR6 | code-reviewer | Effort's `DragGesture(minimumDistance: 0)` steals vertical scrolls; at values other than 7 VoiceOver reads only a number. | nit | Horizontal-only drag, tap kept; VoiceOver says "n of 10" at every value (D-L39). |
| UV1 | ui-validator | Sleep debt tile wraps to two lines (88 pt against 76), EN and DE. | blocking | MetricTile omits an empty unit; one line in 76 pt. |
| UV2 | ui-validator | Muscle groups: the row's state dot sits on the subtitle line, not centred. | blocking | Centred on the row, as drawn. |
| UV3 | ui-validator | RYFT Age shows German decimals in English. | blocking | Every number follows the current locale (D-L38). |
| UV4 | ui-validator | Pushed pages 4 pt low; ghost text at the top of RYFT Age and Nutrition score; Load units "hr"/"kCal"; a dot on Nutrition · Quality's zero row. | should-fix | Fixed in task 3. The 4 pt shift had also moved the tabs; restored. |
| C1 | compare | Stage Row's % clips; Recovery card captions not white (D-L6 exception); Fat `#B9B9C2` instead of `#C9C9CF`; search glyph and date pill 2 pt off; Nutrition rows 2–3 pt high; RYFT Age "years" weight. | should-fix | Fixed in task 3, confirmed by compare round 2. |
| C2 | compare (round 2) | 2–5 pt offsets left on Recovery, Sleep, Train · Load, Nutrition score and Quality, RYFT Age and Stage Row; Today's Focus shadow `#F8F8F8`. | should-fix | Task 4; round 3 confirms each within 1 pt, Focus white again, Today's Sleep card pixel-identical to slice 3. |
| C3 | compare (round 3) | Train · Load's freshness percentages at 12 pt, the frame's 11 pt. | should-fix | Lead: `DirectionDetailHeading(noteStyle:)`, `.small` there; round 4 measures 11 pt. |
| C4 | compare (round 3) | Today's dock glass differs from slice 3 round 5 (9,652 1x pixels, EN and DE). | accepted | Looked at by the lead: same layout, slightly different glass shading under the dock after the cutout change (D-L21 class, D-L42). |
| L1 | lead (Unit plan) | `DirectionComponentCatalogTests.previews()`: `DirectionStateDot.swift`, moved into `Components/` in task 1, had no `#Preview`. | blocking | Preview added with the three state tokens. |
| L2 | lead (Unit plan) | `RyftNavigationTests.theKeyboardLeavesTheDockedBarAlone` failed in the full plan. | flaky | Passes alone (7/7). An app test this branch doesn't touch; another hosted test's keyboard (trap 13, D-L28). |

## Slice 5 · Profile (2026-12-13)

Two reviewers, read-only: the code-reviewer on the uncommitted slice 5 diff (while Codex fixed the scroll), the
ui-validator on compare round 2 (`build/scratch/s5-{en,de}-r2-compare`). Neither found a blocking issue. The lead's
hosted tests and captures found two more. Fixes went to Codex in the same task where possible
(`briefs/slice-5-codex-3-fixes.md`) and were verified by the gate, the hosted tests and a recapture.

| # | Reviewer | Finding | Severity | Fix |
|---|---|---|---|---|
| CR1 | code-reviewer | Back in the Profile pages called a bare `dismiss()`, so pops slid with Reduce Motion on. | should-fix | Every Back, Close and Plus exit uses `withTransaction(\.disablesAnimations, reduceMotion)`. |
| CR2 | code-reviewer | An `#expect` right after the wind-down tap raced the UI. | should-fix | The tests wait for each state change. |
| CR3 | code-reviewer | Profile's Notifications row said "On" with all four toggles off. | nit | Derived from the store; `notificationsSummaryFollowsEveryToggle`. |
| CR4 | code-reviewer | No test drove the dial's drag gesture. | nit | `wakeHandleDragUpdatesDuration` drives the production `onChanged` handler (a hosted drag can't be synthesised reliably); the device checklist drags it. |
| CR5 | code-reviewer | `DirectionBarRows` and `DirectionFeatureRow` knew about specific screens. | nit | The values are parameters; geometry unchanged (compare: byte-identical). |
| CR6 | code-reviewer | VoiceOver read the dial's duration in a different wording from the screen. | nit | One `DirectionDetailFormat.duration` value. |
| L1 | lead (captures) | Nine captures timed out on the scroll to Data. | blocking | Shot navigation pushes the routes directly; then L2. |
| L2 | lead (compare, hosted tests) | Profile · More was byte-identical to Profile: the scroll to Data never landed; `rowsPushAndPop` and `dataSwitchesSurvivePop` timed out. | blocking | Scroll to the measured end of the overview; the capture fails unless Data sits at y 104 ± 1; the tests wait for each push. All 7 Profile tests pass. |
| C1 | compare | Profile identity 2 pt low and banner corner; emails Carbon instead of Muted; three dividers ⅓ pt high; two captions wrapped a word early. | should-fix | Fixed from the reads; round 2 confirms each. |
| UV1 | ui-validator | Profile's "Synced 07:12 · Apple Health, Garmin" is Carbon; the frame draws Muted with the dot. | should-fix → accepted | "Synced" is a state: D-L6 (the owner's Quality rule) makes states Carbon with a dot. Splitting the line would build it from fragments. |
| UV2 | ui-validator | Legal text: "RYFT" moves to line two of "2. Why" (the run is 0.7 pt wider than the 329 pt box). | accepted | D-L33 Inter residual; the box keeps the frame's width. |
| UV3 | ui-validator | German wording: "Mahlzeit per Foto / … loggen" repeats; "Auf Heute, …" reads better as "In Heute, …". | nit, open | Owner wording from `strings.json` (reviewed in D-L18); left for the localization pass. |
| L3 | lead | `[error] Cycle detected through attribute` in the capture log. | pre-existing | Present 6 times in slice 4's Unit logs; Codex traced it to Quick Add → Select activity; not a slice 5 regression. |

## Slice 6 · Onboarding (2026-12-13)

Two reviewers, read-only: the code-reviewer on the uncommitted slice 6 diff, the ui-validator on compare round 1
(`build/scratch/s6-{en,de}-compare`). Neither found a blocking issue. Fixes went to Codex in two rounds
(`briefs/slice-6-codex-2-fixes.md`, then the ui-validator items in the same task) and were verified by the gate, the
hosted tests and compare round 2.

| # | Reviewer | Finding | Severity | Fix |
|---|---|---|---|---|
| L1 | lead (gate) | `check-rounding.py`: About you's birth year through `.number`. | blocking | `IntegerFormatStyle` without grouping, as Profile does. |
| L2 | lead (hosted tests) | `DirectionProfileNavigationTests.rowsPushAndPop` timed out on the second General → Data scroll; `DirectionOnboardingFlowTests.startsAndLogOut` queried the avatar before it appeared. | blocking | Both wait for their own state (scroll settled; avatar and cover present) in their own window. |
| CR1 | code-reviewer | Log out dismissed Profile with animation under Reduce Motion. | should-fix | `withTransaction(\.disablesAnimations, reduceMotion)`, as Close does. |
| CR2 | code-reviewer | Buttons advanced from the top of the stack, so a double tap skipped a screen. | should-fix | `advance(from:)` guards the button's own route; `doubleTap()`. |
| CR3 | code-reviewer | "Read the privacy policy" was inert only through a special case. | nit | An explicit empty action. |
| CR4 | code-reviewer | All set could be swiped back to Notifications, though the frame has no Back. | nit | No back swipe on All set. |
| CR5 | code-reviewer | Log out was tested only from an empty path; Open Today had no hosted test. | nit | `openTodayAndLogOut()`. |
| CR6 | code-reviewer | No test pinned which button is the alternate. | nit | `buttonRoles()`. |
| C1 | compare | Six English line breaks, Welcome `%` 5 pt low and card corners, field readouts 26 → 28 pt, 7a badge rim, Apple Health shadow and corner, notification R 2 pt low, hero tiles 3 pt off. | should-fix | Fixed from the reads; round 2 checks each (`compare.md` → Slice 6). |
| UV1 | ui-validator | German Account caption names a „Weiter“ button that doesn't exist. | should-fix | D-L58: „Mit der Anmeldung stimmst du …“; still two lines. |
| UV2 | ui-validator | German Goal heading and 7a subtitle leave an empty line (slots fixed to English line counts). | nit | D-L58: natural heights with Figma's 10 pt gap; English unchanged. |
| UV3 | ui-validator | German estimate "Max. Puls 188" lost its unit. | nit | D-L58: „Max. Puls 188 bpm …“. |
| UV4 | ui-validator | VoiceOver read the Apple Health drawing as "Health Access, Turn On All", as if actionable. | nit | One static element, "Preview of the Apple Health access screen" (prototype key, D-L29). |
| UV5 | ui-validator | All set's filled "Tonight" dot isn't announced as current. | nit, open | The rows read in order; no drawn state to name. Left for integration. |
| UV6 | ui-validator | Welcome's `%` came from the system locale, not the environment's. | nit | The environment locale. |
| L3 | lead (Unit plan) | Full plan on the iPhone 17 Pro: `RyftNavigationTests.theKeyboardLeavesTheDockedBarAlone`, `ProfileSubpagesHostedTests.reportBarLines` and `ImportNocturneTests.ax3` failed; nothing in `Direction`. | flaky | All three classes pass alone. App tests this branch doesn't touch; parallel hosted load and another test's keyboard (trap 13, D-L28; slice 4 L2). |

## Codex review of slices 1–5 (head architect)

The head architect had Codex review slices 1–5 and fix eight findings in the worktree (2026-12-13). The lead verified
the fix round with the gate, the Direction suites, `PresentedRootTests`, `ReduceMotionScanTests` and a re-capture
(`build/scratch/fixes-{en,de}-compare`, compare.md → Slice 3).

| # | Reviewer | Finding | Status | Fix |
|---|---|---|---|---|
| CX1 | Codex | The launch switch read system and Xcode arguments (`-AppleLanguages`, `-AppleLocale`, `-com.apple.*`) as its own. | fixed | Ignored with their values; `DirectionSwitchTests`. |
| CX2 | Codex | The no-network test passed when a request went to a host it didn't list. | fixed | The recorder blocks and records every request; the test fails on any host, with a control test on an unrelated host. |
| CX3 | Codex | `direction-compare.py` dropped stroke contours and ink colour. | fixed | Kept; a negative self-test, 16 self-tests pass. |
| CX4 | Codex | Shake didn't open the controls from full-screen covers. | fixed | Shake opens them from Profile and its pages, Effort and RYFT Plus. |
| CX5 | Codex | Reset left the shell's state (tab, paths, Health's selection). | fixed | A fresh shell identity per Reset; tests through a mounted root. The gate found both new tests red (the Temp chip was looked up before it reached the accessibility tree; the app case walked onboarding with an ambiguous Continue); Codex fixed the tests in two rounds of the same task, green on the simulator. |
| CX6 | Codex | Tab bar and Quick Add glass sampled a static backdrop. | fixed | They sample the active tab's content at its scroll offset; the dock moved on all four tab roots, within the glass class. |
| CX7 | Codex | Train's comparison caption was a fixed string. | fixed | The period comes from the fixture through a catalog format (EN, DE); the catalog is regenerated (604 keys). DE „+12 % ggü. 7 T. davor“ fits. |
| CX8 | Codex | The tab labels are capped below AX3. | kept | Kept under D-L35. |

## Slice 7 · No device

The code-reviewer covered the no-device flow and its hosted tests. The ui-validator findings were checked against the round-2 captures on iPhone 15 Pro, iOS 27.2. The lead’s final gate passed lint, style, the strict build, all Direction suites, PresentedRootTests, ReduceMotionScanTests and the device Debug build. [Final Direction test result](../../../build/scratch/s7-direction-final.xcresult) · [Round-2 frame comparisons and German captures](compare.md#slice-7--no-device)

| ID | Finding and fix | Verification |
|---|---|---|
| CR1 | Quick Add could leave a device destination on another tab. Saving or closing Add sleep clears all tab paths when the scenario class changes. | `sleepDestinations` passed. It saves from device Health’s RYFT Age, revisits the no-device Health root and checks the Close return to morning Today. |
| CR2 | Changing scenario could replace the shell under the open controls. The picker requests dismissal before changing scenario. | `scenarioFromControls` passed. It opens controls over device Sleep, drives the picker’s binding, checks the old scenario and generation at dismissal, then checks the increment and the visible morning root. |
| CR3 | Direct drag calls missed swapped accessibility bindings on the sleep dial. Exercise the hosted Bedtime increment and Wake decrement. | `dial` passed. Each action moves only its own time and updates the tiles and duration (450 → 445 → 440 min). |
| CR4 / UV3 | The 40 pt soreness and sleep-quality capsules now have a 44 pt outer hit area. | `onboardingAndCheckIn` and `sleepDestinations` passed. All seven hosted button frames measure at least 44 × 44 pt. `everyUseNamesTheTable` also passed after the localized chip use was corrected. |
| CR5 | Replaced fixture self-comparisons with assertions on the checked-in Readiness accessibility node. | `onboardingAndCheckIn` passed with both 68 and the localized 61–75 range in the announcement. |
| UV-a | D-L59 retains the morning card padding. | The 334 pt English explanation wraps to two lines in its 329 pt content area. |
| UV-b | Kept native subtitle wrapping across widths and Dynamic Type sizes. | Both layouts allow 349 pt. The first line measures 330 pt in the frame and 318 pt in the capture, which keeps “a range.” together. |
| UV-c | Top-aligned headings next to pills and raised Quality and Consistency. | Readiness, Quality and Consistency match at y = 248, 522 and 472 pt. Strain starts at 552 vs 553 pt on both Today screens. Its bottom ink edge matches. |
| UV-d | Lowered the inline morning Sleep title 2 pt and subtitle 3 pt. | Both lines now match the frame at y = 461 and 483 pt. |
| UV1 | Stacked the Estimate pill below the Readiness heading at accessibility sizes. | Both German AX3 Today captures show “Bereitschaft” and “Schätzung” intact. |
| UV2 | Restored the card’s bottom inset when the German Add sleep action stacks. | The German default capture has 42 px (14 pt) below “Schlaf eintragen”. |
| UI nits | Aligned the AX3 saved-state dot to the first line, added space between AX3 Health values and charts, and restored the German device-row translation. | The dot sits beside “Check-in”. Health shows gaps of 16 pt after “68” and 14 pt after “7h 40m”. German default Health reads “Schaltet alles oben frei”. All six German default screens fit. |
| L-R | Lead revert check — the fix round’s shell identity (`.id(store.resetGeneration)` and the `reset()` increment) was reverted locally. | `resetMountedShell` and both `resetFromControls` cases failed on their reset assertions with timeouts “Today at its fixture root” and “Today selected with the fixture briefing”. The lead restored the change and left the revert uncommitted. |
| L-U | Unit plan on iPhone 15 Pro before the last two-test fix had six failures outside the slice. D-L28 records the known device-type failures. | `TodaySheetsRyftTests.fitsAndReaches` ×2, `RyftNavigationTests.theKeyboardLeavesTheDockedBarAlone` ×2, `NocturneGateSweepHostedTests.promptAnswersPinnedOrInline` and `ImportNocturneTests.ax3`. The two in-slice failures, `everyUseNamesTheTable` and `scenarioFromControls`, were fixed. All Direction suites then passed. |

### Files in this slice

- **Screens** under `Ryft/Direction/Screens/` — `NoDevice/DirectionNoDeviceToday.swift`, `NoDevice/DirectionMorningCheckIn.swift`, `NoDevice/DirectionAddSleep.swift`, `NoDevice/DirectionEnteredSleep.swift`, `NoDevice/DirectionNoDeviceHealth.swift`, `DirectionAppShell.swift`, `DirectionRoute.swift`, `QuickAdd/DirectionQuickAdd.swift`.
- **Type, state and fixtures** under `Ryft/Direction/` — `Design/DirectionTextStyle.swift`, `Scenario/DirectionScenario.swift`, `Controls/DirectionControlsSheet.swift`, `Mock/DirectionNoDeviceFixtures.swift`.
- **Shared components** under `Ryft/Direction/Components/` — `Controls/DirectionFilterChip.swift`, `Instruments/DirectionSleepDial.swift`, `Surfaces/DirectionBannerRow.swift`, `Surfaces/DirectionMetricTile.swift`.
- **Strings** — `scripts/direction-strings.py`, `scripts/direction-strings-extra.json`, `Ryft/Direction/Resources/Direction.xcstrings`.
- **Tests and captures** — `RyftTests/Direction/DirectionNoDeviceFlowTests.swift`, `DirectionShellTests.swift`, `DirectionScreenshotTests.swift`, `DirectionShotNavigation.swift`, `DirectionStringTableTests.swift` in the same folder, `scripts/direction-shots.sh`, `scripts/direction-compare.py`.
- **Slice docs** — `README.md`, `decisions.md`, `compare.md`, `review.md`, `figma/frames.md`, `figma/calls.md` and the six `figma/frames/139-*.interactions.md` files.

## Slice 8 · States

The read ledger contains 47 unique calls, with a peak of six in any rolling minute. All 25 reference PNGs have the same 409 × 868 delivery size, including the 8 pt border around the 393 × 852 frame. The saved design contexts supply the layout measurements. The per-frame capture names and source calls are in [compare.md](compare.md#slice-8--states).

| Review class | Coverage |
| --- | --- |
| 1 · Consent and withdrawal | Outside this slice. Sign-in and Consent are local prototype routes. |
| 2 · Stale state | Both completion orders passed in `staleCompletion`. Each scenario owns its deadlines. |
| 3 · Account switch | Both provider cases in `signInAgain` returned to device Today in the lead’s first hosted run. The revised `busyAtZero` checks the local Today retry and continued sign-in. |
| 4 · Once only | Outside this slice. The first-appearance timing test passed for all 13 loading destinations. |
| 5 · Offline queue | Outside this slice. Offline reads the frozen last-sync fixture. |
| 6 · Failure paths | The three retry journeys, the Details card assertions and the elapsed-time countdown passed on the lead’s simulator. |
| 7 · Flags and config | The Debug-only, switch and launch-argument tests passed. The clock used at launch defaults to live. The hosted smoke test injects a held clock when building the same root. |
| 8 · Secrets and logs | The isolation suite passed. The request ID comes from a fixture. The state views use local routing and introduce no logging, external sign-in, purchase or clipboard calls. |
| 9 · Version numbers | Outside this slice. |
| 10 · What the user reads | The round-3 catalog contains 609 English and German keys. All 25 hosted content checks passed. Inspected 25 German default and 11 German AX3 captures. Round 2 confirms that empty Fuel at AX3 now shows Frühstück and Hinzufügen intact on separate lines. Checked the state actions’ 44 pt hit areas, the request ID and the spoken countdown. [Measured comparisons and recaptures](compare.md#slice-8--states) |

The lead’s round-2 strict build ended with `TEST BUILD SUCCEEDED`. Both 96-case screenshot runs passed on iPhone 15 Pro, iOS 27.2. The 223 published images include 31 component PNGs. The nine visual fixes landed. The combined hosted run recorded two 60.000 s failures, in `everyScenarioRendersQuietly(_:)` and `scenePhasesAreQuiet()`. The isolated smoke suite passed. [Per-frame evidence and 151 baseline comparisons](compare.md#slice-8--states)

### Round 2 findings

| Finding | Fix | Verification | Capture impact |
|---|---|---|---|
| CR1 | At zero Busy retries Today. Its six drawn targets are the avatar and dock controls. None is a retry. The cancelled or superseded countdown cannot initiate a retry. | `busyAtZero` advances the virtual clock 30 s, checks Today’s skeleton, advances 1,600 ms and checks the briefing and selected tab. Hosted rerun needed. [Interaction read](figma/frames/144-3306.interactions.md) | Live Busy changes at zero. The still is held at 30 s. |
| CR2 | Replaced the 13 loading-only frame assertions with 13 full loading journeys. Each opens the destination, inspects the visible skeleton, advances 1,600 ms, reads a content-specific accessibility element, leaves and returns. | `loadingVisits(_:)` checks the returned content and that the clock received no new sleep registration. The lead’s serial run passed eight journeys. Four tab cases timed out looking for retained controls to disappear, and Recovery matched the briefing text on Today after the pop. Round 5 checks the selected tab with its root content and identifies Recovery by its “What moved it” heading. The revised tests passed strict type-checking and await the hosted rerun. [Round-4 case results](../../../build/scratch/s8-r5/r4d-tests.json) | Tests only. |
| CR3 | Tab, pushed destination, cover and nested Plus loading tasks key their work on the visible timing object. A fresh timer for the same visible screen now starts. | `replacesVisibleDeadline(_:)` replaces the timer halfway through a load on Today, Recovery and Plus and checks the old and new deadlines separately. Hosted rerun needed. | A retry during a live load can change when content appears. The captures use held clocks. |
| CR4 | The injected test clock keeps independent continuations. Advancing resumes due waiters and cancellation removes and resumes only its own waiter. | `independentSleepers()`, the 13 `firstAppearance(_:)` cases and `busyCountdown()` passed on macOS with the same timing sources. | Tests only. |
| CR5 | Re-selecting Today retains Calibrating, Offline, Sync Error and Busy. Leaving Today still returns to device. | `reselectToday(_:)` activates both tab buttons and checks both outcomes for all four scenarios. Hosted rerun needed. | Changes a tab re-tap after arrival. |
| CR6 | Each state-flow case creates a UUID-named defaults domain for its store and root and removes the domain after use. | `flowDefaultsAreIsolated()` drives the store’s switch action and checks that only its assigned suite received the write. Hosted rerun needed. | Tests only. |
| CR7 | The empty journal view accepts Train, Fuel and Health through its own three-case type. The shell handles Today through its usual path. | `emptyJournals()` checks the mapping against every tab. The exhaustive switch contains no Today fallback. | Same three rendered journals. |
| Timeout | The shared `HostedWindow` admission loop let a new caller overtake a sleeping waiter. Both `HostedWindow.run` and `automationAroundAWindow` now acquire the same queue and release ownership directly to the oldest waiter. Cancellation removes a waiter without opening another window. The two smoke checks start their process baseline while queuing and complete it before rendering. The smoke tests now wait for the actual mount and observed scene phase instead of consuming a fixed number of polls. | The [admission replay](../../../build/scratch/s8-compare-r2/admission-replay.tsv) admitted the new arrival first under the old loop and the queued caller first after the fix. `queuedWindowGoesFirst()` and `cancelledWindowWaiter()` passed with the replacement. The two smoke tests still render the real root and check requests, defaults, shortcuts and notifications. The lead confirmed both smoke tests passed under combined load on the round-4 tree. | Test scheduling only. |
| Sign-in error | Documented the intentional onboarding start for both launch-start values. | The screenshot and the smoke test’s route assertion both cover the Account error. | Documentation only. |

The Unit plan sets `defaultTestExecutionTimeAllowance` to 60 s and enables test timeouts. Its parallel width is four and its test ordering is random. The allowance includes setup and time waiting for the single hosted window. The isolated first scenario took 39.941 s, subsequent scenarios 0.231–0.621 s, and the isolated phase check 0.393 s. In the combined run two state-frame cases took 13.49 s and 22.54 s, including their queue time. Other hosted suites continued to complete while the smoke tests waited. The former 25 ms polling loop gave the next case in a suite an opportunity to reacquire the window before a queued test woke. Slice 8 added repeated window acquisitions for 25 frame cases and the state journeys. The timeout attachments contained no stack samples, so the exact split between cold setup and queue time is unavailable. [Unit plan](../../../TestPlans/Unit.xctestplan) · [Combined and isolated timings](../../../build/scratch/s8-compare-r2/hosted-timings.tsv) · [Portable clock and admission tests](../../../build/scratch/s8-compare-r2/clock-tests.log)

The post-fix app and changed iOS test sources type-checked with warnings treated as errors. The portable run passed 46 tests across eight suites, including the isolation, catalog, literal, presentation, Debug-only and Reduce Motion scans. [Source test log](../../../build/scratch/s8-compare-r2/source-tests.log)

Local `make style` exited 0. Local `make lint` stopped at the CI cleanup lock fixture when the sandbox denied `/bin/ps`. All preceding recipe commands exited 0. The seven commands following the fixture also exited 0 when run separately. The built-in exercise comparison reported its normal skip because the platform checkout is absent. [Make recipe exit codes](../../../build/scratch/s8-compare-r2/lint-commands.tsv) · [Remaining lint commands](../../../build/scratch/s8-compare-r2/lint-after.tsv)

### Round 3 visual findings

| Finding | Fix or disposition | Verification | Capture impact |
|---|---|---|---|
| UV1 · Calibration count | Round 4 confines the 76 pt count slot to the default frame. At scaled sizes one VStack measures the text, a 13 pt gap and the bars together. | Verified in round 5. English AX3 clears the count by 76 native pixels (25⅓ pt), up from a 4⅔ pt overlap. German clears it by 93 px (31 pt). Both meet the 13 pt criterion. [Native pixel measurements](../../../build/scratch/s8-compare-r5/ax3-spacing.tsv) · [English AX3](../../../build/scratch/s8-compare-r5/calibrating-today-en-ax3.png) · [German AX3](../../../build/scratch/s8-compare-r5/calibrating-today-de-ax3.png) | Only English Calibrating AX3 changed. German AX3 and both defaults match round 3 byte for byte. |
| UV2 · Calibration footer | The AX card adds 18 pt of bottom padding inside its 180 pt minimum height. | Round-5 caption-to-edge clearance is 57 px (19 pt) in English and 75 px (25 pt) in German. [Native pixel measurements](../../../build/scratch/s8-compare-r5/ax3-spacing.tsv) | Both AX3 footers meet the 18 pt criterion. |
| German HRV comparison | The last-sync Recovery card uses “+9 % ggü. 7 T.”. | The complete comparison fits on one line, including the final period, in all four German captures. [Offline default](../../../build/scratch/s8-compare-r3/offline-today-de-default-hrv.png) · [Offline AX3](../../../build/scratch/s8-compare-r3/offline-today-de-ax3-hrv.png) · [Sync Error default](../../../build/scratch/s8-compare-r3/sync-error-de-default-hrv.png) · [Sync Error AX3](../../../build/scratch/s8-compare-r3/sync-error-de-ax3-hrv.png) | German Offline Today and Sync Error, default and AX3. |
| Banner apostrophes | Retained the straight apostrophe in “You're offline” and the curly apostrophe in “Couldn’t update”. | Both catalog entries match their respective frame reads. [Offline](figma/frames/137-1857.tsx) · [Sync Error](figma/frames/144-3102.tsx) | None. |
| Wrapped status dot · Loggen · Copy details | Retained the shared status-line layout to preserve earlier captures. “Loggen” fits the frame width. Copy details is intentionally inert. | [State interaction notes](README.md#states) | None. |

The lead’s strict round-5 build and both 96-case screenshot runs passed. All 223 attachments were verified and published. All 151 earlier captures match the baseline exactly. Three of the 72 state captures changed from round 3. English Calibrating AX3 gained clearance. German Loading Muscles and English Sign-in Error vary by one level at two and one native header pixels respectively. The lead also confirmed both hosted AX3 spacing cases passed on the round-4 tree. [Inventory](../../../build/scratch/s8-compare-r5/inventory.tsv) · [Baseline](../../../build/scratch/s8-compare-r5/regressions.tsv) · [Round-to-round comparison](../../../build/scratch/s8-compare-r5/r3-r5.tsv)

### Files changed in round 2

- `Ryft/Direction/Screens/` — `DirectionAppShell.swift`, `Profile/DirectionRyftPlus.swift`, `States/DirectionEmptyTab.swift`.
- `RyftTests/Direction/` — `DirectionStateFlowTests.swift`, `DirectionLoadingFlowTests.swift`, `DirectionStateTimingTests.swift`, `DirectionNoSideEffectsHostedTests.swift`, `DirectionHostedWindowAdmissionTests.swift`.
- `RyftTests/HostedAccessibility.swift` — the shared admission bug affected both window entry points.
- Slice notes — `README.md`, `decisions.md`, `compare.md`, `review.md`.

### Files changed during capture verification

- Design and components — `DirectionLoadingMetrics.swift`, `DirectionStateMetrics.swift`, `DirectionActionButtons.swift`, `DirectionEmptyState.swift`.
- State and shared screens — `DirectionCalibratingScore.swift`, `DirectionEmptySleep.swift`, `DirectionEmptyTab.swift`, `DirectionErrorPages.swift`, `DirectionSkeleton.swift`, `DirectionRyftPlus.swift`, `DirectionSelectActivity.swift`, `DirectionToday.swift`.
- Root, clock and smoke test — `DirectionRoot.swift`, `DirectionStateTiming.swift`, `DirectionNoSideEffectsHostedTests.swift`.
- Catalog source and verification notes — `scripts/direction-strings-extra.json` (restored the earlier key order), `compare.md`, `review.md`.

### Files in slice 8

- `Ryft/Direction/Design/` — `DirectionLoadingMetrics.swift`, `DirectionStateMetrics.swift`, `DirectionStateMessageMetrics.swift`.
- `Ryft/Direction/Scenario/` — `DirectionScenario.swift`, `DirectionStateTiming.swift`.
- `Ryft/Direction/Mock/` — `DirectionDeviceFixtures.swift`, `DirectionStateFixtures.swift`, `DirectionTimingFixtures.swift`.
- `Ryft/Direction/` — `Root/DirectionRoot.swift`, `Components/Controls/DirectionActionButtons.swift`, `Components/Surfaces/DirectionEmptyState.swift`, `Resources/Direction.xcstrings`.
- `Ryft/Direction/Screens/States/` — `DirectionSkeleton.swift`, `DirectionLoadingPage.swift`, `DirectionCalibratingScore.swift`, `DirectionEmptyTab.swift`, `DirectionEmptySleep.swift`, `DirectionErrorPages.swift`.
- `Ryft/Direction/Screens/` — `DirectionAppShell.swift`, `DirectionTabPage.swift`, `Today/DirectionToday.swift`, `Details/DirectionDetailPage.swift`, `Details/SelectActivity/DirectionSelectActivity.swift`, `Onboarding/DirectionOnboarding.swift`, `Onboarding/DirectionOnboardingActions.swift`, `Profile/DirectionProfile.swift`, `Profile/DirectionProfileResourcePages.swift`, `Profile/DirectionRyftPlus.swift`.
- `RyftTests/Direction/` — `DirectionNoSideEffectsHostedTests.swift`, `DirectionStateFlowTests.swift`, `DirectionStateTimingTests.swift`, `DirectionScreenshotTests.swift`, `DirectionShotNavigation.swift`, `DirectionStringTableTests.swift`.
- `scripts/` — `direction-compare.py`, `direction-shots.sh`, `direction-strings-extra.json`.
- Slice documentation — `README.md`, `decisions.md`, `compare.md`, `review.md`, `figma/frames.md`, `figma/calls.md`. The sixteen rows 61–76 each add a TSX, Markdown context and PNG under `figma/frames/`. Fourteen also add an interaction Markdown file. [Artifact paths for each numbered call](figma/calls.md)

## Slice 9 · Writer review

- Stale state (class 2) has regression coverage for closing the card, reselecting its scenario, starting a fresh store over the same defaults and opening the sheet from a different tab.
- Visible copy and controls (class 10) have tests for the two card actions, the score displacement, the sheet exits and their hit areas. The German copy and measured line breaks are recorded in [compare.md](compare.md). Execution of the hosted cases and the native image comparison await the lead's simulator under D-L57.
- Consent, account switching, once-only delivery, offline queues, failed requests, rollout flags, secrets/logging and version allocation (classes 1 and 3–9) are not applicable. The two presentations read local fixtures and use in-memory state. The release identifier comes from the existing profile fixture.

The writer type-checked the Direction sources, flow tests and capture changes against the iOS simulator SDK with warnings treated as errors. A local execution of the scenario store passed all 14 visibility cases, same-run dismissal, fresh-run restoration and the empty-defaults check.

### Lead gate round 1

Profile failed with the shell mounted alone, and failing screenshots froze launch at `.finished`. The fix scopes accessibility hiding to the tabs and dock and removes the painted page copy’s controls from VoiceOver. The announcement journey checks that exactly one card can push Bedtime and wake. Close now compensates for sheet scale. The launch clock tests, source scans and strict Unit build passed. Profile, detail and announcement journeys await a simulator rerun. [All failures, pixel-test repairs and changed files](lead-gate-round-1.md)

[Lead gate round 2](lead-gate-round-1.md#lead-gate-round-2) records the simulator timeouts, launch fixes and AX3 measurements.
