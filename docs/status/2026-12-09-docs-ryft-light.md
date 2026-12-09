## 2026-12-09 · The Ryft light system, PR 1: Step 0, ADR 0031, tokens and type

PR `docs: the Ryft light system (Step 0, ADR, tokens and type)` (`docs/ryft-light`). Docs only.

### Step 0: the cancelled plan of 2026-12-08 (Nocturne glass, light mode)

| PR | Branch | State | Action |
| --- | --- | --- | --- |
| #220 Today `t1` compact (old dark "Prototyp" frame) | `figma/today-t1` | was open, CI red | **closed** 2026-12-09 with "Superseded by the Ryft light system (2026-12-09)"; branch kept on origin |
| #221 ADR 0030, light-mode docs and Nocturne tokens | `docs/light-mode` | merged | kept; ADR 0030 now superseded by ADR 0031 |
| #219 glass behind `app.glass` (off) | `figma/glass` | merged | kept, off; ignored while `app.design_ryft` is on; removed at cutover |
| light-mode PR 2 | — | never started | none |

No other open PR or branch belongs to the plan (`gh pr list`; branches `docs/light-mode*`, `figma/*`, `design/*`). The
local `figma/muscle-map` is already merged into `main`. Nothing merged blocks the build, so nothing is reverted.

**Salvage:** #220's commit `c2c94d16` ("hero, card and brief open the check-in on the account's due day") also fixes
the classic Today on `main`: `TodayView`'s check-in card and `openCheckin()` (the brief) build `CheckinSheetModel`
on the phone's current day while the card shows the account's due day, and `RecoveryCheckinStore.skip()` takes no
day. When the phone and the account are on different days (travel), the card opens and saves the wrong day. A small
salvage PR is the head architect's to queue.

### Done
- ADR 0031 (light only, square and flat, five topics, Inter and IBM Plex Mono, the pixel R, the flag); ADR 0016,
  0029 and 0030 marked superseded; the 2026-12-08 light-mode plan marked cancelled.
- `docs/work/2026-12-09-ryft-light/`: `owner-prompt.md` (verbatim), `plan.md`, `tokens.md` (16 colours, the
  `Theme.swift` names, spacing rules, contrast), `type.md` (12 styles in points, the `Typography.swift` names), and
  `figma/` (variables, text styles, components, the 61 frames, the call log).
- Figma: **9 calls** (7 answered; `use_figma` refused, one selection error). No per-frame design context yet.
- The flag: `GET /v1/config` flags are an open `{string: bool}` map read by key with a compiled default, so
  `app.design_ryft` needs no contract change. PR 2 adds it, default off. Nothing filed in `docs/API_REQUESTS.md`.
- `CLAUDE.md` → the new design rules.

### Decided (open questions)
- **f12 doesn't exist;** `f7b` (Muskelgruppen · Filter Ermüdet) is the 61st frame and goes with the muscle map (PR 5).
- **The "Ryft" collection is the 16 colours;** spacing, radius and line width are rules, not variables.
- **Units:** Figma's tracking is percent of size and its line height a multiple of size (confirmed by design context).
- **Tokens are one-value colour sets** (`Ryft*`) named by `Theme.Ryft` constants and pinned by a test, so the widget,
  the launch screen and `check-shared-types.py` can use them (ADR 0010). Every height that holds text is a minimum.
- **Bands and severities** are said in words with an ink status mark, never by hue (no Sage/Amber/Coral).
- **Contrast:** under 4.5:1 are muted on every topic primary (3.02–4.34), forest on Workouts (4.06) and Nutrition
  (4.24) primary, every primary on paper/panel (1.48–2.35) and line on paper (1.48). Rule: text on primaries is ink,
  primaries are never text and always carry an ink label or edge, `line` is decorative.
- **The pixel R** is drawn as a SwiftUI shape from the website's rows, not an asset.
- **`app.design_ryft` is latched per account or demo session,** so a late config answer never restyles a visible
  screen and account B never keeps account A's design. With it on, the launch animation (ADR 0017) is skipped.
- **Provider sign-in buttons** keep their providers' type; square where their guidelines allow.
- **Contrast floor is 4.5:1 for all text,** no 3:1 large-text allowance.
- **Mid-program builds ignore the remote `app.design_ryft`;** only the local override turns it on, until the
  "ready to switch on" PR sets `RyftDesign.acceptsRemote = true`. Buttons and chips have minimum, not fixed, heights.
- **Tabs:** the light system restyles the tabs `app.structure_v2` selects; the five Figma tabs need both flags on.
- **Sheets** the app presents get `presentationCornerRadius(0)`; only system-owned sheets keep their corner.
- **New type API is `Font.ryftType(_:)`,** not an overload of `Font.ryft(_:)`, which would make existing calls
  ambiguous.

### Open
- **The `ryft-app-conventions` skill and the `ui-designer`, `ui-validator` and `ios-developer` agents** still describe Nocturne and
  ADR 0030: this session's edits under `.claude/` were refused as a sensitive path. The exact replacements are in
  `docs/work/2026-12-09-ryft-light/skill-update.md`; they must land before PR 3's UI review.
- `docs/CHART_STYLE.md` still says dark only; the first tab PR with a chart rewrites it.
- Outside this program, found in review: API.md asks for the old navigation when `app.structure_v2` is absent, but
  `FeatureFlag.structureV2.compiledDefault` is `true`. For the head architect to queue if wanted.
- PR 2 onward, as in `plan.md`.

### Blocked on the owner
- Nothing for this PR. Applying `skill-update.md` needs someone allowed to edit `.claude/`.
