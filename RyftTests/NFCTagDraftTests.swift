import Foundation
import Testing
@testable import Ryft

@Suite("Hydration sticker setup validation")
struct NFCTagDraftTests {
    @Test func nameIsTrimmedAndMustHaveOneToSixtyCharacters() {
        var draft = NFCTagDraft()
        for invalid in [" \n ", String(repeating: "a", count: 61)] {
            draft.name = invalid
            #expect(draft.input(revision: 0) == nil)
        }
        for valid in ["a", String(repeating: "é", count: 60)] {
            draft.name = " \n\(valid)  "
            #expect(draft.input(revision: 0)?.name == valid)
        }
    }

    @Test(arguments: [49, 50, 3_000, 3_001])
    func customVolumeHasInclusiveBounds(_ volume: Int) {
        var draft = NFCTagDraft()
        draft.name = "Bottle"
        draft.volumeMl = volume
        #expect(draft.input(revision: 0)?.volumeMl == ((50...3_000).contains(volume) ? volume : nil))
    }

    @Test(arguments: [-1.0, 0.0, 12.5, 1_000.0, 1_001.0, Double.nan, Double.infinity])
    func enabledCaffeineHasInclusiveBounds(_ caffeine: Double) {
        var draft = NFCTagDraft()
        draft.name = "Bottle"
        draft.hasCaffeine = true
        draft.caffeineMg = caffeine
        #expect(draft.input(revision: 0)?.caffeineMg == ((0...1_000).contains(caffeine) ? caffeine : nil))

        draft.hasCaffeine = false
        #expect(draft.input(revision: 0)?.caffeineMg == nil)
        #expect(draft.input(revision: 0)?.name == "Bottle")
    }

    @Test(arguments: [0, 7])
    func inputUsesTheSetupOrTombstoneRevision(_ revision: Int) throws {
        var draft = NFCTagDraft()
        draft.name = "  Travel mug "
        draft.volumeMl = 750
        draft.drinkType = "coffee"
        draft.mode = .askHalf
        draft.hasCaffeine = true
        draft.caffeineMg = 80

        let input = try #require(draft.input(revision: revision))
        #expect(input.revision == revision)
        #expect(input.name == "Travel mug")
        #expect(input.volumeMl == 750)
        #expect(input.drinkType == "coffee")
        #expect(input.defaultMode == .askHalf)
        #expect(input.caffeineMg == 80)
    }
}
