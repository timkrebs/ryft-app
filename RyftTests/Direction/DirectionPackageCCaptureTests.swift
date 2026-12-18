#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Device-size renders for states the live demo app cannot reach.
@MainActor
struct DirectionPackageCCaptureTests {
    enum Frame: String, CaseIterable {
        case train = "116-770"
        case trainLoad = "133-956"
        case muscleGroups = "133-1101"
        case selectActivity = "133-1278"
        case effort = "133-1415"
        case timed = "176-2118"
        case paused = "248-3035"
        case checkIn = "139-1318"
        case sleep = "139-1376"
        case checkedIn = "139-1468"
        case localSleep = "248-3119"
        case journal = "178-1985"
        case effects = "178-2064"
        case chooser = "248-3213"
        case earlier = "248-3343"
        case offline = "248-3428"
        case dayNotLoaded = "248-3509"
        case saveFailed = "248-3593"

        func key(language: String) -> String {
            self == .train && language == "de" ? "148-1774" : rawValue
        }

        @MainActor @ViewBuilder func view(locale: Locale) -> some View {
            let device = DirectionDeviceFixtures.device
            switch self {
            case .train, .checkedIn:
                let studio = DirectionScenarioStore(options: .init(scenario: self == .train ? .device : .noDeviceCheckedIn, start: .app))
                DirectionAppShell(content: studio.content(.fixture(locale: locale)), state: studio.shellState, sheet: .constant(nil),
                                  selection: .constant(self == .train ? .train : .today), actions: studio.shellActions())
                    .directionPresented()
            case .trainLoad:
                DirectionTrainLoad(data: device.loadData).directionPresented()
            case .muscleGroups:
                DirectionMuscleGroups(data: device.muscleData).directionPresented()
            case .selectActivity:
                DirectionSelectActivity(data: device.activityData, effort: device.effortData(locale: locale),
                                        query: DirectionStateFixtures.data.searchQuery).directionPresented()
            case .effort:
                DirectionEffort(data: device.effortData(locale: locale)).directionPresented()
            case .timed, .paused:
                DirectionWorkoutFixtures.screen(timed: true, paused: self == .paused, locale: locale)
            case .checkIn:
                DirectionMorningCheckIn(ratings: DirectionNoDeviceFixtures.data.ratings, entry: .constant(DirectionNoDeviceFixtures.entry))
                    .directionPresented()
            case .sleep, .localSleep:
                DirectionAddSleep(entry: .constant(DirectionNoDeviceFixtures.entry), onDevice: self == .localSleep).directionPresented()
            case .journal, .chooser, .earlier:
                DirectionJournalFixtures.entry(chooser: self == .chooser, earlier: self == .earlier, locale: locale)
            case .effects:
                DirectionJournalFixtures.effectsPage(locale: locale)
            case .offline:
                DirectionJournalFixtures.entry(notice: "journal_save_offline", offline: true, locale: locale)
            case .dayNotLoaded:
                DirectionJournalFixtures.entry(notice: "journal_day_offline", offline: true, missing: true, retry: {}, locale: locale)
            case .saveFailed:
                DirectionJournalFixtures.entry(notice: "journal_save_failed", retry: {}, locale: locale)
            }
        }
    }

    /// Opt-in: the env pair, or a local marker file `build/captures/r5/enabled` in this checkout (never on CI).
    nonisolated private static let localFolder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("build/captures/r5", isDirectory: true)
    nonisolated private static let enabled = ProcessInfo.processInfo.environment["RYFT_DIRECTION_C_SHOTS"] == "1"
        || FileManager.default.fileExists(atPath: localFolder.appendingPathComponent("enabled").path)

    @Test(.enabled(if: enabled), arguments: Frame.allCases, ["en", "de"])
    func capture(_ frame: Frame, language: String) async throws {
        let path = ProcessInfo.processInfo.environment["RYFT_DIRECTION_C_SHOTS_DIR"] ?? Self.localFolder.path
        try #require(path.hasPrefix("/"), "The capture path must be absolute")
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let locale = Locale(identifier: language == "de" ? "de_DE" : "en_US")
        let content = frame.view(locale: locale).environment(\.locale, locale)
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        try await HostedWindow.run(width: 393, height: 852, deviceInsets: insets, content) { window in
            try await window.waitForTransitions()
            try await window.settle()
            window.window.layoutIfNeeded()
            let bounds = window.window.bounds
            let actual = window.host.view.safeAreaInsets
            try #require(abs(actual.top - insets.top) < 1 && abs(actual.bottom - insets.bottom) < 1,
                         "The hosted window needs the iPhone 16 Pro's safe area")
            let format = UIGraphicsImageRendererFormat()
            format.scale = 3
            format.opaque = true
            let renderer = UIGraphicsImageRenderer(bounds: bounds, format: format)
            let shot = renderer.image { _ in window.window.drawHierarchy(in: bounds, afterScreenUpdates: true) }
            let png = try #require(shot.pngData())
            try png.write(to: folder.appendingPathComponent("\(frame.key(language: language))-\(language).png"), options: .atomic)
        }
    }
}
#endif
