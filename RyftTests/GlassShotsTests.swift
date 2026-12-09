import SwiftUI
import Testing
import UIKit
@testable import Ryft

#if DEBUG
/// Whole-page tab captures. Set GLASS_SHOTS_DIR, with an optional comma-separated GLASS_SHOTS_ONLY list.
/// GLASS_SHOTS_LANG labels the files. Set the simulator's language separately.
@MainActor
@Suite("Glass tab captures", .serialized)
struct GlassShotsTests {
    @Test(arguments: AppTab.allCases)
    func writeTab(_ tab: AppTab) async throws {
        let env = ProcessInfo.processInfo.environment
        guard let (dir, language) = Self.request(env) else { return }
        let name = tab == .strain ? "fitness" : tab.rawValue
        if let only = env["GLASS_SHOTS_ONLY"], !only.split(separator: ",").contains(Substring(name)) { return }
        let directory = URL(fileURLWithPath: dir, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        for enabled in [true, false] {
            let appearance = enabled ? "glass" : "flat"
            for (size, typeSize, category) in [("default", DynamicTypeSize.large, UIContentSizeCategory.large),
                                               ("ax3", .accessibility3, .accessibilityExtraLarge)] {
                let view = Self.page(tab)
                    .environment(\.glassEnabled, enabled)
                    .toggleStyle(.ryft)
                    .modifier(GlassShotsScrollEdges())
                try await HostedWindow.run(width: 390, height: 844, typeSize: typeSize, category: category, view) { window in
                    try await window.settle()
                    try await window.settle()
                    let image = try await PagedWindowShot.image(window)
                    let png = try #require(image.pngData())
                    try png.write(to: directory.appendingPathComponent("\(name)-\(appearance)-\(size)-\(language).png"))
                }
            }
        }
    }

    /// Where the shots go and their language label: `GLASS_SHOTS_DIR` (+ `GLASS_SHOTS_LANG`), or, for a session that
    /// can't set the test runner's environment, a `build/glass-shots/request` file in this checkout (git-ignored, so
    /// never on CI) whose content is the label; the shots go next to it.
    private static func request(_ env: [String: String]) -> (String, String)? {
        if let dir = env["GLASS_SHOTS_DIR"] { return (dir, env["GLASS_SHOTS_LANG"] ?? "en") }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let dir = root.appendingPathComponent("build/glass-shots")
        guard let label = try? String(contentsOf: dir.appendingPathComponent("request"), encoding: .utf8) else { return nil }
        let language = label.trimmingCharacters(in: .whitespacesAndNewlines)
        return (dir.path, language.isEmpty ? "en" : language)
    }

    @ViewBuilder private static func page(_ tab: AppTab) -> some View {
        let state = AppState.preview(flags: [.structureV2: tab != .profile, .todayMyDay: true])
        switch tab {
        case .today: TodayView().previewEnvironment(state)
        case .sleep: SleepView().previewEnvironment(state)
        case .strain: StrainView().previewEnvironment(state)
        case .nutrition:
            // Demo's Nutrition tab is unavailable. Use the tab layout's populated preview instead.
            nutritionDayPreview(hasEntries: true, targets: ["energy_kcal": 2_200, "protein": 120, "carbohydrates": 250, "fat": 70])
        case .insights: InsightsView().previewEnvironment(state)
        case .profile: ProfileView().previewEnvironment(state)
        }
    }
}

private struct GlassShotsScrollEdges: ViewModifier {
    func body(content: Content) -> some View {
        // A later page starts at the top edge of the viewport, where iOS 26 applies a scroll blur.
        if #available(iOS 26, *) {
            content.scrollEdgeEffectHidden(true, for: .all)
        } else {
            content
        }
    }
}
#endif
