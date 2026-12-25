# 0032 — Direction is RYFT's only UI, on real data

- Status: accepted (2026-12-14). **Supersedes** [ADR 0031](0031-ryft-light-system.md) (the Ryft light system), except
  its §5 amendment of 2026-12-14 on the app icon, which carries over (§1 below).
- Deciders: Tim Krebs (the owner's decision of 2026-12-14, his answers to the data map's §6 and the owner's drawings of
  the missing screens the same day); the head architect (the cross-repo plan
  `docs/work/2026-12-14-direction-live/plan.md` in the RYFT root folder, outside this repo: "owner's decisions",
  "owner's answers" and "my decisions"); ios-lead (this record).
- Applies to: `Ryft/Direction/`, the new `Ryft/DirectionLive/`, `Ryft/App/RyftApp.swift` (the root switch),
  `Ryft/Environment/` (the flag), the launch screen at cutover, `CLAUDE.md` and the `ryft-app-conventions` skill.
- Source of truth: the Figma file `MAChpyOXAIV6loMbRtzZx4` (the Direction frames), with `handover.md` v7 and
  `strings.json` under `docs/work/2026-12-12-direction-ui/`. The data map, `docs/work/2026-12-12-direction-ui/data-map.md`,
  says where each value comes from.

This record writes down decisions that are already taken. It doesn't reopen them.

## Context

- **ADR 0031 (2026-12-09)** introduced the Ryft light system (square, flat, Inter and IBM Plex Mono, five topics)
  behind `app.design_ryft`, screen by screen. Its tokens, type and flag are on `main`; the screens never reached "ready
  to switch on".
- **Direction** is a second design the owner drew in the same Figma file (`handover.md` v7). It was merged as a
  Debug-only prototype on fixtures in #234 (`95cbfdf3`), after the owner tested it on his iPhone on 2026-12-14.
- **On 2026-12-14 the owner decided** that Direction becomes RYFT's only UI, wired to real data, and replaces both the
  light system and the Nocturne UI. The data map (phase 0) lists what each screen reads and writes, and what stands
  between the prototype and a Release build (§4.1).

## Decision

### 1. Direction replaces the light system and Nocturne

- Direction is RYFT's only UI. The Ryft light system (ADR 0031) and the Nocturne UI (ADR 0016) are replaced; no new
  work goes into either.
- ADR 0031 is superseded whole, **except its §5 amendment of 2026-12-14**. The [2026-12-25 D3 artwork](../brand/ryft/)
  keeps the Default, Dark and Tinted appearance mapping checked by `make icon` and `AppIconTests`.
  `make direction-icons` generates the 263 × 60 Direction wordmark from `RYFT-Ink.svg`. Its first and fifth paths
  form the black R. The counter has the opposite winding to the outer contour, so a nonzero fill keeps the
  opening transparent and the overlapping leg solid. The launch and header use the same geometry and ink.
- **Source of truth:** the Figma file `MAChpyOXAIV6loMbRtzZx4`, with `handover.md` v7 and `strings.json` under
  `docs/work/2026-12-12-direction-ui/`. Figma's frames are the visual spec.
- **Typeface: System.** Inter (the runtime-registered `DirectionInterVariable.ttf` and the prototype's typeface switch)
  leaves in F1.
- **Light scheme.** Direction's tokens and components live under `Ryft/Direction/Design` and
  `Ryft/Direction/Components`; screens use only those.
- The **44 pt rule** (icon buttons are 44 pt; chips and text links get a 44 pt hit area) and the **contrast rule**
  (text at least 4.5:1) stay.

### 2. Architecture (data map §4.1)

- **One `App`.** `RyftApp` stays the only `App`. The prototype's separate host (`AppLauncher` running
  `DirectionHostApp`) goes. Inside `RyftApp`'s `WindowGroup` a root switch shows the current root or Direction's live
  root. Both get the same environment chain; everything scene-level (bootstrap, account-switch fan-out, push, deep
  links, BG tasks, scene phase) stays in `RyftApp` and runs the same under either root.
