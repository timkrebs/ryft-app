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
