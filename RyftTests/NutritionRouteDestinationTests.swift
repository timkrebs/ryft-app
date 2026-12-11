import SwiftUI
import Testing
@testable import Ryft

/// Device test 2 logged "The `navigationDestination` modifier only works inside a `NavigationStack`… misplaced
/// `navigationDestination(item:destination:)`" once, between two visits to Nutrition → Coaching. `NutritionCoachingView`
/// declares one (its suggested meal) and is pushed by `NutritionRouteRow`'s `NavigationLink(destination:)` inside the
/// Nutrition tab's `NavigationStack`. This test logs the same warning (iOS 27.2: SwiftUI evaluates a page pushed by
/// `NavigationLink(destination:)` once before attaching it to the stack), and pins that it is harmless: once the page
/// is on the stack, its item destination still pushes.
@MainActor
@Suite("Nutrition routes: an item destination on a pushed page", .serialized)
struct NutritionRouteDestinationTests {
    private struct Page: View {
        @State private var selected: Item?

        struct Item: Identifiable, Hashable {
            let id = 1
        }

        var body: some View {
            Button("Open the suggestion") { selected = Item() }
                .navigationDestination(item: $selected) { _ in Text(verbatim: "The suggested meal") }
        }
    }

    @Test func aPagePushedByARouteRowPushesItsItem() async throws {
        let view = NavigationStack {
            ScrollView {
                GroupedCard {
                    NutritionRouteRow(Text(verbatim: "Coaching"), icon: "figure.run") { Page() }
                }
            }
        }
        try await HostedWindow.run(width: 390, height: 844, view) { w in
            try await w.wait("the route row") { w.node("Coaching") != nil }
            let route = try #require(w.node("Coaching"))
            _ = route.activate()
            try await w.wait("the pushed page") { w.node("Open the suggestion") != nil }
            let open = try #require(w.node("Open the suggestion"))
            _ = open.activate()
            try await w.wait("the item destination") { w.node("The suggested meal") != nil }
        }
    }
}
