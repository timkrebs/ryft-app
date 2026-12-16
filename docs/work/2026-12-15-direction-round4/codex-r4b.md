# R4b · 7a data card (`132:962`) new copy, and the addendum's 24 strings

Read first: `docs/work/2026-12-12-direction-ui/handover-addendum-2026-12-15.md`. Rule: 1:1 with the frame.
Re-read `132:962` (it changed): `get_design_context`, `get_screenshot`, `get_interaction_context`; log the calls, update
its row in `figma/frames.md` and its saved read in `figma/frames/`.

1. Add **all 24 strings** of the addendum's table to the Direction string catalog (`Ryft/Direction/Resources/Direction.xcstrings`)
   with English and German exactly as written, and to `docs/work/2026-12-12-direction-ui/strings.json` in its existing
   shape. Never re-serialise the catalog: add entries in the file's formatting and check `git diff --stat` and a semantic
   diff (only your keys change). Skip a key another ticket already added (`choose_the_one_you_wear_most` may exist).
   `make lint` must accept strings that aren't used in code yet; if it flags unused keys, tell me which rule and stop
   short of adding placeholder uses.
2. Rebuild 7a's data card (`DirectionDirectTrackerGate` and its live mapping) exactly as the new frame: its title, lead
   (`connect_garmin_lead`), the card rows and their copy ("From today on", `history_from_apple_health`,
   `connect_garmin_deletes`, …), the buttons. No row, note or footnote the frame doesn't draw; errors and offline
   stay (exception 2). Nothing on the page may promise history from Garmin. Remove strings this makes unused
   (`sleep_and_hrv_arrive_straight_from_garmin_co` and the old promise rows, only if unused elsewhere).
3. Test (class 10): the 7a card shows the frame's copy in EN and DE, and no string promises history from the provider.
   It must fail without the change.
4. Preview 7a; capture it (Debug scenario route `.direct`) to `docs/work/2026-12-15-direction-round4/captures/r4b-7a.png`,
   compare with the new `132-962.png`, fix what differs.
