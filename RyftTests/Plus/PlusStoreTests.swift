import Auth
import Foundation
import StoreKit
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

        // The sweep doesn't send an attempted delivery again (an explicit Restore does: the F1 tests below).
        await rig.store.purchase(rig.productID)
        await rig.store.sweepUnfinished()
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
        // Nobody waits on a sweep: it shows nothing.
        #expect(rig.store.state == .none)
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

    @Test func rejectedSignatureKeepsTheRequestIDForTheNextPurchaseAndWaitsForRelaunch() async throws {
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
        #expect(rig.store.state == .none)
        // Buying the owned subscription again answers with the same transaction: its failure shows, nothing is resent.
        await kit.enqueuePurchase(.success(.success(transaction)))
        await rig.store.purchase(rig.productID)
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
        // The platform's user changed before the POST (a birth year); the GET in flight read it without Plus.
        var changed = rig.user(plus: nil)
        let birthYear = (changed.birthYear ?? 1980) - 3
        changed.birthYear = birthYear
        rig.api.meAnswer = changed

        let read = Task { try await rig.state.repository.refreshUser(mode: .latest) }
        try await plusEventually { rig.api.count("me") == 1 }
        await rig.store.purchase(rig.productID)
        // After the POST the platform's user carries the Plus too.
        changed.plus = rig.active
        rig.api.meAnswer = changed
        await gate.open()
        try await read.value

        #expect(rig.store.state == .active(rig.active))
        // The superseded GET's store was dropped, so the user is asked again: the change arrives with the Plus.
        try await plusEventually { rig.state.repository.user()?.birthYear == birthYear }
        #expect(rig.api.count("me") == 2)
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

    @Test func aConfirmedPlusWithNoUserCachedLetsTheFirstGetLand() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), seeded: false)
        let repository = rig.state.repository
        let gate = PlusTestGate()
        rig.api.beforeMe = { await gate.wait() }
        let read = Task { try await repository.refreshUser(mode: .latest) }
        try await plusEventually { rig.api.count("me") == 1 }

        let change = repository.userChange()
        #expect(await repository.store(plus: rig.active, asOf: change).committed().dropped)
        await gate.open()
        try await read.value

        #expect(repository.user()?.id == MockData.user.id)
        #expect(rig.api.count("me") == 1)
    }

    @Test(arguments: [
        (Result<Plus, Error>.failure(APIError.http(422, "", requestID: "request-422")),
         PlusFailure.couldNotActivate(requestID: "request-422"), false),
        (.failure(APIError.http(409, "", code: .plusOtherAccount)), .otherAccount, true),
    ])
    func buyingAgainAfterAFailedPostShowsTheFailureAgain(_ answer: Result<Plus, Error>, _ failure: PlusFailure,
                                                         _ finishes: Bool) async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        rig.api.plusTransactionAnswers = [answer, .success(rig.active)]
        await kit.enqueuePurchase(.success(.success(transaction)))
        await rig.store.purchase(rig.productID)
        #expect(rig.store.state == .failed(failure))

        // StoreKit answers a second purchase of the owned subscription with the same transaction.
        await kit.enqueuePurchase(.success(.success(transaction)))
        await rig.store.purchase(rig.productID)

        #expect(rig.store.state == .failed(failure))
        #expect(rig.api.plusPosts == [transaction.post])
        #expect(await kit.finished == (finishes ? [transaction.id] : []))
    }

    @Test func aSilentAnswerLeavesTheTransactionForTheNextSweep() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        await kit.setUnfinished([transaction])
        rig.api.plusTransactionAnswers = [
            .failure(APIError.http(403, "", code: .appAttestRequired)), .success(rig.active),
        ]

        await rig.store.sweepUnfinished()
        #expect(rig.api.plusPosts == [transaction.post])
        #expect(await kit.unfinished() == [transaction])
        #expect(rig.store.state == .none)

        await rig.store.sweepUnfinished()
        #expect(rig.api.plusPosts == [transaction.post, transaction.post])
        #expect(await kit.unfinished().isEmpty)
        #expect(rig.store.state == .active(rig.active))
    }

    @Test func anAccountSwitchBeforeTheAttemptLeavesSendsNothingAndTheNextAccountSendsIt() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        await kit.setUnfinished([transaction])
        let gate = PlusTestGate()
        rig.api.beforePlusAttempt = { await gate.wait() }
        rig.api.plusTransactionAnswers = [.failure(APIError.http(409, "", code: .plusOtherAccount))]

        let sweep = Task { await rig.store.sweepUnfinished() }
        try await plusEventually { await gate.waiters == 1 }
        try await rig.switchAccount()
        await gate.open()
        await sweep.value
        // The attempt check stopped A's request: nothing left with B signed in.
        #expect(rig.api.plusPosts.isEmpty)
        #expect(await kit.unfinished() == [transaction])

        rig.state.repository.store(user: try #require(rig.secondUser))
        await rig.store.sweepUnfinished()
        #expect(rig.api.plusPosts == [transaction.post])
        #expect(await kit.finished == [transaction.id])
    }

    @Test func anAccountSwitchBeforeTheTokenAttemptLeavesSendsNothing() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let gate = PlusTestGate()
        rig.api.beforePlusAttempt = { await gate.wait() }

        let load = Task { await rig.store.loadProducts() }
        try await plusEventually { await gate.waiters == 1 }
        try await rig.switchAccount()
        await gate.open()
        await load.value

        #expect(rig.api.count("plusToken") == 0)
    }

    @Test func backgroundDeliveriesStayQuietAndAskToBuyTracksOneActivation() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        rig.seed(rig.active)
        rig.api.plusTransactionAnswers = [
            .failure(APIError.http(422, "", requestID: "request-422")), .success(rig.active), .success(rig.active),
        ]
        rig.store.start()

        // A renewal the server can't verify, then one it confirms: nobody waits on either.
        await kit.emit(rig.transaction(id: 5))
        try await plusEventually { rig.api.plusPosts.count == 1 }
        await kit.emit(rig.transaction(id: 6))
        try await plusEventually { await kit.finished == [6] }
        #expect(rig.store.activity == .idle)
        #expect(rig.store.state == .active(rig.active))
        #expect(rig.tracked.isEmpty)

        // Ask to Buy: the approval arrives through the listener while the purchase is pending.
        rig.seed(nil)
        await kit.enqueuePurchase(.success(.pending))
        await rig.store.purchase(rig.productID)
        #expect(rig.store.state == .pending)
        await kit.emit(rig.transaction(id: 7))
        try await plusEventually { await kit.finished == [6, 7] }
        try await plusEventually { rig.store.activity == .idle }
        #expect(rig.store.state == .active(rig.active))
        #expect(rig.tracked == [.purchaseStarted, .pending, .activated])
    }

    @Test func aBackgroundLaunchRetriesOnceWithinTheBackgroundCap() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        await kit.setUnfinished([transaction])
        rig.api.plusTransactionAnswers = [
            .failure(APIError.http(503, "", retryAfter: 1)), .failure(APIError.http(503, "", retryAfter: 1)),
            .success(rig.active),
        ]

        rig.store.start(launchedInBackground: true)
        try await plusEventually { rig.clock.pendingSleeps == 1 }
        rig.clock.advance(by: .seconds(1))
        try await plusEventually { rig.api.plusPosts.count == 2 }
        // Joins the delivery in flight: done once it gave up (the foreground policy would wait again).
        let done = PlusDone()
        Task { await rig.store.sweepUnfinished(); done.set() }
        try await plusEventually { done.done }

        #expect(rig.clock.pendingSleeps == 0)
        #expect(rig.api.plusPosts == [transaction.post, transaction.post])
        #expect(rig.api.backgroundCalls == ["postPlusTransaction", "postPlusTransaction"])
        #expect(await kit.unfinished() == [transaction])
    }

    @Test func aCancelledRestoreIsNoFailure() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        await kit.setSyncError(StoreKitError.userCancelled)

        await rig.store.restore()
        #expect(rig.store.activity == .idle)
        #expect(rig.store.state == .none)

        await kit.setSyncError(StoreKitError.networkError(URLError(.notConnectedToInternet)))
        await rig.store.restore()
        #expect(rig.store.state == .failed(.storeUnavailable))
        #expect(await kit.syncCount == 2)
    }

    // MARK: Restore recovers (F1)

    @Test func restoreResendsAnEntitlementTheServerCouldNotFindBefore() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        rig.api.plusTransactionAnswers = [
            .failure(APIError.http(409, "", code: .plusPurchaseNotFound)), .success(rig.active),
        ]
        rig.api.meAnswer = rig.user(plus: rig.active)
        await kit.enqueuePurchase(.success(.success(transaction)))
        await rig.store.purchase(rig.productID)
        #expect(rig.store.state == .failed(.notConfirmed))
        #expect(await kit.unfinished().isEmpty)

        await kit.setCurrentEntitlements([transaction])
        await rig.store.restore()

        #expect(rig.api.plusPosts == [transaction.post, transaction.post])
        #expect(await kit.finished == [transaction.id, transaction.id])
        #expect(rig.store.state == .active(rig.active))
    }

    @Test func restoreAfterAnotherAccountsConflictSendsForTheOwner() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        rig.api.plusTransactionAnswers = [.failure(APIError.http(409, "", code: .plusOtherAccount)), .success(rig.active)]
        await kit.enqueuePurchase(.success(.success(transaction)))
        await rig.store.purchase(rig.productID)
        #expect(rig.store.state == .failed(.otherAccount))
        #expect(await kit.finished == [transaction.id])

        try await rig.switchAccount()
        var owner = try #require(rig.secondUser)
        rig.state.repository.store(user: owner)
        owner.plus = rig.active
        rig.api.meAnswer = owner
        await kit.setCurrentEntitlements([transaction])
        await rig.store.restore()

        #expect(rig.api.plusPosts == [transaction.post, transaction.post])
        #expect(rig.store.state == .active(rig.active))
    }

    @Test func aSecondRestoreTapAfterAFailedOneDeliversAgain() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        await kit.setCurrentEntitlements([transaction])
        rig.api.plusTransactionAnswers = [
            .failure(APIError.http(422, "", requestID: "request-422")), .success(rig.active),
        ]

        await rig.store.restore()
        #expect(rig.store.state == .failed(.couldNotActivate(requestID: "request-422")))
        rig.api.meAnswer = rig.user(plus: rig.active)
        await rig.store.restore()

        #expect(rig.api.plusPosts == [transaction.post, transaction.post])
        #expect(await kit.finished == [transaction.id])
        #expect(rig.store.state == .active(rig.active))
    }

    // MARK: plus.enabled off means no StoreKit (F2)

    @Test func flagOffTouchesNoStoreKitAndTurningItOnDeliversOnce() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit, purchaseEnabled: false)
        let flags = try #require(rig.env.flags as? StaticFlags)
        rig.seed(rig.active)
        rig.api.meAnswer = rig.user(plus: rig.active)
        let transaction = rig.transaction()
        await kit.setUnfinished([transaction])
        await kit.setCurrentEntitlements([transaction])
        rig.api.plusTransactionAnswers = [.success(rig.active), .success(rig.active)]

        rig.store.start()
        await kit.emit(transaction)
        await rig.store.sweepUnfinished()
        await rig.store.loadProducts()
        await rig.store.purchase(rig.productID)
        await rig.store.restore()
        for _ in 0..<20 { await Task.yield() }

        #expect(kit.calls.isEmpty)
        #expect(rig.api.plusPosts.isEmpty)
        #expect(rig.api.count("plusToken") == 0)
        #expect(!rig.store.offersPurchase)
        #expect(rig.store.state == .active(rig.active))
        #expect(rig.store.access(.coachNote) == .usable)

        flags.overrides[.plusEnabled] = true
        try await plusEventually { await kit.finished == [transaction.id] }
        for _ in 0..<20 { await Task.yield() }
        #expect(rig.api.plusPosts == [transaction.post])
        #expect(rig.store.offersPurchase)
    }

    @Test func aMissingRouteHidesTheOfferOnlyUntilTheFlagOrConfigChanges() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let flags = try #require(rig.env.flags as? StaticFlags)
        rig.api.plusTokenAnswers = [.failure(APIError.http(404, "")), .failure(APIError.http(404, ""))]
        rig.store.start()

        await rig.store.loadProducts()
        #expect(!rig.store.offersPurchase)
        flags.plus = PlusConfig(productIds: rig.config.productIds, subscriptionGroupId: rig.config.subscriptionGroupId,
                                features: [:])
        try await plusEventually { rig.store.offersPurchase }

        await rig.store.loadProducts()
        #expect(!rig.store.offersPurchase)
        flags.overrides[.plusEnabled] = false
        flags.overrides[.plusEnabled] = true
        try await plusEventually { rig.store.offersPurchase }
        #expect(rig.api.count("plusToken") == 2)
    }

    // MARK: an older POST answer can't overwrite a newer GET (F4)

    @Test func aGetStoredWhileThePostWasOutMakesItsAnswerAmbiguousAndAsksAgain() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        let transaction = rig.transaction()
        let gate = PlusTestGate()
        rig.api.beforePostPlusTransaction = { _ in await gate.wait() }
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        rig.api.meAnswer = rig.user(plus: inactive)
        await kit.enqueuePurchase(.success(.success(transaction)))

        let purchase = Task { await rig.store.purchase(rig.productID) }
        try await plusEventually { rig.api.plusPosts.count == 1 }
        try await rig.state.repository.refreshUser(mode: .latest)
        #expect(rig.state.repository.user()?.plus == inactive)
        await gate.open()
        await purchase.value

        #expect(rig.store.access(.coachNote) == .needsPlus)
        #expect(rig.store.state == .none)
        #expect(await kit.finished == [transaction.id])
        try await plusEventually { rig.api.count("me") == 2 }
        #expect(rig.state.repository.user()?.plus == inactive)
        #expect(!rig.tracked.contains(.activated))
    }

    // MARK: a changed payload is a new delivery (F5)

    @Test func aRevocationWithThePostedIDIsDeliveredAndLocks() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        rig.api.plusTransactionAnswers = [.success(rig.active), .success(inactive)]
        await kit.enqueuePurchase(.success(.success(transaction)))
        rig.store.start()
        await rig.store.purchase(rig.productID)
        #expect(rig.store.state == .active(rig.active))

        let revoked = PlusTransaction(id: transaction.id, productID: transaction.productID, subscriptionGroupID: nil,
                                      verified: true, signedTransaction: "transaction-1-revoked",
                                      signedRenewalInfo: transaction.signedRenewalInfo,
                                      appAccountToken: transaction.appAccountToken, revocationDate: rig.clock.now())
        await kit.emit(revoked)

        try await plusEventually { rig.api.plusPosts.count == 2 }
        try await plusEventually { rig.store.state == .none }
        #expect(rig.api.plusPosts == [transaction.post, revoked.post])
        #expect(rig.store.access(.coachNote) == .needsPlus)
    }

    // MARK: last review round (PR #188)

    /// F2: an uncoded 404 locks the route, not the delivery. Once the lock clears (here `plus.enabled` off, then on, in
    /// separate observation turns), the sweep sends it again.
    @Test func aDeliveryKeptByAMissingRouteIsSentAgainOnceTheRouteRecovers() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let flags = try #require(rig.env.flags as? StaticFlags)
        let transaction = rig.transaction()
        await kit.setUnfinished([transaction])
        rig.api.plusTransactionAnswers = [.failure(APIError.http(404, "")), .success(rig.active)]
        rig.store.start()
        // Joins the launch's delivery in flight, or sends it first (the launch's sweep then skips it).
        await rig.store.sweepUnfinished()
        #expect(rig.api.plusPosts == [transaction.post])
        #expect(await kit.unfinished() == [transaction])
        #expect(!rig.store.offersPurchase)

        flags.overrides[.plusEnabled] = false
        try await plusEventually { kit.terminatedSubscriptions == 1 }
        flags.overrides[.plusEnabled] = true
        try await plusEventually { await kit.finished == [transaction.id] }
        for _ in 0..<20 { await Task.yield() }
        #expect(rig.api.plusPosts == [transaction.post, transaction.post])
        #expect(await kit.finished == [transaction.id])
    }

    /// F3: the GET after an ambiguous POST answer starts after that answer. An older GET still in flight (it read the
    /// user before the platform took the transaction) is neither joined nor stored.
    @Test func theReadAfterAnAmbiguousPostAnswerStartsAfterItAndAnOlderReadIsNotStored() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        let transaction = rig.transaction()
        let postGate = PlusTestGate()
        rig.api.beforePostPlusTransaction = { _ in await postGate.wait() }
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        rig.api.meAnswer = rig.user(plus: inactive)
        await kit.enqueuePurchase(.success(.success(transaction)))

        let purchase = Task { await rig.store.purchase(rig.productID) }
        try await plusEventually { rig.api.plusPosts.count == 1 }
        // One GET stored while the POST is out, then a second one, held, that reads the user without the Plus.
        try await rig.state.repository.refreshUser(mode: .latest)
        let meGate = PlusTestGate()
        rig.api.beforeMe = { await meGate.wait() }
        let older = Task { try await rig.state.repository.refreshUser(mode: .latest) }
        try await plusEventually { rig.api.count("me") == 2 }
        await postGate.open()
        await purchase.value
        // The platform holds the Plus now.
        rig.api.beforeMe = nil
        rig.api.meAnswer = rig.user(plus: rig.active)
        await meGate.open()
        _ = try? await older.value

        try await plusEventually { rig.api.count("me") == 3 }
        try await plusEventually { rig.state.repository.user()?.plus == rig.active }
        for _ in 0..<20 { await Task.yield() }
        #expect(rig.api.count("me") == 3)
        #expect(rig.state.repository.user()?.plus == rig.active)
        #expect(rig.store.access(.coachNote) == .usable)
        #expect(await kit.finished == [transaction.id])
    }

    /// F4: StoreKit finishes per ID. A purchase's `200` must not finish the revocation of the same ID that arrived while
    /// its POST was out: that version waits for its own decision.
    @Test func anEarlierPurchaseConfirmedLeavesARevocationOfTheSameIDUnfinished() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let transaction = rig.transaction()
        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        let revoked = PlusTransaction(id: transaction.id, productID: transaction.productID, subscriptionGroupID: nil,
                                      verified: true, signedTransaction: "transaction-1-revoked",
                                      signedRenewalInfo: transaction.signedRenewalInfo,
                                      appAccountToken: transaction.appAccountToken, revocationDate: rig.clock.now())
        let gate = PlusTestGate()
        let held = transaction.post
        rig.api.beforePostPlusTransaction = { post in if post == held { await gate.wait() } }
        // 422 classifies as `.keep` (PlusDelivery.classify): the revocation isn't finished, and waits for a relaunch.
        rig.api.plusTransactionAnswers = [
            .success(rig.active), .failure(APIError.http(422, "", requestID: "request-422")), .success(inactive),
        ]
        await kit.enqueuePurchase(.success(.success(transaction)))
        rig.store.start()

        let purchase = Task { await rig.store.purchase(rig.productID) }
        try await plusEventually { rig.api.plusPosts.count == 1 }
        await kit.emit(revoked)
        await gate.open()
        await purchase.value
        try await plusEventually { rig.api.plusPosts.count == 2 }
        // Joins the revocation's delivery in flight.
        await rig.store.sweepUnfinished()

        #expect(rig.api.plusPosts == [transaction.post, revoked.post])
        #expect(await kit.unfinished() == [revoked])
        #expect(await kit.finished.isEmpty)

        let relaunched = PlusStore(state: rig.state)
        await relaunched.sweepUnfinished()
        #expect(rig.api.plusPosts == [transaction.post, revoked.post, revoked.post])
        #expect(await kit.unfinished().isEmpty)
        #expect(await kit.finishedVersions == [revoked.version])
    }

    /// F5: the attempt check reads `plus.enabled`. A POST held there when it turns off doesn't leave, and counts as
    /// unsent: the sweep once it's on again sends it once.
    @Test func aPostHeldAtItsAttemptCheckDoesNotLeaveOncePlusTurnsOff() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let flags = try #require(rig.env.flags as? StaticFlags)
        let transaction = rig.transaction()
        rig.store.start()
        await kit.setUnfinished([transaction])
        let gate = PlusTestGate()
        rig.api.beforePlusAttempt = { await gate.wait() }
        rig.api.plusTransactionAnswers = [.success(rig.active), .success(rig.active)]

        let sweep = Task { await rig.store.sweepUnfinished() }
        try await plusEventually { await gate.waiters == 1 }
        flags.overrides[.plusEnabled] = false
        try await plusEventually { kit.terminatedSubscriptions == 1 }
        await gate.open()
        await sweep.value
        #expect(rig.api.plusPosts.isEmpty)
        #expect(await kit.unfinished() == [transaction])

        flags.overrides[.plusEnabled] = true
        try await plusEventually { await kit.finished == [transaction.id] }
        for _ in 0..<20 { await Task.yield() }
        #expect(rig.api.plusPosts == [transaction.post])
    }

    @Test func aTokenRequestHeldAtItsAttemptCheckDoesNotLeaveOncePlusTurnsOff() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let flags = try #require(rig.env.flags as? StaticFlags)
        let gate = PlusTestGate()
        rig.api.beforePlusAttempt = { await gate.wait() }

        let load = Task { await rig.store.loadProducts() }
        try await plusEventually { await gate.waiters == 1 }
        flags.overrides[.plusEnabled] = false
        await gate.open()
        await load.value

        #expect(rig.api.count("plusToken") == 0)
    }

    /// F6b: with `plus.enabled` off nothing listens to `Transaction.updates`; on again subscribes anew.
    @Test func turningPlusOffEndsTheUpdatesSubscriptionAndOnSubscribesAgain() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let flags = try #require(rig.env.flags as? StaticFlags)
        rig.store.start()
        #expect(kit.liveSubscriptions == 1)

        flags.overrides[.plusEnabled] = false
        try await plusEventually { kit.terminatedSubscriptions == 1 }
        #expect(kit.liveSubscriptions == 0)

        flags.overrides[.plusEnabled] = true
        try await plusEventually { kit.liveSubscriptions == 1 }
        #expect(kit.calls.filter { $0 == "updates" }.count == 2)
        #expect(kit.terminatedSubscriptions == 1)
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

    /// What the store tracked, in order (`PlusStore.tracks`).
    private(set) var tracked: [AnalyticsPlusAction] = []

    init(kit: StoreKitClient, demo: Bool = false, purchaseEnabled: Bool = true, online: Bool = true,
         seeded: Bool = true) throws {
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
        if seeded { seed(nil) }
        store.tracks = { [weak self] in self?.tracked.append($0) }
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
    /// Calls that reached `wait()`, opened or not.
    private(set) var waiters = 0

    func open() { opened = true }

    /// Holds until `open()`. Never opened within 5 s fails the test: a hold the test forgot isn't a pass.
    func wait(sourceLocation: SourceLocation = #_sourceLocation) async {
        waiters += 1
        let deadline = ContinuousClock.now + .seconds(5)
        while !opened, ContinuousClock.now < deadline, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(10))
        }
        if !opened, !Task.isCancelled { Issue.record("PlusTestGate was never opened", sourceLocation: sourceLocation) }
    }
}

/// Set once something finished (a task whose end the test can't await without hanging on a mutant).
@MainActor
final class PlusDone {
    private(set) var done = false
    func set() { done = true }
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
