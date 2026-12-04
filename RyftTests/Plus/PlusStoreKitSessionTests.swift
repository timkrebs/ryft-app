import Foundation
import StoreKit
import StoreKitTest
import Testing
@testable import Ryft

extension Tag {
    @Tag static var storeKit: Self
}

private final class StoreKitBundleToken {}

@MainActor
private enum StoreKitWarmth {
    static var isWarm = false
    /// Set when the warm-up gave up, so the remaining tests fail at once with the same message instead of each paying
    /// for another bounded attempt.
    static var failure: String?
    /// Set when the first purchase got no answer at all: the simulator's StoreKit isn't primed (see `warmUp`).
    static var unprimed: String?
}

private struct StoreKitWarmUpFailed: Error, CustomStringConvertible {
    let description: String
}

/// Where the suite runs: only where `RYFT_STOREKIT_SESSION_TESTS=1` (the Full plan, so the nightly). It needs a simulator
/// whose StoreKit is primed (see `warmUp`), and CI's pull-request jobs create a fresh one per job: there it would only
/// report a skip, so the Unit plan leaves it out instead of passing without a purchase. Where it runs, an unprimed
/// simulator fails every test: a green run means all scenarios reached their assertions.
private enum StoreKitSuite {
    static let enabled = ProcessInfo.processInfo.environment["RYFT_STOREKIT_SESSION_TESTS"] == "1"
}

/// Every bound below is real time. The limit applies per test, and the first test also pays for the warm-up. Worst
/// case, bounded: products served 50 s + 2 warm-up purchases of 30 s + settling, then `buy` loads products (15 s) and
/// purchases (30 s) = about 160 s. Two minutes would end the test with a bare timeout instead of the message of
/// whichever bound fired, so the limit is three.
@Suite(.serialized, .tags(.storeKit), .timeLimit(.minutes(3)),
       .enabled(if: StoreKitSuite.enabled, "Runs where RYFT_STOREKIT_SESSION_TESTS=1 (TestPlans/Full)"))
@MainActor
struct PlusStoreKitSessionTests {
    @Test func buy() async throws {
        guard let session = try await makeSession() else { return }
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())

        try await buy(in: rig)

