#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct WithdrawalExportHostedTests {
    private let newText = """
    Withdrawing your health-data consent erases your health data (Section 8). If you want a copy, export it first, and \
    ask us for anything that is available on request before you withdraw.
    """
    private let germanText = """
    Widerrufst du deine Einwilligung in die Gesundheitsdatenverarbeitung, werden deine Gesundheitsdaten gelöscht \
    (Abschnitt 8). Möchtest du eine Kopie, exportiere sie vorher und frag uns vor dem Widerruf nach allem, was es nur auf Anfrage gibt.
    """
    private let oldText = """
    RYFT stops syncing and scoring your health data, and deletes your RYFT Age history and heart-zone minutes. \
    Your other scores stay readable, and you can export your data first or delete your account at any time.
    """

    @Test(arguments: [false, true])
    func december22OffersExportBeforeErasingHealthData(direction: Bool) async throws {
        try await checkDialog(direction: direction, version: "2026-12-22", expected: newText)
    }

    @Test func december17KeepsThePreviousConsequences() async throws {
        try await checkDialog(direction: false, version: "2026-12-17", expected: oldText)
    }

    @Test func germanAX5() async throws {
        try await checkDialog(direction: true, version: "2026-12-22", expected: germanText, german: true)
    }

    @Test(arguments: ["2026-12-17", "2027-01-01", "unknown", "2027-02-29", nil] as [String?])
    func aNewerValidGrantStillWarnsUnderAnOlderPolicy(_ version: String?) async {
        let rig = DirectionProfileTestRig()
        rig.api.remoteConfig.privacyPolicyVersion = "2026-12-17"
        rig.api.accountConsent = version.map { Consent(policyVersion: $0, grantedAt: rig.clock.now()) }
        await rig.ready()
        #expect(rig.screens.profile.withdrawalConsequences.key == (version == "2027-01-01" ? newText : oldText))
    }

    @Test(arguments: ["2026-12-17", "2026-12-22"])
    func theWarningUsesThePolicyInForceEvenWithAnOlderGrant(_ policy: String) async {
        let rig = DirectionProfileTestRig()
        rig.api.remoteConfig.privacyPolicyVersion = policy
        rig.api.accountConsent = Consent(policyVersion: "2026-12-17", grantedAt: rig.clock.now())
        await rig.ready()
        #expect(rig.screens.profile.withdrawal.consent?.policyVersion == "2026-12-17")
        #expect(rig.screens.profile.withdrawalConsequences.key == (policy == "2026-12-22" ? newText : oldText))
    }

    @Test func unsettledAgreementWarnsEvenAfterAPolicyRollback() async {
        let rig = DirectionProfileTestRig()
        rig.api.remoteConfig.privacyPolicyVersion = "2026-12-17"
        rig.api.accountConsent = Consent(policyVersion: "2026-12-17", grantedAt: rig.clock.now())
        await rig.ready()
        rig.env.consent.consented(to: "2026-12-22", at: rig.clock.now())
        rig.env.consent.received(rig.api.remoteConfig, at: rig.clock.now(), binding: AccountBinding(rig.env))
        #expect(rig.env.consent.latestPolicyVersion == "2026-12-17")
        #expect(rig.env.consent.unsettledAgreement == "2026-12-22")
        #expect(rig.screens.profile.withdrawalConsequences.key == newText)
    }

    @Test(arguments: [false, true])
    func aChangedGrantOrPolicyDismissesTheOldConfirmation(policyOnly: Bool) async throws {
        let rig = DirectionProfileTestRig()
        rig.api.remoteConfig.privacyPolicyVersion = "2026-12-17"
        rig.api.accountConsent = Consent(policyVersion: "2026-12-17", grantedAt: rig.clock.now())
        await rig.ready()
        let view = ProfileAccountScope(model: rig.screens.profile) { presentation in
            Color.clear.onAppear { presentation.prompts.showWithdrawConfirm = true }
        }
        .environment(\.appEnvironment, rig.env)
        try await HostedWindow.run(width: 393, height: 852, view) { window in
            try await window.wait("Original confirmation") { alert(window.host) != nil }
            try await window.waitForTransitions()
            if policyOnly {
                rig.api.remoteConfig.privacyPolicyVersion = "2026-12-22"
                rig.env.consent.received(rig.api.remoteConfig, at: rig.clock.now(), binding: AccountBinding(rig.env))
            } else {
                var user = try #require(rig.state.user)
                user.consent = Consent(policyVersion: "2026-12-22", grantedAt: rig.clock.now())
                rig.state.user = user
            }
            try await window.wait("Stale confirmation dismissed") { alert(window.host) == nil }
            #expect(rig.api.count("revokeConsent") == 0 && rig.api.count("hydrationExport") == 0)
        }
    }

    private final class GapLayout {
        var labels = 0
        var truncated = false
        var breaksWord = false

        func record(_ layouts: Text.LayoutKey.Value) {
            labels = layouts.count
            truncated = layouts.contains { $0.layout.isTruncated }
            breaksWord = false
            for item in layouts {
                let layout = item.layout
                guard let start = layout.first?.first?.characterIndices.first,
                      let end = layout.last?.last?.characterIndices.last else { continue }
                let length = start.distance(to: end) + 1
                // The two labels in the German hydration notice. Only "Nicht verfügbar" has a word boundary.
                for line in layout.dropFirst() {
                    guard let next = line.first?.characterIndices.first else { continue }
                    if length == "Flüssigkeit".utf16.count ||
                        (length == "Nicht verfügbar".utf16.count && start.distance(to: next) != "Nicht ".utf16.count) {
                        breaksWord = true
                    }
                }
            }
        }
    }

    @Test func germanHydrationNoticeWrapsAtWordBoundaries() async throws {
        let layout = GapLayout()
        let file = ExportedFile(url: URL.cachesDirectory, hydrationStatus: .notIncluded)
        let view = DataExportShareSheet(file: file, completion: {})
            .onPreferenceChange(Text.LayoutKey.self) { layout.record($0) }
            .environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 393, height: 852, typeSize: .accessibility5, category: .accessibilityExtraExtraExtraLarge, view) { window in
            try await window.wait("Hydration notice layout") { layout.labels >= 2 }
            try await window.settle()
            #expect(!layout.truncated && !layout.breaksWord)
        }
    }

    private func checkDialog(direction: Bool, version: String, expected: String, german: Bool = false) async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: direction])
        rig.api.remoteConfig.privacyPolicyVersion = version
        rig.api.accountConsent = Consent(policyVersion: version, grantedAt: rig.clock.now())
        await rig.ready()
        let folder = URL.cachesDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        rig.screens.profile.exportFolder = folder
        rig.api.faults["hydrationExport"] = .init(.timeout)
        let locale = Locale(identifier: german ? "de_DE" : "en_US")
        rig.state.showsProfile = true
        let view = Group {
            if direction {
                rig.root(at: .privacy, locale: locale)
            } else {
                ProfileView(initialRoute: .privacyAndData)
                    .environment(\.appEnvironment, rig.env).environment(rig.screens).environment(rig.env.settings)
                    .environment(rig.auth).environment(rig.state).environment(rig.train).environment(rig.env.connectivityMonitor)
                    .environment(\.locale, locale)
            }
        }
        try await HostedWindow.run(width: 393, height: 852, typeSize: german ? .accessibility5 : .large,
                                   category: german ? .accessibilityExtraExtraExtraLarge : .large, view) { window in
            let id = direction ? "direction.profile.withdrawConsent" : ProfileRow.withdrawConsent.identifier
            try await window.wait("Withdrawal row") { window.nodes().contains { $0.identifier == id && $0.isEnabled } }
            let row = try #require(window.nodes().first { $0.identifier == id })
            try #require(row.activate())
            try await window.wait("Confirmation") { alert(window.host) != nil }
            try await window.waitForTransitions()
            let dialog = try #require(alert(window.host))
            #expect(dialog.message == expected)
            let export = german ? "Meine Daten exportieren" : "Export my data"
            let withdraw = german ? "Einwilligung widerrufen" : "Withdraw consent"
            let actions = dialog.actions.filter { $0.style != .cancel }
            try #require(actions.prefix(2).compactMap(\.title) == [export, withdraw])
            #expect(actions[1].style == .destructive)
            let suffix = german ? "de-ax5" : "en"
            try capture(window, "withdraw-\(version)-\(direction ? "direction" : "legacy")-\(suffix)")
            // Hosted accessibility cannot activate a system confirmation action. Invoke its UIKit handler.
            let action = actions[0]
            typealias Handler = @convention(block) (UIAlertAction) -> Void
            let handler = try #require(action.value(forKey: "handler") as AnyObject?)
            unsafeBitCast(handler, to: Handler.self)(action)
            if dialog.presentingViewController != nil { dialog.dismiss(animated: false) }
            try await window.wait("Export with a missing section") {
                window.presentedNodes()?.contains { $0.identifier == "export.hydrationMissing" } == true
            }
            try await window.waitForTransitions()
            let gap = try #require(window.presentedNodes()?.first { $0.identifier == "export.hydrationMissing" })
            #expect(gap.label.contains(german ? "Flüssigkeit" : "Hydration"))
            #expect(gap.label.contains(german ? "Nicht verfügbar" : "Unavailable"))
            #expect(rig.api.count("revokeConsent") == 0 && rig.api.count("hydrationExport") == 1)
            try capture(window, "export-hydration-\(direction ? "direction" : "legacy")-\(suffix)")
        }
    }

    private func alert(_ controller: UIViewController) -> UIAlertController? {
        if let dialog = controller as? UIAlertController { return dialog }
        if let presented = controller.presentedViewController, let dialog = alert(presented) { return dialog }
        return controller.children.lazy.compactMap { alert($0) }.first
    }

    private func capture(_ window: HostedWindow, _ name: String) throws {
        let bounds = window.window.bounds
        let image = UIGraphicsImageRenderer(bounds: bounds).image { _ in
            window.window.drawHierarchy(in: bounds, afterScreenUpdates: true)
        }
        try HostedShot.write(image, named: name)
    }
}
#endif
