#if DEBUG
import Testing
@testable import Ryft

@MainActor struct PantryFlowTests {
    private func ready() -> PantryFlow {
        let flow = PantryFlow()
        flow.begin()
        for _ in 0 ..< 3 { flow.advance() }
        return flow
    }

    private func reply(_ flow: PantryFlow, _ text: String) async {
        flow.ask(text)
        await flow.job?.value
    }

    @Test func earlyBrowsingDoesNotSkipDecisions() {
        let flow = PantryFlow()
        flow.jump(2)
        flow.go(1)
        flow.advance()
        #expect(flow.step == 0 && flow.tab == 0 && flow.active == nil)
        flow.advance()
        flow.advance()
        flow.jump(0)
        flow.jump(2)
        #expect(flow.step == 2 && flow.messages.count == 2)
        flow.advance()
        #expect(flow.tab == 1 && flow.reached == 3 && flow.active == nil)
    }

    @Test func combinedRequestAndShoppingAcrossUndo() async throws {
        let flow = ready()
        let old = flow.draft
        await reply(flow, "Lauf morgens")
        #expect(flow.draft == old && flow.proposal?.next.morning == true)
        flow.apply()
        #expect(flow.draft.time(1, 0) == "09:00" && flow.draft.start(1) == "07:30")
        let morning = flow.draft
        await reply(flow, "Vegan and only 15 minutes")
        let proposed = try #require(flow.proposal)
        #expect(proposed.next.quick && proposed.next.diet == 2 && flow.draft == morning)
        #expect(proposed.changes.count > 4)
        flow.ask("Evening run")
        #expect(flow.request == nil && flow.proposal?.next == proposed.next)
        flow.apply()
        flow.go(2)
        #expect(flow.draft.shopping(0).count == 19)
        flow.toggle(5)
        flow.changePhase()
        #expect(!flow.isChecked(5))
        flow.changePhase()
        flow.undo()
        #expect(flow.draft == morning && flow.isChecked(5) && flow.active == nil)
        flow.toggle(5)
        #expect(!flow.isChecked(5))
    }

    @Test func ambiguousInputAndSafetyNeverPropose() async {
        let flow = ready()
        flow.ask("   ")
        #expect(!flow.busy)
        for text in ["Frühstück", "nicht vegan", "No vegan food", "allergy", "nur Dienstag morgens", "Warum so?", "Lauf abends"] {
            await reply(flow, text)
            #expect(flow.proposal == nil && flow.draft == PantryDraft())
        }
        await reply(flow, "Zeig mir die Rennwoche")
        #expect(flow.phase == 1 && flow.day == 6 && flow.tab == 1)
        await reply(flow, "Shopping list")
        #expect(flow.phase == 1 && flow.tab == 2)
    }

    @Test func rejectStaleAndRetry() async {
        let flow = ready()
        await reply(flow, "Vegan")
        flow.reject()
        #expect(flow.draft == PantryDraft() && flow.proposal == nil)
        flow.nextFailure = .offline
        await reply(flow, "Vegan")
        #expect(flow.failure == .offline && flow.input == "Vegan")
        flow.recover()
        await flow.job?.value
        #expect(flow.proposal != nil && flow.input.isEmpty)
        flow.revision += 1
        flow.apply()
        #expect(flow.failure == .conflict && flow.draft == PantryDraft())
    }

    @Test func swapsAndAmounts() throws {
        let flow = ready()
        let old = flow.draft
        let counts = old.shopping(0)
        for id in counts.keys { flow.toggle(id) }
        #expect(counts.keys.allSatisfy { flow.isChecked($0) })
        flow.detail = 3
        flow.swap(3, 5)
        let changed = flow.draft.shopping(0)
        let increased = try #require(changed.keys.first { changed[$0, default: 0] > counts[$0, default: 0] && counts[$0] != nil })
        #expect(flow.detail == nil && flow.needsReview(increased) && !flow.isChecked(increased))
        #expect(flow.draft.shopping(1) == old.shopping(1))
        flow.undo()
        #expect(flow.draft == old && flow.isChecked(increased))
    }

    @Test func doubleTapAndFailedReplacement() async {
        let flow = ready()
        flow.advance()
        let id = flow.request
        flow.advance()
        #expect(id != nil && id == flow.request)
        await flow.job?.value
        let active = flow.active
        #expect(flow.accepted && flow.previous == nil)
        await reply(flow, "Vegan und nur 15 Minuten")
        flow.apply()
        #expect(!flow.accepted && flow.active == active)
        flow.nextFailure = .timeout
        flow.submit()
        await flow.job?.value
        #expect(flow.active == active && flow.failure == .timeout && !flow.accepted)
        flow.recover()
        #expect(!flow.busy)
        flow.restoreActive()
        #expect(flow.accepted && flow.draft == active)
    }

    @Test func withdrawalErasesAndRejectsLateCompletion() async {
        let flow = ready()
        flow.toggle(5)
        flow.ask("vegan")
        let pending = flow.job
        flow.simulate(.consent)
        await pending?.value
        #expect(flow.messages.isEmpty && flow.checked.isEmpty && flow.proposal == nil)
        #expect(flow.input.isEmpty && flow.active == nil && !flow.ready)
        flow.reset()
        #expect(flow.ready && flow.day == 1 && flow.step == 0 && flow.draft == PantryDraft())
    }

    @Test func closingPreservesOrdinaryDraftAndHasNoSideEffects() async {
        let model = SummitModel()
        let flow = model.pantry
        flow.begin(day: 5, raceWeek: true)
        flow.input = "Vegan"
        flow.go(2)
        flow.close()
        flow.begin()
        #expect(flow.input == "Vegan" && flow.phase == 1 && flow.day == 5 && flow.tab == 2)
        flow.go(0)
        for _ in 0 ..< 4 { flow.advance() }
        await flow.job?.value
        #expect(flow.accepted && model.race.active == nil && model.food.saved == nil && model.plan.revision == 0)
    }
}
#endif
