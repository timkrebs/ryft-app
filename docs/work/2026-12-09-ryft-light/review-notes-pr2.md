# Codex review of PR 2 (#225): findings for later PRs

`codex review` (adversarial, against `origin/main`, with the owner's review instructions) on PR 2 reported these.
They belong to later PRs of `plan.md`, or are decided, so they don't block PR 2.

| Finding | Decision | Where it goes |
| --- | --- | --- |
| With `app.design_ryft` on, the forced light scheme draws the clock and system navigation titles in black on the still-dark Nocturne screens (about 1.07:1). | Expected transitional state, Debug-only until `RyftDesign.acceptsRemote`; the owner tested it on 2026-12-09 and accepted it. Changing it would change what he saw. | **PR 3** (headers, nav bar): every bar the app draws gets a paper ground with the flag on; check the clock and a pushed title on Today and Feature flags. Then the tab PRs restyle the screens. |
| `presentedRoot()` doesn't set `presentationCornerRadius(0)` yet. | ADR 0031 §2 gives the verification to PR 3; it changes what the owner sees in the Profile sheet. | **PR 3**: `presentationCornerRadius(designRyft ? 0 : nil)` in `presentedRoot()`, verified on the Profile sheet and one `SheetFrame` sheet. |
| The Feature flags "Ryft light design" card uses the Nocturne `Card` (22 pt radius) and type. | The card sits on a Debug-only Nocturne screen and follows it. | **PR 4f** (Profile) restyles the developer screens with the rest of Profile. |
| Profile → Licences shows "Inter typeface (Regular, Medium, SemiBold)" verbatim in German too (round 2). | Kept: it follows the existing "Satoshi typeface (…)" entry, and the Licences rows name products verbatim. The owner has seen this screen as it is. | If Licences gets translated, both entries change together. |
| The preview screen and the status card are English only (`Text(verbatim:)`). | Not a defect: Debug developer screens are English only and never in the catalog (`ProfileDeveloperGroup`), like the rest of Feature flags. | — |
