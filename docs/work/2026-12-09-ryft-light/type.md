# Ryft light system · type

Source: Figma file `MAChpyOXAIV6loMbRtzZx4`, page "Design System", text styles **Ryft/\***, read on 2026-12-09
(`figma/text-styles.md`, calls 6 and 8 in `figma/calls.md`). ADR 0031 §4 holds the rules.

**Units.** Figma's style definitions give line height as a multiple of the font size and letter spacing as a percent
of the font size. The Type section's design context (call 8) confirms both: `leading-[0.98]` and `tracking-[-1.44px]`
for Hero 48 (−3 % × 48 = −1.44). The point values below are computed from that, not read off a screenshot.

## The 12 styles

| Figma style | Family | Weight | Size (pt) | Line height | Tracking | Case | `Typography.swift` name (PR 2) | Dynamic Type relative to |
| --- | --- | --- | ---: | --- | --- | --- | --- | --- |
| Ryft/Hero 48 | Inter | Medium 500 | 48 | 0.98 × = 47.04 pt | −3 % = −1.44 pt | as typed | `RyftType.hero` | `.largeTitle` |
| Ryft/Hero 40 | Inter | Medium 500 | 40 | 0.98 × = 39.20 pt | −3 % = −1.20 pt | as typed | `RyftType.heroSmall` | `.largeTitle` |
| Ryft/Heading 28 | Inter | Semi Bold 600 | 28 | 1.10 × = 30.80 pt | −2 % = −0.56 pt | as typed | `RyftType.heading` | `.title` |
| Ryft/Heading 24 | Inter | Semi Bold 600 | 24 | 1.10 × = 26.40 pt | −2 % = −0.48 pt | as typed | `RyftType.headingSmall` | `.title2` |
| Ryft/Card Title 18 | Inter | Medium 500 | 18 | 1.20 × = 21.60 pt | −1 % = −0.18 pt | as typed | `RyftType.cardTitle` | `.headline` |
| Ryft/Wordmark 18 | Inter | Semi Bold 600 | 18 | 1.00 × = 18.00 pt | −8 % = −1.44 pt | lowercase "ryft" | `RyftType.wordmark` | fixed (logo) |
| Ryft/Body 15 | Inter | Regular 400 | 15 | 1.45 × = 21.75 pt | 0 | as typed | `RyftType.body` | `.body` |
| Ryft/Body Small 14 | Inter | Regular 400 | 14 | 1.45 × = 20.30 pt | 0 | as typed | `RyftType.bodySmall` | `.subheadline` |
| Ryft/Button 14 | Inter | Medium 500 | 14 | 1.00 × = 14.00 pt | 0 | as typed | `RyftType.button` | `.body` |
| Ryft/Utility 11 | IBM Plex Mono | Regular 400 | 11 | 1.20 × = 13.20 pt | 0 | as typed | `RyftType.utility` | `.caption2` |
| Ryft/Utility Caps 11 | IBM Plex Mono | Regular 400 | 11 | 1.20 × = 13.20 pt | +4 % = +0.44 pt | UPPERCASE | `RyftType.utilityCaps` | `.caption2` |
| Ryft/Micro 10 | IBM Plex Mono | Medium 500 | 10 | 1.10 × = 11.00 pt | +4 % = +0.40 pt | UPPERCASE | `RyftType.micro` | `.caption2` |

## How PR 2 applies them

- **One entry point:** `Font.ryftType(_ type: RyftType)` for the font, and `View.ryftType(_:)` for font, tracking,
  line spacing and case together. The name differs from the existing `Font.ryft(_: RyftTextStyle)` on purpose: both
  enums have `.body`, `.button` and `.wordmark`, so an overload of `ryft(_:)` would make every existing
  `.font(.ryft(.body))` ambiguous. The old `RyftTextStyle` and `Font.ryft(_:)` stay for the flag-off path until the
  cutover PR deletes them.
