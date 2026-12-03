import Auth
import Foundation
import Testing
@testable import Ryft

@MainActor
struct PlusStoreTests {
    @Test func purchaseActivatesOnlyWhenThePlatformResponds() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        let gate = PlusTestGate()
        rig.api.beforePostPlusTransaction = { _ in await gate.wait() }
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        await kit.enqueuePurchase(.success(.success(transaction)))

        let purchase = Task { await rig.store.purchase(rig.productID) }
        try await plusEventually { rig.api.plusPosts.count == 1 }
        #expect(rig.store.state == .activating)
        #expect(rig.store.access(.coachNote) == .needsPlus)
        #expect(await kit.unfinished() == [transaction])
        #expect(await kit.purchases == [.init(productID: rig.productID, appAccountToken: rig.firstToken.appAccountToken)])
        await gate.open()
        await purchase.value

        #expect(rig.api.plusPosts == [transaction.post])
        #expect(await kit.finished == [transaction.id])
        #expect(rig.store.state == .active(rig.active))
        #expect(rig.store.access(.coachNote) == .usable)
    }

    @Test func listenerAndSweepFilterTransactionsAndShareTheLaunchLedger() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let member = rig.transaction(productID: "retired", group: rig.config.subscriptionGroupId)
        let other = rig.transaction(id: 2, productID: "different")
        let unverified = rig.transaction(id: 3, verified: false)
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        await kit.setUnfinished([other, unverified])
        rig.store.start()
        await kit.emit(member)
        await rig.store.sweepUnfinished()

        try await plusEventually { await kit.finished == [member.id] }
        await kit.emit(member)
        await rig.store.sweepUnfinished()

        #expect(rig.api.plusPosts == [member.post])
        #expect(await kit.finished == [member.id])
    }

    @Test func newConfigSweepsPreviouslyUnmatchedTransactions() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.plus = nil
        let transaction = rig.transaction()
        await kit.setUnfinished([transaction])
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        rig.store.start()
        await rig.store.sweepUnfinished()
        #expect(rig.api.plusPosts.isEmpty)

        flags.plus = rig.config
        try await plusEventually { await kit.finished == [transaction.id] }
        #expect(rig.api.plusPosts == [transaction.post])
    }

    @Test func offlineDeliveryStaysUnfinishedUntilAnotherLaunch() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        rig.api.plusTransactionAnswers = [.failure(URLError(.notConnectedToInternet)), .success(rig.active)]
        await kit.enqueuePurchase(.success(.success(transaction)))

        await rig.store.purchase(rig.productID)
        await rig.store.sweepUnfinished()
        await kit.setCurrentEntitlements([transaction])
        await rig.store.restore()
        #expect(rig.api.plusPosts == [transaction.post])
        #expect(await kit.unfinished() == [transaction])
        #expect(rig.store.state == .failed(.unavailable))

        let relaunched = PlusStore(state: rig.state)
        await relaunched.sweepUnfinished()
        #expect(rig.api.plusPosts == [transaction.post, transaction.post])
        #expect(await kit.unfinished().isEmpty)
    }

    @Test func retryAfterWaitsOnTheClockWithinOneDelivery() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        rig.api.plusTransactionAnswers = [.failure(APIError.http(503, "", retryAfter: 2)), .success(rig.active)]
        await kit.setUnfinished([transaction])

        let sweep = Task { await rig.store.sweepUnfinished() }
        try await plusEventually { rig.clock.pendingSleeps == 1 }
        #expect(rig.store.state == .activating)
        #expect(rig.api.plusPosts == [transaction.post])
        rig.clock.advance(by: .seconds(1))
        #expect(rig.clock.pendingSleeps == 1)
        rig.clock.advance(by: .seconds(1))
        await sweep.value

        await rig.store.sweepUnfinished()
        #expect(rig.api.plusPosts == [transaction.post, transaction.post])
        #expect(await kit.finished == [transaction.id])
        #expect(rig.store.state == .active(rig.active))
    }

    @Test(arguments: [
        (APIErrorCode.plusOtherAccount, PlusFailure.otherAccount),
        (.plusUnlinked, .unlinked),
        (.plusPurchaseNotFound, .notConfirmed),
    ])
    func finalConflictsFinish(_ code: APIErrorCode, _ failure: PlusFailure) async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        rig.api.plusTransactionAnswers = [.failure(APIError.http(409, "", code: code))]
        await kit.enqueuePurchase(.success(.success(transaction)))

        await rig.store.purchase(rig.productID)

        #expect(rig.store.state == .failed(failure))
        #expect(rig.api.plusPosts == [transaction.post])
        #expect(await kit.finished == [transaction.id])
        #expect(await kit.unfinished().isEmpty)
    }

    @Test func rejectedSignatureKeepsTheRequestIDAndWaitsForRelaunch() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        let requestID = "request-422"
        await kit.setUnfinished([transaction])
        rig.api.plusTransactionAnswers = [
            .failure(APIError.http(422, "", requestID: requestID)), .success(rig.active),
        ]

        await rig.store.sweepUnfinished()
        await rig.store.sweepUnfinished()
        #expect(rig.store.state == .failed(.couldNotActivate(requestID: requestID)))
        #expect(rig.api.plusPosts == [transaction.post])
        #expect(await kit.unfinished() == [transaction])

        let relaunched = PlusStore(state: rig.state)
        await relaunched.sweepUnfinished()
        #expect(rig.api.plusPosts == [transaction.post, transaction.post])
        #expect(await kit.unfinished().isEmpty)
    }

    @Test func missingTokenRouteHidesPurchaseSurface() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        rig.api.plusTokenAnswers = [.failure(APIError.http(404, ""))]

        #expect(rig.store.offersPurchase)
        await rig.store.loadProducts()
        await rig.store.purchase(rig.productID)

        #expect(!rig.store.offersPurchase)
        #expect(rig.api.count("plusToken") == 1)
        #expect(await kit.purchases.isEmpty)
    }

    @Test func missingTransactionRouteHidesTheSurfaceAndKeepsTheTransaction() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        await kit.enqueuePurchase(.success(.success(transaction)))
        rig.api.plusTransactionAnswers = [.failure(APIError.http(404, ""))]

        await rig.store.purchase(rig.productID)

        #expect(!rig.store.offersPurchase)
        #expect(await kit.unfinished() == [transaction])
    }

    @Test func askToBuyAndCancellationDoNotSubmit() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        await kit.enqueuePurchase(.success(.pending))
        await kit.enqueuePurchase(.success(.cancelled))

        await rig.store.purchase(rig.productID)
        #expect(rig.store.state == .pending)
        #expect(!rig.store.consumeCancellation())

        await rig.store.purchase(rig.productID)
        #expect(rig.store.activity == .idle)
        #expect(rig.store.consumeCancellation())
        #expect(!rig.store.consumeCancellation())
        #expect(rig.api.plusPosts.isEmpty)
        #expect(rig.api.count("plusToken") == 1)
    }

    @Test func anUnverifiedPurchaseIsNeverSubmitted() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction(verified: false)
        await kit.enqueuePurchase(.success(.success(transaction)))

        await rig.store.purchase(rig.productID)

        #expect(rig.store.state == .failed(.unverified))
        #expect(rig.api.plusPosts.isEmpty)
        #expect(await kit.finished.isEmpty)
    }

    @Test func switchingAccountsMidPostFinishesAndFetchesTheNewToken() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        let gate = PlusTestGate()
        rig.api.beforePostPlusTransaction = { _ in await gate.wait() }
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        await kit.enqueuePurchase(.success(.success(transaction)))
        let purchase = Task { await rig.store.purchase(rig.productID) }
        try await plusEventually { rig.api.plusPosts.count == 1 }
        rig.seed(rig.active)

        try await rig.switchAccount()
        #expect(rig.store.state == .unknown)
        #expect(rig.store.access(.coachNote) == .needsPlus)
        let newUser = try #require(rig.secondUser)
        rig.state.repository.store(user: newUser)
        await kit.enqueuePurchase(.success(.pending))
        await rig.store.purchase(rig.productID)
        await gate.open()
        await purchase.value

        #expect(rig.api.plusPosts == [transaction.post])
        #expect(await kit.finished == [transaction.id])
        #expect(rig.store.state == .pending)
        #expect(rig.state.repository.user()?.plus == nil)
        #expect(rig.api.count("plusToken") == 2)
        #expect(await kit.purchases.map(\.appAccountToken) == [rig.firstToken.appAccountToken, rig.secondToken.appAccountToken])
    }

    @Test func demoSendsNothingAndDoesNotExposeTheEntitlement() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit, demo: true)
        rig.seed(rig.active)
        let transaction = rig.transaction()
        await kit.setUnfinished([transaction])
        await kit.setCurrentEntitlements([transaction])
        rig.store.start()
        await kit.emit(transaction)
        await rig.store.loadProducts()
        await rig.store.purchase(rig.productID)
        await rig.store.sweepUnfinished()
        await rig.store.restore()
        await rig.store.revalidateIfStale()

        #expect(rig.store.state == .none)
        #expect(!rig.store.offersPurchase)
        #expect(!rig.store.warnsBeforeDeletion)
        #expect(rig.api.calls.isEmpty)
        #expect(await kit.purchases.isEmpty)
        #expect(await kit.syncCount == 0)
    }

    @Test func readsEntitlementWithPurchaseFlagOffAndWarnsForAnAutoRenewingPurchase() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        rig.seed(rig.active)
        #expect(!rig.store.offersPurchase)
        #expect(rig.store.state == .active(rig.active))
        #expect(rig.store.access(.coachNote) == .usable)
        #expect(rig.store.warnsBeforeDeletion)
        rig.seed(try Fixture.decode(Plus.self, "plus_grant"))
        #expect(!rig.store.warnsBeforeDeletion)
        rig.seed(Plus(active: true, source: .appStore, product: rig.productID, expiresAt: nil,
                       willRenew: false, inGrace: false, environment: .sandbox))
        #expect(!rig.store.warnsBeforeDeletion)
    }

    @Test func olderGetAtTheSameClockInstantCannotEraseActivationAndPatchKeepsIt() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let gate = PlusTestGate()
        rig.api.beforeMe = { await gate.wait() }
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        await kit.enqueuePurchase(.success(.success(rig.transaction())))

        let read = Task { try await rig.state.repository.refreshUser(mode: .latest) }
        try await plusEventually { rig.api.count("me") == 1 }
        await rig.store.purchase(rig.productID)
        await gate.open()
        try await read.value

        #expect(rig.store.state == .active(rig.active))
        let change = rig.state.repository.userChange()
        let answer = try await rig.api.patchMe(UserPatch(tz: "Europe/Berlin"))
        #expect(answer.plus == nil)
        await rig.state.repository.store(user: answer, asOf: change).committed()
        #expect(rig.store.state == .active(rig.active))
    }

    @Test func restoreDeliversEntitlementsBeforeReadingTheUserAndOnlySyncsOnce() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let a = rig.transaction()
        let b = rig.transaction(id: 2)
        let ignored = rig.transaction(id: 3, verified: false)
        await kit.setCurrentEntitlements([a, ignored, b])
        rig.api.plusTransactionAnswers = [.success(rig.active), .success(rig.active)]
        rig.api.meAnswer = rig.user(plus: rig.active)

        await rig.store.restore()
        await rig.store.restore()

        #expect(rig.api.calls == ["postPlusTransaction", "postPlusTransaction", "me", "me"])
        #expect(rig.api.plusPosts == [a.post, b.post])
        #expect(await kit.finished == [a.id, b.id])
        #expect(await kit.syncCount == 1)
        #expect(rig.store.state == .active(rig.active))
    }

    @Test func staleAccessWaitsForServerAndKeepsCachedDateWhenOffline() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), online: false)
        let expiry = try #require(rig.active.expiresAt)
        rig.seed(rig.active)
        rig.clock.set(expiry)
        await rig.store.revalidateIfStale()
        #expect(rig.store.state == .stale(rig.active, asOf: expiry))
        #expect(rig.store.access(.coachNote) == .needsPlus)
        #expect(rig.api.count("me") == 0)

        let online = try PlusRig(kit: MockStoreKitClient())
        online.seed(online.active)
        online.clock.set(expiry)
        online.api.meAnswer = online.user(plus: try Fixture.decode(Plus.self, "plus_grant"))
        await online.store.revalidateIfStale()
        #expect(online.api.count("me") == 1)
        #expect(online.store.access(.coachNote) == .usable)
    }
}

