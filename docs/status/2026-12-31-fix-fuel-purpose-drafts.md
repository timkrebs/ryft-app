## Nutrition · Separate access for meals and water · 2026-12-31

PR #383 · `fix/fuel-purpose-drafts`

## Done

- Integrated the optional D478 config from platform #522 at `61afb1e7` and checked the updated handover at `7f543ea6`. The current server can omit purposes. The 17 December policy still blocks writes. A newer policy can offer review while the previous grant still blocks saving.
- Use the existing account record, config reader, consent flow and outboxes. Keep refused entries out of automatic replay. Manual water drafts retain the ID, amount and original time, appear individually in today’s Nutrition view, and count toward the logout warning. Withdrawal removes them. Legacy bare hydration 404s without D478 retain service recovery.
- Compared hosted light simulator captures with the Direction Fuel layout, type, button and card tokens. The new draft and consent states have no dedicated frame. Tested with local fixtures only. Lint including the platform exercise seed, 257 tests across ten suites and eight Nutrition UI tests passed on the simulator.
- A refused meal creation or conflict requires explicit review. PATCH edits stay in the open editor, with a separate missing-entry message after a fresh config. Existing NFC sticker and HealthKit correction flows are outside the manual entry change.

- The first CI run caught an early consent read during cold tab selection and a redundant preview appearance modifier. Check flags first and rely on the Direction appearance. All 164 tests in the six rerun suites passed, including both cold-start cases and the design scan.

## Open

- Verify the deployed contract and a new iOS build together. Check the permission transition, save a 150 kcal meal and 250 ml once each, reopen, then verify daily totals, deletion, account isolation and HealthKit on a device.

## Blocked on Apple, Supabase or the owner

- Platform #522 is a draft. Text approval, withdrawal handling (#432), policy activation, pilot grants, distribution and device acceptance are separate steps. No change to platform, flags or production here.
