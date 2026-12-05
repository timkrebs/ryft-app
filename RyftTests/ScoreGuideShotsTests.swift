import SwiftUI
import Testing
import UIKit
@testable import Ryft

private let scoreGuideShotsDir = ProcessInfo.processInfo.environment["SCORE_GUIDE_SHOTS_DIR"]

@MainActor
@Suite("Score guide shots", .serialized, .enabled(if: scoreGuideShotsDir != nil))
struct ScoreGuideShotsTests {
    enum Screen: String, CaseIterable, Sendable {
        case guideTop = "guide-top"
        case guideReadiness = "guide-readiness"
        case guideRecovery = "guide-recovery"
        case guideSleep = "guide-sleep"
        case guideStrain = "guide-strain"
        case guideStrainNoScore = "guide-strain-no-score"
        case todayTiles = "today-tiles"
        case orbitLabel = "orbit-label"
        case pendingLabel = "pending-label"
    }

    enum TextSize: String, CaseIterable, Sendable {
        case standard = "default"
        case ax3

        var dynamicType: DynamicTypeSize { self == .ax3 ? .accessibility3 : .large }
        var category: UIContentSizeCategory { self == .ax3 ? .accessibilityExtraLarge : .large }
    }

    @Test("Render and write", arguments: Screen.allCases, TextSize.allCases)
    func rendersAndWrites(_ screen: Screen, _ size: TextSize) async throws {
        let directory = URL(fileURLWithPath: try #require(scoreGuideShotsDir), isDirectory: true)
        let scene = try #require(await windowScene())
        let frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        let root = screenView(screen)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Theme.background.ignoresSafeArea())
            .preferredColorScheme(.dark)
            .environment(\.dynamicTypeSize, size.dynamicType)
        let host = UIHostingController(rootView: root)
        host.traitOverrides.preferredContentSizeCategory = size.category

        // Render in a window so the guide scrolls to the opening card before the capture.
        let window = UIWindow(windowScene: scene)
        window.frame = frame
        window.windowLevel = .alert + 1
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = host
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        try await Task.sleep(for: .seconds(0.6))

        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let image = UIGraphicsImageRenderer(bounds: frame, format: format).image { _ in
            window.drawHierarchy(in: frame, afterScreenUpdates: true)
        }
        let png = try #require(image.pngData())
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try png.write(to: directory.appendingPathComponent("\(screen.rawValue)-\(size.rawValue).png"), options: .atomic)
    }

    private func windowScene() async -> UIWindowScene? {
        for _ in 0..<50 {
            if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
                return scene
            }
            try? await Task.sleep(for: .seconds(0.05))
        }
        return nil
    }

    @ViewBuilder
    private func screenView(_ screen: Screen) -> some View {
        switch screen {
        case .guideTop:
            NavigationStack {
                RecoveryScoreGuide(content: board().scoreGuide, opening: nil)
            }
        case .guideReadiness:
            NavigationStack {
                RecoveryScoreGuide(content: board().scoreGuide, opening: .readiness)
            }
        case .guideRecovery:
            NavigationStack {
                RecoveryScoreGuide(content: board(.blockedHRV).scoreGuide, opening: .recovery)
            }
        case .guideSleep:
            NavigationStack {
                RecoveryScoreGuide(content: board().scoreGuide, opening: .sleep)
            }
        case .guideStrain:
            NavigationStack {
                RecoveryScoreGuide(content: board().scoreGuide, opening: .strain)
            }
        case .guideStrainNoScore:
            NavigationStack {
                RecoveryScoreGuide(content: ScoreGuideContent(score: nil), opening: .strain)
            }
        case .todayTiles:
            TodayTiles(content: TodayTilesContent(board()), open: { _ in }, explain: { _ in })
                .padding(Theme.Metrics.screenPadding)
        case .orbitLabel:
            let day = board()
            VStack(spacing: 0) {
                OrbitGauge(mode: day.orbit, size: .hero, showsCaption: false)
                TodayOrbitLabelRow(label: day.readinessLabel, delta: day.readinessDelta) {}
            }
            .padding(Theme.Metrics.screenPadding)
        case .pendingLabel:
            let day = board(.pending)
            VStack(spacing: 0) {
                OrbitGauge(mode: day.orbit, size: .hero, showsCaption: false)
                TodayPendingTitleLine(title: day.pendingTitle) {}
                    .padding(.top, TodayLayout.gaugeToLabel)
            }
            .padding(Theme.Metrics.screenPadding)
        }
    }

    private func board(_ scenario: TodayScenario? = nil) -> TodayContent {
        let state = AppState.preview(scenario: scenario)
        let sync = SyncService.ungated(env: state.env)
        let steps = LiveSyncSteps(state: state, sync: sync)
        let coordinator = SyncCoordinator(steps: steps, clock: state.env.clock)
        return TodayViewModel(state: state, sync: sync, coordinator: coordinator, apiStatus: APIStatus()).content
    }
}