@MainActor
final class PlusRig {
    let api = MockPlatformAPI()
    let clock = TestClock()
    let env: AppEnvironment
    let state: AppState
    let store: PlusStore
    let config: PlusConfig
    let active: Plus
    let firstToken: PlusToken
    let secondToken = PlusToken(appAccountToken: UUID())
    let productID: String
    private let authClient: MockAuthClient
    private let nextID = UUID()

    init(kit: StoreKitClient, demo: Bool = false, purchaseEnabled: Bool = true, online: Bool = true) throws {
        config = try Fixture.decode(PlusConfig.self, "plus_config")
        active = try Fixture.decode(Plus.self, "plus_active")
        firstToken = try Fixture.decode(PlusToken.self, "plus_token")
        productID = try #require(config.productIds.first)
        let defaults = try #require(UserDefaults(suiteName: "ryft.plus.tests.\(UUID().uuidString)"))
        authClient = MockAuthClient(session: .preview(id: MockData.user.id))
        let auth = AuthService(client: authClient, defaults: defaults, wipeLocalData: { _ in true },
                               launchNotificationStep: { _ in })
        env = .test(api: api, clock: clock, auth: auth, flags: [.plusEnabled: purchaseEnabled, .coachEnabled: true],
                    online: online, defaults: defaults, storeKit: kit, demo: demo)
        (env.flags as? StaticFlags)?.plus = config
        state = AppState(env: env)
        store = PlusStore(state: state)
        state.forgetsAccountState { [weak store] in store?.accountChanged() }
        api.plusTokenAnswers = [.success(firstToken), .success(secondToken)]
        seed(nil)
    }

