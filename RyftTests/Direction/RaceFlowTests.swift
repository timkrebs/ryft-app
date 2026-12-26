#if DEBUG
import Testing
@testable import Ryft

@MainActor struct RaceFlowTests {
    private func ready() async -> RaceFlow {
        let flow = RaceFlow()
        flow.begin()
        flow.jump(1)
        flow.jump(2)
        await flow.confirm()
        return flow
    }

    @Test func noSkippingAndNoInvalidCalendar() {
        let flow = RaceFlow()
        flow.begin()
        flow.jump(2)
        #expect(flow.step == 0)
        var invalid = flow.draft
        invalid.weeks = 9
        flow.update(invalid)
        #expect(flow.draft.weeks == 8 && flow.failure == .invalid)
    }

    @Test func approvalAndUndoAreSeparate() async {
        let flow = await ready()
        #expect(flow.step == 3 && flow.active == nil)
        flow.week = 3
        var short = flow.draft
        short.limit = 30
        flow.update(short)
        flow.showDetail(1)
        flow.detail = nil
        flow.undo()
        #expect(flow.week == 3 && flow.draft.limit == 45 && flow.active == nil)
        await flow.confirm()
        await flow.confirm()
        #expect(flow.step == 4 && flow.active == RaceDraft() && flow.version == 1)
        flow.showActive()
        flow.week = 5
        flow.restart()
        flow.update(short)
        flow.jump(1)
        flow.jump(2)
        await flow.confirm()
        await flow.confirm()
        #expect(flow.active == RaceDraft() && flow.step == 3 && flow.version == 1)
        flow.discard()
        #expect(flow.step == 5 && flow.week == 5 && flow.active == flow.draft)
    }

    @Test func replacementRequiresIndependentConfirmation() async {
        let flow = await ready()
        await flow.confirm()
        flow.showActive()
        flow.restart()
        var next = flow.draft
        next.days = [1, 4, 6]
        flow.update(next)
        flow.jump(1)
        flow.jump(2)
        await flow.confirm()
        flow.simulate = .timeout
        await flow.confirm(replacing: true)
        #expect(flow.active == RaceDraft() && flow.failure == .timeout && flow.version == 1)
        flow.reconcile()
        await flow.confirm()
        await flow.confirm(replacing: true)
        #expect(flow.active == next && flow.version == 2)
    }

    @Test func cancellationAndWithdrawalIgnoreLateResults() async {
        let flow = RaceFlow()
        flow.begin()
        flow.jump(1)
        flow.jump(2)
        await flow.confirm { flow.cancel() }
        #expect(flow.step == 2 && !flow.busy)
        await flow.confirm()
        await flow.confirm { flow.invalidate(.consent) }
        #expect(flow.active == nil && flow.failure == .consent && !flow.busy)
        flow.reconcile()
        await flow.confirm()
        #expect(flow.active == nil)
    }

    @Test(arguments: [RaceFlow.Failure.conflict, .offline, .locked, .unavailable])
    func errorsKeepDraft(_ failure: RaceFlow.Failure) async {
        let flow = await ready()
        flow.simulate = failure
        await flow.confirm()
        #expect(flow.active == nil && flow.draft == RaceDraft() && flow.failure == failure)
    }
}
#endif