- **The switch is latched once per launch** on the remote flag **`app.design_direction`**, compiled default **off**.
  A value that arrives later in the same launch takes effect at the next one, so a visible screen never changes its
  design. An unknown or absent flag is off. The key fits the open `flags` map of `GET /v1/config` (ADR 0031 §8
  explains why an open key needs no contract change).
- **The Debug override stays:** `-RyftDirection 1|0` and the Debug-only switch.
- **`Ryft/Direction/` is a pure view layer** on plain input structs and action closures. It holds no app type (T4,
  `DirectionIsolationTests`, stays). The fixtures become one producer of those inputs, for previews and Debug.
- **`Ryft/DirectionLive/` alone** maps `AppState` and the models to the inputs, and the actions to the existing write
  paths (the outboxes, `OnboardingCoordinator`, `PATCH /v1/me` through the existing models).
- **No second network stack**, and **no account state in Direction**: view data is derived on every render, so an
  account switch leaves nothing of the previous account on screen (review class 3).

### 3. Scope: the beta scope is live, everything else is "Coming soon"

The beta scope is wired to real data. Every other area stays visible and is marked **"Coming soon"**. Example: the
Fuel tab stays in the tab bar and is "Coming soon".

### 4. Honest states (data map §3.1)

- **Temperature is hidden.** There is no contracted temperature stream, baseline or band (G7).
- **No readiness interval** on no-device Today (G3), and **no Ryft Age countdown** ("next update in …", G8).
- **"Compared with your baseline"** replaces "What moved it" on Recovery: the API serves point baselines, not an
  attribution (G6).
- **Figma's numbers are sample data.** A screen shows what the API serves; where a value isn't served, the screen keeps
  an honest state, and the gap goes to `docs/API_REQUESTS.md`.

### 5. Check-in mapping, no contract change

Direction's check-in has 5 steps; the API takes 1–10 (`perceived_sleep_quality`, `perceived_freshness`).

| Direction step | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| API value | 2 | 4 | 6 | 8 | 10 |

Soreness has three levels in Direction and is a boolean on the wire: **none → `false`**, the other two levels →
`true`. Nothing goes into `docs/API_REQUESTS.md` for this.

### 6. Screens Figma lacked

Active workout, meal entry and journal weren't in the Figma file. The owner drew them on 2026-12-14. Each is built
1:1 from his drawing in its area's PR (Train, Fuel, Journal).

### 7. Nutrition score

Moot while Fuel is "Coming soon". It is decided when Fuel enters the scope.

### 8. Launch colour

The system launch screen can't follow a remote flag. It stays **`Background`** until cutover, then becomes **Cloud**
(`#F2F2F4`).

### 9. Cutover

1. The work ships in PRs behind `app.design_direction` (off): this record, the contract decode (C), the foundation
   (F1 view data, F2 live root), then the areas (data map §5).
2. **For the beta, the flag goes on.**
3. **Then the old UI paths are removed in their own PRs**, for example the Nocturne screens and the light-system code
   with `app.design_ryft`. The launch colour switches to Cloud at cutover (§8).

## Consequences

- Two roots coexist until cutover. Every area PR checks the flag-off path (the current app) as well as Direction.
- The light-system code already on `main` (tokens, type, fonts, `app.design_ryft`) stays off and untouched until a
  cutover PR removes it. Reviewers reject new use of it.
- Direction's view layer must stay testable without the app: T4 keeps it free of app types, and the live mapping is
  tested in `DirectionLive/`.
- Every honest state in §4 is copy the user reads (review class 10): it says "Coming soon", "not available" or
  "calibrating" in words, never a sample number.

## Superseded

- ADR 0031: superseded whole, except §5's amendment of 2026-12-14 (the app icon), which carries over (§1).
- ADR 0016, 0029 and 0030 stay superseded, as ADR 0031 recorded.
