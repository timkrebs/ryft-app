# Codex review of PR 3 (#226): findings for later PRs

Codex review (adversarial, against `main`, with the owner's review instructions) on PR 3 reported these. They are
screen-specific content, which the tab PRs restyle (brief: "Don't restyle screen-specific views"), so they don't block
PR 3. With `app.design_ryft` off nothing of this is visible.

| Round | Finding | Where it goes |
| --- | --- | --- |
| 1 | Today's "My Day" heading (`MyDayCardBody`) and `SetupCard`'s "Connect RYFT" set `Theme.textPrimary` explicitly, so on the paper `Card` they read at about 1.1:1 with the flag on. | **PR 4a** (Today): flag-aware heading and secondary text in the My Day card (loading and populated) and in `SetupCard`. |
| 1 | Fitness' `DateStrip` keeps its rounded `surface` selection, the old blue strain arcs and the Volt today dot with the flag on. | **PR 4c** (Fitness): a flag-on `DateStrip` with square selection, Ryft strain and ink tokens and a non-Volt today marker; day values and selection traits kept. |
| 1 | Values inside `GlowTile`s that screens style themselves (`Theme.textPrimary` in screen files) stay near-white on the tints. The shared `ryftGlowLabelStyle()` is fixed in PR 3. | **Each tab PR** for its own tiles (Today, Sleep, Fitness, Insights, Train). |

Fixed in PR 3 from round 1: paper ground behind the status bar, the headers and pushed navigation bars; square
sheets (`presentationCornerRadius(0)`); `ryftGlowLabelStyle()` takes the tile's text colour; a semantic Workouts topic
for training and strength tiles; the square `SegmentedMenu`; the disabled switch; the catalog's growing "Aa 72" sample.
