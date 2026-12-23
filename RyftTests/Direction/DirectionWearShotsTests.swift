#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Where the shots go: `RYFT_WEEK_SHOTS_DIR`, or the checkout's `build/scratch/week/shots` when that folder exists (the same
/// rule as `DirectionPreviewShotsTests`). `build/` is git-ignored, so a CI checkout never has it and the suite is skipped there.
private let directionWearShotsFolder: URL? = {
    if let path = ProcessInfo.processInfo.environment["RYFT_WEEK_SHOTS_DIR"], !path.isEmpty {
        return URL(fileURLWithPath: path, isDirectory: true)
    }
    let scratch = DirectionSources.repo.appendingPathComponent("build/scratch/week/shots", isDirectory: true)
    var isDirectory: ObjCBool = false
    return FileManager.default.fileExists(atPath: scratch.path, isDirectory: &isDirectory) && isDirectory.boolValue ? scratch : nil
}()

/// Writes the device pages of the setup chapter as 3x PNGs for the comparison with Figma S14 (chooser), S15 (no watch), S16
/// (crash reports) and S22 (Apple Health instead), into `wear/` under the shots folder; without that folder it does nothing.
/// English and German: each page at 393 x 852 with that iPhone's safe area, then on a 375 x 667 screen and at accessibility 3,
/// drawn whole (`PagedWindowShot`). Each PNG has a text file beside it with the accessibility tree. At 393 x 852 and the
/// default text size nothing may scroll: that is the one thing this suite asserts.
@MainActor
@Suite("Direction wear shots", .serialized)
struct DirectionWearShotsTests {
    enum Page: String, CaseIterable, Sendable {
        case chooser, chooserOffered = "chooser-offered", alternative, noWatch = "no-watch", noWatchAll = "no-watch-all",
             crashReports = "crash-reports", direct, directChecking = "direct-checking"

        /// The pages drawn in the new chrome, which must fit the frame.
        var isStagePage: Bool { self != .direct && self != .directChecking }
    }

    struct Screen {
        let tag: String
        let size: CGSize
        let insets: UIEdgeInsets
        let typeSize: DynamicTypeSize
        let category: UIContentSizeCategory
        let fits: Bool

        static let frame = Screen(tag: "", size: CGSize(width: 393, height: 852), insets: UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0),
                                  typeSize: .large, category: .large, fits: true)
        static let small = Screen(tag: "small-", size: CGSize(width: 375, height: 667), insets: UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0),
                                  typeSize: .large, category: .large, fits: false)
        static let ax3 = Screen(tag: "ax3-", size: frame.size, insets: frame.insets, typeSize: .accessibility3,
                                category: .accessibilityExtraLarge, fits: false)
    }

    @Test(.enabled(if: directionWearShotsFolder != nil), arguments: ["en_US", "de_DE"], Page.allCases)
    func writes(language: String, page: Page) async throws {
        let folder = try #require(directionWearShotsFolder).appendingPathComponent("wear", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let locale = Locale(identifier: language)
        for screen in [Screen.frame, .small, .ax3] {
            let name = "\(language.prefix(2))-\(screen.tag)\(page.rawValue)"
            try await Self.write(name, page, locale: locale, screen: screen, to: folder)
        }
    }

    @ViewBuilder private static func view(_ page: Page) -> some View {
        switch page {
        case .chooser:
            DirectionWearGate(rows: DirectionWearRouting.rows(direct: []), back: {}, headingID: "direction.gate.heading") { _ in }
        case .chooserOffered:
            DirectionWearGate(rows: DirectionWearRouting.rows(direct: [.garmin, .suunto]), back: {}, headingID: "direction.gate.heading") { _ in }
        case .alternative:
            DirectionAppleHealthAlternativePage(proceed: {}, chooseOther: {}, back: {})
        case .noWatch:
            DirectionNoDevicePage(works: DirectionNoDeviceFeatures(strength: true, journal: true, sleep: true).rows, proceed: {},
                                  chooseOther: {}, back: {})
        case .noWatchAll:
            DirectionNoDevicePage(works: DirectionNoDeviceFeatures(strength: true, activities: true, journal: true, sleep: true, checkIn: true).rows,
                                  proceed: {}, chooseOther: {}, back: {})
        case .crashReports:
            DirectionCrashReportsGate(header: DirectionGateHeader(back: {}), choices: DirectionGateCopy.crashChoices { _ in },
                                      privacyNote: DirectionGateCopy.privacyNote)
        case .direct:
            DirectionDirectTrackerGate(choice: .garmin, signIn: {}, headingID: "direction.gate.heading", proceed: {}, back: {})
        case .directChecking:
            DirectionDirectTrackerGate(choice: .garmin, checking: true, headingID: "direction.gate.heading", proceed: {}, back: {})
        }
    }

    private static func write(_ name: String, _ page: Page, locale: Locale, screen: Screen, to folder: URL) async throws {
        let view = view(page)
            .environment(\.locale, locale)
            .environment(\.directionQuietMotion, true)
            .directionPresented()
        try await HostedWindow.run(width: screen.size.width, height: screen.size.height, typeSize: screen.typeSize,
                                   category: screen.category, deviceInsets: screen.insets, usesPreviewEnvironment: false, view) { window in
            window.window.overrideUserInterfaceStyle = .light
            try await window.settle()
            let scroll = try #require(window.pageScrollView(), "\(name): no page scroll view")
            let overflow = scroll.contentSize.height - scroll.bounds.height
            if screen.fits, page.isStagePage {
                #expect(overflow <= 0.5, "\(name) scrolls by \(overflow) pt at 393 x 852")
            }
            var lines = ["scroll overflow: \(overflow) pt", ""]
            lines += window.nodes().map { node in
                let frame = node.frame
                let box = "\(Int(frame.minX.rounded())),\(Int(frame.minY.rounded())) \(Int(frame.width.rounded()))x\(Int(frame.height.rounded()))"
                var flags: [String] = []
                if node.isSelected { flags.append("selected") }
                if !node.isEnabled { flags.append("disabled") }
                if node.traits.contains(.header) { flags.append("header") }
                if node.traits.contains(.button) { flags.append("button") }
                return [node.identifier ?? "-", node.label, node.value ?? "", flags.joined(separator: " "), box].joined(separator: " | ")
            }
            try lines.joined(separator: "\n").write(to: folder.appendingPathComponent(name + ".txt"), atomically: true, encoding: .utf8)
            let image = try await PagedWindowShot.image(window)
            try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"), options: .atomic)
        }
    }
}
#endif
