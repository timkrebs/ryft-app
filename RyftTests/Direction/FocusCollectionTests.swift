#if DEBUG
import Testing
import UIKit
@testable import Ryft

@MainActor
struct FocusCollectionTests {
    private typealias Chart = FocusCardChart

    @Test func everyFixtureBoundaryAndItsPredecessor() throws {
        for level in 1...30 {
            let base = level < 10 ? (level - 1) * 50 : (level <= 20 ? 500 + 100 * (level - 10) : 1500 + 150 * (level - 20))
            #expect(Chart.threshold(level) == base)
            #expect(Chart.level(base) == level)
            if level > 1 { #expect(Chart.level(base - 1) == level - 1) }
            let progress = CompanionDetailProgress(level: level, current: base, target: Chart.threshold(level + 1))
            if level < 30 {
                #expect(progress.fraction == 0)
                let upper = try #require(Chart.threshold(level + 1))
                let impossible = CompanionDetailProgress(level: level, current: upper, target: upper)
                #expect(impossible.fraction == nil)
            } else {
                #expect(progress.fraction == nil)
                #expect(progress.next == nil)
            }
        }
        #expect(Chart.level(-1) == nil)
        #expect(Chart.level(3001) == nil)
        #expect(Chart.threshold(31) == nil)
        for (total, level) in [(0, 1), (40, 1), (50, 2), (190, 4), (200, 5), (480, 9), (500, 10), (1500, 20), (2990, 29), (3000, 30)] {
            #expect(Chart.level(total) == level)
        }
    }

    @Test func artworkAndBothNamesResolveForEveryCard() throws {
        #expect(Chart.cards.count == 25)
        #expect(Set(Chart.cards.map(\.id)).count == 25)
        #expect(Chart.cards.map(\.level) == (1...30).filter { !CrewFrame.stages.contains($0) })
        for card in Chart.cards {
            let image = try #require(UIImage(named: card.asset))
            #expect(image.size.width * 5 == image.size.height * 8)
            for language in ["de", "en"] {
                let name = DirectionDetailFormat.text(card.asset, locale: Locale(identifier: language))
                #expect(!name.isEmpty && name != card.asset)
            }
        }
    }

    @Test func unlockSelectAndRestoreWithoutRegranting() throws {
        var state = FocusGallery(kind: .pli, total: 2240, selected: "card_24")
        #expect(state.available.count == 20)
        let denied = state.request("card_25")
        #expect(denied == nil)
        state.receive(2250)
        #expect(state.newCards == ["card_25"])
        #expect(state.available.count == 21)
        #expect(state.background?.id == "card_24")
        let proposed = state.request("card_25")
        let request = try #require(proposed)
        let duplicate = state.request("card_25")
        #expect(duplicate == nil)
        #expect(state.background?.id == "card_24")
        state.finish(request, .saved)
        #expect(state.background?.id == "card_25")
        for kind in CompanionKind.allCases {
            state.kind = kind
            #expect(state.total == 2250 && state.background?.id == "card_25")
        }
        let reset = state.request(nil)
        state.finish(try #require(reset), .saved)
        #expect(state.background == nil && state.total == 2250)
    }

    @Test func failedWritesAndConflictsPreserveAuthority() throws {
        var state = FocusGallery(kind: .loop, total: 2240, selected: "unknown")
        #expect(state.background == nil && state.selected == "unknown")
        for id in ["form_05", "unknown", "card_30", "card_25"] {
            let invalid = state.request(id)
            #expect(invalid == nil)
        }
        let first = state.request("card_02")
        state.finish(try #require(first), .failed)
        #expect(state.status == .failed && state.selected == "unknown")
        let second = state.request("card_02")
        state.finish(try #require(second), .conflict("card_06"))
        #expect(state.status == .conflict && state.background?.id == "card_06")
        let previous = state.request("card_03")
        state = FocusGallery(kind: .zip, total: 500, selected: nil)
        let next = state.request("card_03")
        state.finish(try #require(previous), .saved)
        #expect(state.selected == nil && state.pending == next)
    }

    @Test(arguments: CompanionKind.allCases)
    func onlyFormThresholdsEvolve(_ kind: CompanionKind) throws {
        let first = try #require(CrewAscent(kind, from: 1, to: 2))
        let second = try #require(CrewAscent(kind, from: 4, to: 5))
        #expect(!first.evolves && second.evolves)
        var state = FocusGallery(kind: kind, total: 190, selected: "card_04")
        state.receive(200)
        #expect(state.newCards.isEmpty)
        state.receive(2990)
        #expect(state.newCards.count == 22)
        state.receive(3000)
        #expect(state.newCards.count == 22 && state.available.count == 25 && state.background?.id == "card_04")
        state.receive(3000, restore: true)
        #expect(state.newCards.isEmpty)
        state.receive(40)
        #expect(state.background == nil && state.newCards.isEmpty)
    }
}
#endif
