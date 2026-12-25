#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionTodayTrainLoadTests {
    @Test(arguments: [true, false])
    func strainUsesOneTrainReadAcrossBothEntryPoints(sessionsEnabled: Bool) async throws {
        let rig = makeRig(sessions: sessionsEnabled, online: true)
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await window.wait("Today is visible") { node("direction.today.strain", in: window) != nil }
            try await window.settle()
            #expect(rig.api.count("sessions") == 0)
            let history = rig.api.count("days")
            try await openLoad(in: window)
            let expected = sessionsEnabled ? 1 : 0
            try await window.wait("the Train read runs from Today") {
                rig.api.count("days") > history && rig.api.count("sessions") >= expected
            }
            try await window.settle()
            #expect(rig.state.selectedTab == .today)
            #expect(rig.api.count("days") == history + 1)
            #expect(rig.api.count("sessions") == expected)
            #expect(rig.api.count("activities") == 0)

            // Switching directly to Train leaves the same read mounted. Its dock sample
            // and the retained Today destination must not start another sessions request.
            rig.state.selectedTab = .strain
            try await window.wait("Train is selected") { node("direction.tab.train", in: window)?.isSelected == true }
            try await window.settle()
            #expect(rig.api.count("sessions") == expected)
            #expect(rig.api.count("days") == history + 1)
        }
    }

    @Test(arguments: [true, false])
    func reconnectOnlyReadsWhileLoadIsStillOpen(pop: Bool) async throws {
        let rig = makeRig(sessions: true, online: false)
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await openLoad(in: window)
            try await window.settle()
            #expect(rig.api.count("sessions") == 0)
            if pop {
                let back = try #require(node("direction.load.back", in: window))
                try #require(back.activate())
                try await window.wait("back on Today") { node("direction.today.strain", in: window) != nil }
                try await window.waitForTransitions()
            }
            rig.env.connectivityMonitor.update(true)
            if !pop {
                try await window.wait("open detail catches up") { rig.api.count("sessions") == 1 }
            }
            try await window.settle()
            #expect(rig.api.count("sessions") == (pop ? 0 : 1))
        }
    }

    private func makeRig(sessions: Bool, online: Bool) -> DirectionLiveHostedTests.Rig {
        let rig = DirectionLiveHostedTests.Rig(extraFlags: [.trainEnabled: sessions, .todayMyDay: false], online: online, isolatedTrain: true)
        rig.env.settings.devAPIURLOverride = "https://api.example.test"
        _ = DirectionLiveMeasurementTests.seedDay(rig.state)
        return rig
    }

    private func openLoad(in window: HostedWindow) async throws {
        try await window.wait("Today Strain card") { node("direction.today.strain", in: window) != nil }
        let card = try #require(node("direction.today.strain", in: window))
        try #require(card.activate())
        try await window.wait("Today strain with measurements") { node("direction.strain.detail", in: window) != nil }
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == id }
    }
}
#endif
