# U2 fix 4: the adversarial review's findings

Read `docs/work/2026-12-18-direction-u2/codex-common.md`. Leave the `// U2TEMP` lines as they are (the lead removes
them). The review is in your previous session's answer; the findings to fix, each with a test that fails without the
fix (name it in your answer):

1. **Flags (class 7).** `DirectionLiveActivity.swift:17–24`, `DirectionLiveRoot.swift:~295`: with `activities.manual`
   on and `train.enabled` off, Strength → "Log in Train" calls `quickStart(.auto)` and starts a workout. With Train off
   (or the account not current, or leaving/deleting), "Log in Train" must not start anything. Prefer: with Train off the
   Strength suggestion isn't offered and the form shows directly (as "Add here anyway" would); the flag is read at the
   tap, not only at render. Flag-off legacy sheet: leave it, but say in your answer that it has the same loophole.
2. **Stale state across midnight (class 2).** `DirectionLiveActivity.swift:39–52`, `DirectionAddActivity.swift:168`: a
   draft that ages past the 14-day limit (or whose end becomes "in the future" relative to a moved clock) while the
   sheet is open keeps Save on and a tap does nothing silently. Re-evaluate the issues against the clock while the
   sheet is open (e.g. a minute `TimelineView`/clock tick from `env.clock`, no wall clock in tests), refresh the date
   pickers' bounds, and when a Save tap is refused, show the issue sentence instead of doing nothing.
3. **Log out after the snapshot (class 5/6).** `ProfileAccountScope.swift:54–62`: the plain sheet's Log out must
   recheck what is unsent at the tap (the same count the request uses, `model.unconfirmedActivities` or the prompts'
   source); if anything is unsent now, don't log out — close the sheet and raise the existing system dialog with
   "Send first" / "Log out anyway" for the new count.
4. **"0 min (next day)" (class 10).** `DirectionLiveActivity.swift:40`, `DirectionActivityFields.swift:44–47`: the
   "(next day)" qualifier only when the end is on the calendar day after the start and after it; never with an end
   before the start. Check en/de and VoiceOver.
5. **Picker search hides the active filter (class 10).** `DirectionSportPicker.swift:20–24, 130–137`: with a family
   filter active and a query that only matches other families, the empty state must keep the chips (so the filter can
   be cleared) or search across all families; pick what matches frame `253:3429` (read it) and say which.
6. **Measured contrast (class 10).** `DirectionActivityFields.swift:97–98`: the 50 % opacity readout falls under
   4.5:1. Use the read-only treatment of frame `255:3312` with token colours that reach 4.5:1 for label and value.
7. **German plural.** "RYFT_API_URL und RYFT_SUPABASE_URL fehlt" → "fehlen" for two or more (en "It's missing … and
   …" is fine); fix the catalog with a plural/variant the way the Direction catalog does it, and the test that expected
   the singular. If the Release HTTP-only diagnostic is English inside the German sentence, localise it too.

Then `make style`, the string checks and a strict type-check. Answer: per finding the change, the test, files.
