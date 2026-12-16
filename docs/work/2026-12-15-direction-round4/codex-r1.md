# R1 · About you (`132:850`) 1:1, and the sex-and-weight consent as a just-in-time sheet

Owner's finding (2026-12-15): the sex-and-weight consent card made the page cramped. Rule: 1:1 with the frame.
Saved read: `docs/work/2026-12-12-direction-ui/figma/frames/132-850.{tsx,md,png}`. Re-read the frame with
`get_design_context`, `get_screenshot` and `get_interaction_context` and log the calls.

## The page: exactly the frame
Back; progress; title "About you" and its subtitle; the four field cards **Birth year, Sex, Weight, Units**; the
estimate card ("From this RYFT estimates …"); Continue. Nothing else on the page in the normal flow:
- remove the consent card (`DirectionBodyDetailsDraft.consent`: the check row and the privacy link) from the page;
- no "Optional" label, no privacy link, no "kept on device" note (`about_you_kept_on_device`) and no other note the
  frame doesn't draw. An inline save error stays (exception 2: an error).
- Match the frame's card sizes, gaps, label and value styles. Keep `DirectionAboutYouGate` a view on plain inputs
  (`Ryft/Direction/`), with the mapping in `Ryft/DirectionLive/DirectionLiveAboutYou.swift`.

## The consent sheet (exception 2: a screen Figma doesn't draw, shown only in a rare case)
The server refuses `sex` and `weight_kg` without the named consent (`PATCH /v1/me`, API.md D306); the existing write
path is `OnboardingCoordinator.prepareDirectionBodyDetails(shown:isCurrent:)` (it writes the named agreement) and
`saveAboutYou(… bodyDetailsVersion:)`. Keep those paths; don't add a second one.
- When the account serves body fields and the named consent is **not** already in force
  (`consent.coversBodyDetails(of:)` or the existing "current without body details" rule says no), the **first tap on Sex
  or Weight** opens a sheet instead of the picker or the keyboard.
- The sheet is built only from Direction's sheet components (find the existing Direction sheets, e.g. the What's New
  sheet and the other gate sheets; the content ends with `presentedRoot()`). It holds: a title, **two sentences on what
  RYFT uses sex and weight for** (heart-rate zones and the estimates on this page; calm, factual), "Read the privacy
  policy" (opens the same policy page as Consent does), **"Allow"** (primary) and **"Not now"** (quiet).
- **Allow** writes the consent through `prepareDirectionBodyDetails(shown: policyVersion, …)`. Only after it succeeds,
  the sheet closes and the tapped field opens (the Sex picker, or Weight's keyboard). A failure keeps the sheet with an
  inline error and writes nothing else. Busy state disables both buttons.
- **Not now** closes the sheet, leaves Sex and Weight empty and writes nothing. Continue still saves the birth year only.
- Once the consent is in force, the sheet never shows again (this run, later runs, Profile).
- Until the consent is in force, Sex and Weight show empty ("Not set" placeholder as now): **don't show the HealthKit
  weight prefill before Allow** (load and show it only after the consent is given).
- A policy version change while the sheet is open closes it without writing (existing rule `PolicyChangedOnScreen`).
- An account switch while the sheet is open (class 3): the sheet closes and nothing is written for either account.
- New strings (title, two sentences, Allow, Not now; reuse `read_the_privacy_policy`) go to the Direction catalog in EN
  and DE, and to `docs/work/2026-12-12-direction-ui/strings.json` if Direction strings are listed there. Remove the keys
  that are no longer used (`about_you_body_consent`, `about_you_body_consent_detail`, `about_you_kept_on_device` only if
  nothing else uses them; grep first). Never re-serialise the catalog.

## Tests (Swift Testing; each must fail without the change; frozen mock day; stubbed client)
Class 1: no request carries `sex` or `weight_kg` before Allow; Not now sends nothing (no agreement, no PATCH body
field); Allow sends the named agreement before any `sex`/`weight_kg`; the sheet isn't offered once the consent is in
force. Class 2: a policy version change while the sheet is open writes nothing. Class 3: an account switch while the
sheet is open writes nothing. Class 10: the sheet's copy exists in EN and DE; VoiceOver names Allow and Not now.
Find the existing About-you and body-details tests (`grep -rl prepareDirectionBodyDetails RyftTests`) and extend them.

## Previews and capture
Previews: About you (empty, filled), the consent sheet. Capture About you and the sheet in the simulator (Debug,
`app.design_direction` on) to `docs/work/2026-12-15-direction-round4/captures/r1-about-you.png` and
`r1-consent-sheet.png`, compare with `132-850.png`, and fix what differs.
