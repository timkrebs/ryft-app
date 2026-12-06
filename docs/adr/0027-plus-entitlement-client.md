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
   and a ledger per account session.
   **Ordering:** a POST's `200` is written only if no `GET /v1/me` answer was stored while the POST was out
   (`UserChange` counts the fetched users stored when it was taken). If one was, the GET may have read the user before
   or after the platform took the transaction, so neither is known to be newer: the answer isn't written and `/v1/me`
   is read again by a GET that starts after the answer (`.changed(since:)`); one still in flight then is superseded
   (not joined, not stored). A GET still running when the answer comes is superseded in the written case too. StoreKit finishes the
   transaction either way, since the platform accepted it.
3. **A transaction is finished only on a final server answer:** `200` and the three 409 codes. Every other outcome
   leaves it unfinished, for StoreKit to bring back next launch. A delivery is the account, the transaction ID and
   its revocation date (a revocation with a posted ID is a new one). Not the JWS: StoreKit re-signs it on every read.
   StoreKit finishes per ID, so `finish` names that version, and the live adapter finishes only while it's the newest
   read for its ID: a purchase's `200` can't acknowledge a revocation that arrived while its POST was out. The listener, the sweep and a purchase send it at most once per account
   session, with in-launch retries from `RetryPolicy`; an explicit Restore sends every matching entitlement the platform
   hasn't confirmed for this account. A delivery kept by a missing route (an uncoded `404`) is sent again once the route
   lock clears (flags, config or account change). With `plus.enabled` off nothing touches StoreKit, the token or the
   POST: the listener is cancelled, and each attempt's last check reads the flag (one stopped there counts as unsent).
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
  launch (and on each Restore tap). That is bounded, and visible with a request ID.
- Every future route that returns a `User` must carry `plus`, or a write of that user would hide Plus until the next
  GET. Checked by fixture tests.
