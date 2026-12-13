# Slice 10 · Codex task 2: the finish documents

Worktree `/Users/tim.krebs/Development/Projects/ryft/app/.worktrees/direction-ui`. Docs only: write in
`docs/work/2026-12-12-direction-ui/compare.md`, `README.md` and the new `docs/status/2026-12-12-direction-ui.md`. No Swift,
no scripts, no git writes, no attribution lines, no Figma calls (the day's budget is spent: calls #161–346 on 2026-12-12/13).
Plain English, short sentences, no marketing tone. The README is for the owner, a person, not an engineer.

Read: `owner-prompt.md` → "Finish"; `plan.md` → "Slice 10"; `handover.md` §5 (the 83 screens, 9 German frames and the
App icon page with their nodes); `decisions.md` (head: "Look first", and the "Owner follow-up" section, D-L60);
`entry.md` R2, R3, R6, R9, R14/S5 and its "notes for the README" list; the current `README.md` and `compare.md` in full;
`figma/frames.md`; `figma/components.md`. The lead's capture facts for this session are in the task message.

## 1 · `compare.md`: a new last section "## Slice 10 · The full set (2026-12-13)"

- **Numbers first**: screens compared, matching, with remaining differences (by reason class), not compared. Count each
  of the 83 screens once, the 9 German frames separately, the App icon page separately.
- **One table, one line per screen**: all 83 screens of `handover.md` §5 in its order, then the 9 German frames, then the
  undrawn App icon page. Columns: Screen · Node · Capture name (`scripts/direction-shots.sh`) · Result · Where.
  Result is "matching" or the remaining difference in a few words with its reason (decision ID or class, e.g. "native
  text rasterization", "D-L33 optical size", "glass blur, D-L7"). Take every verdict from the existing slice sections; do
  not re-judge. Where = the section that holds the evidence. The three Launch frames: say what the launch capture shows
  and that the motion itself is device-checked. The App icon page has no frame: "undrawn, checked against the
  components (owner follow-up)".
- **Components**: list every component or variant whose Figma screenshot was never compared, as "not compared (Figma
  budget)" with its node. Check against `compare.md`'s slice 2 and 3 component sections and `figma/components/*.png`;
  the head architect believes 12 slice 2 components were never compared, but slice 3's "Component results" says all 31
  sets have references. Report what the files show, with the evidence, and say so in one line if it contradicts the
  head architect.
- **This session's captures**: the lead's byte comparison against the pre-session baseline (in the task message):
  what changed and why, and that everything else is byte-identical.
- **Evidence links**: the slice 10 disk clean-up deleted earlier slices' `build/scratch/**` evidence. Add one line saying
  so; don't rewrite the old links.

## 2 · `README.md`: restructure into these sections, in this order (keep what is correct, cut repetition)

1. **Getting it onto the iPhone.** Xcode steps (scheme Ryft, Debug, the iPhone as destination, Run). It installs over the
   existing RYFT app because the bundle ID is the same. Then the side-by-side steps: in Xcode, target Ryft → Signing &
   Capabilities, change the bundle identifier for Debug (for example append `.direction`), let automatic signing make a
   profile; say what that new ID loses (App Group, push, Sign in with Apple and HealthKit need their capabilities on the
   new App ID, so the normal app inside it will not reach the account; the prototype itself needs none of them) and
   that the change must not be committed. Plus entry.md R2, R3 (install over a TestFlight build no newer than this
   branch's `main`), R6, R9 and R14/S5 as short owner notes.
2. **Using it.** Controls (shake), scenarios, start, typeface, Specimen, Reset, return to the current app and back
   (Profile → Debug). Keep the current navigation, onboarding, carousel, launch, no-device and states text, condensed.
3. **Inert controls.** The existing table, unchanged unless the files show a change.
4. **The comparison in numbers.** The numbers from compare.md's new section, and a link to it.
5. **The decisions to look at first.** D-A0, D-L6, D-L9, D-L10, D-L12, D-L14, plus D-L60 (launch curves) — one line each.
6. **Verified on the simulator only.** Everything not yet seen on a device: list from the task message and the files.
   Remove the old "Simulator verification for this follow-up is pending" paragraph where the task message says it is
   now done.
7. **The app icon.** The owner's Xcode step is done (commit `270cc357`, "Include All App Icon Assets" = Yes for Debug and
   Release); the built app's `CFBundleAlternateIcons` lists `AppIconDark` and `AppIconTinted` and `Assets.car` holds
   all three sets. Status: **built into the app, device test pending**. Keep the steps to switch it.
8. **The integration items** (for when the branch goes to main), each with one line on what to do:
   - the Resume Workout guard order in `Features/Train` (D-L10);
   - excluding the Direction catalog and font from Release;
   - the tab-label cap (D-L35);
   - the hosted-window queue change in the shared test helper (slice 8);
   - ADR 0031 §5, the pixel R, superseded by the new icon;
   - the `UILaunchScreen` colour, which also applies to Release.
   Find each item's evidence in `decisions.md`/`review.md` and link it.

## 3 · `docs/status/2026-12-12-direction-ui.md`

The status file plan.md asks for, in the shape of a `docs/STATUS.md` entry: branch `feat/direction-ui` (local only, no
PR, D-A0), done (slices 0–10 and the owner follow-up, one line each with its commit subject; the lead gives the SHAs),
open, and blocked on the owner (device tests, push decision). Verified on device vs simulator.

## Report

The numbers you wrote, the component finding, and `git diff --stat` of the three files.
