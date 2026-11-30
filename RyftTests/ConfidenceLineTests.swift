import Testing
@testable import Ryft

// RFT-142 (docs/work/rft-142/ui.md §7.1): the confidence line. Three marks with a word each; VoiceOver hears the items'
// texts as one sentence; the sample people give the counts the screen shows.

@MainActor
struct ConfidenceLineTests {
    @Test func anItemWithoutATextTakesItsMarksWord() {
        for mark in ConfidenceLine.Mark.allCases {
            #expect(ConfidenceLine.Item(mark).text == mark.word)
            #expect(!mark.word.isEmpty)
        }
        #expect(Set(ConfidenceLine.Mark.allCases.map(\.word)).count == 3)
        #expect(ConfidenceLine.Item(.estimated, "Recovery estimated").text == "Recovery estimated")
    }

    @Test func voiceOverHearsTheItemsInOrderAsOneSentence() {
        let items: [ConfidenceLine.Item] = [.init(.measured, "Training measured"), .init(.estimated, "Recovery estimated"),
                                            .init(.missing, ""), .init(.missing, "Fuel missing")]
        #expect(ConfidenceLine.spoken(items) == "Training measured, Recovery estimated, Fuel missing")
        #expect(ConfidenceLine.spoken([]).isEmpty)
    }

    @Test func theRingAndTheDashScaleWithTheMark() {
        #expect(ConfidenceLineSpec.stroke(side: ConfidenceLineSpec.mark) == 1.5)
        #expect(ConfidenceLineSpec.stroke(side: 16) == 3)
    }

    @Test func theSamplePeopleCountOnlyTheQualitiesThatOccur() {
        #expect(MockData.ageMara.confidenceItems.map(\.mark) == [.measured])
        #expect(MockData.ageJonas.confidenceItems.map(\.mark) == [.measured, .estimated])
        #expect(MockData.ageJonasNoWatch.confidenceItems.map(\.mark) == [.measured, .estimated, .missing])
        #expect(MockData.ageJonasNoWatch.confidenceItems.map(\.text).allSatisfy { $0.hasPrefix("1 ") || $0.hasPrefix("2 ") })
    }
}
