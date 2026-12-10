# PR 4a (#229) · Codex review rounds (2026-12-10)

PR #229 is open against `main`; #226 was squash-merged first, and `origin/main` (#226 plus #227) is merged in at `8ff7edf3`. The merged tree differs from the owner-tested `3363f221` only by #227's seven files. All required checks are green on `8ff7edf3`, the pushed head.

| Round | Findings | Fix commit (local, not pushed) | Verified |
| --- | --- | --- | --- |
| 1 | 10 (3 high) | `10d070e7` | strict build, gate tests + 35 related classes |
| 2 | 10 (1 high) | `66c93285` | strict build, `make lint`, gate tests + related classes |
| 3 | 8 (1 high): 6 fixed, 2 declined | the round-3 commit after `66c93285` | strict build for testing, `make lint`, `make style`, full Unit plan (after the crashed session; see below) |

The round cap (3) is reached: no further Codex round on #229.

**Round 3 recovery (2026-12-10, after the 17:31 crash).** The session that wrote round 3 ended before it could build or
commit, because the disk was full. The next session found the uncommitted round-3 work complete and kept all of it. The
only change was wrapping two long handle lines in `SleepDial`. It then ran the gate on the commit. The owner's beta
scope (2026-12-10) takes the coach out of the beta. The round-3 Why-sheet order fix was already done and tested, so it
stays, but coach surfaces get no further polish in this PR.

## Device round 1 (owner, 2026-12-11, iPhone 16 Pro)

Seven of the eight checklist points passed. The owner raised two findings.

- **The tab bar.** It was 64 pt of items plus a 34 pt band of empty paper. The selected ink block stopped above that
  band, and ERKENNTNISSE ran into the screen edge.
  - The board (`96:810`, from the saved read; Figma was refused in this session) is 64 pt to the frame's bottom edge,
    with no home indicator. It has a 1 pt `line` top edge, equal columns, a 20 pt icon, a 5 pt gap, a 10 pt mono
    label, and an ink column that runs to the bottom edge.
  - Now, with a home indicator: 48 pt of items above the inset and the bar through the inset, so 82 pt in all (the
    system bar is 83). The ink block reaches the screen edge.
  - Without a home indicator (SE): the board's 64 pt.
  - Labels keep 8 pt of air inside their columns. A longer label scales down.
  - **Owner decision:** the German board labels the fifth tab "INSIGHTS" (frame `i1` too); the app says
    "Erkenntnisse", which shrinks to about 84 % with five tabs. With the beta's four tabs it fits at full size.
- **The header logo.** The pixel R alone, in its 26 pt box; the wordmark is gone on every Ryft light screen.
  - The launch screen keeps its wordmark. During the hand-off it fades with the tagline.
  - The mark flies alone into the R's box. Its ink turns to Ryft ink as the dark launch background fades, so it no
    longer vanishes over paper. It still lands as the orbit mark and swaps to the R in the same box.

## Round 3: declined, owner decision
- **A visible ⓘ on every tile** (Codex cited RFT-194). The frame pass moved to t1's three equal tiles, which have no ⓘ. The explanation is still reachable from the ⓘ under the orbit and from each tile's VoiceOver action.
- **A persistent key for the rings.** t1 has none, and the coach mark names the rings from the outside in.

## Before the next push
1. Free disk space (`/System/Volumes/Data` was at 100 %).
2. Run a strict build for testing, `make lint`, `make style`, and the gate tests (`pr4a-heute.md` AC 7) plus `TodayLightScopeTests` and `TodaySheetsFlagOffTests`.
3. Owner device round on the fixed head. The owner will see these changes:
   - **Tiles:** Heading 24 values; Sleep in %; visible estimate, earlier-day and calibration notes.
   - **Orbit:** a 1 pt ink edge on each arc; dashed arcs for estimated recovery and sleep; the readout moves under the rings at accessibility sizes; the outer ring shows calibration progress.
   - **Sheets:** Close now dismisses; the Why sheet puts the date and status first; the five-tab Quick Log uses the t7 layout.
   - **Today's scope:** light versions of the workout banner, sync note, stale line and need disclosure; the "Nutrition · Journal" pill; a square sync badge.
   - **Check-in:** the dial's handles never overlap.
   - **Copy:** new coach-mark text.
