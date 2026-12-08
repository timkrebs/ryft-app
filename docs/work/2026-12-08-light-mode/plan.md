# Light mode program: plan (2026-12-08)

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
  The light `t1` and `o8` contexts were read in PR 1 (`komponenten.md`) but not saved as files, so PR 4 "Heute" reads
  them again.
- PR 2 reads what PR 1 could not (see "Not read" in `variables.md`): `bg/surface` in both modes, `bg/raised` in Hell,
  `signal/volt` in Dark, and `Nocturne/numberLarge`. That is at most 4 calls. If a value differs from the decision in
  `tokens.md`, Figma wins and PR 2 writes the change down.

**The file has no `f12`.** Both pages have `f7b · Muskelgruppen · Filter Ermüdet` instead, so there are still 61
frames. The Hell page has no "Komponenten" frame. The light components are read from the screens that use them.

## Order and overlaps

```
#217 → #216 → #218 → fragments (RFT-213) → #219 Figma D (glass, app.glass) → #220 Figma C (Today t1, today.redesign)
PR 1 docs ─► PR 2 tokens ─► (after #219) PR 3 components ─► PR 4a Heute (after #220) ─► 4b … 4f ─► PR 5 muscle map
```

- **#219, Figma slice D** (`figma/glass`, ADR 0029) builds the dark glass: `GlassSurface`, the glow tile rim and the
  background light, behind `app.glass`. **#220, Figma slice C** (`figma/today-t1`) builds Today `t1`, dark only, behind
  `today.redesign`. Both merge before PR 3 and PR 4a. Those two PRs add light on top of them and don't rebuild them.
- PR 2 doesn't need #219, but #219 pins its contrast on today's inks (62 % and 48 %). If #219 merges first, PR 2
  re-runs `GlassContrastTests` with Figma's inks (66 % and 54 %), which give more room. If PR 2 merges first, #219
  rebases onto it. Whoever merges second updates the test.
- Slice A (the muscle map) is the owner's step 5, here PR 5. It is not part of PR 4c.

## PR 2 · `design: light and dark values for Theme and Typography`

Owner: ios-developer (tokens), ios-architect (a design note on the appearance plumbing first), test-engineer.

- Colour sets: every neutral gets an "Any" (Hell) and a "Dark" value (`tokens.md` → Colour tokens). The brand sets
  and `warning`, `alert` and `accentSecondary` keep one universal value. New sets: `Ring` (`line/ring`) and
  `TextInverse` (`text/inverse`). `onSignal` stays `#0A0C0B` in both modes, because volt doesn't change.
- Dark values move to Figma: `textSecondary` 66 %, `textTertiary` 54 % (0x8A) and `surfaceRaised` `#1C201F`. The
  contrast table in `tokens.md` shows they pass. ADR 0016 §2.4 and §2.5 no longer apply.
- Typography: Figma's sizes (`display` 56, `title` 28, `body` 15, `button` 15), line heights and letter spacing per
  style (`tokens.md` → Type). Satoshi stays the face, and the sizes and tracking come from Figma's Inter styles.
