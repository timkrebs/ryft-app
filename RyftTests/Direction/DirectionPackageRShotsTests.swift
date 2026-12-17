#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Captures the live Package R screens for comparison with Figma when DIRECTION_R_SHOTS_DIR is set.
@MainActor
@Suite("Direction Package R Figma shots", .serialized)
struct DirectionPackageRShotsTests {
    enum Screen: String, CaseIterable, Sendable {
        case goalK1 = "goal-k1"
        case goalLegacy = "goal-legacy"
        case profileGoalK1 = "profile-goal-k1"
        case todayFocusGoal = "today-focus-goal"
        case todayFocusNoGoal = "today-focus-nogoal"
        case recoveryDrivers = "recovery-drivers"
        case recoveryLegacy = "recovery-legacy"
        case connectedPartial = "connected-partial"
        case connectedComplete = "connected-complete"
        case connectedReceipts = "connected-receipts"
    }

    @Test(arguments: Screen.allCases)
    func writeScreen(_ screen: Screen) async throws {
        guard let path = ProcessInfo.processInfo.environment["DIRECTION_R_SHOTS_DIR"], !path.isEmpty else { return }
        let directory = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let calendar = DirectionPackageRFixtures.calendar
        let sizes: [(String, DynamicTypeSize, UIContentSizeCategory)] = [
            ("default", .large, .large),
            ("ax3", .accessibility3, .accessibilityExtraLarge),
        ]
        for language in ["en_US", "de_DE"] {
            let locale = Locale(identifier: language)
            for (size, typeSize, category) in sizes {
                let view = try await Self.view(screen, locale: locale)
                    .environment(\.locale, locale)
                    .environment(\.calendar, calendar)
                    .environment(\.timeZone, calendar.timeZone)
                    .directionPresented()
                try await HostedWindow.run(width: 390, height: 844, bottomInset: 34, typeSize: typeSize, category: category, view) { window in
                    window.window.overrideUserInterfaceStyle = .light
                    if screen == .recoveryDrivers || screen == .recoveryLegacy { try await Self.openRecovery(in: window) }
                    try await window.settle()
                    let image = try await PagedWindowShot.image(window)
                    try #require(image.scale == 3 && image.size.width == 390)
                    let file = directory.appendingPathComponent("\(screen.rawValue)-\(language)-\(size).png")
                    try #require(image.pngData()).write(to: file)
                }
            }
        }
    }

    private static func view(_ screen: Screen, locale: Locale) async throws -> AnyView {
        switch screen {
        case .todayFocusGoal, .todayFocusNoGoal, .recoveryDrivers, .recoveryLegacy:
            return AnyView(measurementShell(screen, locale: locale))
        case .goalK1, .goalLegacy:
            let rig = Self.rig()
            var user = MockData.user
            user.servesGoalDetail = screen == .goalK1
            if user.servesGoalDetail {
                user.goal = .performance
                user.goalDetail = "event"
                user.focusMetrics = ["hrv", "rhr", "sleep"]
            }
            rig.state.user = user
            return AnyView(milestone(.goal, in: rig))
        case .profileGoalK1:
            let rig = Self.rig()
            var user = MockData.user
            user.servesGoalDetail = true
            user.goal = .health
            user.goalDetail = "sleep_recovery"
            user.focusMetrics = ["sleep", "hrv"]
            rig.state.user = user
            return AnyView(DirectionProfilePage(.goal, profile: rig.input()))
        case .connectedPartial, .connectedComplete, .connectedReceipts:
            let rig = Self.rig()
            let date = rig.clock.now()
            let counts = DirectionPackageRFixtures.importCounts
            let coverage: ImportCoverage? = if screen == .connectedReceipts {
                nil
            } else {
                ImportCoverage(from: "2026-11-20", to: "2026-12-12", sleepNights: counts.sleepNights, workouts: counts.workouts,
                               heartRateDays: counts.heartRateDays, complete: screen == .connectedComplete)
            }
            let latest = [
                SourceKind.sleep.rawValue: date,
                SourceKind.workout.rawValue: date.addingTimeInterval(-86_400),
                SourceKind.hr.rawValue: date,
            ]
            let status = DirectionPackageRPresentationTests.connectionStatus(on: date, latest: latest, coverage: coverage)
            rig.api.syncStatusOverride = status
            await rig.ready()
            try #require(rig.screens.onboarding.syncStatus == status)
            return AnyView(milestone(.connected, in: rig))
        }
    }

    private static func rig() -> DirectionProfileTestRig {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        rig.clock.set(DirectionPackageRFixtures.day.addingTimeInterval(12 * 60 * 60))
        return rig
    }

    private static func milestone(_ milestone: OnboardingCoordinator.DirectionMilestone, in rig: DirectionProfileTestRig) -> some View {
        let env = rig.env
        let owner = AccountBinding(env)
        return DirectionLiveMilestone(milestone: milestone, model: rig.screens.onboarding) { owner.isCurrent(in: env) }
            .environment(\.appEnvironment, env)
    }

    private static func measurementShell(_ screen: Screen, locale: Locale) -> some View {
        let device = DirectionDeviceFixtures.device
        let today = DirectionPackageRFixtures.today(basedOnGoals: screen == .todayFocusGoal, locale: locale)
        let recovery = DirectionPackageRFixtures.recovery(withDrivers: screen == .recoveryDrivers, locale: locale)
        let pages = DirectionDayPages(today: today, recovery: recovery, sleep: device.sleepData)
        let measurements = DirectionMeasurements(hasTracker: true, day: pages, health: device.healthData, showsEffort: false, effort: nil)
        let read = DirectionUnwiredContent(day: today.day, calendar: DirectionPackageRFixtures.calendar, staleSince: nil, requestID: nil)
        let state = DirectionShellState(screen: .device, loading: .none, busySecondsRemaining: 0, showsAnnouncement: false,
                                        showsWhatsNew: false, generation: 0, comingSoon: [.fuel, .nutrition, .plus, .ryftAge, .garmin])
        return DirectionAppShell(unwired: read, state: state, sheet: .constant(nil), selection: .constant(.today),
                                 profile: .constant(false), actions: DirectionShellActions(), measurements: measurements)
    }

    private static func openRecovery(in window: HostedWindow) async throws {
        let tile = "direction.today.recovery"
        try await window.wait("Today's Recovery tile") { window.nodes().contains { $0.identifier == tile } }
        let node = try #require(window.nodes().first { $0.identifier == tile })
        try #require(node.activate())
        try await window.wait("Recovery detail") { window.nodes().contains { $0.identifier == "direction.detail.recoveryDetail" } }
    }
}
#endif
