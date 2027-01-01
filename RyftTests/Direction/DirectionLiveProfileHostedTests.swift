#if DEBUG
import Auth
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveProfileHostedTests {
    @Test func reportAProblemOpensTheFormAndOnlyContactSupportOpensMail() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.state.openProfile()
        var opened: [URL] = []
        let input = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: rig.locale)
            .input(prompts: ProfilePrompts(), appIcons: DirectionAppIconPicker(client: DirectionMemoryAppIcons()),
                   policy: {}, signInMethods: {}, contact: { opened.append($0) })
        let page = rig.hosting(DirectionProfilePage(.help, profile: input).directionPresented())
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, page) { window in
            try await activate("contactSupport", in: window)
            // The address alone: no subject, ID or diagnostics leave in the link.
            #expect(opened.map(\.absoluteString) == ["mailto:support@ryftlab.de"])
            try await activate("reportProblem", in: window)
            let title = String(localized: "Report a problem", locale: rig.locale)
            try await window.wait("The problem form opens") {
                window.presentedNodes()?.contains { $0.label == title } == true
            }
            // The title shows before the form's `onAppear` picks the category.
            try await window.wait("The form starts as a problem") { rig.screens.profile.report.category == .bug }
            #expect(opened.count == 1 && rig.api.count("feedback") == 0)
        }
    }

    /// Report a problem is Direction's light form on the shared report model, and Send still posts the report.
    @Test func reportAProblemIsTheLightDirectionFormAndSends() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.state.openProfile()
        let input = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: rig.locale)
            .input(prompts: ProfilePrompts(), appIcons: DirectionAppIconPicker(client: DirectionMemoryAppIcons()), policy: {}, signInMethods: {})
        let page = rig.hosting(DirectionProfilePage(.help, profile: input).directionPresented())
        let report = rig.screens.profile.report
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, page) { window in
            try await activate("reportProblem", in: window)
            try await window.wait("The form opens") {
                window.presentedNodes()?.contains { $0.identifier == "report.send" } == true
            }
            try await window.waitForTransitions()
            try await window.settle()
            // Light chrome whatever the system appearance: the page's background beside Send.
            let field = try #require(window.presentedNodes()?.first { $0.identifier == "report.send" })
            let paper = try #require(window.pixel(at: CGPoint(x: 6, y: field.frame.midY)))
            #expect(paper.r > 0.85 && paper.g > 0.85 && paper.b > 0.85, "\(paper)")
            #expect(window.presentedNodes()?.contains { $0.identifier == "report.close" } == true, "Direction's form, not the Nocturne one")
            #expect(report.category == .bug)
            report.message = "The sleep chart is empty."
            try await window.wait("Send turns on with a message") {
                window.presentedNodes()?.first { $0.identifier == "report.send" }?.isEnabled == true
            }
            try #require(window.presentedNodes()?.first { $0.identifier == "report.send" }?.activate() == true)
            try await window.wait("The report is sent and the form says so") {
                rig.api.count("feedback") == 1 && window.presentedNodes()?.contains { $0.identifier == "report.sent" } == true
            }
            #expect(report.result == .sent)
        }
    }

    /// Sex or weight's consent sheet without a known policy version: Allow waits (loading), the failed read says so and
    /// offers Try again, Not now stays, and nothing is recorded until a version is on screen; then Allow records it.
    @Test func bodyConsentWaitsForThePolicyVersionAndTryAgainLoadsIt() async throws {
        let rig = DirectionProfileTestRig()
        let version = "2026-11-28"
        rig.api.faults["config"] = .init(.status(404, retryAfter: nil))
        await rig.ready()
        let onboarding = rig.screens.onboarding
        try #require(onboarding.policyVersion == nil)
        let sex = try #require(rig.input().live?.body.first { $0.id == "sex" })
        let sheet = try #require(sex.authorization?())
        let content = rig.hosting(sheet {}.directionPresented())
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, content) { window in
            let failure = DirectionUnwiredNotice.localized("consent_policy_load_failed", locale: rig.locale)
            try await window.wait("The policy read fails and says so") { onboarding.policyRead == .failed && window.node(failure) != nil }
            let allow = try await sheetControl("aboutYou.consent.allow", in: window)
            #expect(!allow.isEnabled)
            _ = allow.activate()
            #expect(try await sheetControl("aboutYou.consent.notNow", in: window).isEnabled)
            rig.api.faults["config"] = nil
            rig.api.remoteConfig.privacyPolicyVersion = version
            try #require(try await sheetControl("aboutYou.consent.retryPolicy", in: window).activate())
            try await window.wait("Try again brings the version and turns Allow on") {
                onboarding.policyVersion == version && window.nodes().first { $0.identifier == "aboutYou.consent.allow" }?.isEnabled == true
            }
            #expect(window.node(failure) == nil && rig.api.count("consent") == 0)
            try #require(try await sheetControl("aboutYou.consent.allow", in: window).activate())
            try await window.wait("Allow records the version shown") { rig.api.consentPosts == [version] }
        }
    }

    /// How RYFT scores: RYFT Age, when live, opens Health → RYFT Age's explanation as Recovery, Sleep and Strain open
    /// theirs. A disabled feature has no row.
    @Test(arguments: [false, true])
    func ryftAgeScoreRowOpensItsExplanationOnlyWhenLive(comingSoon: Bool) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.state.openProfile()
        let input = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: rig.locale)
            .input(prompts: ProfilePrompts(), appIcons: DirectionAppIconPicker(client: DirectionMemoryAppIcons()), policy: {}, signInMethods: {})
        let page = rig.hosting(DirectionProfilePage(.scores, profile: input).directionPresented())
            .environment(\.directionComingSoon, comingSoon ? [.ryftAge] : [])
        var title = RyftAgeCopy.methodTitle
        title.locale = rig.locale
        let methodTitle = String(localized: title)
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, page) { window in
            try #require(try await sheetControl("intro.close", in: window).activate())
            _ = try await control("score.strain", in: window)
            if comingSoon {
                #expect(!window.nodes().contains { $0.identifier == "direction.profile.score.age" })
                #expect(window.presentedView == nil)
            } else {
                let row = try await control("score.age", in: window)
                #expect(row.frame.width >= 44 && row.frame.height >= 44)
                try #require(row.activate())
                try await window.wait("The RYFT Age explanation opens") {
                    window.presentedNodes()?.contains { $0.label == methodTitle } == true
                }
            }
        }
    }

    @Test func analyticsToggleStaysReachableWithTheFlagOff() async throws {
        let rig = DirectionProfileTestRig(flags: [.analyticsEnabled: false], analyticsSink: FakeAnalyticsSink())
        await rig.ready()
        try await hosted(rig, at: .privacy) { window in
            _ = try await control("crashReports", in: window)
            _ = try await control("analytics", in: window)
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
        let gate = consent.gate.environment(\.appEnvironment, .test())
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, gate) { window in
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
        let editor = rig.hosting(DirectionProfileEditor(edit: edit))
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, editor) { window in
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
            try await activate("consent", in: window)
            let consentTitle = DirectionUnwiredNotice.localized("health_data_processing", locale: rig.locale)
            try await confirm("Withdraw consent", dialogTitle: consentTitle, dismissFirst: true, in: window)
            #expect(rig.api.count("revokeConsent") == 0)
            let withdrawalTitle = String(localized: "Withdraw your consent?", locale: rig.locale)
            try await confirm("Withdraw consent", dialogTitle: withdrawalTitle, in: window)
            try await window.wait("Direction withdrawal is recorded and the gate is checked") {
                rig.api.count("revokeConsent") == 1 && !onboarding.isWithdrawing
            }
            await rig.env.uploader.flush()
            await rig.screens.sync.syncNow()
            #expect(rig.api.count("putActivity") == 0 && rig.api.syncRequests.isEmpty)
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
        await rig.screens.sync.syncNow()
        #expect(rig.api.count("putActivity") == 0 && rig.api.count("revokeConsent") == 1 && rig.api.syncRequests.isEmpty)
    }

    @Test func trackerPickerDoneDoesNotSaveAcrossAccounts() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let devices = rig.screens.profile.devices
        devices.save(["apple_watch"])
        // Keep A's actual sheet mounted independently of the page, so its Done action can still fire after the switch.
        let addDevice = try #require(rig.input().devices?.addDevice)
        let original = addDevice()
        let draft = TrackerPickerDraft()
        let host = rig.hosting(SheetHost {
            (draft.edited ?? original).id(draft.edited != nil).directionPresented()
        })
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, host) { window in
            try await window.wait("A's tracker picker opens") {
                window.presentedNodes()?.first { $0.identifier == "wear.tile.apple_watch" }?.isSelected == true
            }
            try await window.waitForTransitions()
            // SelectableTile exposes selection but rejects hosted activation. Seed the changed draft in memory
            // and remount the production picker once inside the open sheet, while A still owns it.
            let key = TrackerSelectionStore.documentKey
            devices.selection.stage(TrackerSelectionStore.toggled("garmin", in: devices.selection.trackers).picked)
            draft.edited = addDevice()
            try await window.wait("Garmin is selected in A's draft") {
                window.presentedNodes()?.first { $0.identifier == "wear.tile.garmin" }?.isSelected == true
            }
            try #require(rig.store.document(TrackerSelection.self, key: key)?.trackers == ["apple_watch"])
            try await rig.switchToB()
            devices.save(["oura"])
            let before = try #require(devices.selection.selection)
            try #require(before.account == rig.auth.accountID && before.trackers == ["oura"])
            let stored = try #require(rig.store.document(TrackerSelection.self, key: key))
            let nodes = sheetNodes(window)
            try #require(nodes.first { $0.identifier == "wear.tile.garmin" }?.isSelected == true)
            let done = try #require(nodes.first { $0.identifier == "wear.done" })
            done.activate()
            try await window.wait("Done dismisses the old picker") {
                window.nodes().contains { $0.identifier == SheetHost<EmptyView>.closed }
            }
            #expect(devices.selection.selection == before)
            #expect(rig.store.document(TrackerSelection.self, key: key) == stored)
        }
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
        // Its own Train store: a workout another suite left in the shared preview store would be listed (D1).
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true], ownTrain: true)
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
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .activitiesManual: true], ownTrain: true)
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

    @Test func pendingMealUsesTheDataLossDialogWithoutSending() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true], ownTrain: true)
        await rig.ready()
        let account = try #require(rig.auth.accountID)
        let draft = NutritionMealWrite(clientRequestId: UUID(), consumedAt: rig.clock.now(), timezone: "UTC", mealType: "dinner",
                                       inputMethod: "manual_search", name: "Private meal", notes: "",
                                       items: [.init(foodId: NutritionDiaryFixtures.foodID, quantity: 150, unit: "g")])
        rig.env.persistence.saveDocument(draft, key: "nutrition.pending." + account, at: rig.clock.now())
        try #require(rig.screens.profile.logOutLoss == LogOutLoss([.meals: 1]))
        rig.state.showsProfile = true
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, rig.root(at: .account, locale: .current)) { window in
            try await activate("logOut", in: window)
            try await window.wait("Meal warning") { alert(in: window.host) != nil }
            try await window.waitForTransitions()
            let warning = try #require(alert(in: window.host))
            let message = try #require(warning.message)
            #expect(message.contains(LogOutLoss.line(.meals, count: 1)))
            #expect(message.contains("1") && !message.contains("logOut.loss.meals"))
            #expect(!message.contains(draft.name))
            #expect(warning.actions.contains { $0.style == .destructive })
            #expect(warning.actions.contains { $0.style == .cancel })
            #expect(!warning.actions.contains { $0.style == .default })
            #expect(rig.auth.isSignedIn && rig.client.signOutCount == 0)
        }
    }

    @Test func logOutConfirmationCannotSignOutTheNextAccount() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true], ownTrain: true)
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
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .activitiesManual: true], provider: "email", ownTrain: true)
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

    @Test func pausedBedtimeShowsAnExplanationAfterLastOptOut() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        rig.notifier.status = .authorized
        await rig.ready()
        let planner = rig.screens.bedtime
        var schedule = planner.draft
        schedule.reminderOn = true
        schedule.alarmOn = false
        try #require(planner.commit(schedule, for: planner.owner))
        await planner.settle()
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.sleepPlanner] = false
        try await hosted(rig, at: .bedtime) { window in
            try await activate("windDown", in: window)
            let message = DirectionUnwiredNotice.localized("live_not_available", locale: rig.locale)
            try await window.wait("The paused schedule no longer has any opt-outs") {
                planner.schedule?.reminderOn == false && window.node(message, exactly: true) != nil
                    && !window.nodes().contains { $0.identifier == "direction.profile.windDown" }
            }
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
            #expect(rig.input().live?.schedule?.turnOff == nil)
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
            let error = String(localized: "RYFT couldn't delete your account just now. Nothing was deleted. Try again in a moment.", locale: rig.locale)
            try await window.wait("The confirmed deletion failed once") {
                rig.api.count("deleteMe") == 1 && rig.screens.profile.accountError == error
            }
            if let scroll = window.pageScrollView() {
                let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
                if bottom > scroll.contentOffset.y { scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: bottom), animated: false) }
            }
            try await window.wait("The failure is visible on the privacy page") {
                window.nodes().contains { $0.label.contains(error) }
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
            let consent = try await control("consent", in: window)
            let analytics = try await control("analytics", in: window)
            let delete = try await control("deleteAccount", in: window)
            #expect(consent.label.contains(DirectionUnwiredNotice.localized("health_data_processing", locale: Locale(identifier: language))))
            #expect(consent.actionNames.contains(language == "de" ? "Einwilligung widerrufen" : "Withdraw consent"))
            #expect(analytics.label.contains(DirectionUnwiredNotice.localized("anonymous_usage_data", locale: Locale(identifier: language))))
            #expect(delete.label.contains(language == "de" ? "Konto löschen" : "Delete account"))
            for node in [consent, analytics, delete] { #expect(node.frame.width >= 44 && node.frame.height >= 44) }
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

    /// The owner's path on PR #255 (device test, 19 Dec): the policy in force is 2026-12-17 (API.md D440), which names sex
    /// and weight (D433), and the account consented to it on the list that names them. Body and baselines → Weight → a new
    /// value → Save; leave the page; relaunch (same platform, defaults and store; a new environment); Body and baselines
    /// shows the new weight. Before the fix the app didn't know 2026-12-17 names them, kept the weight in memory only and
    /// closed the editor as saved: the relaunch lost it.
    @Test func aChangedWeightSurvivesARelaunchUnderTheCurrentPolicy() async throws {
        let version = "2026-12-17"
        let rig = DirectionProfileTestRig()
        // The platform serves the user it holds (`MockData.user`, 78.2 kg from Apple Health) and applies each PATCH to it.
        rig.api.meAnswer = nil
        rig.api.enforcesConsent = true
        rig.api.remoteConfig.privacyPolicyVersion = version
        rig.api.accountConsent = Consent(policyVersion: version, grantedAt: MockData.consentedAt)
        // A recompute answers at once, so the rescore after the save doesn't wait on the score polling clock.
        rig.api.faults["recompute"] = .init(.status(429, retryAfter: nil))
        await rig.ready()
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true, list: ConsentState.bodyDetailsList,
                                  grant: MockData.consentedAt)
        try await hosted(rig, at: .body) { window in
            try await activate("weight", in: window)
            try await window.wait("The weight editor is presented") { window.presentedView != nil }
            try await window.waitForTransitions()
            try await window.wait("The weight editor's field is there") { editField(in: window) != nil }
            let field = try #require(editField(in: window))
            let previousKey = window.window.windowScene?.keyWindow
            window.window.makeKey()
            defer { previousKey?.makeKey() }
            try #require(window.window.isKeyWindow && field.becomeFirstResponder() && field.isFirstResponder)
            field.selectedTextRange = field.textRange(from: field.beginningOfDocument, to: field.endOfDocument)
            field.insertText("81.5")
            field.resignFirstResponder()
            try await window.wait("The new weight enables Save") { editSave(in: window)?.isEnabled == true }
            try #require(editSave(in: window)?.activate() == true)
            try await window.wait("The editor closes as saved") { window.presentedView == nil }
            let row = try await control("weight", in: window)
            #expect((row.label + (row.value ?? "")).contains("81.5"))
        }
        #expect(rig.api.mePatches.contains { $0.weightKg == .some(81.5) }, "the weight left for the account")

        let relaunched = DirectionProfileTestRig(relaunching: rig)
        await relaunched.ready()
        try await hosted(relaunched, at: .body) { window in
            let row = try await control("weight", in: window)
            let spoken = row.label + (row.value ?? "")
            #expect(spoken.contains("81.5") && spoken.contains("kg"), "after the relaunch: \(spoken)")
        }
    }

    private func editSave(in window: HostedWindow) -> HostedWindow.Node? {
        guard let sheet = window.presentedView else { return nil }
        return window.nodes(in: sheet).first { $0.identifier == "direction.profile.edit.save" }
    }

    private func editField(in window: HostedWindow) -> UITextField? {
        guard let sheet = window.presentedView else { return nil }
        _ = window.nodes(in: sheet)
        func find(_ view: UIView) -> UITextField? {
            if let field = view as? UITextField { return field }
            return view.subviews.lazy.compactMap(find).first
        }
        return find(sheet)
    }

    @Test func voiceOverStepsAcrossBothHandlesSaveAfterTheLastStep() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        await rig.ready()
        let planner = rig.screens.bedtime
        let owner = planner.owner
        var schedule = planner.draft
        schedule.wake = Array(repeating: "06:30", count: 7)
        try #require(planner.commit(schedule, for: owner))
        try await hosted(rig, at: .bedtime) { window in
            let label = DirectionUnwiredNotice.localized("wake", locale: rig.locale)
            try await window.wait("The wake handle is adjustable") {
                window.nodes().contains { $0.label == label && $0.isAdjustable }
            }
            let wake = try #require(window.nodes().first { $0.label == label && $0.isAdjustable })
            #expect(wake.frame.width >= 44 && wake.frame.height >= 44)
            wake.increment()
            let firstDeadline = rig.clock.now().addingTimeInterval(0.3)
            try await window.wait("The first step updates the dial with a save pending") {
                window.nodes().contains { $0.label == label && $0.value == DirectionSleepClock.spokenTime(395, locale: rig.locale) }
                    && rig.clock.pendingDeadlines.contains(firstDeadline)
            }
            #expect(planner.schedule?.wake == schedule.wake)
            rig.clock.advance(by: .milliseconds(200))
            let bedtimeLabel = DirectionUnwiredNotice.localized("bedtime", locale: rig.locale)
            let bedtime = try #require(window.nodes().first { $0.label == bedtimeLabel && $0.isAdjustable })
            bedtime.increment()
            let lastDeadline = rig.clock.now().addingTimeInterval(0.3)
            try await window.wait("The second handle replaces the pending save") {
                !rig.clock.pendingDeadlines.contains(firstDeadline) && rig.clock.pendingDeadlines.contains(lastDeadline)
            }
            rig.clock.advance(by: .milliseconds(200))
            #expect(planner.schedule?.wake == schedule.wake)
            rig.clock.advance(by: .milliseconds(101))
            try await window.wait("The adjusted wake time is saved") {
                planner.owner == owner && planner.schedule?.wake == Array(repeating: "06:40", count: 7)
            }
        }
    }

    @Test func failedExportShowsTheSharedError() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let reads = rig.api.count("me")
        rig.api.faults["me"] = .init(.status(503, retryAfter: nil))
        try await hosted(rig, at: .privacy) { window in
            try await activate("export", in: window)
            try await window.wait("The export error is on the page") {
                rig.screens.profile.exportError.map { window.node($0) != nil } == true
            }
            #expect(rig.api.count("me") == reads + 1 && rig.screens.profile.exported == nil)
        }
    }

    @Test(arguments: [
        DirectionProfileRoute.body, .goal, .account, .notifications, .units, .bedtime, .devices, .privacy,
    ])
    func openD2PagesDropThePreviousAccount(_ route: DirectionProfileRoute) async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true, .pushEnabled: true])
        await rig.ready()
        try await hosted(rig, at: route) { window in
            let title = DirectionUnwiredNotice.localized(route.titleKey, locale: rig.locale)
            try await window.wait("The first account's page is open") { window.node(title, exactly: true) != nil }
            let old = try #require(rig.input().live)
            let formerBody = try #require(old.body.first { $0.id == "weight" }?.save)
            let formerPush = try #require(old.notifications.categories.first { $0.id == "MORNING_SCORE" }?.isOn)
            try await rig.switchToB()
            rig.state.openProfile()
            try await window.wait("The second account opens its own page") { window.node(title, exactly: true) != nil }
            for node in window.nodes() {
                let spoken = node.label + (node.value ?? "")
                #expect(!spoken.contains("Account A") && !spoken.contains("a@example.test") && !spoken.contains("72 kg"))
            }
            _ = await formerBody("73")
            formerPush.wrappedValue = false
            old.selectGoal(DirectionProfileGoal.strength.rawValue)
            await Task.yield()
            #expect(rig.api.count("patchMe") == 0 && rig.api.count("patchNotifications") == 0)
        }
    }

    private func hosted(_ rig: DirectionProfileTestRig, at route: DirectionProfileRoute, locale: Locale? = nil,
                        body: (HostedWindow) async throws -> Void) async throws {
        rig.state.showsProfile = true
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, rig.root(at: route, locale: locale), body: body)
    }

    private func control(_ id: String, in window: HostedWindow) async throws -> HostedWindow.Node {
        let identifier = "direction.profile." + id
        try await window.wait("Profile row \(id)") { window.nodes().contains { $0.identifier == identifier } }
        return try #require(window.nodes().first { $0.identifier == identifier })
    }

    private func sheetControl(_ id: String, in window: HostedWindow) async throws -> HostedWindow.Node {
        try await window.wait("Consent control \(id)") { window.nodes().contains { $0.identifier == id } }
        return try #require(window.nodes().first { $0.identifier == id })
    }

    private func activate(_ id: String, in window: HostedWindow) async throws {
        let node = try await control(id, in: window)
        try #require(node.activate())
    }

    private func confirm(_ key: String.LocalizationValue, dialogTitle: String? = nil, dismissFirst: Bool = false,
                         in window: HostedWindow) async throws {
        let title = String(localized: key, locale: Locale(identifier: "en"))
        var dialog: UIAlertController?
        try await window.wait(dialogTitle ?? "Confirmation for \(title)") {
            dialog = alert(in: window.host)
            return (dialogTitle == nil || dialog?.title == dialogTitle) && dialog?.actions.contains { $0.title == title } == true
        }
        let alert = try #require(dialog)
        let action = try #require(alert.actions.first { $0.title == title })
        // Hosted accessibility cannot activate the system's confirmation buttons. Call the UIKit action
        // the way the other hosted Profile confirmation tests do.
        typealias Handler = @convention(block) (UIAlertAction) -> Void
        let handler = try #require(action.value(forKey: "handler") as AnyObject?)
        let run = { unsafeBitCast(handler, to: Handler.self)(action) }
        if dismissFirst, alert.presentingViewController != nil {
            // Let UIKit finish dismissing the action sheet before its handler asks to present the next one.
            await withCheckedContinuation { continuation in
                alert.dismiss(animated: false) {
                    run()
                    continuation.resume()
                }
            }
        } else {
            run()
            if alert.presentingViewController != nil { alert.dismiss(animated: false) }
        }
    }

    private func alert(in controller: UIViewController) -> UIAlertController? {
        if let alert = controller as? UIAlertController { return alert }
        if let presented = controller.presentedViewController, let alert = alert(in: presented) { return alert }
        return controller.children.lazy.compactMap { alert(in: $0) }.first
    }
}

@MainActor
@Observable
private final class TrackerPickerDraft {
    var edited: AnyView?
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
