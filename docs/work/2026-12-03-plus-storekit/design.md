# RFT-144 step 1: RYFT Plus store and state (design)

Scope: the client's Plus entitlement, the StoreKit 2 pipeline and the one feature check. No paywall UI (step 2).
Contract: platform `API.md` → RYFT Plus (D362–D365). Written from the brief's summary: this session could not read
`../plattform`. Check §9 against `API.md` before code. Decision record: ADR 0027.

## 1. Problem and constraints
- The **server is the only truth**: unlock on `GET /v1/me` → `plus.active` alone, never on StoreKit.
- Every verified Plus transaction reaches `POST /v1/me/plus/transactions`. It is finished only on a final answer, sent
  at most once per launch, and never shown as another account's Plus.
- Offline-first: `plus` is cached with the user. Past `expires_at` it is stale and unlocks nothing.
- Testable with fakes, `TestClock` and real `SKTestSession` runs. No new dependency. Ships dark behind `plus.enabled`.

## 2. Where Plus state lives
| Option | For | Against |
|---|---|---|
| **A. `plus` on `User` (`CachedUser`, Repository owns it); `PlusStore` derives the rest** | One owner. The wipe, demo isolation and offline already work | The POST's `200` must be written into the cached user |
| B. `PlusStore` caches `Plus` itself (`plus.<account>` document) | Independent of User | Two copies of `plus` that can disagree. A new wipe path |
| C. Derive from StoreKit `currentEntitlements`, server confirms | Unlocks offline right after purchase | Breaks "only `plus.active`". Another account's or Apple ID's purchase could show |

**Choice: A.** `PlusStore` stores only what nothing else owns: the activity in flight, the products, the token and the
per-launch ledger.

## 3. Types and files
New files (synchronized folders, no project edit):
- In `Ryft/Plus/`: `PlusStore.swift` (the `@MainActor @Observable` owner), `PlusState.swift`, `PlusAccess.swift`,
  `PlusDelivery.swift` (§6), `StoreKitClient.swift` (the seam) and `LiveStoreKitClient.swift` (an actor, StoreKit 2).
- `Ryft/Preview/MockStoreKitClient.swift` (a scriptable fake) and `Ryft/Networking/APIClient+Plus.swift`.

Wire models in `Models.swift`, each with a fixture test:
- New: `Plus` (closed enums `PlusSource`, `PlusEnvironment`, an unknown value read as nil), `PlusConfig` (`productIds`, `subscriptionGroupId`,
  `features`), `PlusToken`, and `PlusTransactionPost` (`signedRenewalInfo` encodeIfPresent).
- `User.plus` and `RemoteConfig.plus` decode with `try?`: a malformed `plus` reads as absent (fail closed).
- `APIErrorCode` gets the three plus codes. `APIErrorBody` gets a lenient `rawCode: String?`, which APIClient logs and
  records in `APIStatus`. `APIError.http` keeps its five fields, so its ~30 pattern sites are left alone.

```swift
protocol StoreKitClient: Sendable {
    func products(for ids: [String]) async throws -> [PlusProduct]      // offer order = ids' order
    func purchase(_ productID: String, appAccountToken: UUID) async throws -> PlusPurchaseResult
    func updates() -> AsyncStream<PlusTransaction>                       // Transaction.updates, mapped
    func unfinished() async -> [PlusTransaction]
    func currentEntitlements() async -> [PlusTransaction]
    func sync() async throws                                             // AppStore.sync()
    func finish(_ transactionID: UInt64) async
}
struct PlusTransaction: Sendable, Equatable {
    let id: UInt64; let productID: String; let subscriptionGroupID: String?
    let verified: Bool; let signedTransaction: String; let signedRenewalInfo: String?   // JWS only
    let appAccountToken: UUID?; let revocationDate: Date?
}
struct PlusProduct: Sendable, Equatable, Identifiable { let id, displayName, displayPrice: String; let period: PlusPeriod? }
enum PlusPurchaseResult: Sendable, Equatable { case success(PlusTransaction), pending, cancelled }

enum PlusState: Equatable { case unknown, none, active(Plus), stale(Plus, asOf: Date), activating, pending,
                            failed(PlusFailure) }
enum PlusFailure: Equatable { case couldNotActivate(requestID: String?), notConfirmed, otherAccount, unlinked,
                              unavailable, storeUnavailable, unverified }
struct PlusFeature: Hashable, Sendable { let key: String; let flag: FeatureFlag }   // statics added per feature
enum PlusAccess: Equatable { case usable, needsPlus, notOffered }
```
The live actor keeps StoreKit's `Transaction`s by id, because `finish` needs them. It reads the renewal JWS from
`transaction.subscriptionStatus?.renewalInfo`. The fake never builds a StoreKit type.

