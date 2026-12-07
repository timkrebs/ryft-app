# D3: log a meal from a photo (alpha, dark): the app side of the meal-recognition contract

Branch `feat/meal-photo-d3` from `origin/main` (ea9fb44c). One PR. Contract: platform #334 (D370–D374), `docs/API.md` →
Nutrition → Meal recognition from a photo, The AI consent (purpose `meal_photo`), Errors → Meal recognition.
Codex writes the code (one task per part, tests first); the lead checks every hunk, runs the suites, commits.

## Goal
An alpha user with the flag, Plus (when the feature map asks for it), age 19+ by birth year and the AI consent for
`meal_photo` can take or choose a photo in the food picker, review an AI suggestion as an editable list and save it as
a meal. Everyone else sees nothing new. Nothing is served yet (D2 is in progress), so today every server hides it
(`ai_consents` is `null`, the flag is unseeded).

## Decisions (lead)
- **Error codes.** The app's `APIErrorCode` gains `ai_consent_required`, `recognition_quota`, `image_unsupported`,
  `recognition_not_open` and `consent_changed` now. The platform mirror adds its cases with D2 because its doc test pins
  the Go constants; the app's enum is our own, and without the cases `APIError.http` would lose the code (it carries
  `APIErrorCode?`, not the raw code). `AnalyticsErrorCode` follows (its test pins it to every `APIErrorCode`).
- **Request rules live in one place** (`MealPhotoUpload`, a small type over a transport seam): the body is encoded once
  and sent with `unavailableRetries: 0` and `retriesRateLimit: false`, so `APIClient` never retries it on its own; the
  type does the contract's 503 rule (same body after `Retry-After` while the resend starts within 45 s of the first
  send), a resend after a dropped connection before 45 s, abandonment at 45 s, and the App Attest window through
  `beforeAttempt` (the built-in renewal resends once; `beforeAttempt` refuses once 45 s have passed). Any other 4xx: no
  resend, ever.
- **Gates** are one pure function (`MealPhotoAvailability`) from config, user and today's year: hidden unless
  `nutrition.recognition` and the diary flag are on, `plus.features` has `nutrition.photo`, the birth year makes 19+
  this year, and `ai_consents.meal_photo` exists. Then: Plus needed and missing → Plus introduction (hidden while
  `plus.enabled` is off); choice `nil` → AI consent sheet; `declined` (or unknown) → one sentence pointing to Profile →
  Privacy; `granted` → capture.
- **The revision** is read with `GET /v1/me` right after the photo is taken or chosen, never kept from earlier.
- **`market`** is omitted: the server's list is not published (filed in `docs/API_REQUESTS.md`).
- **Profile → Privacy** gets a row for `meal_photo` when its `choice` is not `null` (withdrawal must be as easy as the
  grant). The coach purpose stays out.
- **Consent copy** names the recipient as "Anthropic (USA)" in one string per language (owner, 2026-12-07).
- **Order vs. brief:** ui-designer specs the four states before any UI code; the captures of the built previews go into
  this folder for the owner's approval in the PR (there is no code to capture before Codex builds it).

## Tickets (Codex parts, sequential in one worktree)
| # | Part | Owner | Acceptance |
|---|---|---|---|
| 1 | Wire models, error codes, client routes, fixtures | Codex | every contract JSON example decodes/encodes in a test (incl. the four error bodies and `consent_changed`); `User.aiConsents` `null`/absent/map; open values keep unknowns; `make lint` contract typecheck passes |
| 2 | Photo prep, upload rules, gates | Codex | prep test: output JPEG, upright, long edge 1568 (never up), no EXIF/GPS/TIFF orientation; upload tests for every 45 s rule and every no-resend status; gate matrix test |
| 3 | View models: consent sheet, recognition flow, review edits, confirm/discard | Codex | nothing saved before Save; confirm once with the list as left (removed absent, added `draft_item_id` nil, units g/ml/portion/serving only); Discard/leave → `DELETE`; try again → new `client_request_id`; `409 recognition_not_open` → `GET` |
| 4 | UI, picker entry, camera text, strings en+de, previews, Profile row, CHANGELOG | Codex (spec: ui-designer) | four states + consent sheet render from `MockData` in previews; strings complete in en/de; picker diff limited to the entry; captures in this folder |

## Verify
code-reviewer, security-privacy-reviewer (HealthKit-adjacent consent, networking, camera, image metadata, logging),
ui-validator (captures). Suites: Nutrition, the new suites, networking/decoding on iOS 27.2, 1 worker; `make lint`.

## Risks
- `NutritionFoodPicker.swift` is 977 lines; the entry must stay small (a row + a sheet).
- Camera capture only works on a device; the simulator path is the `PhotosPicker` import and the previews.
- Recipient in the USA: the privacy text and a transfer basis must exist before any `granted` is accepted (server side
  refuses until `NamesMealPhotoAI` lists a version).