    func user(plus: Plus?) -> Ryft.User {
        var user = MockData.user
        user.plus = plus
        return user
    }

    func seed(_ plus: Plus?) { state.repository.store(user: user(plus: plus)) }

    var secondUser: Ryft.User? {
        guard env.auth.accountID == nextID.uuidString else { return nil }
        return Ryft.User(id: nextID, name: "", tz: "Europe/Berlin", maxHr: 180, sleepBaseMin: 480)
    }

    func switchAccount() async throws {
        let previous = env.auth.accountID
        authClient.emit(.signedIn, .preview(id: nextID))
        try await plusEventually { self.env.auth.accountID == self.nextID.uuidString }
        state.accountChanged(from: previous)
    }

    func transaction(id: UInt64 = 1, productID: String? = nil, group: String? = nil, verified: Bool = true) -> PlusTransaction {
        PlusTransaction(id: id, productID: productID ?? self.productID, subscriptionGroupID: group, verified: verified,
                        signedTransaction: "transaction-\(id)", signedRenewalInfo: "renewal-\(id)",
                        appAccountToken: firstToken.appAccountToken, revocationDate: nil)
    }
}

extension PlusTransaction {
    var post: PlusTransactionPost {
        PlusTransactionPost(signedTransaction: signedTransaction, signedRenewalInfo: signedRenewalInfo)
    }
}

actor PlusTestGate {
    private var opened = false

    func open() { opened = true }

    func wait() async {
        let deadline = ContinuousClock.now + .seconds(5)
        while !opened, ContinuousClock.now < deadline, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }
}

@MainActor
func plusEventually(for duration: Duration = .seconds(4), sourceLocation: SourceLocation = #_sourceLocation,
                    _ predicate: () async -> Bool) async throws {
    let deadline = ContinuousClock.now + duration
    repeat {
        if await predicate() { return }
        try await Task.sleep(for: .milliseconds(20))
    } while ContinuousClock.now < deadline
    try #require(await predicate(), "Timed out waiting for Plus", sourceLocation: sourceLocation)
}
