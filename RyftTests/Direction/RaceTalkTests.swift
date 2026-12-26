#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct RaceTalkTests {
    private func week() -> RaceFlow {
        let flow = RaceFlow()
        flow.begin()
        flow.jump(1)
        flow.jump(2)
        flow.ask()
        return flow
    }

    @Test func weeklySwapIsOnlyADraftAndUndoRestoresEveryRole() throws {
        let flow = week()
        let original = flow.draft
        flow.ask("Donnerstag geht nicht")
        let proposed = try #require(flow.talk.proposal)
        #expect(flow.draft == original)
        #expect(proposed.after.days == [1, 4, 6])
        #expect(proposed.after.long == 6)
        #expect(proposed.after.total(1) == 95)
        #expect(proposed.summary(original) != proposed.summary(proposed.after))
        flow.talk.apply(flow)
        #expect(!flow.chatting)
        #expect(flow.draft == proposed.after)
        #expect(flow.active == nil)
        flow.undo()
        #expect(flow.draft == original)
    }

    @Test func longRunMovesOrExchangesRolesWithoutExtraAppointments() {
        let flow = week()
        flow.ask("Long run on Saturday")
        #expect(flow.talk.proposal?.after.days == [1, 3, 5])
        #expect(flow.talk.proposal?.after.long == 5)
        flow.ask("Langer Lauf am Dienstag")
        #expect(flow.talk.proposal?.after.days == flow.draft.days)
        #expect(flow.talk.proposal?.after.long == 1)
        flow.talk.close(flow)
        #expect(flow.draft == RaceDraft())
        #expect(flow.talk.proposal == nil)
    }

    @Test func shortCapAndExplanation() throws {
        let flow = week()
        flow.ask("Only 30 minutes")
        let next = try #require(flow.talk.proposal?.after)
        #expect(next.limit == 30)
        for week in 1 ... next.weeks {
            #expect(next.session(week, next.long) == flow.draft.session(week, next.long))
            #expect(next.total(week) <= flow.draft.total(week))
        }
        flow.ask("Warum dieser Plan?")
        #expect(flow.talk.proposal == nil)
        #expect(flow.talk.turns.last?.response.contains(flow.draft.talkDays) == true)
        #expect(flow.draft.limit == 45)
    }

    @Test func recognizedGoalsArePairedWithTheirOwnTarget() {
        let flow = RaceFlow()
        flow.begin()
        flow.ask("5 km unter 30 Min.")
        #expect(flow.talk.proposal?.after.distance == 0)
        #expect(flow.talk.proposal?.after.target == 2)
        flow.ask("Half marathon finish")
        #expect(flow.talk.proposal?.after.target == 0)
        #expect(flow.talk.proposal?.after.distance == 2)
        flow.ask("Ich starte neu")
        #expect(flow.talk.proposal?.after.experience == 0)
        #expect(flow.talk.proposal?.after.target == 0)
        #expect(flow.draft.target == 1)
    }

    @Test func noPartialNoOpOrAmbiguousProposals() {
        let flow = week()
        flow.ask(" \n ")
        #expect(flow.talk.turns.isEmpty)
        for text in ["Montag geht nicht", "Langer Lauf am Sonntag", "Nur am Samstag, aber drei Läufe pro Woche",
                     "Diesen Donnerstag geht nicht", "Next Thursday", "15 km unter 30 Minuten", "42 km", "?", "Warum?",
                     "Donnerstag geht nicht und nur 30 Minuten", "Schmerzen beim Laufen", "5 km unter 50 Min."] {
            flow.ask(text)
            #expect(flow.talk.proposal == nil)
            #expect(flow.talk.turns.last?.input == text)
        }
        #expect(flow.talk.turns.count == 6)
        #expect(flow.draft == RaceDraft())
    }

    @Test func staleProposalCannotApplyAfterUndoOrIdentityChange() {
        let flow = week()
        let talk = flow.talk
        flow.ask("Thursday doesn’t work")
        #expect(talk.proposal != nil)
        flow.update(RaceDraft(limit: 30))
        flow.undo()
        talk.apply(flow)
        #expect(flow.draft == RaceDraft())
        #expect(talk.proposal == nil)
        flow.ask("Train easier")
        #expect(talk.proposal != nil)
        flow.invalidate(.locked)
        talk.apply(flow)
        #expect(flow.draft == RaceDraft())
        #expect(flow.talk.turns.isEmpty)
    }

    @Test func failedSendCanRetryExactlyOnce() throws {
        let flow = week()
        flow.simulate = .offline
        flow.ask("Nur 30 Minuten")
        let turn = try #require(flow.talk.turns.last)
        #expect(turn.retryable)
        #expect(flow.talk.input == turn.input)
        #expect(flow.talk.proposal == nil)
        flow.talk.retry(turn.id, flow: flow)
        flow.talk.retry(turn.id, flow: flow)
        #expect(flow.talk.turns.count == 2)
        #expect(flow.talk.proposal?.after.limit == 30)
        let revision = flow.revision
        flow.talk.apply(flow)
        flow.talk.apply(flow)
        #expect(flow.revision == revision + 1)
    }

    @Test func proposalNeverReplacesActivePlan() async {
        let flow = week()
        flow.talk.close(flow)
        await flow.confirm()
        await flow.confirm()
        #expect(flow.step == 4)
        flow.showActive()
        flow.restart()
        flow.jump(1)
        flow.jump(2)
        flow.ask("Donnerstag geht nicht")
        flow.talk.apply(flow)
        #expect(flow.active == RaceDraft())
        #expect(flow.draft.days == [1, 4, 6])
        flow.discard()
        #expect(flow.draft == flow.active)
    }

    @Test func alreadyEasyHasNoNewChangeAndInputIsBounded() {
        let flow = week()
        flow.ask("Ruhiger trainieren")
        flow.talk.apply(flow)
        #expect(flow.draft.light)
        flow.ask("Train easier")
        #expect(flow.talk.proposal == nil)
        flow.ask(String(repeating: "ä", count: 170))
        #expect(flow.talk.input.count == 160)
        #expect(flow.talk.proposal == nil)
    }
}
#endif
