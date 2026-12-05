# Brief: bring the app and the Figma prototype together

For the implementing agent and for the reviewing agent. Read `README.md` in this folder first, then `tokens.md`,
`audit.md` and `muscle-map/ui.md`.

## Goal

The owner wants the app to match the Figma prototype in layout, hierarchy, spacing, colours, type roles and states.
The prototype was drawn without the app's code, so on some points it is wrong and the app is right. Your job is to
find out which is which, change the app where the prototype is the better design, and list what the prototype has to
change.

## What wins when they disagree

1. `../plattform/docs/API.md`. A figure no route serves is not shown and not computed on the phone; it goes to
   `docs/API_REQUESTS.md`.
2. Privacy and gates: invite, consent, analytics opt-in, the first-run steps.
3. Accessibility: contrast 4.5:1, 44 pt targets, Dynamic Type to AX3, VoiceOver, Reduce Motion.
4. The app's tokens (`Design/Theme.swift`, `Typography.swift`). A new colour or size is a decision, not a copy.
5. The string catalog: English source and German, both complete.
6. Then the prototype.

## Order of work

**Step 1, audit on a simulator (no code change).** For each frame in `audit.md` with status "exists" or "differs":
open the frame (`get_screenshot` with the node from `README.md`), open the same screen in demo mode, capture it, and
write the differences into `audit.md`: what differs, which side moves, and why. Confirm or correct every "not found".
Output: an updated `audit.md` and a list of frames to fix in Figma. One PR, docs only.

**Step 2, tokens.** Resolve the "Who moves" column of `tokens.md`. Where the app moves, change the token once and
check every screen that uses it. One PR.

**Step 3, the glass look.** The owner decided it goes into the app (`tokens.md` → Glass). Build it once as shared
components (the card, the tile rim, the light), behind one flag for the whole app, with the Reduce Transparency
fallback. Before the flag opens: the contrast of secondary and tertiary text on the lightest card, and scroll
performance on a long list, both measured and written down. One PR for the components, then the screens.

**Step 4, screens that exist.** One tab per PR, in this order: Today, Sleep, Fitness without the muscle map,
Nutrition, Insights, Profile. Each behind a flag where the change is visible to users. Each PR has the before and
after captures next to the frame.

**Step 5, the muscle map.** States, strength and the glass look are decided (`muscle-map/ui.md` §0); five smaller
decisions are open in §7 and each has a default in the spec. Behind a flag.
The figure's paths are in `muscle-map/muscle-map.json`.

**Not in this brief:** the photo log, "Coach fragen", the weekly review. Each needs a platform design first.

## Rules of the repo that apply

`CLAUDE.md` and the `ryft-app-conventions` skill. In short: a short branch from fresh `main`, PR title
`area: what changed`, never push to `main`, never force-push; no hand edits to `project.pbxproj` or entitlements; no
writes in `../plattform/`; every view has dark `#Preview`s with mock data; `make lint`; a `CHANGELOG.md` line for
anything users notice; `docs/STATUS.md` at the end. No "Generated with" line and no co-author or session trailers.

## Review

The reviewing agent gets the same frames and this folder, not the implementer's summary. For each PR it checks:

- each changed screen against its frame, at the default size and at AX3;
- that no number on screen is computed on the phone;
- that every new string is in the catalog in both languages;
- the states the frame does not draw: loading, empty, offline, gated, calibrating;
- that the PR changed only what its step names.

A finding names the frame, the file and the difference. "Matches the frame" is a finding too, with the capture.

## Done

- `audit.md` has no "verify" left, and each difference has an owner (app or Figma).
- The frames listed for Figma are handed back to the designer session with their keys.
- Each step's PR is green and its captures are in `shots/`.
