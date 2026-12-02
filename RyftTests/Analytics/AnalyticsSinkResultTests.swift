import Foundation
import Testing
@testable import Ryft

/// A sink can fail to start (a purge that couldn't delete a queue) or to stop (the same): `Analytics` believes only
/// what the sink answered (Codex review r3 on #179). A start that failed leaves nothing running and nothing owed
/// settled; a stop that failed leaves the queue on the books, so the next gate run drops it again. On a fake sink: the
/// real one's failures are in `PostHogFenceTests`.
@Suite("Analytics: a sink that couldn't start or stop", .timeLimit(.minutes(1)))
@MainActor
struct AnalyticsSinkResultTests {
    private let plainEvent = AnalyticsEvent.screenViewed(.today)
    private let gatedEvent = AnalyticsEvent.syncTriggered(.homescreenTopRight, previousState: .stale)

    // MARK: a failed start

    /// Opting in starts the sink, which fails: nothing runs, the event is dropped, the owed reset is still owed and no
    /// queue is recorded as covered. The next event asks again, and the start that works takes the reset with it.
    @Test func aStartThatFailedRunsNothingAndTheNextEventTriesAgain() throws {
        let defaults = AnalyticsRig.freshDefaults()
        defaults.set(true, forKey: Analytics.resetOwedKey)
        let sink = FakeAnalyticsSink()
        sink.startResults = [false, false, true]
        let rig = AnalyticsRig(sink: sink, defaults: defaults)
        try #require(rig.analytics.resetOwed)

        rig.optIn()
        #expect(sink.starts.count == 1)
        #expect(rig.analytics.running == nil, "the sink said it didn't start")
        #expect(rig.analytics.resetOwed && defaults.bool(forKey: Analytics.resetOwedKey), "no start used the reset")
        #expect(defaults.object(forKey: Analytics.queueCoversKey) == nil, "no queue was recorded")

        rig.analytics.track(plainEvent)
        #expect(sink.starts.count == 2, "asked again at the next event")
        #expect(sink.captures.isEmpty, "dropped, never kept for later")
        #expect(rig.analytics.running == nil)
        #expect(rig.analytics.resetOwed)
        #expect(rig.refusals.isEmpty)

        rig.analytics.track(plainEvent)
        #expect(sink.starts.count == 3)
        #expect(rig.analytics.running != nil)
        #expect(sink.captures.map(\.name) == [plainEvent.name])
        #expect(sink.starts.map(\.newID) == [true, true, true], "every try asked for the new id")
        #expect(!rig.analytics.resetOwed && !defaults.bool(forKey: Analytics.resetOwedKey), "settled by the start that worked")
        #expect(defaults.array(forKey: Analytics.queueCoversKey) as? [String] != nil)
    }

    /// `reevaluate()` alone retries, with no event: the toggle, the next config or a sign-in does.
    @Test func aStartThatFailedIsRetriedByTheNextGateRun() {
        let sink = FakeAnalyticsSink()
        sink.startResults = [false, true]
        let rig = AnalyticsRig(sink: sink)

        rig.optIn()
        #expect(rig.analytics.running == nil)
        rig.analytics.reevaluate()

        #expect(rig.analytics.running != nil)
        #expect(sink.starts.count == 2)
        #expect(sink.captures.isEmpty)
        #expect(sink.starts.map(\.newID) == [false, false])
    }

    /// A newer destination: the old project's queue is stopped, and a start that fails leaves nothing running (not the
    /// destination it never started with).
    @Test func aStartForANewerDestinationThatFailedLeavesNothingRunning() throws {
        let rig = AnalyticsRig()
        rig.optIn()
        try #require(rig.analytics.running != nil)
        rig.sink.startResults = [false, true]

        rig.staticFlags.analytics = AnalyticsFixture.otherConfig // the wired rig reevaluates now: the start that fails
        #expect(rig.sink.starts.count == 2)
        #expect(rig.sink.stops == 1, "the old project's queue went")
        #expect(rig.analytics.running == nil, "not the destination the start failed for")

        rig.analytics.track(plainEvent)
        let other = try #require(AnalyticsDestination(AnalyticsFixture.otherConfig))
        #expect(rig.analytics.running == other)
        #expect(rig.sink.captures.map(\.name) == [plainEvent.name])
    }

    /// The restart that drops a queue (`stop`, then `start` with the same destination) can fail at its start too.
    @Test func aRestartThatFailedToStartLeavesNothingRunning() throws {
        let rig = AnalyticsRig()
        rig.optIn()
        rig.analytics.track(gatedEvent)
        rig.sink.startResults = [false]

        rig.policy.standing.consented = nil // the sync events are no longer named: the queue goes, the sink restarts
        rig.analytics.reevaluate()
        #expect(rig.analytics.running == nil, "the restart's start failed")
        rig.analytics.track(plainEvent)
        #expect(rig.analytics.running != nil, "and the next run starts it")
        #expect(rig.sink.captures.map(\.name) == [gatedEvent.name, plainEvent.name])
    }

    // MARK: a failed stop

    /// A stop that couldn't delete everything is not a dropped queue: `queueCovers` stays, so a later gate run (the
    /// gate stays closed) stops again, until a stop works.
    @Test(arguments: ["a sign-out", "an opt-out"])
    func aStopThatFailedKeepsTheQueueOnTheBooksAndIsAskedAgain(_ closing: String) {
        let rig = AnalyticsRig()
        rig.optIn()
        rig.analytics.track(gatedEvent)
        #expect(rig.defaults.array(forKey: Analytics.queueCoversKey) as? [String] != nil, "the queue is on the books")
        rig.sink.stopResult = false

        if closing == "an opt-out" {
            rig.analytics.setOptIn(false)
        } else {
            rig.signedIn.on = false
            rig.analytics.reevaluate()
        }
        #expect(rig.analytics.running == nil, "\(closing): nothing runs either way")
        let afterFirst = rig.sink.stops
        #expect(afterFirst >= 1)
        #expect(rig.defaults.array(forKey: Analytics.queueCoversKey) as? [String] != nil,
                "\(closing): the queue it couldn't delete is still recorded")

        rig.analytics.reevaluate()
        let afterSecond = rig.sink.stops
        #expect(afterSecond > afterFirst, "\(closing): the closed gate asks the sink to stop again")
        #expect(rig.defaults.array(forKey: Analytics.queueCoversKey) as? [String] != nil)

        rig.sink.stopResult = true
        rig.analytics.reevaluate()
        let afterThird = rig.sink.stops
        #expect(afterThird > afterSecond)
        #expect(rig.defaults.object(forKey: Analytics.queueCoversKey) == nil, "\(closing): dropped now")

        rig.analytics.reevaluate()
        #expect(rig.sink.stops == afterThird, "\(closing): nothing left to drop, nothing asked")
        #expect(rig.sink.queued.isEmpty)
    }
}
