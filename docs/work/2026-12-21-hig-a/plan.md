# HIG-A: the audit's review risks and bugs (D13)

Brief: head architect, 2026-12-21 (owner decision D13, HIG audit of 21 Dec). Branch `fix/hig-a` from `origin/main`
e3a35434 (E, #268, merged). Device first: the change stays uncommitted until the owner's device yes; then commit,
gate, push and a PR (draft until then is replaced by "no PR before the device yes", see the report).

Owner: Codex writes (one task, then fix rounds in the same task); ios-lead verifies, runs the gate, the review and
the screenshots. No Claude implementer.

## Decisions (lead)
- **Coming soon.** `CLAUDE.md` said "outside the beta scope an area stays visible and says Coming soon". D13 narrows
  that: the Fuel tab (honest empty state, its coming-soon tiles) and the Plus page stay; any other row whose only
  content is "Coming soon" goes. The `CLAUDE.md` line is updated to say so.
- **Sleep stages (bug 4).** The app derives all four shares from the served minutes on one base (the sum of the four
  stages' minutes, i.e. staged time in bed), rounded with the largest-remainder method so the four whole percents sum
  to exactly 100. The served `pct` (two bases, per `API.md`) is no longer shown.
- **No PR before the device yes.** The brief asks for a draft PR; the owner's standing device-first rule (14/17/18
  Dec) says uncommitted until his yes. The owner's rule wins; the PR follows his "commit and push".

## Acceptance steps
All added by the lead from the brief's rows and bugs (the brief carries no numbered steps); wording follows the brief.
T = named test, S = agent tester on the simulator, D = owner's iPhone.

| # | Step | Mark |
|---|---|---|
| 1 | A1: the Plus page shows no plan cards, no period picker, no "Renews until cancelled", no Continue/Restore while Plus is coming soon; the AI rows and the D12 sentence stay | T, S |
| 2 | A2: no row anywhere outside Fuel only says "Coming soon" (Quick Add, Notifications, Bedtime, Profile); a real setting behind such a row stays reachable; the Fuel tab is an honest empty state with its coming-soon tiles | T, S |
| 3 | A3: the rows "will show your data in a coming update" are hidden | T, S |
| 4 | A4: no dead pager, "…" or chevron on Muscle groups, Training load and Health | T, S |
| 5 | A5: Training load has the standard back chevron, "Back"/"Zurück" | T, S |
| 6 | A6: `UIUserInterfaceStyle` is Light; the old path still forces dark itself | T, D |
| 7 | A10: the Bedtime row opens without a plan; the handle hint shows only with the dial | T, S |
| 8 | A11: the tab bar container has the tab-bar trait; each item shows the large content viewer | T, D |
| 9 | A12: the escape gesture closes a cover with `DirectionCoverHeader` | T, D |
| 10 | A15: medium impact per set, success on Finish, `.easeOut(0.2)` (through the Reduce Motion helpers) | T, D |
| 11 | A16: the inactive chevron ≥ 3:1 on its surface; no topic colour as text below 4.5:1 | T |
| 12 | A19: German `delta_vs_days` reads "ggü. … T." | T, S |
| 13 | Bug 1: each Train row opens its own activity | T, S |
| 14 | Bug 2: Train's numbers don't flip between two sources after loading | T |
| 15 | Bug 3: the current, unchecked set draws no check mark | T, S |
| 16 | Bug 4: the four sleep stages sum to 100 % on one base | T, S |
| 17 | Bug 5: editors show the unit as a label, not only as a placeholder; the sleep-need editor's unit and error agree | T, S |
| 18 | Bug 6: Request a feature has its own wording | T, S |
| 19 | Every changed screen holds at AX5 and in German (added by the lead) | S |
