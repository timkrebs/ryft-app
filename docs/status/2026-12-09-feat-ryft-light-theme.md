## 2026-12-09 · The Ryft light system, PR 2: Theme, Typography, fonts and `app.design_ryft`

PR `design: Theme, Typography, fonts and app.design_ryft` (`feat/ryft-light-theme`). Behind `app.design_ryft`
(compiled default off; mid-program builds ignore its remote value). With the flag off nothing changes.

### Done
- `Theme.Ryft`: the 16 colours of the Figma collection "Ryft" as one-value colour sets (`RyftPaper` … `RyftNutritionTint`),
  the topic lookups (`primary`, `tint`, `textOnTint`), the muscle states (recovered → Recovery, recovering → Workouts,
  fatigued → Strain) and the spacing rules (4 pt grid, 1 pt line, 20 pt screen padding, minimum heights).
- `RyftType`: the 12 "Ryft/*" text styles (`Font.ryftType(_:)`, `View.ryftType(_:)`): Figma's percent tracking and
  line-height multiples in points, scaled with Dynamic Type to AX3 (the wordmark is fixed), caps only on Utility Caps
  and Micro, never on units.
- Fonts: Inter 4.001 (18 pt and 28 pt optical cuts: Regular, Medium, SemiBold / Medium, SemiBold) and IBM Plex Mono
  2.005 (Regular, Medium), with their SIL OFL 1.1 licences, committed under `Ryft/Resources/Fonts` and registered in
  `Info.plist` → `UIAppFonts`. The folder is synchronized, so no Xcode step. Profile → Licences lists both.
- `app.design_ryft`: compiled default off, latched per account or demo session at the root, re-read on an account or
  demo switch; a later answer or an override applies at the next launch. `RyftDesign.acceptsRemote = false`: only the
  Debug override (Feature flags) or `-RyftFlags app.design_ryft` turns it on. `-RyftFlagsOff` turns flags off for one
  launch (Debug). With it on: the light scheme and the ink tint at the root, no launch animation, glass ignored.
- Debug: Profile → Devices and sync → Advanced → "Ryft light preview" shows the swatches and the type scale.

### Decided
- **Two optical cuts of Inter** (18 pt under 24 pt, 28 pt from 24 pt), matching Figma's automatic optical size, rather
  than the variable font. PostScript names: `Inter18pt-*`, `Inter28pt-*`, `IBMPlexMono`, `IBMPlexMono-Medm`.
- **The light scheme appears only through `RyftDesign.colorScheme(_:)`,** so the dark-only gates keep rejecting a
  literal light scheme anywhere else.
- **The muscle colour lookup takes the wire's `FreshnessState`** (`fresh` is "recovered" in the design).
- **`scripts/screenshots.sh`'s Figma comparison mode moves to PR 3,** the first PR with screens to capture. For
  captures now: `-RyftScreen ryft-light` (the preview screen) and `-RyftScreen ryft-light-type` (the type scale).
- **The latch's local part is the launch's** (review): the override and the launch arguments are read once at init;
  an account or demo switch re-reads only the new scope's remote value (ADR 0031 §8). Otherwise toggling Demo data in
  the open Profile sheet applied an override set since launch and switched the design under the sheet.
- **Sheets take the ink tint with the flag on** (`presentedRoot()` reads `\.designRyft`).
- **With the flag on, a background launch still logs `skip-backgroundLaunch`;** the design skip comes after it.

### Open
- PR 3: the shared components (card, score tile, buttons, chips, switch, headers, nav bar, pixel R lockup).
- Nothing reads the new tokens outside the Debug preview yet; with the flag on, the screens keep their Nocturne
  colours on a light system chrome until the tab PRs restyle them.

- **For the "ready to switch on" PR** (`RyftDesign.acceptsRemote = true`), from review: a Demo data switch whose
  config differs from the account's switches the design under the open Profile sheet, and a session restored late at
  launch (`initialSession` after `FlagStore.shared` latched the signed-out scope) switches it after the splash, with
  the launch decision already taken. Decide then whether a scope switch waits for the root to be replaced.

### Blocked on the owner
- The device check of this commit (fonts and colours on the iPhone).
