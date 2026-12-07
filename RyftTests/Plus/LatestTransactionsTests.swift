import Foundation
import Testing
@testable import Ryft

/// The live StoreKit adapter's finish bookkeeping (PR #188, F4), without StoreKit.
struct LatestTransactionsTests {
    private let purchase = PlusTransactionVersion(id: 1, revocationDate: nil)
    private let revocation = PlusTransactionVersion(id: 1, revocationDate: Date(timeIntervalSince1970: 1_800_000_000))

    @Test func finishesTheVersionReadOnceAndNothingUnread() {
        var transactions = LatestTransactions<String>()
        #expect(transactions.take(purchase) == nil)
        transactions.read("purchase", as: purchase)
        #expect(transactions.take(purchase) == "purchase")
        #expect(transactions.take(purchase) == nil)
    }

    @Test func aNewerVersionOfTheIDStopsTheOlderOnesFinishAndWaitsForItsOwn() {
        var transactions = LatestTransactions<String>()
        transactions.read("purchase", as: purchase)
        transactions.read("revocation", as: revocation)
        #expect(transactions.take(purchase) == nil)
        #expect(transactions.take(revocation) == "revocation")
        #expect(transactions.take(revocation) == nil)
    }

    @Test func anotherIDIsUnaffectedAndARereadReplacesTheObject() {
        var transactions = LatestTransactions<String>()
        let other = PlusTransactionVersion(id: 2, revocationDate: nil)
        transactions.read("purchase", as: purchase)
        transactions.read("other", as: other)
        transactions.read("purchase, read again", as: purchase)
        #expect(transactions.take(other) == "other")
        #expect(transactions.take(purchase) == "purchase, read again")
    }
}
