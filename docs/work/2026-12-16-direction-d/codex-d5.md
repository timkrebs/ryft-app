# D5 · Fuel and RYFT Plus as "Coming soon"

First read `docs/work/2026-12-16-direction-d/codex-common.md` and follow it. D1–D4 are in the tree, uncommitted: keep
them.

The owner's rule for out-of-beta areas: they stay visible and say **"Coming soon"**. Fuel (`nutrition.enabled` off) and
RYFT Plus (`plus.enabled` off) are out of the beta.

## Fuel `116:1024` (DE `148:1864`)
- Live, the Fuel tab today draws `DirectionUnwiredNotice(comingSoon: true)` (`DirectionUnwiredContent.swift`). Build
  the frame's screen instead, 1:1:
  - the header;
  - the Daily balance card with Eaten, Burned and Remaining, and the Protein, Carbs and Fat rows;
  - the Meals card with Breakfast, Lunch and Dinner;
  - the four shortcut tiles Scan, Search, Add food and AI log.
- Reuse `DirectionFuel.swift`'s layout on an input.
- **Values:** nothing is fetched, so no value is served. Every number shows the honest empty state (the lead's
  decision, `plan.md`):
  - "—" for Eaten, Burned and Remaining;
  - empty macro bars, with "— / — g" or the frame's amount format holding "—";
  - meal rows with their titles and no food line or kcal pill;
  - the meals header total hidden or "—", whichever the frame's component allows without a new string.

  Never the frame's sample numbers or foods.
- The meal chevrons and the four tiles don't act. Mark them disabled, so VoiceOver reads them as dimmed. Add no new
  copy.
- **"Coming soon" at the bottom**, in the existing Coming-soon style (`DirectionComingSoonTag`, key `coming_soon`, the
  same one round 4 used on the Connect cards).
- The Fuel tab keeps its "Coming soon" in the tab bar.
- **No nutrition call** of any kind (diary, goals, meals, barcode, recognition) from the Direction Fuel tab or anything
  it presents. The Quick Add sheet belongs to another package: don't touch it, and report whether its meal tile can
  reach a nutrition call with `nutrition.enabled` off.
- The loading `137:1342` and empty `144:2882` frames aren't reachable, because nothing loads and nothing can be logged.
  Say so; don't build them.

## RYFT Plus `134:1505`
- The Profile Plus banner opens the Plus page as a full-screen cover, as the prototype does (`DirectionRyftPlus`),
  also when `comingSoon` contains `.plus`. The banner keeps its "Coming soon" text.
- Build `134:1505` 1:1: the close button, the "RYFT Plus" pill, the title, the subtitle, the five feature rows, the
  Yearly and Monthly cards with "Price at launch", "Renews until cancelled. Terms · Privacy Policy", Continue and
  Restore purchases.
  - The copy is static and already in the catalog; check.
  - Terms and Privacy Policy open the same destinations as Profile's Legal rows (D1).
- **Continue and Restore don't run.**
  - Either Continue is replaced by the Coming-soon tag at the bottom, or it shows disabled with the tag below it. Pick
    the one closest to the frame, and say which.
  - Restore is disabled.
  - The Yearly/Monthly selection may toggle locally (no account state, no write).
- **No StoreKit, no `PlusStore`, no `/v1/me/plus/*` call.**
- `144:2739` (loading prices) isn't reachable, because no price is fetched. Say so.
- The cover ends with `presentedRoot()`/`directionPresented()`. Close dismisses it, and Reduce Motion replaces the
  transition.

## What the lead's trace found (verify)
- **The missing value:** `DirectionMeasurementText` (`DirectionDetailFormat.swift` ~125) draws "—" and gives VoiceOver
  `live_not_available` ("Not available"). Use it for every Fuel number. `DirectionFuelData`'s totals are non-optional
  `Int`s today: make them optional and keep the Debug fixtures.
- **Round 4's pattern** (`DirectionTrackerGates.swift` ~36–44): the provider button shows disabled, with
  `DirectionComingSoonTag` directly below it. Use the same pattern on Plus: Continue disabled, the tag below it, and
  Restore disabled.
- **Today on the Plus page:**
  - Continue and Restore dismiss the cover. Make them do nothing (disabled).
  - Terms and Privacy Policy are plain text. Make them links to the existing destinations (D1 added `LegalPage.terms`
    and the policy action).
  - The live binding ignores `yearly`. Let it toggle in local `@State` on the page; nothing is written.
- **The banner is static today**, so the cover can't open. Make it open the cover.
- **The Fuel tab can't reach a nutrition call** today: Quick Add's meal tiles have no action under Coming soon. Keep it
  that way. A programmatic select to `.nutrition` passes `AppTab.visible`, which diary access or hydration can make
  visible. Make sure that only shows the Coming-soon Fuel screen and loads nothing.

## Tests (frozen day; stubbed client that records every call; StoreKit untouched)
- **Class 7:** with `nutrition.enabled` and `plus.enabled` off (and unknown):
  - the Fuel tab and the Plus page render;
  - the stub records **no** nutrition and no Plus call;
  - `PlusStore` is never asked for products or a purchase (assert through its existing seam, or show that the Direction
    Plus page has no reference to it).
- **Class 4:** tapping Continue and Restore runs nothing.
- **Class 3:** account A → B with Fuel open and with Plus open shows nothing of A.
- **Class 10:**
  - "Coming soon" in EN and DE on both screens;
  - VoiceOver reads "—" values as "no value" (the existing accessibility text for a missing value, if there is one);
  - 44 pt targets;
  - no sample number anywhere (assert that the rendered Fuel input has no digits).
