import Foundation
import StoreKit
import StoreKitTest
import Testing
@testable import Ryft

extension Tag {
    @Tag static var storeKit: Self
}

private final class StoreKitBundleToken {}

@Suite(.serialized, .tags(.storeKit), .timeLimit(.minutes(1)))
@MainActor
struct PlusStoreKitSessionTests {
    @Test func buy() async throws {
        let session = try makeSession()
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())

        try await buy(in: rig)

        #expect(rig.store.state == .active(rig.active))
        #expect(await unfinishedIDs().isEmpty)
    }

    @Test func forceRenewal() async throws {
        let session = try makeSession()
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
        let session = try makeSession()
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())
        try await buy(in: rig)

        try session.expireSubscription(productIdentifier: rig.productID)
        // StoreKit's own view of the period: its latest transaction has ended (the app never unlocks from it).
        try await plusEventually {
            guard let latest = await Transaction.latest(for: rig.productID)?.unsafePayloadValue else { return false }
            return latest.expirationDate.map { $0 <= Date() } == true
        }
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
        let session = try makeSession()
        defer { clean(session) }
        let rig = try PlusRig(kit: LiveStoreKitClient())
        try await buy(in: rig)
        let transaction = try #require(session.allTransactions().first)

        try session.refundTransaction(identifier: transaction.identifier)
        try await plusEventually {
            await Transaction.latest(for: rig.productID)?.unsafePayloadValue.revocationDate != nil
        }
        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        rig.api.meAnswer = rig.user(plus: inactive)
        try await rig.state.repository.refreshUser(mode: .latest)

        #expect(rig.store.state == .none)
        #expect(rig.api.plusPosts.count == 1)
        #expect(await unfinishedIDs().isEmpty)
    }

    @Test func restoreOnFreshInstall() async throws {
        let session = try makeSession()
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
        let session = try makeSession()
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
        let session = try makeSession()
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
        let session = try makeSession()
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
        let session = try makeSession()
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
        await rig.store.loadProducts()

        #expect(rig.store.state == .none)
        #expect(rig.state.repository.user()?.plus == nil)
        #expect(rig.api.plusPosts.count == 1)
        #expect(rig.api.count("plusToken") == 2)
        #expect(await unfinishedIDs().isEmpty)
    }

    private func makeSession() throws -> SKTestSession {
        let bundle = Bundle(for: StoreKitBundleToken.self)
        let url = try #require(bundle.url(forResource: "RyftPlus", withExtension: "storekit")
            ?? bundle.url(forResource: "RyftPlus", withExtension: "storekit", subdirectory: "Plus"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        return session
    }

    private func clean(_ session: SKTestSession) {
        session.clearTransactions()
        session.resetToDefaultState()
    }

    private func buy(in rig: PlusRig) async throws {
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        await rig.store.loadProducts()
        #expect(rig.store.products.map(\.id) == rig.config.productIds)
        await rig.store.purchase(rig.productID)
        #expect(rig.api.plusPosts.count == 1)
        _ = try assertPost(try #require(rig.api.plusPosts.first), in: rig)
        #expect(await unfinishedIDs().isEmpty)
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
