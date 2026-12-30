#if DEBUG
import Foundation
import Testing
@testable import Ryft

struct EveningRehearsalTests {
    @Test func onlyInTheOptedInWindow() {
        let bedtime = Date(timeIntervalSince1970: 1_798_000_000)
        func offered(_ offset: TimeInterval, known: Bool = true, optedIn: Bool = true, training: Bool = false) -> Bool {
            EveningRehearsal.canOffer(at: bedtime.addingTimeInterval(offset), bedtime: known ? bedtime : nil, optedIn: optedIn, training: training)
        }
        #expect(!offered(-901))
        #expect(offered(-900))
        #expect(offered(-1))
        #expect(!offered(0))
        #expect(!offered(1))
        #expect(!offered(-600, known: false))
        #expect(!offered(-600, optedIn: false))
        #expect(!offered(-600, training: true))
    }

    @Test func interruptedBreakAndLateCallbacksDoNotCount() {
        var flow = EveningRehearsal()
        flow.choose(.breathe)
        flow.advance()
        flow.skip()
        flow.choose(.putAway)
        #expect(flow.state == .breathing)
        flow.closeBreak(completed: false)
        flow.closeBreak(completed: true)
        #expect(flow.state == .invite)
        flow.advance()
        #expect(flow.previous == nil)
    }

    @Test func nextEveningRemembersOnlyTheLastChoiceInThisExample() {
        var flow = EveningRehearsal()
        flow.choose(.breathe)
        flow.closeBreak(completed: true)
        flow.closeBreak(completed: false)
        #expect(flow.state == .goodNight(.breathe))
        flow.advance()
        #expect(flow.state == .invite)
        #expect(flow.previous == .breathe)
        flow.choose(.putAway)
        flow.skip()
        #expect(flow.state == .goodNight(.putAway))
        flow.advance()
        #expect(flow.previous == .putAway)
        #expect(EveningRehearsal().previous == nil)
        flow.skip()
        #expect(flow.state == .skipped)
        flow.advance()
        #expect(flow.previous == nil)
    }
}
#endif
