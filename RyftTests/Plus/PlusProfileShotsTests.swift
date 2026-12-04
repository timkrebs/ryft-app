import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Writes RYFT Plus on Profile (ui-spec D) as 3x PNGs, whole pages (`PagedWindowShot`), in English and German, at the default
/// size and at AX3, when `PLUS_SHOTS_DIR` is set (or a `.capture` file is in the checkout's `build/previews/plus-profile/`);
/// otherwise does nothing: the Plus page's states (`MockPlus.profileStates`), the slot's details, Profile's main page with
/// the slot (from the account's cached Plus, on the real store), and the Account page with the deletion note.
/// `TEST_RUNNER_PLUS_SHOTS_ONLY=renews,slots` draws a subset. Drawn from a real window; not a golden-file test.
@MainActor
@Suite("RFT-144: Plus on Profile, shots", .serialized)
struct PlusProfileShotsTests {
    nonisolated static let screens = MockPlus.profileStates.map { "page-\($0.name)" }
        + MockPlus.slotStates.map { "profile-\($0.name)" }
        + ["profile-flag-off", "slots", "account", "your-data", "delete-alert", "delete-alert-demo", "delete-alert-general"]

    private static func view(_ name: String) -> AnyView {
        if name.hasPrefix("page-") {
            return AnyView(NavigationStack { PlusProfilePreview.content(String(name.dropFirst("page-".count))) })
        }
        if name.hasPrefix("profile-") {
            let state = String(name.dropFirst("profile-".count))
            if state == "flag-off" { return AnyView(ProfilePreview.page(.signedIn, plus: .init(plus: nil, flagOn: false))) }
            let plus = MockPlus.slotStates.first { $0.name == state }?.plus
            return AnyView(ProfilePreview.page(.signedIn, plus: .init(plus: plus)))
        }
        switch name {
        case "account":
            return AnyView(ProfilePreview.page(.signedIn, route: .account, plus: .init(plus: MockPlus.active)))
        case "your-data":
            return AnyView(ProfilePreview.page(.signedIn, route: .privacyAndData, plus: .init(plus: MockPlus.active)))
        case "delete-alert":
            // An App Store subscription that renews: the paragraph and Manage subscription.
            return AnyView(ProfilePreview.page(.signedIn, route: .account, plus: .init(plus: MockPlus.active),
                                               confirmsDeletion: true))
        case "delete-alert-demo":
            // Demo data over the signed-in account: its Plus isn't known here, so the general sentence and Manage.
            return AnyView(ProfilePreview.page(.signedInDemo, route: .account, confirmsDeletion: true))
        case "delete-alert-general":
            // No App Store Plus RYFT can confirm, `plus.enabled` off: the general sentence and Manage (Apple's page).
            return AnyView(ProfilePreview.page(.signedIn, route: .account, plus: .init(plus: nil, flagOn: false),
                                               confirmsDeletion: true))
        default:
            return AnyView(ProfilePlusSlotBoard())
        }
    }

    /// `PLUS_SHOTS_DIR`, or the checkout's `build/previews/plus-profile/` when a `.capture` file is in it (a simulator reads
    /// the Mac's disk; for runs that can't set the runner's environment).
    private static var shotsDirectory: String? {
        if let dir = ProcessInfo.processInfo.environment["PLUS_SHOTS_DIR"] { return dir }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let dir = root.appendingPathComponent("build/previews/plus-profile")
        return FileManager.default.fileExists(atPath: dir.appendingPathComponent(".capture").path) ? dir.path : nil
    }

    @Test(arguments: screens)
    func writeScreen(_ name: String) async throws {
        let env = ProcessInfo.processInfo.environment
        guard let dir = Self.shotsDirectory else { return }
        if let only = env["PLUS_SHOTS_ONLY"], !only.split(separator: ",").contains(Substring(name)) { return }
        let variants: [(String, DynamicTypeSize, UIContentSizeCategory, Locale)] = [
            ("en", .large, .large, Locale(identifier: "en_US")),
            ("en-ax3", .accessibility3, .accessibilityExtraLarge, Locale(identifier: "en_US")),
            ("de", .large, .large, Locale(identifier: "de_DE")),
            ("de-ax3", .accessibility3, .accessibilityExtraLarge, Locale(identifier: "de_DE")),
        ]
        for (suffix, typeSize, category, locale) in variants {
            try await HostedWindow.run(width: 390, height: 844, bottomInset: 34, typeSize: typeSize, category: category,
                                       Self.view(name).environment(\.locale, locale)
                                           .environment(\.dynamicTypeSize, typeSize)
                                           .environment(\.colorScheme, .dark).tint(Theme.textPrimary)) { w in
                try await w.settle()
                try await w.settle()
                let image = try await PagedWindowShot.image(w)
                let data = try #require(image.pngData())
                try data.write(to: URL(fileURLWithPath: "\(dir)/\(name)-\(suffix).png"))
            }
        }
    }
}
