# Light mode program: plan (2026-12-08)

> **Cancelled on 2026-12-09.** The owner stopped this plan; no further PR starts under it. Its successor is the Ryft
> light system: [ADR 0031](../../adr/0031-ryft-light-system.md) and
> [`docs/work/2026-12-09-ryft-light/`](../2026-12-09-ryft-light/). The tokens and frames in this folder are history.

The owner's instruction of 2026-12-08: implement the Figma design and the light mode 1:1, across the whole app, one
PR per step. The decisions are in [ADR 0030](../../adr/0030-light-mode-follows-the-system.md). The tokens are in
[`tokens.md`](tokens.md), the Figma reads in [`variables.md`](variables.md), [`komponenten.md`](komponenten.md) and
[`frames.md`](frames.md).

## What PR 1 read from Figma, so later PRs don't read it again

| File | Holds | Figma calls |
| --- | --- | --- |
| [`variables.md`](variables.md), [`variables.json`](variables.json) | the Nocturne variables in Dark and Hell, and the text styles, with the node each value was read from | 10 (2 refused on page nodes) |
| [`frames.md`](frames.md) | the 61 frames on "Prototyp" and "Hell · App": key, title, node ID, size | 3 |
| [`komponenten.md`](komponenten.md), [`komponenten-dark.png`](komponenten-dark.png) | the "Komponenten" frame (dark), and the light components as `t1` and `o8` draw them | 4 |
| [`figma-calls.md`](figma-calls.md) | every call, with its node and purpose | 2 sessions, 1 refused `use_figma` |

PR 1 made 20 calls in all. The `use_figma` script that would have read every variable in one call was refused by the
reading agent's approval policy, so the variables were collected frame by frame.

**What a later PR still has to read:**
- One `get_design_context` per frame and mode. It returns the screenshot with the structure, so no separate
  `get_screenshot` call is needed. Save both under `docs/work/2026-12-08-light-mode/frames/<key>-{dark,hell}.{md,png}`
  before building. That is 2 calls per frame, about 122 for the program.
- The budget is about 200 calls a day, shared, and 10 a minute. Read one tab's frames per PR, never the whole file.
  The light `t1` and `o8` contexts were read in PR 1 (`komponenten.md`) but not saved as files, so their own PRs read
  them again: `t1` in PR 4a (Heute), `o8` in PR 4f (first run).
- PR 2 reads what PR 1 could not (see "Not read" in `variables.md`): `bg/surface` in both modes, `bg/raised` in Hell,
  `signal/volt` in Dark, and `Nocturne/numberLarge`. That is at most 4 calls. If a neutral (`bg/surface`, `bg/raised`)
  or the type style differs from the decision in `tokens.md`, Figma wins and PR 2 writes the change down. The Dark
  `signal/volt` read only verifies the fixed `#D8FF4F`: brand colours are the same in both modes (owner decision 3),
  so a different Dark value goes to the owner as a Figma inconsistency, not into the app.

**The file has no `f12`.** Both pages have `f7b · Muskelgruppen · Filter Ermüdet` instead, so there are still 61
frames. The Hell page has no "Komponenten" frame. The light components are read from the screens that use them.

## Order and overlaps

```
#217 → #216 → #218 → fragments (RFT-213) → #219 Figma D (glass, app.glass) → #220 Figma C (Today t1, today.redesign)
PR 1 docs ─► PR 2 tokens ─► (after #219) PR 3 components ─► PR 4a Heute (after #220) ─► 4b … 4f ─► PR 5 muscle map ─► PR 6 cutover
```

- **#219, Figma slice D** (`figma/glass`, ADR 0029) builds the dark glass: `GlassSurface`, the glow tile rim and the
  background light, behind `app.glass`. **#220, Figma slice C** (`figma/today-t1`) builds Today `t1`, dark only, behind
  `today.redesign`. #219 merges before PR 3, and #220 before PR 4a. PR 3 and PR 4a add light on top of them and don't
  rebuild them.
- PR 2 doesn't need #219, but #219 pins its contrast on today's inks (62 % and 48 %). If #219 merges first, PR 2
  re-runs `GlassContrastTests` with Figma's inks (66 % and 54 %), which give more room. If PR 2 merges first, #219
  rebases onto it. Whoever merges second updates the test.
- Slice A (the muscle map) is the owner's step 5, here PR 5. It is not part of PR 4c.

## PR 2 · `design: light and dark values for Theme and Typography`

