#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Where the shots go: `RYFT_WEEK_SHOTS_DIR`, or the checkout's `build/scratch/week/shots` when that folder exists. `build/` is
/// git-ignored, so a CI checkout never has it and the suite is skipped there. At file scope: the suite's own trait can't name
/// a member of the suite.
private let directionAboutYouShotsFolder: URL? = {
    if let path = ProcessInfo.processInfo.environment["RYFT_WEEK_SHOTS_DIR"], !path.isEmpty {
        return URL(fileURLWithPath: path, isDirectory: true)
    }
    let scratch = DirectionSources.repo.appendingPathComponent("build/scratch/week/shots", isDirectory: true)
    var isDirectory: ObjCBool = false
    return FileManager.default.fileExists(atPath: scratch.path, isDirectory: &isDirectory) && isDirectory.boolValue ? scratch : nil
}()

/// Writes the About you pages after sign-in as 3x PNGs for the comparison with Figma S01 to S13, when there is a folder for
/// them (`mkdir -p build/scratch/week/shots`, then `-only-testing:RyftTests/DirectionAboutYouShotsTests`); otherwise it does
/// nothing. English and German:
/// - `pages`: every page empty and answered, and the weight page with an error and while it saves, at 393 x 852;
/// - `small` and `ax3`: the four pages on a 375 x 667 screen and at accessibility 3, drawn whole (`PagedWindowShot`).
/// Each PNG has a text file beside it with the accessibility tree. At 393 x 852 and the default text size nothing may
/// scroll: that is what this suite asserts.
@MainActor
@Suite("Direction About you shots", .serialized)
struct DirectionAboutYouShotsTests {
    typealias Screen = DirectionPreviewShotsTests.Screen

    enum Batch: String, CaseIterable, Sendable {
        case pages, small, ax3
    }

    struct Shot {
        let name: String
        let page: DirectionAboutYouPage
        var year: Int?
        var sex: String?
        var tenths: Int?
        var failed = false
        var busy = false
    }

    static let pages: [Shot] = [
        Shot(name: "1-birth-year", page: .birthYear),
        Shot(name: "1-birth-year-chosen", page: .birthYear, year: 1993),
        Shot(name: "2-consent", page: .consent, year: 1993),
        Shot(name: "3-sex", page: .sex, year: 1993),
        Shot(name: "3-sex-selected", page: .sex, year: 1993, sex: "female"),
        Shot(name: "4-weight", page: .weight, year: 1993, sex: "female"),
        Shot(name: "4-weight-set", page: .weight, year: 1993, sex: "female", tenths: 700),
        Shot(name: "4-weight-failed", page: .weight, year: 1993, sex: "female", tenths: 699, failed: true),
        Shot(name: "4-weight-saving", page: .weight, year: 1993, sex: "female", tenths: 701, busy: true),
    ]

    static let compact: [Shot] = [
        Shot(name: "1-birth-year", page: .birthYear, year: 1993),
        Shot(name: "2-consent", page: .consent, year: 1993),
        Shot(name: "3-sex", page: .sex, year: 1993, sex: "unspecified"),
        Shot(name: "4-weight", page: .weight, year: 1993, tenths: 1004),
        Shot(name: "4-weight-failed", page: .weight, year: 1993, tenths: 700, failed: true),
    ]

    @Test(.enabled(if: directionAboutYouShotsFolder != nil), arguments: ["en_US", "de_DE"], Batch.allCases)
    func writes(language: String, group: Batch) async throws {
        let folder = try #require(directionAboutYouShotsFolder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let locale = Locale(identifier: language)
        let prefix = String(language.prefix(2)) + "-aboutyou-"
        switch group {
        case .pages:
            for shot in Self.pages {
                try await Self.write(prefix + shot.name, shot, locale: locale, screen: .frame, to: folder)
            }
        case .small, .ax3:
            let screen = group == .small ? Screen.small : Screen.ax3
            for shot in Self.compact {
                try await Self.write(prefix + group.rawValue + "-" + shot.name, shot, locale: locale, screen: screen, to: folder)
            }
        }
    }

    private static func write(_ name: String, _ shot: Shot, locale: Locale, screen: Screen, to folder: URL) async throws {
        // The live page's own wording for the three answers, which the Direction table doesn't hold.
        let sexes = Sex.allCases.map { DirectionGateOption(id: $0.rawValue, label: Text($0.title)) }
        let error = shot.failed ? DirectionUnwiredNotice.localized("about_you_save_failed", locale: locale) : nil
        let view = DirectionAboutYouHost(shot.page, year: shot.year, sex: shot.sex, tenths: shot.tenths, sexOptions: sexes,
                                         error: error, busy: shot.busy)
            .environment(\.locale, locale)
            .environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: screen.size.width, height: screen.size.height, typeSize: screen.typeSize,
                                   category: screen.category, deviceInsets: screen.insets, usesPreviewEnvironment: false, view) { window in
            window.window.overrideUserInterfaceStyle = .light
            try await window.settle()
            let nodes = window.nodes()
            if shot.page == .sex {
                #expect(!nodes.contains { $0.identifier == "aboutYou.sex.none" })
            }
            if shot.page == .weight, locale.language.languageCode?.identifier == "de" {
                #expect(nodes.contains { $0.identifier == "aboutYou.units" && $0.value == "Metrisch · von deinem iPhone" })
                if shot.failed {
                    #expect(nodes.contains { $0.label.contains("RYFT konnte deine Änderungen nicht speichern.") })
                }
            }
            let scroll = try #require(window.pageScrollView(), "\(name): no page scroll view")
            let overflow = scroll.contentSize.height - scroll.bounds.height
            if screen.fits {
                #expect(overflow <= 0.5, "\(name) scrolls by \(overflow) pt at 393 x 852")
            }
            var lines = ["scroll overflow: \(overflow) pt", ""]
            lines += window.nodes().map { node in
                let frame = node.frame
                let box = "\(Int(frame.minX.rounded())),\(Int(frame.minY.rounded())) \(Int(frame.width.rounded()))x\(Int(frame.height.rounded()))"
                var flags: [String] = []
                if node.isSelected { flags.append("selected") }
                if !node.isEnabled { flags.append("disabled") }
                if node.isAdjustable { flags.append("adjustable") }
                if node.traits.contains(.header) { flags.append("header") }
                if node.traits.contains(.button) { flags.append("button") }
                return [node.identifier ?? "-", node.label, node.value ?? "", node.hint ?? "", flags.joined(separator: " "), box]
                    .joined(separator: " | ")
            }
            try lines.joined(separator: "\n").write(to: folder.appendingPathComponent(name + ".txt"), atomically: true, encoding: .utf8)
            let image = try await PagedWindowShot.image(window)
            try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"), options: .atomic)
        }
    }
}
#endif
