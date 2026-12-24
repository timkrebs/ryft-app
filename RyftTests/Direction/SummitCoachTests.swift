#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor @Suite(.serialized) struct SummitCoachTests {
    @Test func initialExampleAndDaySelection() {
        let model = SummitModel()
        #expect(model.kind == .pli && model.plan.goal == 1 && model.plan.day == 1 && model.plan.week == 4 && model.day == 6)
        model.pickDay(-100, width: 340)
        #expect(model.day == 0)
        model.pickDay(220, width: 340)
        #expect(model.day == 4 && model.plan.day == 1)
        model.pickDay(600, width: 340)
        #expect(model.day == 6)
        model.pickDay(.nan, width: 0)
        #expect(model.day == 6)
    }

    @Test func conversationsDoNotMutateThePlan() {
        let model = SummitModel()
        for i in 0 ..< 6 {
            for locale in [Locale(identifier: "en"), Locale(identifier: "de")] {
                let phrase = DirectionDetailFormat.text("summit_chip_\(i)", locale: locale)
                #expect(model.topic(phrase) == i)
            }
            model.present(.chat)
            model.lastTopic = i
            model.followUp()
            if i == 1 { #expect(model.current == .proposal(2)) }
            #expect(model.plan.revision == 0 && model.food.calories == nil && !model.offer.active)
            model.close()
        }
    }

    @Test func switchingCompanionsPreservesSessionAndReturnsToOrigin() {
        let model = SummitModel()
        model.select(2)
        model.plan.day = 3
        model.messages.append(SummitMessage(text: "20", outgoing: true))
        for kind in CompanionKind.allCases {
            model.kind = kind
            #expect(model.name == kind.name)
            model.present(.compare)
            model.present(.prices)
            model.present(.compare)
            #expect(model.current == .compare && model.path.isEmpty)
            model.back()
            #expect(model.tab == 2 && model.plan.day == 3 && model.messages.count == 1)
        }
        model.kind = nil
        model.select(0)
        #expect(model.kind == nil)
    }

    @Test func unavailableNotesDoNotSuggestChanges() async throws {
        for note in SummitModel.Note.allCases where note != .ready {
            let model = SummitModel()
            model.note = note
            try await HostedWindow.run(width: 377, height: 825, SummitNote(model: model).directionPresented()) { window in
                try await window.settle()
                #expect(!window.nodes().contains { $0.identifier == "summit.action" || $0.identifier == "summit.why" })
            }
        }
    }
}
#endif
