# 0030 — Light mode: the app follows the system appearance

- Status: **Superseded by [ADR 0031](0031-ryft-light-system.md) (2026-12-09).** The owner cancelled this plan before
  its code PRs started: the app is light only, with the Figma collection "Ryft", and `app.light_mode` was never added.
  The text below is the decision as first taken.
- First accepted 2026-12-08. Superseded [ADR 0016](0016-nocturne-dark-only-and-tokens.md) (Nocturne, dark only).
- Deciders: Tim Krebs (the owner's light mode instruction of 2026-12-08, decisions 1–4); ios-lead (§6–§8, the token
  mapping in `docs/work/2026-12-08-light-mode/tokens.md`)
- Applies to: `Ryft/Design/Theme.swift`, `Ryft/Design/Typography.swift`, the colour sets in `Ryft/Assets.xcassets`,
  `Ryft/Info.plist` (`UIUserInterfaceStyle`), the app root's colour scheme, every shared component in `Ryft/Design`, every
  screen's previews, `RyftTests/NocturneTokenTests.swift`, `CLAUDE.md` and the `ryft-app-conventions` skill
- Plan: `docs/work/2026-12-08-light-mode/plan.md` (PR 1 docs, PR 2 tokens, PR 3 components, PR 4 tabs, PR 5 muscle map, PR 6
  cutover)

## Context

- **ADR 0016 made the app dark only.** One value per colour set, `UIUserInterfaceStyle` = `Dark` in `Info.plist`,
  `.preferredColorScheme(.dark)` at the root, no Appearance setting, dark previews only. It rejected a light appearance
  because "the canvas has no light screens, so a light set would be unreviewed".
- **The canvas now has light screens.** The Figma file `MAChpyOXAIV6loMbRtzZx4` has the page "Hell · App" with the
  same 61 frames as "Prototyp", and its variable collection "Nocturne" has two modes, "Dark" and "Hell". PR 1 read
  them into `docs/work/2026-12-08-light-mode/` (`variables.md`, `frames.md`, `komponenten.md`).
