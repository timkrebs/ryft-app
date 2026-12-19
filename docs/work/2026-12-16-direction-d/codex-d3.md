# D3 · RYFT Age, live (scope row 10, `age.enabled` on)

First read `docs/work/2026-12-16-direction-d/codex-common.md` and follow it. D1 and D2 are in the tree, uncommitted:
keep them.

**Frames:** `134:1165` (RYFT Age) and `144:2054` (loading). The view is
`Ryft/Direction/Screens/Details/RyftAge/DirectionRyftAge.swift` on `DirectionAgeData`
(`Ryft/Direction/Screens/Details/DirectionDetailData.swift`), which is today fed only by fixtures. Live, Health shows a
"Coming soon" RYFT Age row (`DirectionUnwiredContent.swift`, and `comingSoon: [… .ryftAge …]` in
`DirectionLiveRoot.swift`).

**Source:** the existing `RyftAgeViewModel` (`Ryft/Features/RyftAge/`), its `presentation`, `RyftAge` in `Models.swift`
and `GET /v1/age`. Read API.md's `/v1/age` section and the changelog entries on Age from `origin/main` (quote lines). Do
not add a second Age client.

## Do
1. **Input.** Change `DirectionAgeData` so that it can carry what the API serves and nothing else:
   - `age`, `delta`, `chronological_age`, `interval` (for the ruler) and `window.to` (for "As of …");
   - `components[]` with input, value, unit, years and state.
   Keep the Debug fixtures as one producer, so the prototype renders as it does now.
2. **No countdown** (owner, 2026-12-14). "Next update in 6 days" goes, and the header's "As of <date>" uses `window.to`.
   That is the data map's 3.1 honest state, not an added element.
3. **The rows "What shapes it"** come from `components[]` in the API's order. Show only the inputs the API serves, with
   their values in the user's locale and their years. A component that is missing or limited shows the state the flag-off
   app shows for it (`RyftAgeCopy`). Never fixture years.
4. **The states** follow API.md exactly, mapped from `RyftAgeViewModel.Content` and `status`:
   - locked (birth year missing, not enough data), limited/preliminary and unavailable: use the frame's card with the
     flag-off app's honest copy (exception 2, rare-case state from existing components; name each);
   - a **404 without a code hides RYFT Age** (no row on Health, no page);
   - consent rule **D336**: find it in API.md or `SCORING.md` and quote it. Age is read only under the consent the API
     names; if the API answers that consent is missing, show the flag-off app's state for it, and never call
     `/v1/age` before consent.
5. **Loading `144:2054`** while the first read runs; a failed read keeps the last good value with the existing stale
   label (class 6).
6. **Entry.**
   - Health's RYFT Age row opens the page when `age.enabled` is on and the API didn't hide it. With `age.enabled` off or
     unknown, the row keeps "Coming soon" (class 7).
   - Remove `.ryftAge` from the live `comingSoon` set only in that case.
   - "How RYFT Age works" opens the flag-off app's `AgeMethodSheet` (presented, with `presentedRoot()`).
   - The (i) button opens the same sheet unless the frame's interactions say otherwise (`134-1165.interactions.md`).
   - Health is not owned by another package, but keep the edit in `DirectionHealth*.swift` minimal.

## What the lead's contract read found (2026-12-16; verify the line numbers yourself)
- `GET /v1/age` is around API.md 4474–4584:
  - status `ok` / `preliminary` show a value;
  - `locked` has the reasons `birth_year_missing` and `not_enough_data`, with progress;
  - `unavailable` (under 19) and any unknown status **hide** the entry;
  - `limited` is a component state, not a status.
- A 404 without a code hides Age. A 503 with `Retry-After` keeps the last value, labelled stale.
- `403 consent_required`: compare `User.consent.policy_version` with config `privacy_policy_version`. If they differ,
  the existing consent review path offers the grant; if they match, hide Age without prompting again. The policy must
  name RYFT Age (D337: first naming version `2026-12-01`).
- `RyftAgeViewModel` already handles most of this. Reuse its `presentation` and gate, and don't re-implement them.
- **Class 7 bug to fix:**
  - The app's compiled fallback for `age.enabled` is **`true`** (`Seams.swift` ~264–270, `FeatureFlags.swift`
    ~153–172). The contract says an omitted key is off.
  - Change the compiled default to **off** for both apps; that's the contract. Update any test that pins it (trap 7),
    and add a test: config without `age.enabled` → no `/v1/age` call and no entry.
  - Name this flag-off behaviour change in the report.

## Tests (each must fail without your change; frozen day; stubbed client)
- **Same values in both apps:** for the same `RyftAge` answer, the Direction input shows the same years (one decimal,
  locale) and the same delta text as the flag-off `RyftAgeView`/`AgeHero`. Also test a negative and a positive delta.
- **Class 7:** `age.enabled` off or unknown → no `/v1/age` call and the row says "Coming soon". A 404 without a code
  hides the row.
- **Class 1:** before consent (or with consent withdrawn), no `/v1/age` call.
- **Class 2:** an older `/v1/age` answer delivered after a newer one doesn't replace it (both orders).
- **Class 3:** account A → B with the page open shows nothing of A.
- **Class 6:** a failed read keeps the last good value, labelled stale.
- **Class 10:** EN and DE copy for each state, and VoiceOver reads "28.4 years, 2.6 years younger than your calendar
  age" from the served values.
