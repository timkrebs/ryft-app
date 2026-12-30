# 0031 — The Ryft light system: light only, square and flat, five topics, Inter and IBM Plex Mono

- Status: **superseded by [ADR 0032](0032-direction.md)** (2026-12-14), except §5's amendment of 2026-12-14 (the app
  icon), which carries over. Accepted 2026-12-09. **Supersedes** [ADR 0016](0016-nocturne-dark-only-and-tokens.md) (Nocturne, dark
  only), [ADR 0029](0029-glass-surface.md) (glass surfaces) and [ADR 0030](0030-light-mode-follows-the-system.md)
  (light mode follows the system).
- Deciders: Tim Krebs (the owner's instruction of 2026-12-09, decisions 1–7 and the structural changes, verbatim in
  `docs/work/2026-12-09-ryft-light/owner-prompt.md`); ios-lead (§8 flag, §9 rollout, and the choices marked
  "decided" below).
- Applies to: `Ryft/Design/Theme.swift`, `Ryft/Design/Typography.swift`, `Ryft/Resources/Fonts/`, `Ryft/Info.plist`
  (`UIAppFonts`, `UIUserInterfaceStyle`), the app root's colour scheme, every shared component in `Ryft/Design`, every
  screen and its previews, the widget at cutover, `CLAUDE.md` and the `ryft-app-conventions` skill.
- Source of truth: Figma file `MAChpyOXAIV6loMbRtzZx4`, page "Design System" (variable collection "Ryft", one mode
  Light; text styles "Ryft/\*"; components "Ryft/\*"; the pixel R) and page "Ryft Redesign (Light)" (61 frames). Every
  other page is ignored: "Prototyp" is the old dark design, "Hell · …" are discarded studies.
- Tables: `docs/work/2026-12-09-ryft-light/tokens.md` (colours, spacing, contrast) and `type.md` (text styles).
  What Figma returned is under `docs/work/2026-12-09-ryft-light/figma/`.

## Context