- **The owner decided on 2026-12-08** that light mode ships, and gave the rules below.
- **Two slices are in flight, dark only:** Figma slice D, the glass (#219, ADR 0029, `app.glass`), and slice C, Today
  `t1` (#220, `today.redesign`). They merge before the light-mode PRs that touch what they build (PR 3, the
  components, after #219; PR 4a, Today, after #220), and light mode is added on top of them. PR 2 (tokens) doesn't
  depend on either and may merge before or after #219.

## Decision

### 1. Light mode ships (owner decision 1)

The app gets a light appearance next to the dark one, for every screen in the Figma file. Until the program is done
(plan PRs 2–5), it ships dark behind the remote flag `app.light_mode` (`GET /v1/config`, compiled default off). An
unknown or absent flag is off. The last PR of the program (plan PR 6) removes the flag and lets the launch screen
follow the system, after the operator has had the flag on.

### 2. The app follows the system appearance (owner decision 2)

- There is no in-app switch, because none is designed. Profile gets no Appearance row, and no launch argument comes
  back. A stored `appearance` value from before ADR 0016 stays inert.
- With the flag on, the app's root and its UIKit windows force no scheme: the `UIUserInterfaceStyle` key leaves
  `Info.plist`, and the root's `.preferredColorScheme(.dark)` and the windows' `overrideUserInterfaceStyle` are
  applied only while the flag is off. Individual screens may still force dark: the camera screens on purpose (§6), and
  the views that force it today until the PR that owns them removes the override (plan PR 2 lists them).
- The launch screen stays dark until the flag is removed, so that a flag-off user in system light mode never sees a
  light frame before a dark app. PR 2's design note decides how: its own one-value colour set is the proposal. ADR
  0017 §3 holds: the launch overlay's first frame uses the same colour as the system launch screen, and fades into the
  app in whichever mode it is in.

### 3. Brand colours are the same in both modes; only the neutrals swap (owner decision 3)

- **The same in both modes:** `signal/volt` `#D8FF4F`, `metric/recovery` `#63D2B4`, `metric/sleep` `#9B8AF0`,
  `metric/strain` `#5E8BEA`, and `muscle/fresh`, `muscle/recovering`, `muscle/fatigued`, which are those three metric
  colours. Their colour sets keep one universal value.
- **They swap:** the ground (`bg/background`), the cards (`bg/surface`), raised fills (`bg/raised`), the inks
  (`text/primary`, `text/secondary`, `text/tertiary`, `text/inverse`) and the lines (`line/separator`, `line/ring`). In
  light the ground is `#F2F1EC` and the ink is `#0A0C0B`. Every value is in `docs/work/2026-12-08-light-mode/tokens.md`.
- **Figma's values win in dark too.** Where today's app tokens differ from the Nocturne Dark mode (`textSecondary` 62 %
  → 66 %, `textTertiary` 48 % → 54 %, `separator` 0.080 → `0x14`, `surfaceRaised` `#2F312F` → `#1C201F`), PR 2 takes
  Figma's value, as the exact 8-bit alpha Figma returned. The contrast
  table in `tokens.md` measures both modes with them.
- **`onSignal` stays `#0A0C0B` in both modes**, because the volt it sits on doesn't change. Figma's `text/inverse`
  (the label on a `text/primary` fill: the active tab, a selected chip, the primary button) swaps, so it becomes its
  own token, `textInverse`. `line/ring` becomes the token `ring`.

### 4. Tokens Figma lacks keep their values (owner decision 4)

`warning` `#E3C25B`, `alert` `#E36B5B` and `accentSecondary` `#6EA89A` have no Figma variable. They keep their current
value in both modes. Where one of them falls under the contrast floor on the light ground, the use changes, not the
value (§7).

### 5. The rules the variables do not express

These come from the owner's instruction. The values are from the light frames (`komponenten.md`).

| Rule | Dark | Light |
| --- | --- | --- |
| **Cards** | Glass, as decided on 2026-12-03 and built in #219 (ADR 0029). | Solid `surface` (`#FFFFFF`), no stroke, two soft shadows: `#0A0D0A` at 5 %, y 10, blur 24, and `#0A0D0A` at 4 %, y 1, blur 2. Radius 22. |
| **A card on a card** | no shadow | no shadow |
| **Colour tiles and glow cards** | The metric colour with a radial overlay of `#0A0C0B` that is strongest at the centre, so the centre is dark and the edge keeps the metric colour. | The metric colour with a radial overlay of white that is strongest at the centre (white at 66 %, 61 %, 34 % and 5 % at 0, 40, 75 and 100 % of the radius), so the centre is pale and the edge keeps the metric colour. All text on them is `textPrimary`. |
| **Volt shapes** | no outline | a 1 pt ink (`#0A0C0B`) outline |
| **Where volt may appear** | The marks `scripts/check-accent-use.py` allows today, which is the authoritative list: ADR 0016 §2.2's five (the ruler's needle, the readiness marker, the today dot, the active tab's mark, the Insights hint dot), Train's active row dot and bar and the rest ring (L27), a series' end point (L17), and the Live Activity's resting dot and bar. This ADR adds one: the active step marker in first run (`o8` light `92:1116`, 18 × 3, radius 2). Never text. The checker learns the new mark in the PR that builds it. | same |
| **Background light** (the glows behind the content) | yes (#219) | none |
| **Controls that are outlined in dark** (a `line/ring` stroke, no fill: secondary button, chip, round icon button) | outlined | filled: white on the ground, `background` on a card. No stroke. |
| **Muscle figure** | a glass body | a grey body with a white outline; muscle fills fade to white |
| **Camera screens** `n4`, `n5`, `n6` | dark | dark (they stay dark in both modes) |
| **Reduce Transparency** | Glass falls back to solid `surface`. | No glass to replace. |

**New in both modes** (also from the owner's instruction):
- **The tab bar** is a floating pill (Komponenten → `Tabs/*`): 361 × 62, radius 31, 16 pt from the screen edges. Each
  tab has an icon and a label. The active tab is filled with `textPrimary` and its icon and label are `textInverse`.
- **Round icon buttons are 44 pt.** Chips (36 pt high) and text links keep their size but get a hit area of at least 44
  pt.
- **Letter spacing per text style** as in Figma: `hero` −2.5 %, `title` −1.5 %, `metric` −1.5 %, `headline` −0.6 %,
  `micro` +1 %, `numberLarge` as Figma has it (PR 2 reads it).
- **The macro rows** (Protein, Kohlenhydrate, Fett) sit on one line.

### 6. What stays dark

- The camera screens `n4`, `n5` and `n6` (owner rule).
- **The widget and the Live Activities.** No Figma frame draws them in light, so a light version would be unreviewed
  (ADR 0016's reason, which still holds for them). The Readiness widget keeps ADR 0016 §1's forced `.dark` in code,
  and the Live Activities keep their fixed dark `Brand` colours, until a frame exists. If the shared colour sets get a
  Hell value, the forced `.dark` makes the widget resolve the Dark entries.
- **The control** (`StartWorkoutControl`) is a system-styled `ControlWidgetButton`, which the system draws in its own
  appearance. It has never been forced dark, and this ADR doesn't change it.
- The app icon (ADR 0016 §4): Light, Dark and Tinted stay identical.

### 7. Contrast in both modes

- Text is at least 4.5:1, marks and graphics at least 3:1, in both modes. `tokens.md` → Contrast measures the
  token pairs (each text token on each ground, inverse text, colour tiles, marks, coloured text), with the composited
  value. A pair there that fails has a named fix, for PR 2 or the PR that owns the screen. Component-level values
  outside the tokens are measured where they are planned: the launch tagline (55 % ink, 4.22:1 on the light ground)
  is in `plan.md` → PR 2 and its fix in PR 6.
- ADR 0016's rule that Signal is never text (§2.2) still holds. Its rule that a raised fill never carries
  `textTertiary` (§2.5) is no longer needed with Figma's values: the pair measures 5.19:1 in dark and 5.14:1 in light.
  It comes back if a later value drops that pair under 4.5:1.
- New usage rules, from the measurements. On the light ground the brand colours reach only 1.01:1 (volt) to 3.30:1
  (strain on `surface`), and `warning`, `alert` and `accentSecondary` 1.53–3.22:1. Their values can't change
  (decisions 3 and 4), so their use does:
  - In light, a metric colour, `warning`, `alert` and `accentSecondary` are never text. The text beside them is
    `textPrimary` or `textSecondary`. Today 5 direct `warning` text sites and 1 `alert` label do this (plus one `warning` glyph, a mark) (`tokens.md` →
    Call-site audit); they change in the PR that owns their screen.
  - A data series (a chart line, a bar, a ring arc) reaches 3:1 against its ground by itself in light: it
    gets a 1 pt `textPrimary` edge around the colour, or it is drawn in `textPrimary` with the metric colour as its
    fill. Ink text next to it is not enough, because a label doesn't carry a day-by-day series. The PR that owns the
    chart picks one of the two against the light frame and pins 3:1 in a test.
  - A small mark that carries a state on its own (a legend dot, the today dot, a status dot, a volt shape) gets the 1 pt
    ink outline in light, as volt does.
  - The muscle figure is exempt from the data-series rule and follows Figma (light fills fading to white). In
    Muskelgruppen (`f7`, `f7b`, `f8`, `f11`) every muscle's state is a word in the list and the sheet. On the Fitness
    card (`f1`) the figure is a summary: its strip gives the counts in words, the per-muscle states are one tap away
    ("Details" opens the list), and each pose's VoiceOver summary names every muscle that is not fresh, with its state.
    Someone who can't tell the fills apart therefore reads per-muscle states in the list, not on the card. The owner's
    rule for the figure (Figma's look) is kept at that cost.
- In dark, text on a colour tile sits on the tile's dark core: the base colour alone is 1.63–2.92:1 with `textPrimary`,
  and the dark fade has to reach at least 60 % under the text (4.53:1 or better for all three colours).
- `NocturneTokenTests` pins both modes. A test that reads a colour "as it resolves" names the appearance it resolves
  in.

### 8. Previews and captures

Every view has `#Preview`s in dark and light (this reverses ADR 0016 §1's preview rule). A file with dark-only
previews gets the light one when a PR touches it. Each changed screen is captured in the simulator in both modes and
compared with its Figma frame on "Prototyp" (dark) and "Hell · App" (light). A screen without a frame is captured in
both modes and checked against the tokens, the components and the rules of this ADR.

## Consequences

**Good:**
- The app matches both pages of the Figma file, and the neutral tokens have one source: the Nocturne modes.
- People who use the system light mode get it in RYFT too. ADR 0016 had removed that for those who had picked Light
  or System.
- Figma's brighter dark inks (66 % and 54 %) give the glass more contrast headroom than ADR 0029 measured with 62 % and
  48 %.

**Costs:**
- Every neutral colour set has two values, so every pin of a neutral doubles, and contrast is measured twice.
- Every view needs a second preview, and every screen a second capture.
- About 45 files set `.preferredColorScheme` today, most of them previews. Each one is reviewed as its file is touched.
- Reading Figma costs calls: about 122 for the program (one design-context call per frame and mode). The budget is
  about 200 a day, shared with other sessions.

**What could go wrong:**
- **A light flash at launch** for a flag-off user in system light mode, if the launch screen follows the system too
  early (§2).
- **Colour used as text.** Metric colours, amber and coral reach 1.53–3.30:1 on the light grounds (`tokens.md`). A
  screen that uses them as text must switch to an ink and a mark (§7). Review check, with the call-site list in
  `tokens.md`. The audit counts direct sites only. A computed style (the destructive `PillButton` title, for example)
  needs a look in its own PR.
- **Quieter raised fills in dark.** Figma's `bg/raised` `#1C201F` is darker than today's `#2F312F`. Text on it gets
  more contrast (`textTertiary` 5.19:1, so ADR 0016 §2.5's rule is no longer needed), but chips and tracks stand out
  less from `surface`. That is Figma's look. PR 2's captures show it.
- **Values that were not read in PR 1.** `bg/surface` was not returned for any sampled frame, `bg/raised` not in Hell,
  `signal/volt` not in Dark. `tokens.md` gives the decided value and its source (the light card's fill, the light
  off-switch's track, decision 3). PR 2 reads them. For the two neutrals, if Figma differs, Figma wins. The Dark volt
  read only verifies `#D8FF4F` (decision 3 fixes the brand colours); a different value goes to the owner.
- **The glass contrast.** ADR 0029's peaks were measured with 62 % and 48 % inks. PR 2 or #219, whichever merges
  second, re-measures with 66 % and 54 %.

**Rejected alternatives:**
- **An in-app Appearance switch.** None is designed, and the owner decided against it (decision 2).
- **Separate light colour sets** (`BackgroundLight`, …) chosen in code. Asset-catalog appearances resolve on their own,
  in UIKit chrome too, and keep one name per token.
- **Deriving light values** (for example inverting the dark neutrals). Figma has the Hell mode. Its values are read,
  never computed.
- **Light for the camera screens and the widget.** The owner keeps the camera screens dark, and no frame draws the
  widget in light.