        #expect(rig.store.state == .active(rig.active))
        #expect(await unfinishedIDs().isEmpty)
    }

    @Test func forceRenewal() async throws {
        guard let session = try await makeSession() else { return }
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())
        try await buy(in: rig)
        let first = try claims(try #require(rig.api.plusPosts.first).signedTransaction)
        rig.store.start()
        rig.api.plusTransactionAnswers = [.success(rig.active)]

        try session.forceRenewalOfSubscription(productIdentifier: rig.productID)
        // The listener usually delivers it. The unfinished sweep covers a late updates stream.
        try await plusEventually {
            await rig.store.sweepUnfinished()
            let unfinished = await self.unfinishedIDs()
            return rig.api.plusPosts.count == 2 && unfinished.isEmpty
        }
        let renewal = try #require(rig.api.plusPosts.last)
        let renewed = try assertPost(renewal, in: rig)
        #expect(renewed["transactionId"] != first["transactionId"])
        #expect(renewed["originalTransactionId"] == first["originalTransactionId"])
        #expect(await unfinishedIDs().isEmpty)
    }

    @Test func expire() async throws {
        guard let session = try await makeSession() else { return }
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())
        try await buy(in: rig)

        try session.expireSubscription(productIdentifier: rig.productID)
        // Measured on the simulator: expireSubscription moves the session's own record at once, but StoreKit's
        // client side (Transaction.latest, currentEntitlements, subscription status) keeps the old period and
        // nothing arrives on Transaction.updates, however long we wait. It re-reads on AppStore.sync(), the call
        // the Restore button makes. So: wait on the session's record, sync once, then wait on StoreKit's view.
        try await plusEventually {
            session.allTransactions().allSatisfy { $0.expirationDate.map { $0 <= Date() } == true }
        }
        try await syncStoreKit()
        try await plusEventually { await self.currentEntitlementIDs().isEmpty }
        // StoreKit now says the period is over. The app unlocks only from the platform's `plus`, so nothing moved.
        #expect(rig.store.state == .active(rig.active))
        // The sync also hands the already confirmed transaction back as unfinished (a test-session artifact). The
        // launch's ledger keeps the app from posting it again; then we finish it so nothing leaks into the next test.
        let purchase = try assertPost(try #require(rig.api.plusPosts.first), in: rig)
        let purchased = try #require(purchase["transactionId"].flatMap(UInt64.init))
        await rig.store.sweepUnfinished()
        #expect(rig.api.plusPosts.count == 1)
        #expect(await drainUnfinished().isSubset(of: [purchased]))

        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        let expiry = try #require(rig.active.expiresAt)
        rig.clock.set(expiry)
        rig.api.meAnswer = rig.user(plus: inactive)
        #expect(rig.store.state == .stale(rig.active, asOf: expiry))
        await rig.store.revalidateIfStale()

        #expect(rig.store.state == .none)
        #expect(rig.api.count("me") == 1)
        #expect(rig.api.plusPosts.count == 1)
        #expect(await unfinishedIDs().isEmpty)
    }

    @Test func refund() async throws {
        guard let session = try await makeSession() else { return }
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())
        try await buy(in: rig)
        let purchase = try assertPost(try #require(rig.api.plusPosts.first), in: rig)
        let purchased = try #require(purchase["transactionId"].flatMap(UInt64.init))
        let transaction = try #require(session.allTransactions().first)

        try session.refundTransaction(identifier: transaction.identifier)
        try await plusEventually {
            await Transaction.latest(for: rig.productID)?.unsafePayloadValue.revocationDate != nil
        }
        // StoreKit says refunded. The app unlocks only from the platform's `plus`, so nothing moved yet.
        #expect(rig.store.state == .active(rig.active))
        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        rig.api.meAnswer = rig.user(plus: inactive)
        try await rig.state.repository.refreshUser(mode: .latest)

        #expect(rig.store.state == .none)
        #expect(rig.api.plusPosts.count == 1)
        // StoreKit may queue the revoked transaction as unfinished, and whether it is still there is its own timing.
        // Nothing but the purchase we already confirmed can be left over.
        #expect(await drainUnfinished().isSubset(of: [purchased]))
    }

    @Test func restoreOnFreshInstall() async throws {
        guard let session = try await makeSession() else { return }
        defer { clean(session) }
        let original = try PlusRig(kit: LiveStoreKitClient())
        try await buy(in: original)
        let purchased = try assertPost(try #require(original.api.plusPosts.first), in: original)

        let fresh = try PlusRig(kit: LiveStoreKitClient())
        fresh.api.plusTransactionAnswers = [.success(fresh.active)]
        fresh.api.meAnswer = fresh.user(plus: fresh.active)
        await fresh.store.restore()

        let restored = try assertPost(try #require(fresh.api.plusPosts.first), in: fresh)
        #expect(restored["transactionId"] == purchased["transactionId"])
        #expect(fresh.api.calls == ["postPlusTransaction", "me"])
        #expect(fresh.store.state == .active(fresh.active))
        #expect(await unfinishedIDs().isEmpty)
    }

    @Test func interruptedPurchaseResolvesThroughUpdates() async throws {
        guard let session = try await makeSession() else { return }
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())
        session.interruptedPurchasesEnabled = true
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        rig.store.start()
        let purchase = Task { await rig.store.purchase(rig.productID) }
        defer { purchase.cancel() }
        try await plusEventually { session.allTransactions().contains { $0.hasPurchaseIssue } }
        let interrupted = try #require(session.allTransactions().first { $0.hasPurchaseIssue })
        #expect(rig.api.plusPosts.isEmpty)

        session.interruptedPurchasesEnabled = false
        try session.resolveIssueForTransaction(identifier: interrupted.identifier)
        try await plusEventually {
            await rig.store.sweepUnfinished()
            let unfinished = await self.unfinishedIDs()
            return rig.store.state == .active(rig.active) && unfinished.isEmpty
        }

        #expect(rig.api.plusPosts.count == 1)
        _ = try assertPost(try #require(rig.api.plusPosts.first), in: rig)
        #expect(await unfinishedIDs().isEmpty)
    }

    @Test func offlineLeavesThePurchaseUnfinished() async throws {
        guard let session = try await makeSession() else { return }
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())
        rig.api.plusTransactionAnswers = [.failure(URLError(.notConnectedToInternet))]

        await rig.store.purchase(rig.productID)
        await rig.store.sweepUnfinished()

        let payload = try assertPost(try #require(rig.api.plusPosts.first), in: rig)
        let id = try #require(payload["transactionId"].flatMap(UInt64.init))
        #expect(rig.api.plusPosts.count == 1)
        #expect(rig.store.state == .failed(.unavailable))
        #expect(await unfinishedIDs() == [id])
    }

    @Test func anotherAccountsPurchaseFinishesWithFailure() async throws {
        guard let session = try await makeSession() else { return }
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())
        rig.api.plusTransactionAnswers = [.failure(APIError.http(409, "", code: .plusOtherAccount))]

        await rig.store.purchase(rig.productID)

        _ = try assertPost(try #require(rig.api.plusPosts.first), in: rig)
        #expect(rig.api.plusPosts.count == 1)
        #expect(rig.store.state == .failed(.otherAccount))
        #expect(await unfinishedIDs().isEmpty)
    }

    @Test func switchAccountWhilePurchasePostIsOutstanding() async throws {
        guard let session = try await makeSession() else { return }
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())
        let gate = PlusTestGate()
        rig.api.beforePostPlusTransaction = { _ in await gate.wait() }
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        let purchase = Task { await rig.store.purchase(rig.productID) }
        defer { purchase.cancel() }
        try await plusEventually { rig.api.plusPosts.count == 1 }
        let first = try assertPost(try #require(rig.api.plusPosts.first), in: rig)
        let id = try #require(first["transactionId"].flatMap(UInt64.init))
        #expect(await unfinishedIDs() == [id])

        try await rig.switchAccount()
        let user = try #require(rig.secondUser)
        rig.state.repository.store(user: user)
        await gate.open()
        await purchase.value
        await rig.store.sweepUnfinished()
        try await loadProducts(in: rig)

        #expect(rig.store.state == .none)
        #expect(rig.state.repository.user()?.plus == nil)
        #expect(rig.api.plusPosts.count == 1)
        #expect(rig.api.count("plusToken") == 2)
        #expect(await unfinishedIDs().isEmpty)
    }

    /// The test session, warmed. On a simulator whose StoreKit isn't primed it records a failure and returns nil: the
    /// test ends red, never green without its scenario.
    private func makeSession() async throws -> SKTestSession? {
        let bundle = Bundle(for: StoreKitBundleToken.self)
        let url = try #require(bundle.url(forResource: "RyftPlus", withExtension: "storekit")
            ?? bundle.url(forResource: "RyftPlus", withExtension: "storekit", subdirectory: "Plus"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        try await warmUpOnce(session)
        if let unprimed = StoreKitWarmth.unprimed {
            Issue.record(Comment(rawValue: unprimed))
            return nil
        }
        await quiesce()
        return session
    }

    private func clean(_ session: SKTestSession) {
        session.clearTransactions()
        session.resetToDefaultState()
    }

    /// The first calls into a cold test session can take many seconds (a `purchase` once ate a whole test's time limit,
    /// and StoreKit doesn't honour cancellation, hence `withDeadline`). Pay for them once, up front and bounded, so no
    /// test spends its own budget on them: serve the products, then make one throwaway purchase with raw StoreKit
    /// (`PlusStore` stays out of it), two tries of 30 s. Whatever it leaves behind is finished and cleared.
    private func warmUpOnce(_ session: SKTestSession) async throws {
        if let failure = StoreKitWarmth.failure { throw StoreKitWarmUpFailed(description: failure) }
        guard !StoreKitWarmth.isWarm, StoreKitWarmth.unprimed == nil else { return }
        do {
            try await warmUp(session)
        } catch let failure as StoreKitWarmUpFailed {
            StoreKitWarmth.failure = failure.description
            throw failure
        }
        StoreKitWarmth.isWarm = true
    }

    private func warmUp(_ session: SKTestSession) async throws {
        let ids = try Fixture.decode(PlusConfig.self, "plus_config").productIds
        let deadline = ContinuousClock.now + .seconds(40)
        var served: [Product] = []
        while true {
            let products = try await withDeadline(.seconds(10)) { try await Product.products(for: ids) }
            if let products, products.count == ids.count {
                served = products
                break
            }
            guard ContinuousClock.now < deadline else {
                throw StoreKitWarmUpFailed(description: "The StoreKit test session never served the products within 40 s")
            }
            try await Task.sleep(for: .milliseconds(250))
        }
        let product = try #require(served.first { $0.id == ids.first })

        var purchased = false
        var answered = false
        var lastProblem = ""
        for _ in 1...2 where !purchased {
            do {
                let outcome = try await withDeadline(.seconds(30)) { try await product.purchase() }
                if case .success = outcome {
                    purchased = true
                } else if let outcome {
                    answered = true
                    lastProblem = "StoreKit answered \(outcome) instead of a purchase"
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                answered = true
                lastProblem = "\(error)"
            }
        }
        // Nothing of the warm-up may reach a test, whether the purchase went through or not.
        await drainUnfinished()
        session.clearTransactions()
        if purchased { return }
        guard answered else {
            // Measured (screenshot, 2026-12-04): on a simulator that has never made a purchase (CI creates one per job),
            // the first purchase raises the system's "Sign in to Apple Account" prompt despite `disableDialogs`, and no
            // purchase in this process answers; a unit test can't dismiss it. Once a process has got past it, purchases
            // answer in under a second. Not a failure of the app, but none of the scenarios ran: every test fails with
            // this message, so the run can't pass without them (`StoreKitSuite`; CI priming is an open item in review.md).
            StoreKitWarmth.unprimed = "StoreKit on this simulator isn't primed: the first purchase is waiting on the system's "
                + "Apple Account prompt (no answer in 2 × 30 s). None of the StoreKit session scenarios ran."
            return
        }
        throw StoreKitWarmUpFailed(description: "The warm-up purchase of \(product.id) failed: \(lastProblem)")
    }

    /// StoreKit's client side outlives `clearTransactions()`: a revoked or renewed transaction from an earlier test can
    /// still be queued as unfinished or on `Transaction.updates`, and a later test's listener would pick it up as its
    /// own. Consume both until they have been quiet for a few polls (bounded).
    private func quiesce() async {
        let stray = Task { for await _ in Transaction.updates {} }
        defer { stray.cancel() }
        var quiet = 0
        for _ in 0..<40 where quiet < 5 {
            quiet = await drainUnfinished().isEmpty ? quiet + 1 : 0
            try? await Task.sleep(for: .milliseconds(50))
        }
    }

    private func buy(in rig: PlusRig) async throws {
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        try await loadProducts(in: rig)
        #expect(rig.store.products.map(\.id) == rig.config.productIds)
        let finished = try await withDeadline(.seconds(30)) {
            await rig.store.purchase(rig.productID)
            return true
        }
        try #require(finished == true, "The purchase did not finish within 30 s")
        #expect(rig.api.plusPosts.count == 1)
        _ = try assertPost(try #require(rig.api.plusPosts.first), in: rig)
        #expect(await unfinishedIDs().isEmpty)
    }

    /// `rig.store.loadProducts()` with a deadline: it calls `Product.products`, which can stall on a cold session.
    private func loadProducts(in rig: PlusRig, within limit: Duration = .seconds(15)) async throws {
        let loaded: Bool? = try await withDeadline(limit) {
            await rig.store.loadProducts()
            return true
        }
        try #require(loaded == true, "loadProducts() did not return within \(limit)")
    }

    /// `AppStore.sync()` with a deadline. It talks to the test session and can stall when the session is cold.
    private func syncStoreKit(within limit: Duration = .seconds(15)) async throws {
        let synced: Bool? = try await withDeadline(limit) {
            try await AppStore.sync()
            return true
        }
        try #require(synced == true, "AppStore.sync() did not return within \(limit)")
    }

    /// Finishes whatever StoreKit has queued as unfinished and returns the ids.
    @discardableResult
    private func drainUnfinished() async -> Set<UInt64> {
        var ids: Set<UInt64> = []
        for await entry in Transaction.unfinished {
            let transaction = entry.unsafePayloadValue
            ids.insert(transaction.id)
            await transaction.finish()
        }
        return ids
    }

    private func currentEntitlementIDs() async -> Set<UInt64> {
        var ids: Set<UInt64> = []
        for await entry in Transaction.currentEntitlements { ids.insert(entry.unsafePayloadValue.id) }
        return ids
    }

    private func unfinishedIDs() async -> Set<UInt64> {
        var ids: Set<UInt64> = []
        for await entry in Transaction.unfinished { ids.insert(entry.unsafePayloadValue.id) }
        return ids
    }

    @discardableResult
    private func assertPost(_ body: PlusTransactionPost, in rig: PlusRig) throws -> [String: String] {
        let transaction = try claims(body.signedTransaction)
        #expect(transaction["productId"] == rig.productID)
        #expect(transaction["appAccountToken"].flatMap(UUID.init(uuidString:)) == rig.firstToken.appAccountToken)
        #expect(transaction["transactionId"] != nil)
        if let signedRenewal = body.signedRenewalInfo {
            let renewal = try claims(signedRenewal)
            #expect(renewal["originalTransactionId"] == transaction["originalTransactionId"])
        }
        return transaction
    }

    private func claims(_ jws: String) throws -> [String: String] {
        let parts = jws.split(separator: ".")
        try #require(parts.count == 3)
        var payload = parts[1].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        payload += String(repeating: "=", count: (4 - payload.count % 4) % 4)
        let data = try #require(Data(base64Encoded: payload))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        return object.compactMapValues { $0 as? String ?? ($0 as? NSNumber)?.stringValue }
    }
}