- The flag: `GET /v1/config` keys are open (`FeatureFlag` in `Ryft/Environment/Seams.swift`: "keys are open; these
  are the ones we know"), so the app reads a new key without a contract change. Add
  `FeatureFlag.lightMode = "app.light_mode"`, compiled default off. Off (or unknown): the root keeps
  `.preferredColorScheme(.dark)` and the UIKit windows use `overrideUserInterfaceStyle = .dark`. On: neither, so the
  app follows the system. `UIUserInterfaceStyle` leaves `Info.plist`. The launch screen gets its own one-value
  `LaunchBackground` set (`#0A0C0B`), so that a dark-flag user in system light mode doesn't see a light flash. It
  follows the system once the flag is removed.
- Tests: `NocturneTokenTests` pins both modes. Its `noTokenDependsOnTheAppearance` is split into "brand sets have one
  value" and "neutral sets have the Hell and Dark values in `tokens.md`". A contrast test covers every text/ground
  pair in both modes. Search the tests for flag counts (trap 7).
- Frames: none of their own. Check against `komponenten-dark.png` and the light `t1`.
- Risks: about 45 files set `.preferredColorScheme`, mostly previews. A preview that forces dark stays as it is, and
  PR 3 and later add the light twin. `check-shared-types.py` compares the widget's colour sets with the app's, and the
  widget stays dark (ADR 0030 §6), so the shared sets need a decision in PR 2's design note: separate widget sets, or
  the widget forced dark in code (it is today).

## PR 3 · `design: shared components in light and dark`

Owner: ui-designer (spec check against `komponenten.md`), ios-developer, test-engineer. After #219.

| Component | Figma | Change |
| --- | --- | --- |
| `Card`, `NeutralTile`, `GroupedCard` | Karte `92:1124`, Brief `92:522` | Light: solid `surface`, no stroke, the two shadows. Dark: glass (#219). A card on a card has no shadow. |
| `GlowTile` | Kachel `92:506`/`511`/`516` | The metric colour plus a radial fade from the centre: toward `#0A0C0B` in dark, toward white in light (stops in `komponenten.md`). In light all text is `textPrimary`. |
| `PillButton` | Button/Primär `3:31`, Sekundär `3:37`, light `92:1154` | Primary: `textPrimary` fill, `textInverse` label, arrow circle `background`. Secondary: outlined in dark, filled in light. |
| chips | Chip/Standard `3:39`, Ausgewählt `3:41` | 36 high with a hit area of at least 44. Standard: outlined in dark, filled in light (white on the ground, `background` on a card). |
| `RyftToggleStyle` | Schalter/An `3:43`, Aus `3:45`, light `92:1133`/`92:1152` | 46 × 28, thumb 22. |
| circle buttons, `HeaderActions` | Kopf `3:127`, `3:136`, light `92:487`, Zurück `92:1105` | 44 pt. Outlined in dark, white fill in light. |
| `ScreenHeader`, `RyftHeader` | Kopf/Tab, Kopf/Marke | title style 28 with its tracking. Wordmark tracking as now. |
| `RyftTabBar` | Tabs/* `3:47`–`3:111`, light `92:641` | Floating pill 361 × 62, radius 31, 16 from the edges. Icon and label per tab. The active tab is filled with `textPrimary`, its content `textInverse`. Dark: glass fill and shadow. Light: white and two shadows. |
| volt marks | step marker `92:1116` | 1 pt ink outline in light. |
| background light | (#219) | Dark only. |

Reduce Transparency: glass falls back to solid `surface` (#219 does this for dark). Light has no glass.

Shadows: Figma's "blur" is the CSS box-shadow blur. The Brief card's CSS filter exports the same shadows as blur 12
and 1, half of the Karte's 24 and 2, so SwiftUI's `shadow(radius:)` is about half of Figma's blur. PR 3 confirms it by
capture against the light `t1`.

## PR 4 · one PR per tab, then Profile, first run and sheets

Each PR reads its frames in both modes (one `get_design_context` per frame and mode, saved under `frames/`), then
captures each changed screen in both modes and compares it with the frames.

| PR | Title | Frames (dark / Hell node IDs in `frames.md`) | Notes |
| --- | --- | --- | --- |
| 4a | `today: light mode and the Figma layout` | `t1`–`t7` | After #220 (`t1`, dark, `today.redesign`). It adds light to C and does the sheets `t4`–`t7` (audit-2 slice E). |
| 4b | `sleep: light mode and the Figma layout` | `s1`–`s4` | Slice G. Ranges that aren't served stay out (audit-2 §2 G). |
| 4c | `fitness: light mode and the Figma layout` | `f1` (without the muscle card), `f2`–`f6` | Slice F. `f3` live cardio isn't served: its reason goes into STATUS. |
| 4d | `nutrition: light mode and the Figma layout` | `n1`–`n14` | The macro rows (Protein, Kohlenhydrate, Fett) on one line. `n4`, `n5` and `n6` stay dark in both modes. Slice B's layout parts. |
| 4e | `insights: light mode and the Figma layout` | `i1`–`i6`, `c1` | `c1` (chat) and `i5` (weekly review) aren't served: their reason goes into STATUS. |
| 4f | `profile: light mode for Profile, first run and sheets` | `p1`–`p7`, `o1`–`o9`, the shared sheet frame | Slices H and J. |

## PR 5 · `fitness: the muscle map in light and dark`

Frames: `f1` (the card), `f7`, `f7b`, `f8`, `f9`, `f10`, `f11`, `f13`. Spec:
`docs/work/2026-12-03-figma-handover/muscle-map/` and audit-2 slice A (A1–A6). ios-architect writes a design note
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

## Every PR

The owner's "per PR" list and the green-before-push gate (`docs/work/ci-quality/`) apply. Previews in dark and light
for every touched view. Dynamic Type to AX3, VoiceOver, contrast in both modes. `codex review` until it reports
nothing. A CHANGELOG line and STATUS.

## Done when

Every one of the 61 frames is built in both modes, or listed in `docs/STATUS.md` with its reason. Known reasons
already: `c1`, `i5` and `f3` (live cardio) aren't served (audit-2 §2 K), and the parts of frames whose data isn't
served keep their honest state (`docs/API_REQUESTS.md`).