- **Fonts (as built in PR 2):** seven static files, SIL OFL 1.1, committed under `Ryft/Resources/Fonts/` with
  `Inter-OFL.txt` and `IBMPlexMono-OFL.txt` and listed in `Info.plist` → `UIAppFonts`:

  | File | PostScript name | Used by |
  | --- | --- | --- |
  | `Inter_18pt-Regular.ttf` | `Inter18pt-Regular` | Body 15, Body Small 14 |
  | `Inter_18pt-Medium.ttf` | `Inter18pt-Medium` | Card Title 18, Button 14 |
  | `Inter_18pt-SemiBold.ttf` | `Inter18pt-SemiBold` | Wordmark 18 |
  | `Inter_28pt-Medium.ttf` | `Inter28pt-Medium` | Hero 48, Hero 40 |
  | `Inter_28pt-SemiBold.ttf` | `Inter28pt-SemiBold` | Heading 28, Heading 24 |
  | `IBMPlexMono-Regular.otf` | `IBMPlexMono` | Utility 11, Utility Caps 11 |
  | `IBMPlexMono-Medium.otf` | `IBMPlexMono-Medm` | Micro 10 |

  **Decided (PR 2): two optical cuts of Inter.** Inter 4 has an optical-size axis, and Figma sets it to "auto" (the
  point size, clamped to 14–32). Google's official static instances of Inter 4.001 come at 18, 24 and 28 pt. PR 2
  bundles the 18 pt cut for styles under 24 pt and the 28 pt cut for 24 pt and up, rather than the variable font, so
  each weight is a plain PostScript name. The PostScript names differ from the plan's `Inter-Regular` and
  `IBMPlexMono-Regular`: IBM names its Regular `IBMPlexMono` and its Medium `IBMPlexMono-Medm`. Every file covers
  German (ä ö ü ß Ä Ö Ü „ “), `·`, `–`, `—`, `→`, `−`, `×`, `°` and the thin spaces (checked from each `cmap`).
  Sources: Inter 4.001 (`Version 4.001;git-66647c0bb`, Google Fonts' static set), IBM Plex Mono 2.005 (IBM). This
  session had no network, so the files came from verified local copies of those releases.
  Unlike Satoshi they are open-licensed, so they are committed, not fetched; `make fonts` is not needed for them.
  `.gitignore` gets one `!` exception per file (Satoshi stays ignored). `RyftTypeTests` loads each PostScript name with
  `UIFont(name:)`. If a name is missing, the fallback is the system font of the same weight (`.default` for Inter,
  `.monospaced` for Plex Mono), so the app never shows a missing glyph.
- **Tracking** scales with the font: `tracking = size × percent`, computed from the scaled size, so AX3 keeps the
  proportion.
- **Line height:** where the SDK offers an absolute line height for `Text` (the iOS 26 SDK's line-height API; PR 2
  confirms the exact symbol), PR 2 uses it behind `if #available`. On iOS 18.6–25 it falls back to
  `lineSpacing = max(0, size × multiple − UIFont.lineHeight)`: Inter's own line height is about 1.21 × size, so Body
  and Body Small get the specified spacing and the styles at 0.98–1.2 × keep the font's slightly taller one. PR 2
  measures that difference on a wrapped heading and a wrapped German button label at AX3 and records it.
- **Digits:** every Inter style uses tabular digits (`.monospacedDigit()`, Inter's `tnum`); Plex Mono is monospaced.
- **Dynamic Type:** every style scales to AX3 relative to the text style in the table. Only the wordmark is fixed (it
  is a logo, with the VoiceOver label "ryft"). Hero numbers inside a fixed-size tile use `minimumScaleFactor` rather
  than a fixed size, and the tile grows in height at AX sizes.

## Which style carries what

| Content | Style |
| --- | --- |
| Score values in tiles and heroes | Hero 48 / Hero 40 (frame decides) |
| Screen titles | Heading 28; sheet and section titles Heading 24 |
| Card titles, row titles | Card Title 18 |
| Running text, explanations | Body 15 / Body Small 14 |
| Button and chip labels (Ryft controls; provider sign-in buttons keep their own type, ADR 0031 §2) | Button 14 |
| **Units** (ms, bpm, kcal, min, h, %, g), timestamps, dates in meta lines, values in tables | Utility 11, never upper-cased |
| Section labels, tile labels, tags, topic pills | Utility Caps 11 or Micro 10 (upper-cased by the style) |

**Units are never upper-cased** (owner decision 4). A unit never takes Utility Caps or Micro, and a label that
contains a unit (e.g. "HRV · ms") is set as two runs: the label in caps, the unit in Utility 11 as typed. PR 2's
`RyftType` doc comments say so, and PR 3's components take the unit as a separate parameter.
