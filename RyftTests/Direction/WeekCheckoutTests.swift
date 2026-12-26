import Foundation
import Testing
@testable import Ryft

@MainActor
struct WeekCheckoutTests {
    private static let actions: [WeekIntent.Action] = [.generate, .review, .alternative(UUID()), .adapt]

    @MainActor private final class Account {
        var current = true
        var permission = WeekPermission.needsPlus
        var result = WeekPayment.updated
        var purchases = 0
        var restores = 0

        func store() -> WeekCheckout {
            WeekCheckout(permission: { _ in self.permission }, rates: {
                [WeekRate(id: "test", price: "example", annual: true)]
            }, load: {}, verify: {}, purchase: { _ in
                self.purchases += 1
                return self.result
            }, restore: {
                self.restores += 1
                return self.result
            })
        }

        func flow(_ action: WeekIntent.Action, store: WeekCheckout? = nil) -> WeekOfferFlow {
            WeekOfferFlow(intent: .init(session: UUID(), draft: UUID(), revision: 1, action: action),
                          store: store ?? self.store(), current: { self.current })
        }
    }

    @Test func noTrainingContract() {
        for action in Self.actions { #expect(DirectionWeekCheckout.releasedFeature(action) == nil) }
    }

    @Test func allFourRequireServerConfirmationAndConsumeOnce() async {
        for action in Self.actions {
            let account = Account()
            let flow = account.flow(action)
            await flow.checkAccess()
            #expect(flow.phase == .rates)
            await flow.pay("test")
            #expect(flow.requests == 0)
            account.permission = .pending
            flow.resolve()
            await flow.pay("test")
            #expect(account.purchases == 1 && flow.phase == .pending)
            account.permission = .usable
            flow.resolve()
            flow.resolve()
            #expect(flow.phase == .preview && flow.requests == 1)
        }
    }

    @Test func everyCancellationEndsContinuation() async {
        for action in Self.actions {
            let account = Account()
            account.result = .cancelled
            let flow = account.flow(action)
            await flow.checkAccess()
            await flow.pay("test")
            #expect(flow.phase == .dismissed)
            account.permission = .usable
            flow.resolve()
            #expect(flow.requests == 0)
        }
    }

    @Test func staleClosedAndDifferentAccountsNeverResume() async {
        for state in [WeekPermission.unavailable, .checking, .failed, .pending] {
            let account = Account()
            account.permission = state
            let flow = account.flow(.review)
            await flow.checkAccess()
            await flow.pay("test")
            #expect(account.purchases == 0)
            account.current = false
            account.permission = .usable
            flow.resolve()
            #expect(flow.requests == 0)
        }
    }

    @Test func restoreOutcomesAndUnknownProducts() async {
        let account = Account()
        let flow = account.flow(.review)
        await flow.checkAccess()
        await flow.pay("unavailable")
        #expect(account.purchases == 0)
        account.result = .cancelled
        await flow.restore()
        #expect(flow.phase == .rates && flow.notice == nil)
        account.result = .nothing
        await flow.restore()
        #expect(flow.notice == "nothing")
        account.result = .failed
        await flow.restore()
        #expect(flow.phase == .failed && flow.requests == 0)
    }

    @Test func oneAccessForAllFourActions() async {
        for action in Self.actions {
            let account = Account()
            let store = WeekCheckout.example(active: false)
            let first = account.flow(action, store: store)
            await first.checkAccess()
            await first.restore()
            #expect(first.requests == 1)
            for next in Self.actions {
                let other = account.flow(next, store: store)
                await other.checkAccess()
                #expect(other.phase == .preview && other.requests == 1)
            }
        }
    }

    @Test func checkpointIsAccountBoundAndRestoresWithoutAnIntent() throws {
        let store = TrainStore(inMemory: true)
        var week = PlanWeek(name: "Example")
        week.put(WeekRow(day: "A", reps: "11"))
        let draft = WeekCheckpoint(week: week, goal: 1, gear: 1, chosen: [0, 2, 3, 4], selected: "A", missed: "A",
                                   page: "review", editing: week.rows[0])
        #expect(store.saveWeekDraft(draft, account: "first", at: .now))
        #expect(store.weekDraft(WeekCheckpoint.self, account: "second") == nil)
        let saved = try #require(store.weekDraft(WeekCheckpoint.self, account: "first"))
        #expect(saved.week.dayIDs == week.dayIDs)
        #expect(saved.editing?.reps == "11" && saved.chosen.count == 4)
        store.discardWeekDraft()
        #expect(store.weekDraft(WeekCheckpoint.self, account: "first") == nil)
    }
}
