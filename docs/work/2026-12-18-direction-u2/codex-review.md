# U2 adversarial review (read-only)

You review; you don't edit any file. Worktree `build/wt-direction-u2`. U2's change is everything **unstaged or
untracked** (`git diff` and `git status --short` `??` files); the **staged** changes are another package (U1) — review
them only where U2 touches the same lines. Read `CLAUDE.md`, `docs/work/2026-12-18-direction-u2/plan.md` and the
ticket files `codex-u2-*.md` in that folder for intent.

Try hard to break it. For each finding: severity (blocker / should-fix / nit), file:line, the concrete failure scenario
(inputs/state → wrong result), and the review class it belongs to. Check at least:

1. **Account switch** — Log out confirm, Journal discard, Bedtime turn-off and Add activity save: can an action from a
   sheet opened under account A act after a switch to B (sign-out, new sign-in, demo toggle)? Is anything of A shown?
2. **Failure paths** — Add activity save returning false, a discard that doesn't finish, a log-out that fails: is the
   user's input kept, is the sheet stuck (`resolved` latch in `DirectionConfirmSheet`), can the user retry?
3. **Once only / double taps** — Save, Log out, Turn off, Discard: one write per intent.
4. **Flags** — flag-off paths byte-identical in behaviour (`AddActivitySheet`, `SplashView`, `MisconfiguredBuildView`,
   system dialogs); `activitiesManual` off still blocks Save; an unknown flag is off.
5. **Stale state** — the Add activity live adapter vs. `AddActivityModel` (a copy of the model's values that goes stale;
   a sport picked in the picker after the sheet's state changed; `now` moving past midnight while the sheet is open).
6. **What the user reads** — copy matches the state (invalid time sentence, too-fast warning keeps Save on, measured
   lock line), German complete, 44 pt targets, VoiceOver names the values (effort bar "7 of 10", durations), Dynamic
   Type at AX5; reduce motion; `presentedRoot()` on every presentation.
7. **Log out with uploads pending** — the split between the Direction sheet (nothing unsent) and the system dialog
   (something unsent): can a change of `unsentAtLogOut` while a sheet is up show the wrong one, show both, or skip the
   "Send first" choice? The sign-in-methods sheet path.
8. **Splash** — any change in when the launch barrier opens, signposts, the first-run wait, the misconfigured check;
   the caption timer cancelled on hand-off; flicker between the launch overlay and the splash.
9. **Secrets/logs** — the misconfigured page shows key names only, never values.
10. Anything else that would make the owner's device test fail.

Answer as a ranked list, most severe first, then "no finding" for any area above you checked and found clean.