Owner: ios-developer (tokens), ios-architect (a design note on the appearance plumbing first), test-engineer.

- Colour sets: every neutral gets an "Any" (Hell) and a "Dark" value (`tokens.md` → Colour tokens). The brand sets
  and `warning`, `alert` and `accentSecondary` keep one universal value. New sets: `Ring` (`line/ring`) and
  `TextInverse` (`text/inverse`). `onSignal` stays `#0A0C0B` in both modes, because volt doesn't change.
- Dark values move to Figma: `textSecondary` 66 % (0xA8), `textTertiary` 54 % (0x8A), `separator` 0x14 (from
  0.080) and `surfaceRaised` `#1C201F`. The contrast table in `tokens.md` shows that the text pairs on these grounds
  pass. The separator is a decorative divider (1.17:1 on the dark ground) and carries no contrast requirement.
  ADR 0016 §2.4 and §2.5 no longer apply.
- Typography: Figma's sizes (`display` 56, `title` 28, `body` 15, `button` 15), line heights and letter spacing per
  style (`tokens.md` → Type). Satoshi stays the face, and the sizes and tracking come from Figma's Inter styles.
- The flag: `GET /v1/config` keys are open (`FeatureFlag` in `Ryft/Environment/Seams.swift`: "keys are open; these
  are the ones we know"), so the app reads a new key without a contract change. Add
  `FeatureFlag.lightMode = "app.light_mode"`, compiled default off. Off (or unknown): the root keeps
  `.preferredColorScheme(.dark)` and the UIKit windows use `overrideUserInterfaceStyle = .dark`. On: neither, so the
  app follows the system. `UIUserInterfaceStyle` leaves `Info.plist`. The launch screen gets its own one-value
  `LaunchBackground` set (`#0A0C0B`), so that a dark-flag user in system light mode doesn't see a light flash. It
  follows the system once the flag is removed (PR 6).
- ADR 0017 §3 holds: the system launch screen and the first frame of `LaunchOverlay` (`LaunchHost.swift`) match. While
  the launch screen is the fixed dark `LaunchBackground`, the overlay's ground is `LaunchBackground` too, not
  `Theme.background`, so its first frame matches in both modes. With the flag on in system light mode, the overlay then
  fades from dark into the light app. PR 6 puts both back on `Background`, which then match in each mode. A test pins
  that the two names are equal.
- The launch stage's colours are resolved to RGB in `LaunchOverlay`: the ink (tracks, inner ring, wordmark, tagline)
  from `Theme.textPrimary`, and the orbit's arcs and dots from the three metric tokens, which are the same in both
  modes. The ink is resolved from `Theme.textPrimary` to RGB in
  `LaunchOverlay` (`LaunchHost.swift`), before `LaunchStage` draws them. While the ground is the fixed dark
  `LaunchBackground`, that resolution happens in the dark appearance: `LaunchOverlay` resolves the palette against a
  dark trait (or reads its own fixed dark ink), not the app's environment, so the ink stays `#F2F1EC` on `#0A0C0B`. An
  environment override on `LaunchStage` alone would come too late. Without that, flag on and system
  light would put `#0A0C0B` on `#0A0C0B`. A test renders the stage under a light trait and checks the ink.
- The hand-off: today the backdrop fades out in 0.25 s while the wordmark makes its 0.5 s matched move into the
  header (`LaunchSequence`). With a dark stage over a light app, the light-ink wordmark would vanish on the light
  Today once the backdrop is gone. So while the stage is dark and the app is light, the overlay skips the matched move
  and fades out whole (stage and backdrop together); the matched move stays for dark. The light-trait test covers the
  hand-off too, not only the stage on its backdrop. PR 6 brings the matched move back in light, with the stage's ink
  following the app.
- At the cutover (PR 6) the stage follows the system. The tagline is ink at 55 % (`LaunchFrame.taglineInk`), which is
  5.67:1 in dark but 4.22:1 on the light ground. PR 6 raises it in light to at least `textSecondary`'s 66 % (6.13:1),
  or to whatever value passes in both modes.
- Tests: `NocturneTokenTests` pins both modes. Its `noTokenDependsOnTheAppearance` is split into "brand sets have one
  value" and "neutral sets have the Hell and Dark values in `tokens.md`". A contrast test covers every text/ground
  pair in both modes. Search the tests for flag counts (trap 7).
- Frames: none of their own. Check against `komponenten-dark.png` and the light `t1`.
- `RyftTests/DarkOnlyTests` pins `UIUserInterfaceStyle = Dark` and compares the launch colour with
  `Theme.background` without naming an appearance. PR 2 rewrites it with the token tests: the key is gone, the flag-off
  path forces dark, and the launch colour is the fixed dark `LaunchBackground`.
- The widget stays dark (ADR 0030 §6) and the catalogs keep ADR 0010's parity, set by set:
  - A shared brand set (`Signal`, `Recovery`, `MetricSleep`, `MetricStrain`, `Alert`) keeps its one universal entry in
    both catalogs, as every brand set does.
  - A shared neutral set (`TextPrimary`, `SurfaceRaised` and any other neutral the widget catalog has) gets the same
    two-appearance `Contents.json` in both catalogs. The widget keeps forcing `.dark` in code, so it resolves the Dark
    entry.
  - `check-shared-types.py` keeps comparing the two catalogs file by file. Where it compares a fixed widget value with
    an app set (`Brand`, and `WidgetBackground` against `Background`), it reads the app set's **Dark** entry if the set
    has appearances, and its universal entry if the set has one value (`Signal`, the metric sets, `Alert`). PR 2
    changes the script and its self-test together, with a case for each kind.
- Tests pinned to today's dark values change with them:
  - `WidgetNocturneTests` compares the app's ink opacities with the widget's fixed 62 % and 48 % (`Shared/WidgetLook.swift`,
    `WidgetInk`). Figma's Dark values apply to the dark widget too, so `WidgetInk` moves to Figma's exact alphas, 0xA8/255 (66 %) and 0x8A/255 (≈ 54 %), as the app tokens do, and the test
    stays an equality.
  - `OrbitGaugeContrastTests` equates the orbit's outer track (`#2F312F`, the 16 % track over `background`) with
    `SurfaceRaised`, which becomes `#1C201F`. The gauge draws its outer track from `textPrimary.opacity(0.16)` like the
    middle and inner tracks, so the track doesn't change, and the test pins the composite in both modes.
- `make icon`: `scripts/icon-spec.swift` reads `Background` and `TextPrimary` and stops unless a set has exactly one
  entry. It reads the **Dark** entries instead, so the icon stays `#F2F1EC` on `#0A0C0B` (ADR 0016 §4, ADR 0030 §6).
- Forced dark outside the root: some views force `.dark` on their own, not only previews. For example `WelcomeView`
  and the shared auth scaffold (`AuthComponents.swift`) keep the signed-out flow dark whatever the root says. With
  the flag on, the root follows the system, but those screens stay dark until the PR that owns them (4f: sign-in and
  first run) removes their override. PR 2 lists every non-preview `.preferredColorScheme` and
  `.environment(\.colorScheme, …)` with its owning PR. The camera screens `n4`–`n6` must stay dark, but today only
  their previews force it (the production camera presenter and the analysing view have no override), so PR 4d adds
  a dark override to the production screens, with a test that they render dark under a light trait.
- Previews: about 45 files set `.preferredColorScheme`, mostly previews. Every file a PR touches gets its light
  preview in that PR (`CLAUDE.md`), so PR 2 adds light previews to the files it changes, for example
  `LaunchHost.swift`. Files PR 2 doesn't touch get theirs in the PR that does.

## PR 3 · `design: shared components in light and dark`

Owner: ui-designer (spec check against `komponenten.md`), ios-developer, test-engineer. After #219.

| Component | Figma | Change |
| --- | --- | --- |
| `Card`, `NeutralTile`, `GroupedCard` | Karte `92:1124`, Brief `92:522` | Light: solid `surface`, no stroke, the two shadows. Dark: glass (#219). A card on a card has no shadow. |
| `GlowTile` | Kachel `92:506`/`511`/`516` | The metric colour with a radial overlay strongest at the centre: `#0A0C0B` in dark, white in light (66 % at the centre down to 5 % at the end of the gradient radius, stops in `komponenten.md`; at the side midpoints the tile has about 18–25 % white, and the rounded corners reach the 5 % end stop), so the edge is closest to the metric colour. In light all text is `textPrimary`. |
| `PillButton` | Button/Primär `3:31`, Sekundär `3:37`, light `92:1154` | Primary: `textPrimary` fill, `textInverse` label, arrow circle `background`. Secondary: outlined in dark, filled in light. |
| chips | Chip/Standard `3:39`, Ausgewählt `3:41` | 36 high with a hit area of at least 44. Standard: outlined in dark, filled in light (white on the ground, `background` on a card). |
| `RyftToggleStyle` | Schalter/An `3:43`, Aus `3:45`, light `92:1133`/`92:1152` | 46 × 28, thumb 22. |
| circle buttons, `HeaderActions` | Kopf `3:127`, `3:136`, light `92:487`, Zurück `92:1105` | 44 pt. Outlined in dark. Filled in light: white on the ground, `background` on a card (white would vanish on the card's `surface`). |
| `ScreenHeader`, `RyftHeader` | Kopf/Tab, Kopf/Marke | title style 28 with its tracking. Wordmark tracking as now. |
| `RyftTabBar` | Tabs/* `3:47`–`3:111`, light `92:641` | Floating pill 361 × 62, radius 31, 16 from the edges. Icon and label per tab. The active tab is filled with `textPrimary`, its content `textInverse`. Dark: glass fill and shadow. Light: white and two shadows. |
| volt marks | step marker `92:1116` | 1 pt ink outline in light. |
| background light | (#219) | Dark only. |

Reduce Transparency: glass falls back to solid `surface` (#219 does this for dark). Light has no glass.

Shadows: the card values (24 and 2) are Figma's effect blur as a CSS box-shadow. The Brief card's CSS filter exports
the same shadows as drop-shadow 12 and 1, so for the cards SwiftUI's `shadow(radius:)` is about half the box-shadow
blur (12 and 1). The tab bar's values (14 and 2, and dark's 14) are already drop-shadow parameters, so they are not
halved. PR 3 confirms both by capture against the light `t1`.

## PR 4 · one PR per tab, then Profile, first run and sheets

Each PR reads its frames in both modes (one `get_design_context` per frame and mode, saved under `frames/`), then
captures each changed screen in both modes and compares it with the frames. A screen without a frame is captured in
both modes and checked against the tokens, the components and ADR 0030's rules.

| PR | Title | Frames (dark / Hell node IDs in `frames.md`) | Notes |
| --- | --- | --- | --- |
| 4a | `today: light mode and the Figma layout` | `t1`–`t7` | After #220 (`t1`, dark, `today.redesign`). It adds light to C and does the sheets `t4`–`t7` (audit-2 slice E). |
| 4b | `sleep: light mode and the Figma layout` | `s1`–`s4` | Slice G. Ranges that aren't served stay out (audit-2 §2 G). |
| 4c | `fitness: light mode and the Figma layout` | `f1` (without the muscle card), `f2`–`f6` | Slice F. `f3` live cardio isn't served: its reason goes into STATUS. |
| 4d | `nutrition: light mode and the Figma layout` | `n1`–`n14` | The macro rows (Protein, Kohlenhydrate, Fett) on one line. `n4`, `n5` and `n6` stay dark in both modes. Slice B's layout parts. |
| 4e | `insights: light mode and the Figma layout` | `i1`–`i6`, `c1` | `c1` (chat) and `i5` (weekly review) aren't served: their reason goes into STATUS. |
| 4f | `profile: light mode for Profile, first run and sheets` | `p1`–`p7`, `o1`–`o9`; the shared `SheetFrame`/`SheetHeader` against the sheet frames that draw them (`p1`, and `t5` from 4a) | Slices H and J. |

### Screens without a Figma frame

Many app screens have no frame: Train (session, history, import), Activities, the Journal, My Day, Coach setup,
Profile's sub-pages beyond `p1`–`p7`, and the Debug screens. They get light mode through the tokens (PR 2) and the
components (PR 3). The PR of the tab that hosts them checks them in both modes, applies ADR 0030 §7's usage rules there
and lists what it checked:

| Screens | PR |
| --- | --- |
| Train session, history and the training import (`ImportFlowView`), Activities (workout detail is `f4` and has its frame) | 4c Fitness |
| My Day, the Journal, Today's coach rows, Coach setup (`CoachSetupFlow`, opened from Today and from Nutrition; 4d checks its Nutrition entry) | 4a Heute |
| Nutrition settings, Hydration (the food picker is `n12` and has its frame) | 4d Ernährung |
| Insights' sub-pages without a frame (RYFT Age's method sheet, `AgeMethodSheet`, has `i3` and is compared with it) | 4e Insights |
| Profile sub-pages, Licenses, the Debug screens, the sign-in screens beyond `WelcomeView`'s entry (that entry is `o3` and is compared with it) | 4f Profile |

Known fixes from `tokens.md` → Call-site audit:
- Coloured text: the training import's discard action uses `Theme.alert` as text (2.85:1 on the light ground), and
  `warning` is text in `SyncDetailsView` (4 sites) and `HealthWriteAccessHint` (1, in `HealthAccessHint.swift`; shown in Profile and the Train session summary). Each gets an ink label with an alert or
  warning mark.
- Conditional coloured text: `Theme.warning` is also picked conditionally as a text colour, for example the sync
  engine's state (`SyncDetailsView`), Apple Health's status (`DevicesAndSyncView`) and the character counter in
  `ReportProblemView` (all Profile, PR 4f), and the sleep planner's warning text (`SleepPlannerView`, `s3`, PR 4b).
  The direct counts above don't include them. The same rule applies, in the PR that owns each screen. Each tab PR
  searches its own screens for every `Theme.warning`, `Theme.alert` and `Theme.accentSecondary` that reaches a `Text`
  through a condition or a computed style.
- Marks in the training import (PR 4c checks every `Theme.warning` in `Train/Import/`, these are the ones known now):
- On the ground: `ImportResultView`'s attention glyph and `ImportPreviewView`'s glyphs for a missing plan name and a
  plan with no exercises are `Theme.warning` on the page background, 1.53:1 in light. Same fix as the next ones.
- On a card: `ImportChooseView`'s "more than seven days" glyph in its `GroupedCard`, and
  `ImportWarningsList` and the failed-file `ImportFileRow` draw `Theme.warning` glyphs on card
  surfaces (1.73:1 in light); same fix. `DateRangeControl`'s inline exclamation glyph is `Theme.warning`. It sits in a `GroupedCard`
  (`ImportChooseView`), so on the light card `surface` it is 1.73:1; its text is already ink. The glyph gets the 1 pt ink outline, or turns ink with the warning colour beside it.

Each fix lands in the PR in the table above.

## PR 5 · `fitness: the muscle map in light and dark`

Frames: `f1` (the card), `f7`, `f7b`, `f8`, `f9`, `f10`, `f11`, `f13`. Spec:
`docs/work/2026-12-03-figma-handover/muscle-map/ui.md` (its §7 has the decisions below) and audit-2 slice A (A1–A6).
Where audit 2 still says "split the shoulder", A-2 overrides it. ios-architect writes a design note
first (where the path data lives, how the figure is cached and drawn). performance-profiler measures the Fitness
scroll before the flag opens.

The owner's audit-2 decisions:

| Decision | Answer |
| --- | --- |
| A-1 figure for unspecified or absent sex | the male figure |
| A-2 shoulders | one shape per side, coloured with the lowest freshness of the three shoulder muscles |
| A-3 Nacken and Schienbein | grey, not tappable |
| A-4 Fitness order | strain first, then the figure |
| A-5 fatigued muscles | a strength of at least 0.5 |
| A-6 load mode | all 18, sorted by sets |
| A-7 `f10` "Letzte 7 Tage" | no 7-day chart |

Light: a grey body with a white outline, and muscle fills that fade to white. Dark: a glass body (ADR 0030 §5).
States are never read from the fill alone.

## PR 6 · `design: light mode follows the system for everyone`

The cutover, after PR 5 and the owner's look at the captures. The operator turns `app.light_mode` on first, so it
can be turned back off without a release. Once it has held, this PR:
- removes the flag `app.light_mode` and the flag-off path (the forced `.dark` at the root and in the windows);
- lets the launch screen follow the system: `UILaunchScreen` names `Background` again, and `LaunchBackground` goes;
- updates the tests that pinned the flag-off path, and the flag count (trap 7);
- keeps the widget and the Live Activities dark (ADR 0030 §6; the control stays system-styled) and the camera screens
  dark;
- adds the CHANGELOG line that light mode is on, and updates `CLAUDE.md` if it still mentions the flag.

## Every PR

The owner's "per PR" list and the green-before-push gate apply (as each session's brief quotes them, with the traps and
review classes; `make prepush` once RFT-211 lands). Previews in dark and light
for every touched view. Dynamic Type to AX3, VoiceOver, contrast in both modes. `codex review` until it reports
nothing. A CHANGELOG line and STATUS.

## Done when

Every one of the 61 frames is built in both modes, or listed in `docs/STATUS.md` with its reason, and PR 6 has removed
the flag, so the app and its launch screen follow the system appearance on every install. Known reasons
already: `c1`, `i5` and `f3` (live cardio) aren't served (audit-2 §2 K), and the parts of frames whose data isn't
served keep their honest state (`docs/API_REQUESTS.md`).
