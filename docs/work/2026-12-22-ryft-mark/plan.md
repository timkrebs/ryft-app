# RYFT mark and cold start (2026-12-22)

Branch `feat/ryft-mark`, worktree `build/wt-ryft-mark`, from `origin/main` `6a7b5221`.
The owner approved V4 on iPhone.

## Owner-approved inputs

| What | Where in this worktree |
|---|---|
| Wordmark, canonical vector | `docs/brand/ryft/RYFT-Ink.svg` (viewBox `9 15 284 67`, Y/F/T carry `translate(x 0)`) |
| Favicon vector (web) | `docs/brand/ryft/favicon.svg` |
| App icons, three opaque 1024 PNGs | `docs/brand/ryft/AppIcon.appiconset/` (as delivered, with its `Contents.json`) |
| Motion source and other vectors | `docs/work/2026-12-22-ryft-mark/source/` (`ryft-motion.js`, `R-*.svg`, `RYFT-*.svg`, `AppIcon-*.svg`) |

Artwork is byte-exact. The archived motion reference omits one trailing space on a blank line.

## Tickets

### T1 · Icons and wordmark (Codex, then review)
- The three PNGs go, byte-exact, into `AppIcon`, `AppIconDark`, `AppIconTinted` and the picker previews.
- `make icon` and `make direction-icons` reproduce everything from `docs/brand/ryft/`.
- `DirectionWordmark` is generated from `RYFT-Ink.svg`; the generator normalises the view box origin and the
  translations. Every consumer keeps the 284 : 67 aspect.
- Acceptance: `AppIconTests`, `DirectionIconTests`, `DirectionAppIconTests` green with the new digests;
  `python3 scripts/direction-icons.py --check` current; no consumer distorts the wordmark; no string catalog touched.

### T2 · Native reveal on the release path (Codex, then review)
- The short form of `ryft-motion.js`: contrasting rings converge into a carbon R, followed by carbon Y F T on cloud. Canvas and
  paths, no film, no web view.
- Runs in `LaunchHost` / `LaunchSequenceModel` / `LaunchPolicy`; no second model. Plays for Direction and while the
  design choice is pending. The legacy path keeps today's behaviour.
- Play all eligible full-motion cold starts at half the original speed from the first overlay frame.
  The rings take 600 ms, the morph 1,000 ms, the complete word 760 ms and the exit 600 ms.
  A five-second watchdog after activation prevents a missing first frame from holding the root.
- Mount the root immediately and keep the 1.50 s cache target. Readiness and startup latency have
  no effect on the 2.96 s playback duration. The account check can continue on the splash.
  Reduced playback keeps the existing 1.80 s process-relative deadline, fades and late skips.
- Report actual elapsed milliseconds to content and removal once per foreground Direction or pending launch.
  The explicit Debug `-RyftLaunchSequence play` preview starts on the first frame and emits neither sample.
  Release uses the process origin even with that argument. A busy main thread can delay actual removal.

### T3 · Reduced form, interrupts, hand-off (Codex writes tests red-first)
- Reduce Motion, Low Power Mode, VoiceOver: fades only. VoiceOver lands on the root at the hand-off. No replay.
- Skips tested for Direction: background launch, harness, open workout, return within 10 minutes, link or
  notification, background while armed or playing.
- Welcome starts once uncovered in `DirectionLiveSignIn` and the Debug prototype. The stage loops from
  the fully visible pills while Welcome stays active. Navigation or reduced settings end the run.

### T4 · Gates and evidence
- Red-first tests, zero new warnings, Debug and Release compile, simulator proof in English and German at AX5 and with
  Reduce Motion, measured numbers labelled Simulator.

## Decisions (ios-lead)

1. **Icon mapping keeps the 2026-12-13 rule**: a chosen icon fills its Any and Dark slots, the Tinted slot is always
   the Tinted PNG. The delivered `Contents.json` would let the default icon turn dark with the system; that is a
   behaviour change the brief doesn't ask for. Reported to the owner as a choice.
2. **The system launch screen stays `LaunchCloud`.** It is one static colour per build, shared by the legacy path, the
   skipped launches and the pending design choice; an ink launch screen would flash dark before every skipped launch.
   The reveal keeps this light surface until it fades into the root, including in system dark mode.
3. **A pending design choice plays the reveal.** The decision is taken once in `RyftApp.init`; the mark is the app's,
   not a design's. If the choice lands on the legacy root, the reveal exits onto it and nothing else plays.
4. **The legacy marks stay** (`RyftStaticMark`, `RyftLockup`, `design/ryft-mark.svg`): the flag-off path stays as it is
   (CLAUDE.md). Only the shared app icon changes there.
5. **No new strings, no flag, no pbxproj edit, no deletes.** The Debug `DirectionLaunchSequence` and overlay stay in
   the tree.

## Risks
- ADR 0031 and ADR 0032 record the artwork. The dated Direction amendment in ADR 0017 records launch timing.
- The owner approved the motion on iPhone. Quantitative device latency and frame pacing remain unmeasured.
