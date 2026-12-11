# RFT-220 · Device checklist (owner's iPhone, Debug build from `feat/beta-core-scope`)

Account: one of yours **not** on the nutrition allow-list, plus one that is (for the last block).

## Today: strain target, no coach
- [ ] Today shows Recovery, Readiness, Strain. No coach brief card, no "Why" button, no status chip.
- [ ] The Strain tile shows the target range and the needle **only if** the server sends `score.strain_target`.
      Until platform D433 (`today.strain_target`) is deployed, expect **no** target and no placeholder.
- [ ] Strain detail: with a target, "Why this target" lists one line per reason; without one, no card.
- [ ] Settings → Notifications: no "Plan changes" (guardrail) row.

## Quick log
- [ ] Rows: Start workout, Journal, and Add sleep **only** when the morning check-in is offered for the night (it opens
      the check-in). No Log meal, Scan barcode, Add activity or Water.

## Profile and Settings without the off features
- [ ] No Plus row, badge or page; Delete account shows no subscription note (unless the account has an App Store Plus).
- [ ] Profile → Training: no "Import training" rows. My Plans: no import entry.
- [ ] Profile → Devices & sync: no Garmin/Suunto direct-connection row saying "Coming soon" or "Unavailable".
- [ ] Privacy & data: Nutrition privacy shows only removal actions; no meal-photo row unless a photo consent is stored
      (then only "withdraw"); no recognition-memory card unless a setting exists (then only turn off/delete).
- [ ] Tab bar: Today, Sleep, Fitness, Insights (no Nutrition tab).

## Links to an off feature land on Today
- [ ] Scan a hydration sticker or open `https://ryftlab.de/h/<any-uuid>` (or `ryft://h/<uuid>`): the app opens on Today,
      nothing presented.
- [ ] Open a training CSV with "Open in RYFT": the app opens on Today, no import sheet.
- [ ] The readiness widget and a normal push tap still open Today without closing an open check-in (regression check).

## First run (delete the app first)
- [ ] The Health permission sheet asks for heart rate, HRV, resting HR, respiratory rate, blood oxygen, VO₂ max, active
      energy, steps, sleep and workouts only. No water, caffeine, blood glucose or body mass.

## Allow-listed account (server turns the pilot on)
- [ ] The Nutrition tab and the pilot appear after the config arrives; a meal saved earlier offline goes out.

## Fix round r1 (2026-12-11, commit after `ca000b73`): what is new
1. Profile → Privacy & data → Nutrition privacy: a **Meals** row lists meals you saved in earlier builds, each with
   Delete only (confirm "Delete this meal?"); **Delete recovery profile** asks first. Offline, both say so.
2. Profile → Privacy & data: if you once turned on water/caffeine writes to Apple Health, a card **Stop writing water
   and caffeine to Apple Health**; tap it and the card goes away. No card if you never turned it on.
3. My Day: on a night or activity you added by hand in an earlier build, long-press → **Delete** only (no Edit);
   confirm and it disappears. Its page shows a Delete button, no Edit.
4. Optional, only if you want to disconnect it: Devices & sync → Garmin → Disconnect. The page stays and says
   "Disconnected" (and, if Garmin hasn't confirmed, "Revoking access at the provider is still pending").
5. Rare, you'll likely not see it: a sticker you deleted offline that changed on another device shows a card in Privacy
   & data with Delete anyway (asks first) / Keep.

## Fix round r2 (2026-12-11): what is new
6. Nothing new to try by hand. If discarding a pending meal draft ever fails, Nutrition says "Couldn't discard this
   draft. It won't be sent." with **Retry discard**. You can't trigger this on purpose (it needs a storage failure),
   and Nutrition is off for the beta.