`PlusState.derive(plus:userKnown:activity:now:)` checks in this order:
1. A fresh active Plus wins: `plus.active`, and `expires_at` nil or in the future.
2. Then `activating`, `pending`, `failed`, which come only from `activity`, never from StoreKit.
3. Then `stale`: active but past `expires_at`. The cached date is shown and nothing is unlocked.
4. Then `none`. With no user cached yet, `unknown`. Demo data and signed-out read `none`.

## 4. `PlusStore`: API, ownership, isolation
```swift
init(state: AppState)                       // env.storeKit, env.liveAPI, env.clock, env.flags, state.repository
private(set) var products: [PlusProduct]; private(set) var activity: PlusActivity
var state: PlusState { get }                // derived (§3)
var offersPurchase: Bool { get }            // plus.enabled && productIds non-empty && token != .unavailable
                                            //   && signed in && !demo
var warnsBeforeDeletion: Bool { get }       // cached plus: source == .appStore && willRenew
func access(_ f: PlusFeature) -> PlusAccess // THE feature check (§5)
func start(); func sweepUnfinished() async; func loadProducts() async
func purchase(_ productID: String) async; func restore() async; func revalidateIfStale() async
func accountChanged()                       // via state.forgetsAccountState
```
- **The listener.** `start()`, called in `RyftApp.init` (background launches too, before any sign-in), creates one
  `Task` that iterates `storeKit.updates()` for the life of the process. The unit-test host never runs `RyftApp`.
  - The task is never re-bound on an account switch: the stream belongs to the Apple ID.
  - Each transaction is judged by the `AccountBinding` current when it is handled. It is sent only when signed in, not
    in demo, and its product is in `newestPlus.productIds` (or its group matches).
  - Anything else stays unfinished, and `Transaction.unfinished` brings it back later.
- **Sweeps.** `sweepUnfinished()` runs at launch when signed in, after the sign-in's `refresh(force:)` (chained in
  RyftApp's `onChange(of: auth.accountID)`), and when `newestPlus.productIds` turns from empty to non-empty.
