# 0027 — RYFT Plus: the server's `plus` unlocks, StoreKit only delivers

- Status: proposed (2026-12-03, RFT-144 step 1, `docs/work/2026-12-03-plus-storekit/design.md`)
- Deciders: Tim Krebs; recorded by ios-architect
- Applies to: `Ryft/Plus/`, `Networking/Models.swift` (`User.plus`, `RemoteConfig.plus`), `Repository`, `FlagStore`

## Context

The platform contract for RYFT Plus (`API.md`, D362–D365) makes `GET /v1/me` → `plus.active` the only thing that
unlocks. StoreKit transactions go to `POST /v1/me/plus/transactions`, and the answer decides whether a transaction is
finished. StoreKit 2 makes a client-side unlock easy (`currentEntitlements` works offline right after a purchase), and
a future change will be tempted to use it. The app also handles several accounts on one phone and a Demo data side.
One Apple ID's transactions can belong to another RYFT account.

## Decision

1. **Only the cached server `plus` unlocks.** StoreKit never does. Not right after a purchase ("activating"), not
   offline, not for features. A cached `plus` past `expires_at` is stale and unlocks nothing.
2. **`plus` lives on `User`, in `CachedUser`, owned by `Repository`.** The `200` of a transaction POST is written into
   the cached user as a user change (`store(plus:asOf:)`), so an older `GET /v1/me` can't overwrite it. `PlusStore`
   derives `PlusState` from it and keeps only the activity in flight, the products, an in-memory token per account,
   and a per-launch ledger.
3. **A transaction is finished only on a final server answer:** `200` and the three 409 codes. Every other outcome
   leaves it unfinished, for StoreKit to bring back next launch. It is sent at most once per launch, with in-launch
   retries from `RetryPolicy`.
4. **StoreKit sits behind `StoreKitClient`, which deals only in value types** (`PlusTransaction` carries the JWS
   strings), so unit tests fake it. Real `SKTestSession` runs test the live implementation.
5. **One feature check:** `PlusStore.access(_:)`, computed by a pure resolver from the flag, `PlusConfig.features` and
   the fresh `plus`. No view compares product ids.

## Consequences

- One owner for the entitlement. Account wipes, demo isolation and offline display work through existing paths, with
  no new Keychain item or wipe step.
- A buyer whose phone is offline at purchase time sees "activating" until the POST succeeds. This is accepted: honest
  over optimistic.
- Transactions that the platform can't verify (Xcode-signed ones, `422`) stay unfinished and are resent once per
  launch. That is bounded, and visible with a request ID.
- Every future route that returns a `User` must carry `plus`, or a write of that user would hide Plus until the next
  GET. Checked by fixture tests.
