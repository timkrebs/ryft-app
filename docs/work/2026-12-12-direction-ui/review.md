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
