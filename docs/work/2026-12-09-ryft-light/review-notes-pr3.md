# Codex review of PR 3 (#226): findings for later PRs

Codex review (adversarial, against `main`, with the owner's review instructions) on PR 3 reported these. They are
screen-specific content, which the tab PRs restyle (brief: "Don't restyle screen-specific views"), so they don't block
PR 3. With `app.design_ryft` off nothing of this is visible.

| Round | Finding | Where it goes |
| --- | --- | --- |
| 1 | Today's "My Day" heading (`MyDayCardBody`) and `SetupCard`'s "Connect RYFT" set `Theme.textPrimary` explicitly, so on the paper `Card` they read at about 1.1:1 with the flag on. | **PR 4a** (Today): flag-aware heading and secondary text in the My Day card (loading and populated) and in `SetupCard`. |
| 1 | Fitness' `DateStrip` keeps its rounded `surface` selection, the old blue strain arcs and the Volt today dot with the flag on. | **PR 4c** (Fitness): a flag-on `DateStrip` with square selection, Ryft strain and ink tokens and a non-Volt today marker; day values and selection traits kept. |
| 1 | Values inside `GlowTile`s that screens style themselves (`Theme.textPrimary` in screen files) stay near-white on the tints. The shared `ryftGlowLabelStyle()` is fixed in PR 3. | **Each tab PR** for its own tiles (Today, Sleep, Fitness, Insights, Train). |
| 3 | Today's notification prompt keeps its "Not now" action in translucent Nocturne text on the paper `Card`. | **PR 4a** (Today). |
| 3 | `GlowLabelStyle` gives score titles and units the same Utility Caps metrics with casing kept; the spec gives titles Utility Caps and units Utility. Callers don't tell titles from units yet. | **PR 4a** (Today's tiles) and each tab PR: titles and units as separate styles. |

Fixed in PR 3 from round 3: shared text, marks, links and toggle rows take the Ryft look only on a Ryft surface
(`ryftSurface`: cards, score tiles, paper headers, previews, splash), so nothing draws ink on a Nocturne ground; links on
a Ryft surface are forest. Found by the lead's capture after round 3: Today's first-run coach mark drew Nocturne text
on its now-paper `Card`; it takes ink and muted text and a square cut-out with the flag on. Round 3 was the last allowed round (brief: at most 3); its fixes were verified by the gate,
not by a fourth review.

Fixed in PR 3 from round 2: Profile's Done and `StatRow` in ink on paper; paper behind `RyftHeader`; `BrandLockup`
waits for its screens (PR 4f); the embedded navigation catalog no longer sets a scheme for the Profile sheet;
`design/ryft-r.svg` generated from `RyftPixelR` and checked by `make lint`.

Fixed in PR 3 from round 1: paper ground behind the status bar, the headers and pushed navigation bars; square
sheets (`presentationCornerRadius(0)`); `ryftGlowLabelStyle()` takes the tile's text colour; a semantic Workouts topic
for training and strength tiles; the square `SegmentedMenu`; the disabled switch; the catalog's growing "Aa 72" sample.
