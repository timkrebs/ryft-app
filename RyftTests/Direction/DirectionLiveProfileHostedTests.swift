#if DEBUG
import Auth
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveProfileHostedTests {
    @Test(arguments: ["en", "de"])
    func supportMailContainsOnlyTheRowTitle(language: String) async throws {
        let rig = DirectionProfileTestRig()
        let locale = Locale(identifier: language)
        var opened: URL?
        let profile = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: locale, openSupportURL: { opened = $0 })
        let input = profile.input(prompts: ProfilePrompts(), appIcons: DirectionAppIconPicker(client: DirectionMemoryAppIcons()),
                                  policy: {}, signInMethods: {})
        let page = DirectionProfilePage(.help, profile: input).directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 650, page) { window in
            for key in ["report_a_problem", "request_a_feature", "contact_support"] {
                let title = DirectionUnwiredNotice.localized(key, locale: locale)
                try await window.wait("Support row \(title)") { window.node(title) != nil }
                let row = try #require(window.node(title))
                opened = nil
                try #require(row.activate())
                let url = try #require(opened)
                let mail = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
                #expect(url.absoluteString.hasPrefix("mailto:support@ryftlab.de?"))
                #expect(mail.queryItems == [URLQueryItem(name: "subject", value: title)])
                #expect(mail.fragment == nil)
            }
        }
    }

    @Test func analyticsToggleFollowsAvailabilityAndStillOffersOptOut() async throws {
        let rig = DirectionProfileTestRig(flags: [.analyticsEnabled: false], analyticsSink: FakeAnalyticsSink())
        await rig.ready()
        try await hosted(rig, at: .privacy) { window in
            _ = try await control("crashReports", in: window)
            #expect(!window.nodes().contains { $0.identifier == "direction.profile.analytics" })
            rig.env.analytics.setOptIn(true)
            _ = try await control("analytics", in: window)
        }
    }

    @Test func dismissingExportWhileSigningOutRemovesTheFile() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let model = rig.screens.profile
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        model.exportFolder = folder
        let file = folder.appendingPathComponent(DataExport.filePrefix + "fixture.json")
        try Data("{}".utf8).write(to: file)
        try await hosted(rig, at: .privacy) { window in
            _ = try await control("export", in: window)
            model.exported = ExportedFile(url: file, ryftAgeStatus: .notIncluded)
            try await window.wait("Export is presented") {
                window.presentedNodes()?.contains { $0.identifier == "export.ageHistoryMissing" } == true
            }
            rig.auth.beforeSignOut = {
                #expect(rig.auth.isLeaving)
                do {
                    let cancelTitle = String(localized: "Cancel", locale: rig.locale)
                    let cancel = try #require(window.presentedNodes()?.first { $0.label == cancelTitle })
                    try #require(cancel.activate())
                    try await window.wait("Dismissing the export removes its file before sign-out finishes") {
                        !FileManager.default.fileExists(atPath: file.path)
                    }
                } catch {
                    Issue.record(error)
                }
            }
            await rig.auth.signOut()
            rig.auth.beforeSignOut = nil
        }
    }

    @Test func consentUpdatesWhenCrashChoiceBecomesRequired() async throws {
        let consent = ConsentChoiceFixture()
        try await HostedWindow.run(width: 393, height: 1100, consent.gate) { window in
            try await window.wait("The consent checkbox") { window.nodes().contains { $0.identifier == "consent.healthData" } }
            let checkbox = try #require(window.nodes().first { $0.identifier == "consent.healthData" })
            try #require(checkbox.activate())
            try await window.wait("Agree is enabled before a crash answer is required") {
                window.nodes().first { $0.identifier == "consent.agree" }?.isEnabled == true
            }
            consent.requiresCrashAnswer = true
            try await window.wait("The new crash choice is visible and Agree is disabled") {
                window.nodes().contains { $0.identifier == "crashReports.decline" }
                    && window.nodes().first { $0.identifier == "consent.agree" }?.isEnabled == false
            }
            let decline = try #require(window.nodes().first { $0.identifier == "crashReports.decline" })
            try #require(decline.activate())
            try await window.wait("Agree is enabled after answering") {
                window.nodes().first { $0.identifier == "consent.agree" }?.isEnabled == true
            }
            let agree = try #require(window.nodes().first { $0.identifier == "consent.agree" })
            try #require(agree.activate())
            try await window.wait("Agree records the shown policy") { consent.agreedVersion == MockData.policyVersion }
        }
    }

    @Test func failedTimeZoneWriteKeepsTheDraftAndShowsTheFailure() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        var edit = try #require(rig.input().live?.timeZone)
        let original = edit.draft
        try #require(!original.isEmpty)
        let changed = original == "Europe/Paris" ? "Europe/Lisbon" : "Europe/Paris"
        // Use the editor's text field to set a draft. The live menu's items require a real touch.
        edit.field = .number(.asciiCapable)
        rig.api.faults["patchMe"] = .init(.tooManyRequests)
        try await HostedWindow.run(width: 393, height: 1100, DirectionProfileEditor(edit: edit)) { window in
            let previousKey = window.window.windowScene?.keyWindow
            window.window.makeKey()
            defer { previousKey?.makeKey() }
            try await window.wait("The editor's field is ready") { timeZoneField(in: window) != nil }
            let field = try #require(timeZoneField(in: window))
            try #require(window.window.isKeyWindow && field.becomeFirstResponder() && field.isFirstResponder)
            field.selectedTextRange = field.textRange(from: field.beginningOfDocument, to: field.endOfDocument)
            field.insertText(changed)
            field.resignFirstResponder()
            try await window.wait("The changed draft enables Save") {
                window.nodes().first { $0.identifier == "direction.profile.edit.save" }?.isEnabled == true
            }
            try await activate("edit.save", in: window)
            try await window.wait("The failed save is visible") { window.node(SettingsWriteFailure.busy.saveMessage) != nil }
            #expect(timeZoneField(in: window)?.text == changed)
            #expect(rig.api.count("patchMe") == 1 && rig.state.user?.tz == original)
            rig.api.faults["patchMe"] = nil
            try await activate("edit.save", in: window)
            try await window.wait("Retry saves the retained draft") { rig.state.user?.tz == changed }
            #expect(rig.api.mePatches.last?.tz == changed)
        }
    }

    private func timeZoneField(in window: HostedWindow) -> UITextField? {
        _ = window.nodes()
        func find(_ view: UIView) -> UITextField? {
            if let field = view as? UITextField, field.accessibilityIdentifier == "direction.profile.edit.input" { return field }
            return view.subviews.lazy.compactMap(find).first
        }
        return find(window.host.view)
    }

    @Test func privacyWithdrawalStopsQueuedUploadsAndSurvivesSignOutAndBackIn() async throws {
        let rig = DirectionProfileTestRig(flags: [.activitiesManual: true])
        await rig.ready()
        let onboarding = rig.screens.onboarding
        try #require(onboarding.uploadGate(for: .activities) == nil)
        let end = rig.clock.now()
        try #require(rig.env.activities.save(manual: ActivityDraft(sport: .yoga, start: end.addingTimeInterval(-900), end: end)) != nil)
        #expect(rig.env.uploader.pendingCount == 1)
        try await hosted(rig, at: .privacy) { window in
            try await activate("withdrawConsent", in: window)
            await Task.yield()
            #expect(rig.api.count("revokeConsent") == 0)
            try await confirm("Withdraw consent", in: window)
            try await window.wait("Direction withdrawal is recorded and the gate is checked") {
                rig.api.count("revokeConsent") == 1 && !onboarding.isWithdrawing
            }
            await rig.env.uploader.flush()
            #expect(rig.api.count("putActivity") == 0)
            #expect(onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        }
        let first = rig.auth.accountID
        await rig.auth.signOut()
        try #require(await eventually { rig.auth.state == .signedOut })
        rig.state.accountChanged(from: first)
        onboarding.switchAccount(nil)
        rig.client.emit(.signedIn, rig.session)
        try #require(await eventually { rig.auth.accountID == first })
        onboarding.switchAccount(rig.auth.accountID)
        await onboarding.check(force: true)
        #expect(onboarding.uploadGate(for: .activities) == .gate(.consentRequired) && rig.state.user?.consent == nil)
        await rig.env.uploader.flush()
        #expect(rig.api.count("putActivity") == 0 && rig.api.count("revokeConsent") == 1)
    }

    @Test func openAccountPageShowsOnlyTheNewAccountAfterSwitch() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try await hosted(rig, at: .account) { window in
            try await window.wait("Account A's address is visible") { window.nodes().contains { $0.label.contains("a@example.test") } }
            try await rig.switchToB()
            rig.state.showsProfile = true
            try await window.wait("Account B's address is visible") { window.nodes().contains { $0.label.contains("b@example.test") } }
            #expect(!window.nodes().contains { $0.label.contains("a@example.test") })
        }
    }

    @Test func confirmedLogOutDeregistersPushOnceAcrossRelaunch() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        await rig.screens.push.didRegister(deviceToken: Data([0xA2]))
        try #require(rig.api.count("registerPush") == 1)
        try await hosted(rig, at: .account) { window in
            try await activate("logOut", in: window)
            let action = try await sheetAction("Log out", in: window)
            try #require(action.activate())
            action.activate()
            try await window.wait("Direction has signed out") { rig.auth.state == .signedOut }
        }
        #expect(rig.client.signOutCount == 1)
        #expect(rig.api.count("deletePush") == 1)
        let relaunched = PushRegistrar(env: rig.env, apiStatus: APIStatus())
        await relaunched.refresh()
        await relaunched.signOut()
        #expect(rig.api.count("deletePush") == 1)
    }

    @Test func plainLogOutRechecksUploadsAndPresentsTheNewCount() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .activitiesManual: true])
        await rig.ready()
        rig.env.connectivityMonitor.update(true)
        rig.env.uploader.gate = { _ in nil }
        let hold = RequestHold()
        rig.api.activitySource.beforeWrite = { await hold.wait() }
        defer { hold.release() }
        try await hosted(rig, at: .account) { window in
            try await activate("logOut", in: window)
            let action = try await sheetAction("Log out", in: window)
            let end = rig.clock.now()
            try #require(rig.env.activities.save(manual: ActivityDraft(sport: .yoga, start: end.addingTimeInterval(-900), end: end)) != nil)
            try #require(rig.env.activities.saveSleep(day: DayFormat.string(from: end), bed: end.addingTimeInterval(-28_800), wake: end) != nil)
            let count = rig.screens.profile.unconfirmedActivities
            try #require(count == 2 && rig.screens.profile.sendFirst == .available)
            try #require(action.activate())
            try await window.wait("Upload warning after the plain sheet closes") { alert(in: window.host) != nil }
            let warning = try #require(alert(in: window.host))
            let expected = String(localized: "\(count) activities or nights haven't reached RYFT yet. Logging out deletes them from this iPhone.")
            #expect(warning.message == expected)
            #expect(warning.actions.contains { $0.title == String(localized: "Send first") })
            #expect(warning.actions.contains { $0.title == String(localized: "Log out anyway") && $0.style == .destructive })
            #expect(rig.auth.isSignedIn && rig.client.signOutCount == 0 && rig.screens.profile.unconfirmedActivities == count)
        }
    }

    @Test func logOutConfirmationCannotSignOutTheNextAccount() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        await rig.ready()
        let prompts = ProfilePrompts()
        let owner = AccountBinding(rig.env)
        // Keep A's presenter alive deliberately so we can exercise its button after the switch.
        let page = Color.clear
            .directionLogOutConfirmation(rig.screens.profile, prompts: prompts, isCurrent: { owner.isCurrent(in: rig.env) })
            .environment(\.locale, rig.locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            prompts.confirmLogOut(rig.screens.profile)
            let action = try await sheetAction("Log out", in: window)
            try await rig.switchToB()
            try #require(!owner.isCurrent(in: rig.env))
            try #require(action.activate())
            try await window.wait("A's sheet closes") { !prompts.showLogOutConfirm && window.presentedView == nil }
            #expect(rig.client.signOutCount == 0 && rig.auth.isSignedIn && !rig.auth.isLeaving)
        }
    }

    @Test func openingSignInMethodsDirectlyOmitsLogOutControls() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true], provider: "email")
        await rig.ready()
        try await hosted(rig, at: .account) { window in
            try await activate("signInMethods", in: window)
            try await window.wait("Sign-in methods from Account") {
                window.presentedNodes()?.contains { $0.identifier == "signInMethods.addGoogle" } == true
            }
            try await window.waitForTransitions()
            let nodes = try #require(window.presentedNodes())
            let controls = [SignInMethodsID.logOutWarning, SignInMethodsID.logOutAnyway, SignInMethodsID.logOut]
            #expect(Set(nodes.compactMap(\.identifier)).isDisjoint(with: controls))
        }
    }

    @Test(arguments: [false, true])
    func signInMethodsPresentsOnlyTheMatchingLogOutPrompt(queued: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .activitiesManual: true], provider: "email")
        await rig.ready()
        try #require(rig.screens.profile.signInMethodMissing)
        try await hosted(rig, at: .account) { window in
            try await activate("logOut", in: window)
            try await window.wait("Sign-in methods sheet opens") { window.presentedView != nil }
            try await window.waitForTransitions()
            let methods = try #require(window.presentedView)
            try await window.wait("Email-only account gets the sign-in warning") {
                window.nodes(in: methods).contains { $0.identifier == SignInMethodsID.logOutWarning }
            }
            #expect(window.nodes(in: methods).contains { $0.identifier == SignInMethodsID.logOutAnyway })

            // Linking a method turns Log out anyway into Log out on the same sheet.
            rig.client.methods.append(SignInMethod(provider: "apple", email: rig.session.user.email, addedAt: nil))
            await rig.auth.loadSignInMethods()
            try await window.wait("Log out from Sign-in methods") {
                window.nodes(in: methods).contains { $0.identifier == SignInMethodsID.logOut }
            }
            if queued {
                rig.env.connectivityMonitor.update(false)
                let end = rig.clock.now()
                try #require(rig.env.activities.save(manual: ActivityDraft(sport: .yoga, start: end.addingTimeInterval(-900), end: end)) != nil)
            }
            let logOut = try #require(window.nodes(in: methods).first { $0.identifier == SignInMethodsID.logOut })
            try #require(logOut.activate())
            if queued {
                try await window.wait("System upload warning") { alert(in: window.host) != nil }
                let warning = try #require(alert(in: window.host))
                #expect(window.host.presentedViewController?.view === methods)
                #expect(window.presentedView === warning.view)
                #expect(warning.actions.contains { $0.style == .destructive })
                #expect(rig.screens.profile.unconfirmedActivities == 1)
            } else {
                _ = try await sheetAction("Log out", in: window)
                let sheet = try #require(window.presentedView)
                let cancel = try #require(window.nodes(in: sheet).first { $0.identifier == "direction.confirm.cancel" })
                try #require(cancel.activate())
                try await window.wait("Only Sign-in methods remains") { window.host.presentedViewController?.presentedViewController == nil }
                #expect(window.presentedView === methods)
                #expect(window.nodes(in: methods).contains { $0.identifier == SignInMethodsID.logOut })
            }
            #expect(rig.auth.isSignedIn && rig.client.signOutCount == 0)
        }
    }

    @Test func bedtimeOnlyTurnsOffAfterConfirmation() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .sleepPlanner: true])
        await rig.ready()
        let planner = rig.screens.bedtime
        try #require(planner.commit(planner.draft, for: planner.owner))
        let schedule = try #require(planner.schedule)
        let page = DirectionProfilePage(.bedtime, profile: rig.input()).directionPresented().environment(\.locale, rig.locale)
        try await HostedWindow.run(width: 393, height: 1500, page) { window in
            try await activate("turnOffSchedule", in: window)
            _ = try await sheetAction("Turn off", in: window)
            let cancel = try #require(window.presentedNodes()?.first { $0.identifier == "direction.confirm.cancel" })
            try #require(cancel.activate())
            try await window.wait("Schedule retained") { window.presentedView == nil }
            #expect(planner.schedule == schedule)
            try await activate("turnOffSchedule", in: window)
            let action = try await sheetAction("Turn off", in: window)
            try #require(action.activate())
            try await window.wait("Schedule removed") { planner.schedule == nil && window.presentedView == nil }
            #expect(rig.input().live?.turnOffSchedule == nil)
        }
    }

    private func sheetAction(_ title: String, in window: HostedWindow) async throws -> HostedWindow.Node {
        func action() -> HostedWindow.Node? {
            guard let sheet = window.presentedView else { return nil }
            return window.nodes(in: sheet).first { $0.identifier == "direction.confirm.action" && $0.label == title }
        }
        try await window.wait("Direction confirmation for \(title)") { action() != nil }
        try await window.waitForTransitions()
        #expect(alert(in: window.host) == nil)
        return try #require(action())
    }

    @Test func failedDeletionKeepsTheAccountAndShowsTheExistingFailure() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.api.faults["deleteMe"] = .init(.status(503, retryAfter: nil))
        try await hosted(rig, at: .privacy) { window in
            try await activate("deleteAccount", in: window)
            #expect(rig.api.count("deleteMe") == 0)
            try await confirm("Delete account", in: window)
            try await window.wait("The failure is visible on the privacy page") {
                window.node("RYFT couldn't delete your account just now.") != nil
            }
            #expect(rig.auth.accountID == rig.session.user.id.uuidString && rig.auth.isSignedIn)
            #expect(rig.api.count("deleteMe") == 1)
        }
    }

    @Test func confirmedDeletionIsNotResentAfterRelaunch() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try await hosted(rig, at: .account) { window in
            try await activate("deleteAccount", in: window)
            try await confirm("Delete account", in: window)
            try await window.wait("The deleted account is signed out") { rig.auth.state == .signedOut }
        }
        let next = DirectionProfileTestRig.auth(client: MockAuthClient(session: rig.client.currentSession), api: rig.api,
                                                store: rig.store, clock: rig.clock, defaults: rig.defaults)
        try #require(await eventually { next.state == .signedOut })
        #expect(rig.api.count("deleteMe") == 1)
    }

    @Test(arguments: ["en", "de"])
    func privacyRowsAndTogglesAreLocalizedAndHave44PointTargets(language: String) async throws {
        let rig = DirectionProfileTestRig(analyticsSink: FakeAnalyticsSink())
        await rig.ready()
        rig.env.analytics.setOptIn(true)
        try await hosted(rig, at: .privacy, locale: Locale(identifier: language)) { window in
            let withdraw = try await control("withdrawConsent", in: window)
            let analytics = try await control("analytics", in: window)
            let delete = try await control("deleteAccount", in: window)
            #expect(withdraw.label.contains(language == "de" ? "Einwilligung widerrufen" : "Withdraw consent"))
            #expect(analytics.label.contains(language == "de" ? "Nutzungsanalyse teilen" : "Share usage analytics"))
            #expect(delete.label.contains(language == "de" ? "Konto löschen" : "Delete account"))
            for node in [withdraw, analytics, delete] { #expect(node.frame.width >= 44 && node.frame.height >= 44) }
        }
    }

    @Test func bodyRowsReadTheirLiveValuesToVoiceOver() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try await hosted(rig, at: .body) { window in
            let row = try await control("weight", in: window)
            #expect(row.label.contains("Weight"))
            #expect((row.label + (row.value ?? "")).contains("72") && (row.label + (row.value ?? "")).contains("kg"))
            #expect(row.frame.width >= 44 && row.frame.height >= 44)
        }
    }

    private func hosted(_ rig: DirectionProfileTestRig, at route: DirectionProfileRoute, locale: Locale? = nil,
                        body: (HostedWindow) async throws -> Void) async throws {
        rig.state.showsProfile = true
        try await HostedWindow.run(width: 393, height: 1100, rig.root(at: route, locale: locale), body: body)
    }

    private func control(_ id: String, in window: HostedWindow) async throws -> HostedWindow.Node {
        let identifier = "direction.profile." + id
        try await window.wait("Profile row \(id)") { window.nodes().contains { $0.identifier == identifier } }
        return try #require(window.nodes().first { $0.identifier == identifier })
    }

    private func activate(_ id: String, in window: HostedWindow) async throws {
        let node = try await control(id, in: window)
        try #require(node.activate())
    }

    private func confirm(_ key: String.LocalizationValue, in window: HostedWindow) async throws {
        let title = String(localized: key, locale: Locale(identifier: "en"))
        var dialog: UIAlertController?
        try await window.wait("Confirmation for \(title)") {
            dialog = alert(in: window.host)
            return dialog?.actions.contains { $0.title == title } == true
        }
        let alert = try #require(dialog)
        let action = try #require(alert.actions.first { $0.title == title })
        // Hosted accessibility cannot activate the system's confirmation buttons. Call the UIKit action
        // the way the other hosted Profile confirmation tests do.
        typealias Handler = @convention(block) (UIAlertAction) -> Void
        let handler = try #require(action.value(forKey: "handler") as AnyObject?)
        unsafeBitCast(handler, to: Handler.self)(action)
        if alert.presentingViewController != nil { alert.dismiss(animated: false) }
    }

    private func alert(in controller: UIViewController) -> UIAlertController? {
        if let alert = controller as? UIAlertController { return alert }
        if let presented = controller.presentedViewController, let alert = alert(in: presented) { return alert }
        return controller.children.lazy.compactMap { alert(in: $0) }.first
    }
}

@MainActor
@Observable
private final class ConsentChoiceFixture {
    var requiresCrashAnswer = false
    var agreedVersion: String?

    var gate: some View {
        ConsentGateView(fixture: self)
    }

    private struct ConsentGateView: View {
        let fixture: ConsentChoiceFixture

        var body: some View {
            DirectionConsentGate(header: DirectionGateHeader(), title: Text("Consent"), lead: Text("Health data"),
                                 earlierConsent: nil, policy: Text("Policy"),
                                 version: MockData.policyVersion, error: DirectionGateError(message: nil), policyFailure: nil, retry: nil,
                                 reconsentCrashChoice: fixture.requiresCrashAnswer ? DirectionGateCopy.crashChoices { _ in
                                     fixture.requiresCrashAnswer = false
                                 } : nil,
                                 busy: false, loadPolicy: {}, openPolicy: {}, agree: { version, _ in fixture.agreedVersion = version })
        }
    }
}
#endif