- **Once per launch.** An in-memory `sent: Set<UInt64>` takes an id when a POST attempt passes its last check
  (`APIClient.plusAttemptCheck`) and is never reset on an account switch. A delivery whose answer was silent (a gate,
  App Attest, a cancellation) gives its id back, so a later sweep sends it.
  - The last failure per id is kept for the launch: buying an owned subscription again returns the same transaction,
    which isn't resent, and the purchase shows that failure.
  - Only a delivery someone waits on (a purchase, Restore, or Ask to Buy's approval while `.pending`) sets
    `.activating`/`.failed` and tracks analytics; a renewal or a launch's sweep changes only the cache and StoreKit.
    `activated` is tracked only when the cached Plus wasn't already active.
  - One delivery is up to `RetryPolicy.foreground` retries (`.background` on a background launch).
  - Each attempt runs in `APIClient.$singleAttempt.withValue(true)`, so APIClient's own 429/503 loop doesn't stack.
  - Waits use `env.clock`.
  - Restore keeps its own `restored` set: a second Restore in one launch only re-reads `/v1/me`.
- **A late answer** after an account switch still decides finish or keep, because that is about the transaction. Its
  `Plus` isn't written (`UserChange`/`isCurrent`), and `APIStatus.epoch` stops retries across accounts.
- **Isolation.** `PlusStore` is `@MainActor`. StoreKit work and JWS extraction run in the `LiveStoreKitClient` actor,
  and the POST runs in APIClient's network stack. Only small `Sendable` values cross. No `Task.detached`.

## 5. Caches, token, the one feature check
- **`plus`:** on `User` in `CachedUser`, wiped with the account's store.
  - A new `Repository.store(plus: Plus, asOf: UserChange) -> WriteTicket` writes the `200` into the cached user as a
    user change. A `GET /v1/me` asked before the POST is dropped, so it can't erase the new Plus, and the user is
    asked again after it (`refreshUser(mode: .changed(since:))`), so what else that GET carried still lands.
  - With no user cached, it uses `readUserBack(since:)`. Restore ends with `refreshUser(mode: .latest)`.
- **`PlusConfig`:** cached in `FlagStore`'s per-account `RemoteConfig` document, so it switches with the account and
  demo for free. `FeatureFlagProvider` gets `plusConfig` (shown: UI and `access`) and `newestPlus` (pending or shown:
  the listener), like `newestAnalytics`. `StaticFlags` gets a settable `plus`.
- **Token: in memory, per `AccountBinding`, no Keychain.** It is needed only to purchase, which needs the network
  anyway. Nothing outlives an account, and there is no wipe path to add.
  - `TokenState`: `unknown | known(UUID) | unavailable`, with one fetch in flight.
  - A `404` without a code means `.unavailable` (no purchase surface) until the binding changes.
  - It is fetched when the surface appears, and again on purchase if missing. `accountChanged()` drops it, along with
    `activity` and `products`.
- **The check:** `access(_:)` calls `PlusAccess.resolve(flagOn:config:plus:now:)`, which is pure:
  1. If the feature's flag is off, or `key` is not in `features`: `.notOffered`.
  2. If the map value is `false`: `.usable`.
  3. If the map value is `true`: `.usable` for a fresh active Plus, otherwise `.needsPlus`. Stale counts as
     `.needsPlus`.

  The buy button is the separate `offersPurchase`. No view compares product ids.

## 6. Error mapping (pure)
`PlusDelivery.classify(_ result: Result<Plus, Error>) -> PlusDelivery`; whether to retry is `RetryPolicy.delay`'s call.

| Answer | `PlusDelivery` | finish | User sees |
|---|---|---|---|
| 200 | `.confirmed(Plus)` | yes | active (via the cached user) |
| 409 `plus_other_account` / `plus_unlinked` | `.finish(.otherAccount / .unlinked)` | yes | its message |
| 409 `plus_purchase_not_found` | `.finish(.notConfirmed)` | yes | "could not be confirmed", Restore; no auto retry |
| 400, 404, 422, 409 with another code | `.keep(.couldNotActivate(requestID))` | no | "could not activate" + request id |
| 429, 5xx, no answer (after retries) | `.keep(.unavailable)` | no | try later |
| final 401, 403 gate or app attest, cancelled | `.keep(.silent)` | no | nothing (APIClient and the gates own it) |
| unverified (never sent) | `.keep(.unverified)` | no | `failed(.unverified)` on a purchase only |

## 7. Wiring (least change)
- `FeatureFlag.plusEnabled = "plus.enabled"`, compiled default `false`.
- `AppEnvironment`: `let storeKit: StoreKitClient`. `.live` gets `LiveStoreKitClient()`; `.preview` and
  `.test(storeKit:)` get `MockStoreKitClient`.
- `PlatformAPI`: `plusToken()` and `postPlusTransaction(_:)`, scripted per call in `MockPlatformAPI`.
- `ScreenModels`: `let plus = PlusStore(state: state)` and `state.forgetsAccountState { plus.accountChanged() }`.
- `RyftApp`: `init` calls `screens.plus.start()`; the account `onChange` chains the flags refresh with
  `sweepUnfinished()`; scene `.active` calls `revalidateIfStale()`.
- `ProfileRowFacts.showsPlus` stays `false` in step 1. Step 2 feeds it from `offersPurchase`.
- Analytics: `AnalyticsEvent.plus(AnalyticsPlusAction)`, tokens only (offer viewed, purchase started, pending or
  cancelled, activated, activation failed, restore started or finished). No price, product id or transaction id. The
  three new codes also go into `AnalyticsErrorCode` (an exhaustive switch), `AnalyticsCatalog` and `docs/ANALYTICS.md`.

```mermaid
sequenceDiagram
  participant P as PlusStore (MainActor)
  participant S as StoreKitClient (actor)
  participant A as Platform
  P->>A: GET /v1/me/plus/token (if unknown)
  P->>S: purchase(id, appAccountToken)
  S-->>P: success(tx), activity = .activating
  P->>A: POST /v1/me/plus/transactions (RetryPolicy, once per launch)
  A-->>P: 200 Plus
  P->>P: repository.store(plus:asOf:), state .active
  P->>S: finish(tx.id)
```

## 8. Tests
- **Pure:** tables for `classify`, `resolve` and `derive` (stale at `expires_at` on `TestClock`).
- **Fixtures:** `Plus`, `PlusConfig`, `PlusToken`, User and config with and without `plus`, and `APIErrorBody` keeping
  `rawCode` for an unknown code.
- **Fake (`RyftTests/Plus/PlusStoreTests.swift`, with `MockStoreKitClient`, `MockPlatformAPI` and `TestClock`):** the
  ledger; offline (left unfinished, not resent this launch); 503 with Retry-After; all three 409s finish; a token `404`
  hides the surface; Ask to Buy `.pending`; account switch mid-POST (finished, not written to B); demo (nothing sent);
  `warnsBeforeDeletion`; and the race where an older GET would erase the new Plus.
- **Real StoreKit (`RyftTests/Plus/PlusStoreKitSessionTests.swift`, `@Suite(.serialized)`):**
  - Setup: `SKTestSession(contentsOf:)` loads `RyftTests/Plus/RyftPlus.storekit` from the test bundle
    (`dev.timkrebs.ryft.plus.monthly` and `.yearly` in group "RYFT Plus"). Each test starts with
    `resetToDefaultState()`, `clearTransactions()` and `disableDialogs = true`. The stack is `LiveStoreKitClient` +
    `PlusStore` + `MockPlatformAPI`.
  - Scenarios: buy; renew (`forceRenewalOfSubscription`); expire (`expireSubscription`); refund (`refundTransaction`);
    restore on a fresh install (a new store with an empty ledger); interrupted purchase (`interruptedPurchasesEnabled`
    + `resolveIssueForTransaction`); offline; 409 `plus_other_account`; account switch.
  - Each asserts both the POST bodies and `Transaction.unfinished` afterwards.

## 9. Risks and open questions
- **SKTestSession on CI** is process-global and slow to deliver `updates`. Run it in one serialized suite tagged
  `.storeKit`, wait with bounded polling (never sleeps), and start in `Unit`. If its shards flake, move it to `Full` (a
  test-plan change: ask). If `import StoreKitTest` doesn't autolink, the user adds the framework in Xcode.
- **SKTestSession quirks (measured):** `expireSubscription` changes only the session's own record. StoreKit's client
  side (`Transaction.latest`, `currentEntitlements`, subscription status) re-reads on `AppStore.sync()`, which also
  re-queues the finished transaction as unfinished. Revoked and renewed transactions can outlive `clearTransactions()` and
  reach a later test's listener or sweep, so each test's setup drains `unfinished` and `updates` until quiet.
- **Xcode-signed transactions** (scheme StoreKit config, or a real server) fail verification with `422`. That is the
  `couldNotActivate` path: shown with the request id, left unfinished, resent once per launch, never a loop.
- **Ask to Buy / interrupted purchases:** `.pending` is in memory only. Approval arrives later through `updates`.
- **PATCH `/v1/me` answers:** if they lack `plus`, `store(user:asOf:)` would wipe the cached Plus until the next GET.
  Check `API.md`. If so, carry the cached `plus` over, the same way `servesBodyFields` is.
- **"Once per launch" vs retries:** read here as one delivery per launch, with the in-launch retries. Confirm.
- **`features` keys:** assumed to be the platform's feature names. If they are flag keys, `PlusFeature` collapses to
  `FeatureFlag`.
- **Strings:** this worktree's `CLAUDE.md` wants English and German. The `ryft-app-conventions` skill still says English
  only and lists one dependency. The skill has drifted; follow `CLAUDE.md`.
