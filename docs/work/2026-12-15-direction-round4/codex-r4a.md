# R4a + R2 · Step 6 "What do you wear" (`132:898`) as a single choice; tracker setup leaves the Direction onboarding

Read first: `docs/work/2026-12-12-direction-ui/handover-addendum-2026-12-15.md` (the owner's addendum). Rule: 1:1 with the
frames. Figma reads (log each in `figma/calls.md`, add rows to `figma/frames.md`, save under `figma/frames/`):
`132:898` (re-read, it changed), and the `Select row` variants `208:2015` and `208:2022` (save under
`figma/components/` as the existing component reads are saved).

## Step 6 (Direction only)
- Seven rows with a chevron, built from a `Select row` **Navigate** variant (1 line `208:2015`, 2 lines `208:2022`):
  add it to `DirectionSelectRow` in `Ryft/Direction/Components/` as Figma draws it (chevron, sizes, type), with a
  `#Preview`. The rows and their order are the frame's; "I don't have a device" is the **last row**. The lead is the
  new string `choose_the_one_you_wear_most` (EN/DE in the addendum; add it to the Direction catalog and to
  `docs/work/2026-12-12-direction-ui/strings.json` in its existing shape).
- **A single choice; a tap continues.** No Continue button, no quiet button, no multi-select, no "Choose all that
  apply" hint, no "Clears your other choices", no Profile note — nothing the frame doesn't draw.
- The choice is saved through the **existing device-selection path** (`TrackerSelectionStore` / `TrackerWearFlow`) as
  **one** device, replacing any earlier choice of this account. Don't add a second store.
- Where a tap leads (the addendum's "Where each row leads", and R2):
  - Garmin or Suunto → 7a / Connect 1 **only** when the provider is in `GET /v1/me/connections` → `available` *and* this
    build has copy for it (find the existing `DirectConnectionsModel` and its `providers`). Only then the row shows the
    supporting line "Direct connection available". Connections aren't served yet (D257): a `404` means "not served",
    no error, no retry, the supporting line is hidden, and the row goes straight on like the others.
  - Every other row (and Garmin/Suunto without a direct connection) → Onboarding 8 · Apple Health (`132:1088`).
  - "I don't have a device" → 7b (the existing no-device page).
- **R2:** the "Set up your tracker" page (`DirectionTrackerSetupGate`, `DirectionLiveTrackerSetup`, the coordinator's
  `.trackerSetup` step reached from Direction) isn't in Figma: the Direction onboarding never shows it. Leave the
  flag-off app's tracker steps and its multi-select exactly as they are (`app.design_direction` off: no change at all).
  Delete Direction-only code and strings that become unused (grep first; never re-serialise the catalog).
- Update the Debug scenario flow (`DirectionOnboardingFlow`: `wearables` becomes one choice) and the Back table in
  `docs/work/2026-12-15-direction-round3/back-buttons.md` (remove the Tracker setup row; Apple Health's Back is Wear).
- Remove the step-6 string keys no longer used (`choose_everything_you_use_you_can_change_it_` and the Continue's, only
  if unused elsewhere).

## Tests (each must fail without the change; stubbed client; frozen mock day)
- A tap on a row saves exactly one device and routes: Apple Watch/Oura/Polar/Other → Apple Health; Garmin with
  connections `404` → Apple Health (no error, no retry, no supporting line); Garmin listed in `available` → 7a;
  "I don't have a device" → 7b.
- Class 3: after an account switch, step 6 shows no earlier account's choice.
- Class 7: an absent or 404 connections answer counts as "no direct connection".
- Flag-off: the existing tracker multi-select tests still pass unchanged.
- Class 10: VoiceOver names each row with its supporting line when shown; rows are at least 44 pt.

## Previews and capture
Previews: step 6 without and with a direct connection available. Capture step 6 to
`docs/work/2026-12-15-direction-round4/captures/r4a-wear.png`, compare with the new `132-898.png`, fix what differs.
