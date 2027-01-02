#if DEBUG
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Review #256: a system pull feeds the banner presenter its "Updating" again (only the pulled page's banner leaves it
/// out), so VoiceOver hears the refresh and, when it brought new numbers, that it finished, as before #256.
@MainActor
struct DirectionLivePullAnnouncementTests {
    @Test(arguments: [false, true])
    func systemPullOnTodayIsAnnouncedAndItsEndToo(visitedHealth: Bool) async throws {
        let rig = DirectionLiveHostedTests.Rig()
        rig.env.settings.devAPIURLOverride = "https://api.example.test"
        _ = DirectionLiveMeasurementTests.seedDay(rig.state)
        rig.env.settings.lastSync = rig.clock.now()
        // A routine sync, not the first import (its catch-up banner would win over "Updating").
        var engine = SyncEngineState()
        engine.backfillDone = true
        engine.save(account: try #require(rig.env.auth.accountID), defaults: rig.env.defaults)
        rig.screens.sync.accountChanged()
        let spoken = Spoken()
        let hold = RequestHold()
        defer { hold.release() }
        let tabs = DirectionLiveTabs().directionPresented()
            .environment(\.locale, Locale(identifier: "en_US"))
            .environment(\.timeZone, .gmt)
            .environment(\.directionSyncAnnouncementProbe) { spoken.lines.append($0) }
        try await rig.withWindow(tabs) { window in
            try await window.wait("Today with its measurements") {
                window.nodes().contains { $0.identifier == "direction.today.recovery" } && window.pageScrollView()?.refreshControl != nil
            }
            // Visit a second tab before checking its retained banner. Unvisited tabs have no view yet.
            if visitedHealth {
                rig.state.selectedTab = .insights
                try await window.wait("Health selected") {
                    let nodes = window.nodes(exposedOnly: true)
                    return nodes.contains { $0.identifier == "direction.tab.health" && $0.isSelected }
                        && nodes.contains { $0.identifier == "direction.health.breathe" }
                }
                rig.state.selectedTab = .today
                try await window.wait("Today selected again") {
                    window.nodes().contains { $0.identifier == "direction.tab.today" && $0.isSelected }
                }
            }
            try await window.settle()
            spoken.lines = []
            rig.api.beforeDayAnswer = { await hold.wait() }
            let control = try #require(window.pageScrollView()?.refreshControl)
            control.sendActions(for: .valueChanged)
            try await window.wait("the pull's read is in flight") { hold.waiting >= 1 }
            // The presenter shows a state after 0.4 s on the app's clock.
            try await settlePresenter(rig, window)
            #expect(spoken.lines.count == 1 && spoken.lines.first?.hasPrefix("Updating") == true, "spoken: \(spoken.lines)")
            // Today's page leaves "Updating" to the spinner (one indicator); the tabs kept alive behind it keep theirs.
            let page = try #require(window.pageScrollView())
            #expect(window.nodes(in: page).contains { $0.identifier == "direction.today.recovery" })
            #expect(!window.nodes(in: page).contains { $0.identifier == DirectionCatchUpBanner.identifier })
            let retained = window.nodes().contains { $0.identifier == DirectionCatchUpBanner.identifier && $0.label.hasPrefix("Updating") }
            #expect(retained == visitedHealth)
            #expect(!window.nodes(exposedOnly: true).contains { $0.identifier == DirectionCatchUpBanner.identifier })
            rig.api.beforeDayAnswer = nil
            hold.release()
            // The read lands, the line turns "Synced", and the presenter holds "Updating" for its minimum first.
            try await settlePresenter(rig, window)
            #expect(spoken.lines.count == 2 && spoken.lines.last?.hasPrefix("Synced") == true, "spoken: \(spoken.lines)")
        }
    }

    @Test func aDelayedScoreCanBeCheckedFromTheOpenTodayTab() async throws {
        let rig = DirectionLiveHostedTests.Rig()
        rig.env.settings.devAPIURLOverride = "https://api.example.test"
        _ = DirectionLiveMeasurementTests.seedDay(rig.state)
        let now = rig.clock.now()
        let day = DayFormat.string(from: now)
        let last = now.addingTimeInterval(-240)
        rig.env.settings.lastSync = last
        var engine = SyncEngineState()
        engine.backfillDone = true
        engine.save(account: try #require(rig.env.auth.accountID), defaults: rig.env.defaults)
        rig.screens.sync.accountChanged()
        let pending = SyncStatus(gate: nil, lastSyncAt: last, lastSyncDevice: nil, latest: [:],
                                 today: TodayState(day: day, state: .pending, scoredAt: nil, modelVersion: "test"),
                                 pendingDays: [day], expectedWithinSec: 20, resyncRequestedAt: nil,
                                 freshness: .scoresPending, scoresPendingSince: last)
        rig.state.syncStatus = pending
        rig.api.syncStatusOverride = pending
        let tabs = DirectionLiveTabs().directionPresented().environment(\.locale, Locale(identifier: "de_DE"))
        try await rig.withWindow(tabs) { window in
            // This screen opens on a settled pending status, without a delayed transition.
            try await window.wait("Pending sync header") {
                window.nodes(exposedOnly: true).contains { $0.identifier == DirectionCatchUpBanner.identifier }
            }
            let chip = try #require(window.nodes(exposedOnly: true).first { $0.identifier == DirectionCatchUpBanner.identifier })
            try #require(chip.activate())
            try await window.wait("Check status") {
                window.nodes(exposedOnly: true).contains { $0.identifier == "direction.sync.checkScores" }
            }
            try await window.settle()
            let folder = DirectionSources.repo.appendingPathComponent("build/ScoreReview")
            if FileManager.default.fileExists(atPath: folder.path) {
                let capture = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                try #require(capture.pngData()).write(to: folder.appendingPathComponent("today.png"))
            }
            rig.api.syncStatusOverride = SyncStatus(gate: nil, lastSyncAt: last, lastSyncDevice: nil, latest: [:],
                                                    today: TodayState(day: day, state: .scored, scoredAt: now, modelVersion: "test"),
                                                    pendingDays: [], expectedWithinSec: 20, resyncRequestedAt: nil, freshness: .current)
            let reads = rig.api.count("syncStatus")
            let button = try #require(window.nodes(exposedOnly: true).first { $0.identifier == "direction.sync.checkScores" })
            try #require(button.activate())
            try await window.wait("Current scores reloaded") { rig.screens.homeSync.actualState == .upToDate }
            // The read can briefly present awaitingReload before the verified day reaches the header.
            // Advance the virtual clock through both presentation delays, stopping as soon as the chip settles.
            for _ in 0 ..< 2 {
                try await window.settle()
                if window.nodes(exposedOnly: true).contains(where: { $0.identifier == "direction.sync.current" }) { break }
                try await settlePresenter(rig, window)
            }
            try await window.wait("Scores confirmed") {
                window.nodes(exposedOnly: true).contains { $0.identifier == "direction.sync.current" }
            }
            #expect(rig.api.count("syncStatus") == reads + 1 && rig.api.count("sync") == 0)
            #expect(rig.state.selectedTab == .today)
        }
    }

    /// Lets the banner presenter's pending settle (0.4 s) or minimum (0.6 s) pass on the rig's clock, once its sleep is
    /// registered, so the next state is drawn and announced.
    private func settlePresenter(_ rig: DirectionLiveHostedTests.Rig, _ window: HostedWindow) async throws {
        let limit = rig.clock.now().addingTimeInterval(1)
        try await window.wait("the presenter waits for its next change") {
            rig.clock.pendingDeadlines.contains { $0 <= limit }
        }
        rig.clock.advance(by: .seconds(1))
        try await window.settle()
    }

    @MainActor
    private final class Spoken {
        var lines: [String] = []
    }
}
#endif
