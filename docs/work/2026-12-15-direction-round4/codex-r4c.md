# R4c · Onboarding · Connect a service (`209:2022`) against API.md → Connections

Read first: `docs/work/2026-12-12-direction-ui/handover-addendum-2026-12-15.md` and `../plattform/docs/API.md` →
Connections (the whole section, with its error codes; read it with line numbers and quote the lines you rely on).
Rule: 1:1 with the frames. Figma reads (log each; save under `figma/frames/`; rows in `frames.md`): `209:2097`,
`209:2178`, `209:2256`, `209:2337`, `209:2411` (`209:2023` is already saved from R4a). At most two Figma calls at once.

## What exists — reuse it, no second network stack
`Ryft/Features/Profile/DirectConnectionsModel.swift` (offers, `refresh`, `link`, `directionWear` mode),
`Ryft/Features/Profile/DirectConnectionLink.swift` (`ASWebAuthenticationSession`, callback scheme `ryft`),
`Ryft/DirectionLive/DirectionLiveTrackers.swift` (`DirectionLiveDirectTracker`, 7a), the `DirectConnectionsAPI` seam and
its stubs in tests (`RyftTests/DirectConnectionsTests.swift`). First check every part of that code against the contract
and list what differs (paths, fields, status values, the return URL `ryft://connect/{provider}?status=…`, `confirm`,
error codes). Fix differences in the shared code only where it's wrong against the contract, and keep the Profile
path working (its tests must pass unchanged unless the contract says otherwise — then say so).

## The Direction screens (views in `Ryft/Direction/`, mapping in `Ryft/DirectionLive/`)
- **Connect 1 · Suunto data card** (`209:2023`): the 7a layout with Suunto's strings from the addendum.
- **Connect 2 · Sign in at the provider** (`209:2097`): RYFT draws nothing inside `ASWebAuthenticationSession`. Only if
  the frame shows chrome of ours around it, build that; otherwise this is the system sheet over 7a/Connect 1. Say which.
- **Connect 3 · Connecting** (`209:2178`): after the sheet returns `status=…` while `confirm` runs.
- **Connect 4 · Connected** (`209:2256`): `status: connected`; its Continue leads to Onboarding 8 · Apple Health.
- **Connect 5 · Not connected** (`209:2337`): cancelled, failed, or the confirm came too late (`connect_expired`,
  `connect_ticket_invalid`); "Try again" (existing string) and "Continue with Apple Health".
- **Connect 6 · Provider is full** (`209:2411`): `accepting: false` → shown **without calling `start`**; and on
  `connection_limit` from `start`.
- `unknown_provider` → the row behaves as without a direct connection (Apple Health), no error screen.
- `consent_required` → no connection; route to the existing consent gate behaviour the contract describes (quote it);
  nothing is sent before consent (class 1).
- Every path ends at Onboarding 8 · Apple Health (it stays the only source of history). No screen promises history.
- Garmin's copy is drawn; a second provider uses the same screens with its name (Suunto strings from the addendum).
- Until the platform serves Connections (D257), `GET /v1/me/connections` returns `404`: the rows behave like the others,
  the supporting line is hidden, no error, no retry. This must stay true.
- An account switch during any Connect screen or while the sheet is open: the callback is dropped, nothing is
  confirmed for either account (class 3). Withdrawal of health consent: no `start` or `confirm` (class 1).

## Tests on a stubbed client (each must fail without the change)
One per state and error code: available → 7a/Connect 1; `accepting: false` → Connect 6 and no `start` call;
`start` → `connection_limit` → Connect 6; sheet cancelled → Connect 5; `status=connected` + `confirm` ok → Connect 4 →
Apple Health; `connect_expired` and `connect_ticket_invalid` → Connect 5; `unknown_provider` → Apple Health;
`consent_required` → no connection, the contract's consent behaviour; 404 → silent. Class 2: a late callback after a
newer attempt doesn't overwrite it. Class 3: account switch drops the callback. Class 5/6: a failed confirm keeps no
half-connected state. Class 10: EN and DE copy, VoiceOver, 44 pt.

## Previews
Connect 1–6, each with mock data, in `#Preview`s (the device can't test this flow until the platform serves it).
