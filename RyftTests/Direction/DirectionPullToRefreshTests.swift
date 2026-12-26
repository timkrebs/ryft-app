#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
struct DirectionPullToRefreshTests {
    @Test func pullWaitsForReleaseAndSkipsTheWaitWhenAlreadyUp() async {
        let gate = DirectionPullGate()
        gate.update(.interacting)
        var released = false
        let lift = Task { @MainActor in
            released = true
            gate.update(.decelerating)
        }
        await gate.waitForRelease()
        #expect(released)
        await lift.value
        await gate.waitForRelease()
    }

    @Test func cancellationUnblocksAPullDuringTheDrag() async {
        let gate = DirectionPullGate()
        gate.update(.interacting)
        let (entered, signal) = AsyncStream<Void>.makeStream()
        let pull = Task {
            signal.finish()
            await gate.waitForRelease()
            return Task.isCancelled
        }
        for await _ in entered {}
        pull.cancel()
        #expect(await pull.value)
    }

    @Test func pullStrokeTracksOneReferenceAndClears() async throws {
        let progress = DirectionPullProgress()
        let stroke = DirectionPullStroke()
            .environment(\.directionPullProgress, progress)
            .frame(width: 100)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DirectionColor.pure)
            .ignoresSafeArea()
        try await HostedWindow.run(width: 300, height: 300, stroke) { window in
            @MainActor func painted(_ x: CGFloat) throws -> Bool {
                let rgb = try #require(window.pixel(at: CGPoint(x: x, y: 150)))
                return rgb.g > rgb.r + 0.25 && rgb.g > rgb.b
            }
            for (fraction, leading, trailing) in [(0.0, false, false), (0.5, true, false), (1.0, true, true), (0.0, false, false)] {
                progress.fraction = fraction
                try await window.settle()
                #expect(try painted(125) == leading)
                #expect(try painted(175) == trailing)
            }
        }
    }

    @Test func fuelPullAndTitleRefreshUseTheSameLiveTarget() async throws {
        #expect(DirectionAppShell.refreshTarget(.fuel, fuelAvailable: false) == nil)
        let target = try #require(DirectionAppShell.refreshTarget(.fuel, fuelAvailable: true))
        let recorder = Recorder()
        let page = DirectionFuelHome(data: .orchardPreview, actions: FuelHomeActions())
            .directionTabScroll(refresh: target)
            .environment(\.directionRefresh, { page, source, started in
                #expect(page == .fuel)
                recorder.sources.append(source)
                started()
            })
            .environment(\.locale, Locale(identifier: "en"))
            .directionPresented()
        try await HostedWindow.run(width: 375, height: 840, page) { window in
            try await window.wait("Fuel refresh control") { window.pageScrollView()?.refreshControl != nil }
            let control = try #require(window.pageScrollView()?.refreshControl)
            control.sendActions(for: .valueChanged)
            try await window.wait("Fuel pulled") { recorder.sources == [.pull] && !control.isRefreshing }
            let header = try #require(window.nodes().first { $0.traits.contains(.header) && $0.actionNames.contains("Refresh") })
            #expect(header.perform(action: "Refresh"))
            try await window.wait("Fuel refreshed from title") { recorder.sources == [.pull, .accessibility] }
        }
    }

    @Test func todayInstallsTheSystemRefreshControl() async throws {
        try await HostedWindow.run(width: 393, height: 852, Page()) { window in
            try await window.wait("Today scroll view") { window.pageScrollView() != nil }
            let scroll = try #require(window.pageScrollView())
            #expect(scroll.refreshControl != nil)
        }
    }

    @Test func oneHapticPerAdmittedPullAndNoneBeforeAdmission() async throws {
        let recorder = Recorder()
        defer { recorder.hold.release() }
        try await HostedWindow.run(width: 393, height: 852, Page(recorder: recorder)) { window in
            try await window.wait("system refresh control") { window.pageScrollView()?.refreshControl != nil }
            let control = try #require(window.pageScrollView()?.refreshControl)
            control.sendActions(for: .valueChanged)
            try await window.wait("first pull") { recorder.hold.waiting == 1 }
            #expect(recorder.haptics.isEmpty)
            #expect(recorder.sources == [.pull])

            control.sendActions(for: .valueChanged)
            try await window.settle()
            #expect(recorder.sources == [.pull])
            #expect(recorder.haptics.isEmpty)

            recorder.hold.release()
            try await window.wait("first refresh finishes") { recorder.finished == 1 && !control.isRefreshing }
            #expect(recorder.haptics == [1])
            control.sendActions(for: .valueChanged)
            try await window.wait("second pull") { recorder.finished == 2 }
            #expect(recorder.sources == [.pull, .pull])
            #expect(recorder.haptics == [1, 2])
            recorder.admit = false
            try await window.wait("second refresh ends") { !control.isRefreshing }
            control.sendActions(for: .valueChanged)
            try await window.wait("rejected pull") { recorder.finished == 3 }
            #expect(recorder.haptics == [1, 2])
        }
    }

    @Test func voiceOverRefreshHasNoHaptic() async throws {
        let recorder = Recorder()
        defer { recorder.hold.release() }
        try await HostedWindow.run(width: 393, height: 852, Page(recorder: recorder)) { window in
            try await window.wait("Refresh on title") { window.nodes().contains { $0.actionNames.contains("Refresh") } }
            let title = try #require(window.nodes().first { $0.traits.contains(.header) && $0.actionNames.contains("Refresh") })
            #expect(title.perform(action: "Refresh"))
            try await window.wait("VoiceOver refresh") { recorder.hold.waiting == 1 }
            #expect(recorder.sources == [.accessibility])
            recorder.hold.release()
            try await window.wait("VoiceOver refresh finishes") { recorder.finished == 1 }
            #expect(recorder.haptics.isEmpty)
        }
    }

    @Test func offlineChipAndCardBracketTheStationaryTitle() async throws {
        let recorder = Recorder()
        try await HostedWindow.run(width: 393, height: 852, Page(recorder: recorder).environment(\.scenePhase, .active)) { window in
            @MainActor func title() -> CGRect? { window.nodes().first { $0.traits.contains(.header) }?.frame }
            @MainActor func banner() -> CGRect? { window.nodes().first { $0.identifier == DirectionCatchUpBanner.identifier }?.frame }
            try await window.wait("Today title") { title() != nil }
            let original = try #require(title())
            #expect(banner() == nil)
            recorder.line = .offline(lastSynced: nil)
            try await window.wait("offline banner") { banner() != nil }
            try await window.settle()
            #expect(title() == original)
            let frame = try #require(banner())
            #expect(frame.maxY <= original.minY)
            try await window.wait("offline card below Today") {
                window.nodes().contains { $0.identifier == "direction.sync.close" && $0.frame.minY >= original.maxY }
            }
            recorder.line = nil
            try await window.wait("banner removed") { banner() == nil }
            try await window.settle()
            #expect(title() == original)
        }
    }

    @MainActor
    @Observable
    fileprivate final class Recorder {
        let hold = RequestHold()
        var line: DirectionSyncLine?
        var haptics: [Int] = []
        var sources: [DirectionRefreshSource] = []
        var admit = true
        var finished = 0
    }

    private struct Page: View {
        var recorder = Recorder()

        var body: some View {
            let day = DirectionDeviceFixtures.device.day
            DirectionTabPage(.today, day: day) {
                Text("recovery", tableName: "Direction")
            }
            .directionTabScroll(refresh: .today)
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: recorder.line, now: { day }))
            .environment(\.directionRefreshHapticProbe, { recorder.haptics.append($0) })
            .environment(\.directionRefresh, { target, source, started in
                #expect(target == .today)
                recorder.sources.append(source)
                await recorder.hold.wait()
                if recorder.admit { started() }
                recorder.finished += 1
            })
            .environment(\.locale, Locale(identifier: "en"))
            .environment(\.timeZone, .gmt)
            .presentedRoot()
        }
    }
}
#endif