- **ADR 0016 (2026-11-16)** made the app dark only, with the Nocturne palette, Volt as the signal and three metric
  colours. **ADR 0029 (2026-12-08)** added glass cards behind `app.glass` (merged in #219, off). **ADR 0030
  (2026-12-08)** planned a light mode that follows the system, behind `app.light_mode`, with the Nocturne collection's
  Dark and Hell modes (the docs and tokens merged in #221; its code PRs never started).
- **On 2026-12-09 the owner cancelled that plan** and replaced it with a new design system, drawn in Figma as the
  "Ryft" collection and the page "Ryft Redesign (Light)". Its decisions are not to be reopened. Step 0 closed #220
  (Today `t1` from the old dark frame); the branches stay.
- What is already merged stays in place until this program restyles it: the Nocturne tokens and the glass code behind
  `app.glass` (off). Nothing blocks the build, so nothing is reverted. The baseline for Today (PR 4a) is the classic
  Today on `main`; `today.redesign` is unused there, and #220's compact layout was never merged.

## Decision

### 1. Light only (owner decision 1)

The app has one appearance: light. There is no dark variant, no appearance setting and no launch argument for one.
With the flag on (§8), the root forces `.preferredColorScheme(.light)`, UIKit windows get
`overrideUserInterfaceStyle = .light`, and no screen forces dark. At cutover (§9) `Info.plist` →
`UIUserInterfaceStyle` becomes `Light`. Previews are light only. The dark-only gates
(`NocturneGateTests.noRetiredTokensRemain()`, which rejects `.preferredColorScheme(.light)` anywhere, and
`SignedOutOnboardingTests.noTealNoOldControls()`) change in PR 2, the first PR with a light root: they keep their
assertions for the flag-off path and allow, and test, the flag-on path. ADR 0030's "follow the system" and its two-mode
tokens are void. **Exception: the Dynamic Island** is always black (the system draws it), so Live Activity content
in its compact, minimal and expanded regions uses `paper` as its foreground, never `ink` (18.34:1 vs about 1.15:1).
The Lock Screen presentation follows the light system.

### 2. Square and flat (owner decision 2)

- Corner radius 0 on every card, tile, button, chip, input, sheet content, image and container. No
  `cornerRadius`, `RoundedRectangle`, `Capsule` or `Circle` clip on chrome. (A ring or dot that *is* the data, such
  as a gauge, keeps its geometry; its container is square.) Every sheet, cover and popover the app presents gets
  `presentationCornerRadius(0)` (iOS 16.4+) from `presentedRoot()`, which every presentation already ends with (trap
  1, `PresentedRootTests`), so `SheetFrame` sheets, the Profile sheet and `SubpageScaffold` sheets are all covered.
  PR 3 verifies one `SheetFrame` sheet and the Profile sheet. **Decided:** only chrome the app doesn't control (the
  system share sheet, photo picker, Apple's permission and Sign in with Apple sheets) keeps the system's corner.
- **Provider buttons are an exception.** Sign in with Apple and the Google sign-in button follow their providers'
  guidelines (`docs/GOOGLE_SIGN_IN_BRANDING.md`: Google Sans Medium 14); they get the square shape and the light
  variant where those guidelines allow it (Apple's button takes a corner radius of 0), and keep their own typeface.
- No shadow, blur, material, glass, vibrancy or gradient, including on the tab bar and in charts. Hierarchy comes from
  1 pt lines, flat fills and overlap.
- A 4 pt grid: every padding, gap and fixed size is a multiple of 4, except the 1 pt line and sizes a Figma
  component draws otherwise (`tokens.md` → Spacing).

### 3. Colour: neutrals and five topics (owner decision 3)

- **Neutrals:** `paper` `#FFFFFF`, `panel` `#F0F5EF`, `line` `#CDD7CD`, `ink` `#101611`, `muted` `#505B52`, `forest`
  `#154E42`.
- **Topics, each a primary and a tint:** Recovery green (`#5CC68B` / `#BDF2C5`), Sleep blue (`#B0CDF0` / `#C6E4FF`),
  Strain orange (`#EDAC65` / `#FFDDB0`), Workouts violet (`#B99BEA` / `#E5D5FF`), Nutrition pink (`#E097BC` /
  `#FFDAEA`).
- **Muscle states:** recovered = Recovery primary, recovering = Workouts primary, fatigued = Strain primary. On the
  wire (`FreshnessState`, API.md) "recovered" is `fresh`; the colour lookup takes the decoded state.
- **Gone:** Volt (`signal`, `onSignal`), the metric colours, Sage/Amber/Coral and the score bands. **Decided:** a band
  (low, moderate, high) or an insight's severity is said in words and with a square `ink` status mark, never by hue;
  the topic tint stays the same whatever the value.
- **Contrast** (`tokens.md` → Contrast, computed): every text pair the structure calls for passes 4.5:1 (lowest:
  muted on Workouts tint, 5.17). Under 4.5:1 are muted on every primary (3.02–4.34), forest on Workouts (4.06) and
  Nutrition (4.24) primary, every primary on paper or panel (1.48–2.35) and line on paper (1.48). Hence:
  1. Text on a primary fill is `ink`. A primary is never text.
  2. No chart, ring, bar or muscle relies on colour: every series has a visible `ink` label *and* value, tied to it
     by position or text rather than by hue, plus VoiceOver text naming both. A mark
     whose geometry carries information gets a 1 pt `ink` edge on any ground, because a primary is under 3:1 on paper,
     panel and its own tint alike.
  3. `line` is decorative. A control without a text label whose edge carries its state (switch off track, checkbox,
     radio mark, empty field box) draws that edge in `ink`.

### 4. Type: Inter and IBM Plex Mono (owner decision 4)

- Inter for headings and body, IBM Plex Mono for labels, units, timestamps and tags; the 12 "Ryft/\*" styles in
  `type.md`, with Figma's percent tracking and line-height multiples converted to points.
- Both families are bundled under `Ryft/Resources/Fonts/` with their SIL OFL 1.1 licence files and registered in
  `Info.plist` → `UIAppFonts` (a file edit, no Xcode step).
- **Units (ms, bpm, kcal, min, …) are never upper-cased.** The two caps styles (Utility Caps 11, Micro 10) never
  carry a unit; a label with a unit is two runs.
- Dynamic Type to AX3 on every style except the wordmark; tabular digits on numbers.

### 5. Logo: the pixel R and the wordmark "ryft" (owner decision 5)

The mark is the website's pixel R (source: `plattform/web/src/views/atlas/Art.tsx`, `Mark()`, branch
`web/signal-atlas` at `3667bc23`; recorded here because the app repo can't read `../plattform`):

- An SVG with `viewBox="0 0 4 5"`, filled with the current colour (`fill="currentColor"`).
- Rows, top to bottom, `1` = a filled 1 × 1 cell: `['1110', '0001', '0110', '1010', '1001']`. These are the owner's
  cells (x,y): 0,0 1,0 2,0 / 3,1 / 1,2 2,2 / 0,3 2,3 / 0,4 3,4.
- Each `1` at column x, row y is the path `M x y h1 v1 h-1 z`. The full path:
  `M0 0h1v1h-1zM1 0h1v1h-1zM2 0h1v1h-1zM3 1h1v1h-1zM1 2h1v1h-1zM2 2h1v1h-1zM0 3h1v1h-1zM2 3h1v1h-1zM0 4h1v1h-1zM3 4h1v1h-1z`.
- The website's animated pixel noise (the second `pixel-strip` path) is **not** used. No animation in the app.
- **The launch sequence (ADR 0017) is skipped with the flag on.** `LaunchHost` reads the latched value (§8) before
  its overlay covers the root and, when it is on, shows no animated mark: the root appears on paper at once, and
  VoiceOver isn't held back. ADR 0017 stays in force for the flag-off path; the cutover PR removes the sequence. PR 3
  verifies an eligible cold launch with VoiceOver on.
- The wordmark is lowercase **"ryft"** in Ryft/Wordmark 18 (Inter Semi Bold 18, tracking −8 %), beside the mark as in
  Figma's `Lockup` (`96:679`: a 16 × 20 R and the word, 52 × 20 overall).

**Decided:** PR 3 draws the R as a SwiftUI `Shape` from these rows (ten square subpaths, crisp at any size because
each cell is scaled by an integer multiple where Figma uses 16 × 20, 24 × 30, 48 × 60 and 96 × 120), not as an image
asset. It is filled `ink` on paper, `paper` on ink. VoiceOver reads the lockup as one element, "ryft". The app icon was
out of scope until the owner asks for it (ADR 0016 §4 stays the shipping icon).

**Amended 2026-12-11 (owner, 2026-12-10: "das app logo ändern auf das neue weiße logo"):** the app icon is the pixel R.
Figma has no app-icon frame, so it is built from the grid: `RyftPixelR.cells`, 90 px cells (the R 360 × 450 px, 43.9 %
of the tile's height) centred at (332, 287) on a full-bleed 1024 px square, whole-pixel edges, no anti-aliasing, no
radius, shadow, gradient or text. Light `ink` on `paper`, Dark `paper` on `ink`, Tinted white on black. `make icon`
renders it from the `RyftPaper` and `RyftInk` colour sets (no fonts); `AppIconTests` checks the committed PNGs. Unlike
the screens, the icon is not behind `app.design_ryft`; it ships when its PR merges.

**Amended 2026-12-14 (owner follow-up of 2026-12-13, §2):** since 2026-12-13 the app icon is the RYFT wordmark from
Figma `168:2327` (Default, `AppIcon`). Figma `168:2332` (Dark) and `168:2337` (Tinted) are the alternate icons
`AppIconDark` and `AppIconTinted`. This replaces the pixel R app icon and supersedes the icon description above.
The [original Figma exports](../work/2026-12-12-direction-ui/figma/app-icon/) remain archived.

**Artwork update 2026-12-22.** `make icon` runs `scripts/direction-app-icons.sh`. It checks the three approved
PNGs against `docs/brand/ryft/AppIcon.appiconset/SHA256SUMS` and checks that each is an opaque 1024 × 1024 PNG.
Light supplies Default. Dark and Tinted supply the two alternates. The app keeps its existing manifests.
It copies each choice's PNG into its Any and Dark slots and its picker preview, and puts the Tinted PNG in every
Tinted slot. `RyftTests/AppIconTests.swift` checks the icon and preview manifests, their appearance mapping, and that
the PNGs match the exports and pinned SHA-256 hashes. It also checks PNG format, dimensions, opacity and sRGB.
The icon ships when its PR merges, regardless of `app.design_ryft`. The in-app pixel R lockup stays as described above.

**D3 artwork update 2026-12-25.** The owner approved the black D3 monogram (`#101114`) on warm white
(`#FAFAF7`) for the default icon. Its [opaque 1024 px export](../brand/ryft/AppIcon.appiconset/AppIcon-Light.png)
fills both the Any and Dark slots of `AppIcon` and supplies the default picker image. iOS applies the corner mask.
The separately selectable `AppIconDark` and `AppIconTinted` retain their December 22 artwork and identifiers.
All Tinted slots retain the Tinted original. The proposed D3 alternatives remain unapproved. No selection is reset.

**D3 system appearances, 2026-12-30.** The owner approved the supplied D3 Dark and Tinted exports.
They replace the December 22 artwork in the alternate icons, every tinted slot and the profile previews.
Keep the three system icon identifiers and the user's selection. The primary icon stays black on warm white.
Journal reminders use the app icon presented by iOS. The optional morning score ring is a separate attachment.
The R in the [Direction wordmark](../brand/ryft/RYFT-Ink.svg) has the same silhouette, including its diagonal leg.

### 6. Nutrition is a journal (owner decision 6)

The "Nutrition · Journal" pill (`Ryft/Topic Pill/Nutrition · Journal`) stays wherever Nutrition appears. Nutrition is
never a score tile, never a fifth ring or gauge, and never ranked against the four scores.

### 7. Camera screens are light (owner decision 7)

The meal camera (`n4`) and every other capture screen use light chrome: paper bars, ink controls. The camera preview
itself is the camera's image. ADR 0030 §6's "camera screens stay dark" is void. Today `MealPhotoCamera` presents a
stock `UIImagePickerController` whose controls the app can't restyle, so PR 4d replaces them with the app's own
chrome (`showsCameraControls = false` and an overlay, or a capture view of its own), shares that chrome with the
Debug capture route so only the feed is mocked, and records a device check of `n4` (or the gap) before `n4` counts as
done.

### Structural changes (owner, "what changes structurally")

- **Nav bar:** docked, full width, square, a 1 pt `line` on top, paper fill; the active tab is filled `ink` with
  `paper` icon and label. **Decided:** the light system restyles whatever tab set the app's navigation shows
  (`app.structure_v2`, `AppState`); it never adds or removes a tab and doesn't change how that flag is resolved. With
  `app.structure_v2` on, those are the five of `Ryft/Tabs/*`: Today, Sleep, Fitness, Nutrition, Insights; otherwise
  the old tab set gets the same square, ink-filled style. Reviewing the Figma layout needs both flags on. (API.md asks
  for the old navigation when `app.structure_v2` is absent, while its compiled default is on: an existing mismatch,
  outside this program, listed in the status fragment.)
- **Cards:** `paper` with a 1 pt `line` on the ground; `panel` without a line when nested. Score tiles and highlight
  cards use the topic tint with a 1 pt line; text on them is `ink`, on the Recovery tint `forest`.
- **Controls:** square buttons (primary: ink fill, paper label; secondary: paper with a 1 pt ink edge, per the Figma
  component), chips, switches, checkmarks and status marks. Icon buttons are 44 pt; chips and text links keep their
  drawn size but get a hit area of at least 44 pt (`contentShape` + padding).
- **Macro rows** are a three-line table: label left, value right, one row each, 1 pt rules between them.

### 8. The flag: `app.design_ryft` (shipping)

**How flags arrive today:** `GET /v1/config` returns `flags` as an open `{string: bool}` map. API.md (lines 2616 and
2669–2675 at platform `3c1f7c9b`) says "Keys are **open**: ignore unknown ones, and use the compiled default for one
that is missing", and the operator sets any key in the admin routes. The app decodes the map as `[String: Bool]`
(`RemoteConfig.flags`, `Networking/Models.swift`) and reads it by `FeatureFlag.rawValue` (`Environment/Seams.swift`),
falling back to `compiledDefault`. The key fits the platform's admin pattern
`^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$`.

**So the new key needs no contract change.** PR 2 adds `case designRyft = "app.design_ryft"` with compiled default
**off**; an unknown or absent flag is off (review class 7). Nothing goes into `docs/API_REQUESTS.md`. No PR flips the
default.

**Decided: builds from the middle of the program ignore the remote value.** The platform evaluates the flag per
account, not per build, and nightly `main` builds reach TestFlight. So that an account turned on later never gets a
half-restyled older build, PR 2 also adds a compile-time constant (`RyftDesign.acceptsRemote = false`): while it is
false, only the local override (Profile → Devices and sync → Advanced → Feature flags, or `-RyftFlags`) turns the
look on. Both exist only in Debug builds (`#if DEBUG`), so a device review before readiness uses a Debug build
installed from Xcode; the nightly TestFlight builds (Release) stay Nocturne on purpose. The PR
that lists "ready to switch on" (§9) sets it to `true`; from that build on, the operator can turn `app.design_ryft` on
per account in the admin routes. A test pins both paths.

- One environment value (`\.designRyft`) is set at the root; components and screens branch on it. **Decided: the
  value is latched per account or demo session**: from that scope's cached config (or the compiled default, off) when
  its root first appears. A config answer that arrives later in the same session, including the first one on a cold
  start without a cache, and a local override take effect at the next launch, so a visible screen never changes
  its design. An account switch, sign-out or demo switch (`FlagStore.switchAccount`, `setDemo`) re-reads the new
  scope's value before its root appears, so account B never keeps account A's design (review class 3). PR 2 tests a
  cold launch with a delayed answer that turns the flag on, and a switch from an account with the flag on to one
  without it. The override row says "after restart".
- **The local override is device-wide, on purpose.** `FlagStore`'s saved overrides are one dictionary per device and
  survive an account switch; that is the reviewer's tool, not a rollout, so the account-switch rule above covers
  remote values only. PR 2 tests the two cases apart: a remote on/off pair across a switch, and an override that stays
  on across a switch. Captures for the Figma comparison use the launch argument
  `-RyftFlags app.design_ryft,app.structure_v2` (both on for that launch, never saved; the frames show the five-tab
  navigation), on a simulator without saved overrides, and `scripts/screenshots.sh` gets that mode in PR 2, so a
  clean simulator compares the light system, not Nocturne, with the frames. The frames are German and 393 pt wide, so
  the comparison mode runs in German (`-AppleLanguages '(de)' -AppleLocale de_DE`) on a 393 × 852 pt simulator (the
  non-Pro iPhone 16; the 16 Pro is 402 pt wide), and the script checks the logical width before it saves. Frames
  taller than 852 pt (e.g. `f1` 1702, `i2` 1999) are captured as overlapping scrolled screenshots covering the whole
  content before they count as verified; English
  captures are a separate check of the same screens. Nutrition isn't part of demo data, so its captures go through
  fixtures, never through a loosened production gate: the diary frames (`n1`, `n2`, `n12`–`n14`) through the existing
  `NutritionSimulatorView` (whose `previewEnvironment(state)` wrapper forces `.dark` and the Nocturne tint today;
  PR 2 makes that wrapper follow the flag, light scheme and `ink` tint, and PR 4d checks both in its captures), and the
  consent, camera and recognition frames (`n3`–`n11`, which
  `MealPhotoPickerPresentation` hides in demo mode) through a Debug-only capture route that PR 4d adds over mock data.
  The same holds for RYFT Plus (`p6`: `PlusProfilePresentation.showsSlot` is false in demo mode): PR 4f captures it
  through `PlusProfilePreview.page`, made flag-aware (it forces `.dark` today), not through a loosened gate. `-RyftFlags` only turns flags on and
  `app.structure_v2` defaults on, so PR 2 adds an off form (a `-RyftFlagsOff` launch argument, Debug only, never
  saved); the old-navigation capture sets `app.structure_v2` off explicitly and checks that Profile, not Nutrition, is
  a tab.
- **`app.glass` is ignored while `app.design_ryft` is on.** Glass stays off and is removed at cutover.
- Tests that pin the flag count or list (search `RyftTests` for `FeatureFlag` and `allCases`, trap 7) change in PR 2.

### 9. Rollout and cutover

1. PR 1 (this): docs. PR 2: tokens, type, fonts, the flag. PR 3: shared components. PR 4a–4f: Today, Sleep, Fitness,
   Nutrition, Insights, then Profile + onboarding + sheets. PR 5: the muscle map. Each behind the flag, each compared
   with its frames.
2. **Ready to switch on** means every screen a user can reach, with a Figma frame or without one, passes the light
   system's checks with the flag on. A frame listed in `docs/STATUS.md` as not done (owner: "implemented behind the
   flag or listed … with the reason") is a hand-off result, not readiness: while one is listed, STATUS doesn't say
   "ready to switch on" and the cutover doesn't start.
3. **This program ends at "ready to switch on".** Turning the flag on for accounts is the operator's call. The
   **cutover PR** is a separate decision, taken by the owner only after the operator has rolled the flag out to every
   account and confirms the off path can go (until then the flag is the rollback). It removes the flag and the old
   path: the Nocturne colour sets and `RyftTextStyle`, Satoshi, glass and `app.glass`, the launch sequence,
   `UIUserInterfaceStyle` → `Light`, a launch screen on `RyftPaper`, and the widget and Live Activities in the light
   system (with the Dynamic Island exception of §1, checked in the compact and expanded workout and snooze
   countdowns). Until then the launch screen and the widget stay as they are, so a flag-off user sees nothing new.
4. **The icon and the archive at cutover.** The shipping icon (ADR 0016 §4) is rendered by `scripts/icon-spec.swift`
   from the `Background` and `TextPrimary` colour sets and `Satoshi-Light.otf`, and `make archive` stops when a
   Satoshi file is missing. The cutover PR moves the icon's inputs out of the app bundle (the icon is committed as
   PNGs; its renderer keeps its own copies of the two hex values and reads Satoshi only when re-rendering), switches
   the archive's font check to Inter and IBM Plex Mono, and verifies `make icon` and `make archive` (or their CI
   jobs). A new icon is a separate decision for the owner.
5. **Build plumbing at cutover.** The Satoshi fetches leave CI: `.github/actions/setup/action.yml` (`make fonts`)
   and `ci_scripts/ci_post_clone.sh` (`fetch-fonts.sh`) no longer download into `Ryft/Resources/Fonts`; an icon-only
   fetch, if still needed, goes outside the app's resources. Checkouts that ran `make fonts` before still hold the
   git-ignored `Satoshi-*.otf`, which the synchronized folder would keep bundling, so the cutover adds a preflight to
   `make archive` that removes them (or fails while they're there), and a post-archive check that the archived app
   contains no Satoshi file, so local and CI archives agree. Xcode's Product → Archive (`docs/TESTFLIGHT.md`, option
   B) bypasses `make archive`, so the same check also runs as a build-phase script in Release (an Xcode step for the
   owner, listed then), or the cutover moves the old files out of the synchronized folder; the cutover verifies an
   Organizer archive from a checkout that still holds them. The widget moves to the `Ryft*` colour sets, and
   `scripts/check-shared-types.py` checks those instead of `Signal`/`Brand.signal` and the Nocturne sets, and
   `scripts/check-accent-use.py` drops its Volt allow-list entries and their self-tests (keeping its other colour
   checks), before the Nocturne sets are deleted, so `make lint` stays green. `AccentColor` is not deleted: the
   target's `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME` names it, so it keeps its name and takes `ink`
   (`#101611`) instead of `#F2F1EC`. The morning-score notification ring (`Ryft/Push/NotificationRing.swift`) moves
   to the Recovery colours with ink text, and its parity test
   (`PushAndDeepLinkTests.theRingsColoursAreTheAppsTokens()`, which reads `Theme.band(forScore:)`,
   `Theme.background` and `Theme.surfaceRaised`) moves to the `Ryft*` tokens, before those are deleted.
6. **The widget extension's fonts.** The extension (`RyftWidgets/`, `Shared/`) doesn't see `Ryft/Resources` or the
   app's `UIAppFonts`. The cutover PR bundles Inter and IBM Plex Mono for the extension too (a second target
   membership is an Xcode step for the owner, as ADR 0010 notes; otherwise copies under `RyftWidgets/` with their
   licences and the extension's `UIAppFonts`). There is no widget test target (ADR 0010), and an app-hosted
   `UIFont(name:)` check would pass on the app's own copies, so the check is a post-build script, run after the build
   or archive step that produced the product (not in `make lint`, which runs on a fresh checkout before any build),
   that inspects that invocation's `Ryft.app/PlugIns/RyftWidgetsExtension.appex`: the five font files are in it and its
   `Info.plist` lists them under `UIAppFonts`.

**The checked logo export.** `design/ryft-mark.svg` is generated by `make mark-svg` from the orbit geometry and
checked by `make lint`. PR 3, which adds the pixel R shape, adds a generator for `design/ryft-r.svg` from the same
rows (the path in §5) with the same check. The orbit's generator, SVG and check stay until the cutover removes the
orbit, independently of the app icon.

### Frames

`figma/frames.md` lists 61 top-level frames. **`f12` does not exist; `f7b` · "Muskelgruppen · Filter Ermüdet"
(`97:7701`) is the 61st frame.** Frame titles are German; the app's strings stay English with German translations,
and the copy comes from the frames, translated where the frame is German.

## Consequences

- The previous look keeps working with the flag off; nothing visible changes for users until cutover.
- Two token sets and two type sets coexist until cutover. Reviewers reject any new use of a retired token in code that
  runs with the flag on (`tokens.md` → Retired tokens).
- Tab PRs read one design context and one screenshot per frame and save them under `figma/frames/<key>.*`, so the
  Figma budget (about 200 calls a day) holds: 9 calls so far.
- Charts and the muscle map need labels and edges that the old dark palette didn't, because the primaries are pale on
  white (§3).

## Superseded

- ADR 0016: superseded whole. §4 (the app icon) is superseded by §5's amendments of 2026-12-11 (the pixel R icon) and
  2026-12-14 (the wordmark icons).
- ADR 0029: superseded whole. The glass code stays off and is removed at cutover.
- ADR 0030: superseded whole, never implemented in code beyond docs. `app.light_mode` was never added.
