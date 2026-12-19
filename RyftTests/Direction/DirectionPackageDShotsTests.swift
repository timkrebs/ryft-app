#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionPackageDShotsTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"] != nil))
    func capturesLivePackageD() async throws {
        let environment = ProcessInfo.processInfo.environment
        let folder = try #require(environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"])
        let shots = Shots(folder: URL(fileURLWithPath: folder, isDirectory: true),
                          language: environment["RYFT_SHOT_LANG"] ?? "en")
        try FileManager.default.createDirectory(at: shots.folder, withIntermediateDirectories: true)

        let ageSource = HeldAgeSource()
        defer { ageSource.hold.release() }
        let rig = ShotRig(api: MockPlatformAPI(screens: ageSource))
        try await HostedWindow.run(width: 402, height: 874, usesPreviewEnvironment: false, rig.root(locale: shots.locale)) { window in
            try await tap("direction.tab.health", in: window)
            try await window.wait("Health starts the held Age read") { ageSource.hold.waiting > 0 }
            try await tap("direction.health.trends", in: window)
            try await window.wait("The Age skeleton is visible") { node("direction.loading.ryftAge", in: window) != nil }
            try await shots.write("144-2054", in: window)

            ageSource.hold.release()
            try await window.wait("The served Age replaces the skeleton") {
                rig.screens.insights.age.presentation?.answer.status == .ok && node("direction.age.hero", in: window) != nil
            }
            try await shots.write("134-1165", in: window)
        }

        rig.state.selectedTab = .today
        try await HostedWindow.run(width: 402, height: 874, usesPreviewEnvironment: false, rig.root(locale: shots.locale)) { window in
            try await tap("direction.tab.fuel", in: window)
            try await window.wait("Fuel shows Coming soon") {
                node("direction.tab.fuel", in: window)?.isSelected == true && node("direction.fuel.comingSoon", in: window) != nil
            }
            try await shots.write(shots.isGerman ? "148-1864" : "116-1024", in: window)

            try await tap("direction.tab.today", in: window)
            try await window.wait("Today is selected again") { node("direction.tab.today", in: window)?.isSelected == true }
            try await tap("direction.profile.avatar", in: window)
            try await tap("direction.profile.plus", in: window)
            try await window.wait("The Plus cover is visible") {
                window.presentedNodes()?.contains { $0.identifier == "direction.plus.comingSoon" } == true
            }
            try await shots.write("134-1505", in: window)
        }

        rig.state.showsProfile = false
        rig.state.selectedTab = .today
        let release = DirectionLiveWhatsNew(settings: rig.state.env.settings, build: "100", version: "1.0.0")
        let input = try #require(release.input())
        let today = rig.root(locale: shots.locale)
            .modifier(WhatsNewPresentation(input: input, locale: shots.locale))
            .environment(\.appEnvironment, rig.state.env)
        try await HostedWindow.run(width: 402, height: 874, usesPreviewEnvironment: false, today) { window in
            try await window.wait("What's new is presented over Today") {
                window.presentedNodes()?.contains { $0.identifier == "direction.whatsNew.continue" } == true
            }
            try await shots.write(shots.isGerman ? "157-2265" : "157-1948", in: window)
        }
    }

    private func tap(_ id: String, in window: HostedWindow) async throws {
        try await window.wait(id) { node(id, in: window)?.isEnabled == true }
        try #require(node(id, in: window)?.activate() == true)
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == id && !$0.frame.isEmpty }
    }

    private struct Shots {
        let folder: URL
        let language: String

        var locale: Locale { Locale(identifier: language) }
        var isGerman: Bool { locale.language.languageCode == .german }

        @MainActor
        func write(_ frame: String, in window: HostedWindow) async throws {
            try await window.waitForTransitions()
            try await window.settle()
            window.window.layoutIfNeeded()
            let renderer = UIGraphicsImageRenderer(bounds: window.window.bounds)
            let image = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
            let png = try #require(image.pngData())
            try png.write(to: folder.appendingPathComponent("\(frame)-\(language).png"), options: .atomic)
        }
    }

    private struct WhatsNewPresentation: ViewModifier {
        let input: DirectionWhatsNewInput
        let locale: Locale

        func body(content: Content) -> some View {
            GeometryReader { device in
                let inset: CGFloat = if #available(iOS 26, *) { DirectionQuickAddMetrics.floatingInset } else { 0 }
                let width = device.size.width
                let scale = width > 2 * inset ? (width - 2 * inset) / width : 1
                let height = (DirectionAnnouncementMetrics.sheetHeight - inset) / scale - device.safeAreaInsets.bottom
                content
                    .overlay { DirectionQuickAddMetrics.dim.ignoresSafeArea().allowsHitTesting(false) }
                    .sheet(isPresented: .constant(true)) {
                        DirectionWhatsNewSheet(input: input)
                            .presentationDetents([.height(height)])
                            .presentationDragIndicator(.hidden)
                            .presentationCornerRadius(DirectionQuickAddMetrics.corner)
                            .presentationBackground { Color.clear.directionEffect(.sheet, in: Rectangle()) }
                            .presentationBackgroundInteraction(.enabled)
                            .environment(\.directionSheetHitArea, ceil(DirectionHeight.hitArea / scale))
                            .environment(\.locale, locale)
                            .directionPresented()
                    }
            }
        }
    }

    @MainActor
    private struct ShotRig {
        let state: AppState
        let screens: ScreenModels
        let train: TrainCoordinator

        init(api: MockPlatformAPI) {
            let clock = TestClock(now: MockData.today)
            let store = TrainStore(inMemory: true)
            let env = AppEnvironment.test(api: api, clock: clock, flags: [.ageEnabled: true, .structureV2: true],
                                          persistence: store, demo: true)
            state = AppState(env: env)
            let sync = SyncService(env: env)
            let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock)
            train = TrainCoordinator(sync: TrainPreview.sync, library: TrainPreview.library, liveActivities: false)
            screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: store,
                                   library: TrainPreview.library, apiStatus: APIStatus(), train: train)
            screens.onboarding.reachedTabs()
            state.selectedTab = .today
            state.today = MockData.todayDetail
            state.history = MockData.history
            state.user = MockData.user
        }

        func root(locale: Locale) -> some View {
            let env = state.env
            return DirectionLiveTabs()
                .directionPresented()
                .environment(\.locale, locale)
                .environment(\.appEnvironment, env)
                .environment(screens)
                .environment(env.settings)
                .environment(env.auth)
                .environment(state)
                .environment(train)
                .environment(env.connectivityMonitor)
        }
    }

    private struct HeldAgeSource: RyftDataSource {
        let hold = RequestHold()
        private let screens = MockDataSource.shared

        func age() async throws -> RyftAge {
            await hold.wait()
            return MockRyftAge.ok
        }

        func me() async throws -> User { try await screens.me() }
        func patchMe(_ patch: UserPatch) async throws -> User { try await screens.patchMe(patch) }
        func days(from: Date, to: Date) async throws -> [DailyScore] { try await screens.days(from: from, to: to) }
        func day(_ date: Date) async throws -> DayDetail { try await screens.day(date) }
        func sleep(range: SleepRangeKind) async throws -> SleepRange { try await screens.sleep(range: range) }
        func workouts(from: Date, to: Date) async throws -> [Workout] { try await screens.workouts(from: from, to: to) }
        func workout(id: UUID) async throws -> WorkoutDetail { try await screens.workout(id: id) }
        func trends(metric: TrendMetric, range: TrendRange) async throws -> TrendSeries { try await screens.trends(metric: metric, range: range) }
        func insights() async throws -> [Insight] { try await screens.insights() }
        func recompute(from: Date, to: Date) async throws { try await screens.recompute(from: from, to: to) }
        func deleteMe() async throws -> AccountDeleted { try await screens.deleteMe() }
    }
}
#endif
