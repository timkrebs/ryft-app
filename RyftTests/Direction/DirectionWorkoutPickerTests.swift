#if DEBUG
import Foundation
import Testing
@testable import Ryft

struct DirectionWorkoutPickerTests {
    private let rows = [4, 3, 0, 1, 2].enumerated().map { index, rank in
        DirectionWorkoutChoice(id: UUID(), title: "Curl \(index)", detail: index == 2 ? "Rücken" : "Bizeps",
                               recent: index != 1, similarRank: rank)
    }

    @Test func recentLimitAndSearchOrder() {
        let catalog = DirectionWorkoutCatalog(rows: rows)
        let initial = catalog.pickerResults(" \n", replacing: nil)
        #expect(initial.featured.map(\.id) == [rows[0].id, rows[2].id, rows[3].id])
        #expect(initial.remaining.map(\.id) == [rows[1].id, rows[4].id])
        let search = catalog.pickerResults(" curl ", replacing: nil)
        #expect(search.featured.isEmpty)
        #expect(search.remaining.map(\.id) == rows.map(\.id))
        #expect(catalog.pickerResults("Rücken", replacing: nil).remaining.map(\.id) == [rows[2].id])
    }

    @Test func replacementExcludesCurrentAndRanksMatches() {
        let catalog = DirectionWorkoutCatalog(rows: rows)
        let groups = catalog.pickerResults("Curl", replacing: rows[2].id)
        #expect(groups.featured.map(\.id) == [rows[3].id, rows[4].id, rows[1].id])
        #expect(groups.remaining.map(\.id) == [rows[0].id])
        #expect(catalog.pickerResults("Rücken", replacing: rows[2].id).isEmpty)
    }

    @Test func refreshedCatalogReevaluatesSameQuery() {
        let empty = DirectionWorkoutCatalog()
        #expect(empty.pickerResults("Curl", replacing: nil).isEmpty)
        let refreshed = DirectionWorkoutCatalog(rows: rows)
        #expect(!refreshed.pickerResults("Curl", replacing: nil).isEmpty)
    }
}
#endif
