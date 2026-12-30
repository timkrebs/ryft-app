#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func pagesIgnoreOldAccountAndDuplicateRows() throws {
        let a = FuelListPages.Key(identity: UUID(), section: .recent)
        let b = FuelListPages.Key(identity: UUID(), section: .recent)
        var pages = FuelListPages()
        let old = pages.begin(a, reset: true)
        let current = pages.begin(b, reset: true)
        let food = try #require(FuelShelfView.sample.recent.first)
        let page = FuelListSource.Page(foods: [food, food], next: "two")
        pages.receive(page, request: old)
        #expect(pages.rows.isEmpty)
        pages.receive(page, request: current)
        #expect(pages.rows == [food] && pages.next == "two")
        let retry = pages.begin(b, reset: false)
        pages.fail(retry)
        #expect(pages.phase == .failed && pages.rows == [food])
        let repeated = pages.begin(b, reset: false)
        pages.receive(page, request: repeated)
        #expect(pages.next == nil && pages.rows == [food])
        let unsupported = pages.begin(b, reset: true)
        pages.receive(nil, request: unsupported)
        #expect(pages.phase == .fallback && pages.rows.isEmpty)
    }

    @Test func tabsClearImmediatelyAndFilterWrongKinds() throws {
        var food = try #require(FuelShelfView.sample.recent.first)
        food.favorited = true
        var pages = FuelListPages()
        let id = UUID()
        let token = pages.begin(.init(identity: id, section: .favorites), reset: true)
        pages.receive(.init(foods: [food], next: nil), request: token)
        #expect(pages.rows.count == 1)
        let own = pages.begin(.init(identity: id, section: .own), reset: true)
        #expect(pages.rows.isEmpty)
        pages.receive(.init(foods: [food], next: nil), request: own)
        #expect(pages.rows.isEmpty && pages.phase == .loaded)
    }

    @Test func visibleListFooterFetchesTheNextPageOnce() async throws {
        let foods = FuelShelfView.sample.recent
        let last = try #require(foods.last)
        var calls: [String?] = []
        let source = FuelListSource(identity: UUID()) { _, cursor in
            calls.append(cursor)
            if cursor == nil { return .init(foods: Array(foods.prefix(2)), next: "second") }
            return .init(foods: [last], next: nil)
        }
        let view = FuelEditorPage(title: Text("Search foods"), back: {}) {
            FuelShelfView(recent: [], known: [], open: { _ in }, add: { _ in }, source: source)
        }
        try await check(view, "list-pages", required: ["fuel.shelf.add.\(last.id)"])
        #expect(calls == [nil, "second"])
    }

    @Test func pagedListFailure() async throws {
        let source = FuelListSource(identity: UUID()) { _, _ in throw NutritionInputError.offline }
        let view = FuelEditorPage(title: Text("Search foods"), back: {}) {
            FuelShelfView(recent: [], known: [], open: { _ in }, add: { _ in }, source: source)
        }
        try await check(view, "list-failure", required: ["fuel.shelf.retry"])
    }
}
#endif
