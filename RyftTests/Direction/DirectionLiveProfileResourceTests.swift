#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveProfileResourceTests {
    nonisolated private static let pages: [DirectionProfileRoute] = [
        .body, .goal, .account, .notifications, .units, .appIcon, .bedtime, .devices, .appleHealth,
        .privacy, .whatsNew, .scores, .help, .legal, .advanced,
    ]

    @Test func profileCarriesBundleAndAccountValues() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        rig.notifier.status = .authorized
        rig.api.remoteConfig.privacyPolicyVersion = "2026-12-01"
        await rig.ready()
        await rig.screens.push.refresh()
        try seedProfile(rig)
        await rig.screens.profileNotifications.load()
        let input = rig.input()
        let resources = try #require(input.resources)
        #expect("\(resources.version) (\(resources.build))" == ProfileView.version)
        #expect(resources.version == AppInfo.marketingVersion && resources.build == AppInfo.build)
        #expect(resources.policyVersion == "2026-12-01")
        #expect(input.data.sourceCount == 2 && input.devices?.sources?.count == 2)
        #expect(resources.syncDate == rig.state.appleHealthLastSync)
        #expect(input.devices?.lastSync == rig.screens.profile.lastSyncText)
        #expect(input.data.syncStatus?.contains("Account A sensor") == true)
        #expect(input.live?.notificationsEnabled == true)
        #expect(rig.screens.profileAccountSettings.goal == .strength && input.settings.goal == .strength)
        #expect(input.live?.goalSelection == DirectionProfileGoal.strength.rawValue)

        rig.notifier.status = .denied
        await rig.screens.push.refresh()
        #expect(rig.input().live?.notificationsEnabled == false)
    }

    @Test func deviceClockFollowsTodayWhenTheStatusSnapshotLags() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        let remote = rig.clock.now()
        rig.env.settings.lastSync = remote.addingTimeInterval(-1800)
        #expect(rig.input().resources?.syncDate == remote)
        let upload = remote.addingTimeInterval(1800)
        rig.clock.set(upload)
        rig.env.settings.lastSync = upload
        let input = rig.input()
        #expect(input.resources?.syncDate == rig.screens.homeSync.lastSync)
        #expect(input.resources?.syncDate == upload)
        #expect(input.devices?.lastSync == rig.screens.profile.lastSyncText)
        try await rig.switchToB()
        #expect(rig.input().resources?.syncDate == nil)
    }

    @Test(arguments: [false, true])
    func devicesOmitOnlyTheDuplicateTimestamp(offline: Bool) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        let time = rig.clock.now()
        let line: DirectionSyncLine = offline ? .offline(lastSynced: time) : .stale(lastSynced: time)
        let header = DirectionSyncHeader(line: line, now: { time.addingTimeInterval(86400) })
        let page = DirectionProfilePage(.devices, profile: rig.input())
            .environment(\.directionSyncHeader, header)
            .environment(\.timeZone, .gmt)
            .directionPresented()
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, rig.hosting(page)) { window in
            _ = try await control("direction.devices.syncNow", in: window)
            let stamp = DirectionDetailFormat.syncStamp(time, now: header.now(), locale: rig.locale, timeZone: .gmt)
            let caption = DirectionDetailFormat.text("last_sync_time_and_sources", locale: rig.locale, stamp, Int64(2))
            #expect(window.nodes().contains { $0.label.contains(caption) })
            #expect((node(DirectionCatchUpBanner.identifier, in: window) != nil) == offline)
        }
    }

    @Test func releaseNotesUseTheBundleVersionAsAKey() throws {
        let notes = try #require(DirectionReleaseNotes.notes(for: "1.0"))
        #expect(notes.highlights.count == 3)
        #expect(DirectionReleaseNotes.notes(for: "1.0.0")?.month == notes.month)
        #expect(DirectionReleaseNotes.notes(for: "1.1.0")?.highlights == notes.highlights)
        #expect(DirectionReleaseNotes.notes(for: "1.0.1") == nil && DirectionReleaseNotes.notes(for: "1.2.0") == nil)
    }

    @Test(arguments: Self.pages)
    func livePagesHaveNoConnectionPlaceholder(_ page: DirectionProfileRoute) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        try await withPage(page, rig: rig) { window in
            let title = DirectionUnwiredNotice.localized(page.titleKey, locale: rig.locale)
            try await window.wait("Profile page is visible") { window.node(title, exactly: true) != nil }
            #expect(node("direction.notConnected", in: window) == nil)
        }
    }

    @Test func profileShowsLoadingUntilTheAccountArrives() async throws {
        let rig = DirectionProfileTestRig()
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeMeRead = { await hold.wait() }
        let load = Task { await rig.ready() }
        try #require(await eventually { hold.waiting == 1 })
        let profile = rig.root()
        rig.state.openProfile()
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, profile) { window in
            try await window.wait("Profile loading is displayed") {
                window.node(DirectionUnwiredNotice.localized("profile", locale: rig.locale), exactly: true) != nil
                    && node("direction.profile.row.goal", in: window) == nil
            }
            hold.release()
            await load.value
            try await window.wait("The loaded Profile has its goal row") { node("direction.profile.row.goal", in: window) != nil }
        }
    }

    @Test func aFailedAccountReadLeavesProfileAndPrivacyReachable() async throws {
        let rig = DirectionProfileTestRig()
        rig.api.faults["me"] = .init(.status(503, retryAfter: 60))
        await rig.ready()
        #expect(rig.env.reads.states[.me]?.lastError?.status == 503)
        #expect(rig.state.user == nil)
        rig.state.openProfile()
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, rig.root()) { window in
            let goal = try await control("direction.profile.row.goal", in: window)
            #expect(goal.label.contains("—") || goal.value == "—")
            let more = try await control("direction.profile.more", in: window)
            try #require(more.activate())
            let logOut = try await control("direction.profile.logOut", in: window)
            #expect(logOut.isEnabled)
            _ = try await control("direction.profile.row.help_and_feedback", in: window)
            let privacy = try await control("direction.profile.row.privacy_and_data", in: window)
            try #require(privacy.activate())
            let consent = try await control("direction.profile.consent", in: window)
            let delete = try await control("direction.profile.deleteAccount", in: window)
            #expect(consent.isEnabled && delete.isEnabled && rig.input().live?.privacy.withdraw.disabled == false)
        }
    }

    @Test func liveLegalOmitsThePrototypePlaceholder() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try await withPage(.legal, rig: rig) { window in
            _ = try await control("direction.profile.policy", in: window)
            for key in ["1_what_ryft_processes", "2_why", "3_your_rights"] {
                #expect(window.node(DirectionUnwiredNotice.localized(key, locale: rig.locale), exactly: true) != nil)
            }
            for key in ["placeholder", "this_page_stands_for_privacy_policy_terms_an"] {
                #expect(window.node(DirectionUnwiredNotice.localized(key, locale: rig.locale), exactly: true) == nil)
            }
        }
    }

    @Test func deferredHealthDoesNotShowOldSourcesAsConnected() async throws {
        let rig = DirectionProfileTestRig()
        rig.health.access = .asked
        rig.env.settings.healthIntroDone = true
        rig.env.settings.healthIntroDeclined = true
        await rig.ready()
        try seedProfile(rig)
        await rig.screens.profile.devices.refreshHealthStatus()
        let input = rig.input()
        #expect(input.resources?.appleHealthConnected == false)
        #expect(input.devices?.streams.allSatisfy { $0.arriving == nil } == true)
        #expect(input.devices?.sources?.count == 2)
    }

    @Test func profileReconnectIsExplicitAndCanRetry() async throws {
        let rig = DirectionProfileTestRig()
        rig.env.settings.healthIntroDone = true
        rig.health.authorizationResult = .success(.notAsked)
        await rig.ready()
        try seedProfile(rig)
        #expect(rig.health.authorizationRequests == 0)
        let action = "direction.appleHealth.connect"
        try await withPage(.appleHealth, rig: rig) { window in
            try await expectHitArea(action, in: window)
            let first = try await control(action, in: window)
            try #require(first.activate())
            _ = try await control("direction.appleHealth.retry", in: window)
            #expect(rig.env.settings.healthIntroDeclined)
            #expect(rig.health.authorizationRequests == 1)
            rig.health.authorizationResult = .success(.asked)
            let second = try await control(action, in: window)
            try #require(second.activate())
            try await window.wait("Only the completed choice reopens Apple Health") {
                node(action, in: window) == nil && HealthBootstrap.isEligible(in: rig.env)
            }
            #expect(rig.health.authorizationRequests == 2)
            #expect(rig.input().devices?.connectHealth == nil)
        }
    }

    @Test func profileReconnectRechecksTheGateWhenIOSAnswers() async throws {
        let rig = DirectionProfileTestRig()
        rig.env.settings.healthIntroDone = true
        await rig.ready()
        try seedProfile(rig)
        let devices = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale)
        let blocked = devices.input(openHealth: {}, directGate: { .policyUnknown })
        #expect(blocked.connectHealth == nil)
        let input = devices.input(openHealth: {}, directGate: {
            rig.health.authorizationRequests == 0 ? nil : .policyUnknown
        })
        let connect = try #require(input.connectHealth)
        let connected = await connect()
        #expect(!connected)
        #expect(rig.health.authorizationRequests == 1)
        #expect(rig.env.settings.healthIntroDeclined)
    }

    @Test func staleProfileConnectionDoesNotAskForAnotherAccount() async throws {
        let rig = DirectionProfileTestRig()
        rig.env.settings.healthIntroDone = true
        await rig.ready()
        try seedProfile(rig)
        let connect = try #require(rig.input().devices?.connectHealth)
        try await rig.switchToB()
        let connected = await connect()
        #expect(!connected)
        #expect(rig.health.authorizationRequests == 0)
    }

    @Test func healthReadStatusIsSharedAcrossMoreAndDevicesWithoutWorkoutWrites() async throws {
        let rig = DirectionProfileTestRig()
        rig.health.access = .asked
        rig.health.allowsWorkoutWrites = false
        rig.env.settings.healthIntroDone = true
        rig.env.settings.healthIntroDeclined = false
        await rig.ready()
        try seedProfile(rig)
        await rig.screens.profile.devices.refreshHealthStatus()
        #expect(!rig.health.canWriteWorkouts)
        let connected = DirectionUnwiredNotice.localized("connected", locale: rig.locale)
        rig.state.openProfile()
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, rig.root()) { window in
            let more = try await control("direction.profile.more", in: window)
            try #require(more.activate())
            let health = try await control("direction.profile.row.apple_health", in: window)
            #expect(health.label.contains(connected) || health.value == connected)
            let devices = try await control("direction.profile.row.devices_and_sync", in: window)
            try #require(devices.activate())
            let row = try await control("direction.devices.appleHealth", in: window)
            #expect(row.label.contains(connected) || row.value == connected)

            var user = try #require(rig.state.user)
            user.sources.removeAll { $0.origin == .healthkit }
            // Through the read path, as the server would answer: a direct seed races the window's own reads.
            rig.api.meAnswer = user
            try await rig.state.repository.refreshUser(mode: .latest, userInitiated: true)
            let fallback = rig.screens.profile.devices.healthStatusText
            try await window.wait("Devices shows the permission status without HealthKit data") {
                guard let row = node("direction.devices.appleHealth", in: window) else { return false }
                return row.label.contains(fallback) || row.value == fallback
            }
        }
    }

    @Test func shareSyncLogConfirmsTheCopyAndClearsIt() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try await withPage(.help, rig: rig) { window in
            let id = "direction.profile.shareSyncLog"
            let row = try await control(id, in: window)
            try #require(row.activate())
            let copied = String(localized: "Copied", locale: rig.locale)
            let title = DirectionUnwiredNotice.localized("share_sync_log", locale: rig.locale)
            try await window.wait("The share row confirms the copy") {
                guard let row = node(id, in: window) else { return false }
                return row.label.contains(title) && (row.label.contains(copied) || row.value == copied)
            }
            rig.clock.advance(by: SyncDetailsModel.copiedFor)
            try #require(await eventually { !rig.screens.profile.syncDetails.copied })
        }
    }

    @Test func requestIDCopyUsesTheFullValueAndHonorsTheAccount() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        let copy = try #require(rig.input().resources?.copyRequestID)
        try await withPage(.help, rig: rig) { window in
            let request = try await control("direction.profile.requestID", in: window)
            let title = DirectionUnwiredNotice.localized("copy", locale: rig.locale)
            try #require(request.perform(action: title))
            #expect(UIPasteboard.general.string == "account-a-request")
        }
        try await rig.switchToB()
        let changeCount = UIPasteboard.general.changeCount
        copy()
        #expect(UIPasteboard.general.changeCount == changeCount)
        #expect(rig.input().resources?.copyRequestID == nil)
    }

    @Test(arguments: [DirectionProfileRoute.advanced, .help])
    func openProfilePagesDropOldAccountValues(_ page: DirectionProfileRoute) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        let before = rig.input()
        #expect(before.resources?.requestID == "account-a-request")
        #expect(before.data.name == "Account A" && before.data.syncStatus != nil)
        rig.state.openProfile()
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, rig.root(at: page)) { window in
            let id = page == .advanced ? "direction.profile.lastSync" : "direction.profile.requestID"
            let old = try await control(id, in: window)
            let previousValue = old.label + (old.value ?? "")
            #expect(!previousValue.contains("—"))
            try await rig.switchToB()
            rig.state.openProfile()
            try await window.wait("The resource page no longer shows the first account") {
                guard let current = node(id, in: window) else { return false }
                return current.label.contains("—") || current.value == "—"
            }
            #expect(rig.input().data.name == "Account B")
            #expect(rig.input().data.syncStatus == nil && rig.input().resources?.requestID == nil)
            #expect(!window.nodes().contains { $0.label.contains("Account A") || $0.label.contains("account-a-request") })
        }
    }

    @Test(arguments: [nil, false] as [Bool?])
    func nutritionOffOrUnknownHidesTheScoreRow(_ flag: Bool?) async throws {
        let rig = DirectionProfileTestRig(flags: flag.map { [.nutritionEnabled: $0] } ?? [:])
        await rig.ready()
        #expect(rig.input().resources?.nutritionEnabled == false)
        try await withPage(.scores, rig: rig) { window in
            _ = try await control("direction.profile.score.strain", in: window)
            #expect(node("direction.profile.nutritionScore", in: window) == nil)
            #expect(window.presentedView == nil)
        }
    }

    @Test(arguments: [ProfileSearchID.delete, .export, .logout])
    func searchingForSensitiveActionsOnlyNavigates(_ action: ProfileSearchID) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        rig.state.openProfile()
        let root = rig.root(locale: Locale(identifier: "de")).environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, root) { window in
            @MainActor func field(_ view: UIView) -> UITextField? {
                if let input = view as? UITextField, input.accessibilityIdentifier == "direction.profile.search" { return input }
                for child in view.subviews {
                    if let input = field(child) { return input }
                }
                return nil
            }
            try await window.wait("profile input") { field(window.window) != nil }
            let input = try #require(field(window.window))
            input.text = action == .delete ? "Konto löschen" : action == .export ? "Export" : "Abmelden"
            input.sendActions(for: .editingChanged)
            let result = try await control("direction.profile.search.result." + action.rawValue, in: window)
            if action == .delete {
                _ = input.delegate?.textFieldShouldReturn?(input)
            } else {
                try #require(result.activate())
            }
            let id = try #require(action.controlID)
            _ = try await control("direction.profile." + id, in: window)
            try await window.waitForTransitions()
            #expect(window.presentedView == nil)
            #expect(rig.input().live?.isCurrentAccount() == true)
        }
    }

    @Test func profileControlsMeetHitSizeAndSpeakTheirReadouts() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        try await withPage(.help, rig: rig) { window in
            for id in ["reportProblem", "requestFeature", "contactSupport", "shareSyncLog"] {
                try await expectHitArea("direction.profile." + id, in: window)
            }
            let support = try await control("direction.profile.contactSupport", in: window)
            let address = DirectionUnwiredNotice.localized("profile_support_email", locale: rig.locale)
            #expect(support.label.contains(address) || support.value == address)
            let request = try await control("direction.profile.requestID", in: window)
            #expect(request.label.contains("account-a-request") || request.value == "account-a-request")
        }
        try await withPage(.advanced, rig: rig) { window in
            for id in ["syncDetails", "rescore", "developerFlags", "catalogues"] {
                try await expectHitArea("direction.profile." + id, in: window)
            }
            let id = try await control("direction.profile.deviceID", in: window)
            let shortened = try #require(rig.input().resources?.deviceID)
            #expect(shortened == String(rig.env.settings.deviceId.uuidString.prefix(8)) + "…")
            #expect(id.label.contains(shortened) || id.value == shortened)
        }
        try await withPage(.appleHealth, rig: rig) { window in
            try await expectHitArea("direction.appleHealth.strengthWorkouts", in: window)
        }
        try await withPage(.legal, rig: rig) { window in
            try await expectHitArea("direction.profile.policy", in: window)
        }
    }

    @Test(arguments: ["en", "de"])
    func moreDisclosureIsNamedAndReachableAtAccessibilitySize(language: String) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        rig.state.openProfile()
        let locale = Locale(identifier: language)
        let root = rig.root(locale: locale).dynamicTypeSize(.accessibility2)
        try await HostedWindow.run(width: 320, height: 2400, usesPreviewEnvironment: false, root) { window in
            let more = try await control("direction.profile.more", in: window)
            let label = DirectionUnwiredNotice.localized("profile_all", locale: locale)
            #expect(label == (language == "de" ? "Alle Einstellungen" : "All settings"))
            #expect(more.label == label && more.traits.contains(.button) && more.isEnabled)
            #expect(more.frame.height >= 44 && more.frame.width >= 44)
            let general = DirectionUnwiredNotice.localized("profile_settings", locale: locale)
            var hasGeneralHeading = false
            var hasGeneralButton = false
            for node in window.nodes() where node.label == general {
                if node.traits.contains(.header) { hasGeneralHeading = true }
                if node.traits.contains(.button) { hasGeneralButton = true }
            }
            #expect(hasGeneralHeading)
            #expect(!hasGeneralButton)
            try #require(more.activate())
            _ = try await control("direction.profile.row.privacy_and_data", in: window)
            _ = try await control("direction.profile.row.help_and_feedback", in: window)
            _ = try await control("direction.profile.row.terms", in: window)
            _ = try await control("direction.profile.logOut", in: window)
        }
    }

    @Test(arguments: [false, true])
    func moreBackReturnsToProfileAndKeepsPullStatusScoped(offline: Bool) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        let line: DirectionSyncLine = offline ? .offline(lastSynced: nil) : .updating(lastSynced: nil)
        let header = DirectionSyncHeader(line: line, hidesUpdatingOn: .profile)
        var closed = false
        let profile = DirectionProfile(profile: rig.input(), onClose: { closed = true })
            .environment(\.directionSyncHeader, header)
            .directionPresented()
        let back = DirectionUnwiredNotice.localized("back", locale: rig.locale)
        let data = DirectionUnwiredNotice.localized("profile_settings", locale: rig.locale)
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, rig.hosting(profile)) { window in
            let more = try await control("direction.profile.more", in: window)
            try #require(more.activate())
            _ = try await control("direction.profile.row.help_and_feedback", in: window)
            try await window.waitForTransitions()
            var hasDataHeading = false
            var hasDataButton = false
            var hasBanner = false
            var buttons: [HostedWindow.Node] = []
            for node in window.nodes(exposedOnly: true) {
                if node.label == data {
                    if node.traits.contains(.header) { hasDataHeading = true }
                    if node.traits.contains(.button) { hasDataButton = true }
                }
                if node.identifier == DirectionCatchUpBanner.identifier { hasBanner = true }
                if node.label == back, node.traits.contains(.button) { buttons.append(node) }
            }
            #expect(hasDataHeading)
            #expect(!hasDataButton)
            #expect(hasBanner == offline)
            try #require(buttons.count == 1)
            let button = try #require(buttons.first)
            #expect(button.isEnabled && button.frame.width >= 44 && button.frame.height >= 44)
            try #require(button.activate())
            _ = try await control("direction.profile.more", in: window)
            try await window.waitForTransitions()
            #expect(!closed)
            #expect(node("direction.profile.more", in: window) != nil)
            #expect(node("direction.profile.row.privacy_and_data", in: window) != nil)
        }
    }

    @Test(arguments: [false, true])
    func helpReturnsThroughMoreWhenAccountReadFails(direct: Bool) async throws {
        let rig = DirectionProfileTestRig()
        rig.api.faults["me"] = .init(.status(503, retryAfter: 60))
        await rig.ready()
        try #require(rig.state.user == nil)
        rig.state.openProfile()
        let root = rig.root(at: direct ? .help : nil).environment(\.directionQuietMotion, true)
        let back = DirectionUnwiredNotice.localized("back", locale: rig.locale)
        let title = DirectionUnwiredNotice.localized("profile_settings", locale: rig.locale)
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, root) { window in
            if !direct {
                let more = try await control("direction.profile.more", in: window)
                try #require(more.activate())
                let help = try await control("direction.profile.row.help_and_feedback", in: window)
                try await window.waitForTransitions()
                try #require(help.activate())
            }
            let log = try await control("direction.profile.shareSyncLog", in: window)
            #expect(!log.traits.contains(.button))
            #expect(!log.activate())
            let support = try await control("direction.profile.contactSupport", in: window)
            #expect(support.isEnabled && support.traits.contains(.button))
            try await window.waitForTransitions()
            let fromHelp = try #require(window.node(back, exactly: true))
            try #require(fromHelp.activate())
            _ = try await control("direction.profile.row.privacy_and_data", in: window)
            _ = try await control("direction.profile.logOut", in: window)
            try await window.waitForTransitions()
            let heading = try #require(window.node(title, exactly: true))
            #expect(heading.traits.contains(.header))
            let fromMore = try #require(window.node(back, exactly: true))
            try #require(fromMore.activate())
            _ = try await control("direction.profile.more", in: window)
            #expect(rig.state.showsProfile)
        }
    }

    @Test func moreRowsExposeTheirControlsAndLiveValues() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        rig.state.openProfile()
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, rig.root()) { window in
            let goal = try await control("direction.profile.row.goal", in: window)
            let strength = DirectionUnwiredNotice.localized("build_strength", locale: rig.locale)
            #expect(goal.label.contains(strength) || goal.value == strength)
            let more = try await control("direction.profile.more", in: window)
            #expect(more.frame.height >= 44 && more.frame.width >= 44)
            try #require(more.activate())
            for row in ["rate_ryft", "terms", "licences"] {
                try await expectHitArea("direction.profile.row." + row, in: window)
            }
            let version = try await control("direction.profile.row.what_s_new", in: window)
            let displayVersion = DirectionDetailFormat.releaseVersion(AppInfo.marketingVersion)
            #expect(version.value == displayVersion || version.label.hasSuffix(displayVersion))
            #expect(node("direction.profile.row.advanced", in: window) != nil)
        }
    }

    @Test func profileReplaysIntroWithoutWritingFirstRun() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.state.selectedTab = .insights
        rig.state.openProfile()
        let account = try #require(rig.auth.accountID)
        let done = "onboarding.firstRunDone." + account
        let resume = "onboarding.directionResume." + account
        let previous = rig.env.defaults.bool(forKey: done)
        let root = rig.root(at: .scores)
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, root) { window in
            let pages = DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: rig.locale).pages
            for page in pages {
                let next = try await control("intro.next." + page.rawValue, in: window)
                if page == .welcome { #expect(node("intro.back", in: window) == nil) }
                try #require(next.activate())
            }
            try await window.wait("Profile closes on Today") { rig.state.selectedTab == .today && !rig.state.showsProfile }
            #expect(rig.env.defaults.bool(forKey: done) == previous && rig.env.defaults.data(forKey: resume) == nil)
        }
    }

    @Test(arguments: [ScoreGuideSection.recovery, .sleep, .strain])
    func aScoreRowReplaysTheCorrespondingIntroPage(_ section: ScoreGuideSection) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        try seedProfile(rig)
        try await withPage(.scores, rig: rig) { window in
            let row = try await control("direction.profile.score." + section.rawValue, in: window)
            #expect(row.frame.height >= 44 && row.frame.width >= 44)
            try #require(row.activate())
            try await window.wait("The guide opens at the chosen explanation") {
                node("intro.heading." + section.rawValue, in: window) != nil
            }
        }
    }

    @Test func workoutChoiceUsesTrainingPreferenceAndOnePermissionRequest() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let export = DirectionLiveWorkoutExport()
        let owner = AccountBinding(rig.env)
        let choice = export.binding(in: rig.env, owner: owner)
        let training = WorkoutHealthExport(health: rig.health, defaults: rig.defaults, account: { owner.account })
        choice.wrappedValue = true
        choice.wrappedValue = true
        try #require(await eventually { !export.requestingAccess })
        #expect(choice.wrappedValue && training.isWriting)
        #expect(rig.health.writeRequests == 1)
        choice.wrappedValue = false
        #expect(training.choice == .off)
        try await rig.switchToB()
        choice.wrappedValue = true
        #expect(!choice.wrappedValue && rig.health.writeRequests == 1)
        #expect(!export.binding(in: rig.env, owner: AccountBinding(rig.env)).wrappedValue)
    }

    @Test(arguments: [false, true])
    func aLateWorkoutPermissionDoesNotReplaceANewerChoiceOrAccount(switchAccount: Bool) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let hold = RequestHold()
        defer { hold.release() }
        rig.health.beforeWorkoutWriteAccess = { await hold.wait() }
        let export = DirectionLiveWorkoutExport()
        let owner = AccountBinding(rig.env)
        let toggle = export.binding(in: rig.env, owner: owner)
        let key = WorkoutHealthExport.keyPrefix + (try #require(owner.account))
        toggle.wrappedValue = true
        try #require(await eventually { hold.waiting == 1 })
        if switchAccount {
            try await rig.switchToB()
        } else {
            toggle.wrappedValue = false
        }
        hold.release()
        try #require(await eventually { !export.requestingAccess })
        #expect(rig.defaults.string(forKey: key) == (switchAccount ? nil : "off"))
        #expect(!export.binding(in: rig.env, owner: AccountBinding(rig.env)).wrappedValue)
    }

    /// Profile → Training and Profile → Apple Health show the same preference. A permission answer that comes back late
    /// for one switch cannot replace an Off chosen meanwhile on the other.
    @Test(arguments: [false, true])
    func aLateWorkoutPermissionOnOneSwitchKeepsANewerOffOnTheOther(fromTraining: Bool) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let hold = RequestHold()
        defer { hold.release() }
        rig.health.beforeWorkoutWriteAccess = { await hold.wait() }
        let export = DirectionLiveWorkoutExport()
        let input = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: rig.locale)
            .input(prompts: ProfilePrompts(), appIcons: DirectionAppIconPicker(client: DirectionMemoryAppIcons()), policy: {},
                   signInMethods: {}, workoutExport: export)
        let training = try #require(input.live?.training.export)
        let health = try #require(input.resources?.saveWorkouts)
        let key = WorkoutHealthExport.keyPrefix + (try #require(AccountBinding(rig.env).account))

        (fromTraining ? training : health).wrappedValue = true
        try #require(await eventually { hold.waiting == 1 })
        (fromTraining ? health : training).wrappedValue = false
        hold.release()
        try #require(await eventually { !export.requestingAccess })
        #expect(rig.defaults.string(forKey: key) == "off")
        #expect(!training.wrappedValue && !health.wrappedValue)
    }

    @Test func refusedWorkoutWritePermissionShowsTheExistingHint() async throws {
        let rig = DirectionProfileTestRig()
        rig.health.allowsWorkoutWrites = false
        await rig.ready()
        try await withPage(.appleHealth, rig: rig) { window in
            let toggle = try await control("direction.appleHealth.strengthWorkouts", in: window)
            #expect(node("direction.appleHealth.writeAccessHint", in: window) == nil)
            try #require(toggle.activate())
            let hint = try await control("direction.appleHealth.writeAccessHint", in: window)
            #expect(hint.label == String(localized: "Allow it in Health → Sharing → Apps → RYFT → Workouts.", locale: rig.locale))
            #expect(rig.health.writeRequests == 1)
        }
    }

    @Test func rescoreUsesOneExistingRequestAndShowsTheFailure() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let attempts = rig.api.count("recompute")
        rig.api.faults["recompute"] = .init(.status(429, retryAfter: nil))
        try await withPage(.advanced, rig: rig) { window in
            let row = try await control("direction.profile.rescore", in: window)
            try #require(row.activate())
            _ = row.activate()
            try #require(await eventually { rig.screens.bodySettings.rescoreFailed })
            _ = try await control("direction.profile.error", in: window)
            #expect(rig.api.count("recompute") == attempts + 1)
        }
    }

    @Test func rescoreCannotAcquireTheNextAccountsToken() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let hold = RequestHold()
        defer { hold.release() }
        let auth = rig.auth
        rig.api.beforeRecompute = { [weak auth] in
            await hold.wait()
            _ = try await auth?.accessToken()
        }
        rig.api.faults["recompute"] = .init(.status(429, retryAfter: nil))
        let rescore = try #require(rig.input().resources?.rescore)
        let operation = Task { await rescore() }
        try #require(await eventually { hold.waiting == 1 })
        try await rig.switchToB()
        _ = try await auth.accessToken()
        hold.release()
        await operation.value
        #expect(rig.api.count("recompute") == 0)
    }

    @Test(arguments: [false, true])
    func featureRequestUsesTheExistingDraftCategoryForItsTitle(hasDraft: Bool) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let report = rig.screens.profile.report
        let message = hasDraft ? "An unsent report" : ""
        report.message = message
        report.category = .data
        try await withPage(.help, rig: rig) { window in
            let row = try await control("direction.profile.requestFeature", in: window)
            try #require(row.activate())
            let title = hasDraft ? String(localized: "Report a problem", locale: rig.locale)
                : DirectionUnwiredNotice.localized("request_a_feature", locale: rig.locale)
            try await window.wait("The feedback sheet opens") {
                window.presentedNodes()?.contains { $0.label == title } == true
            }
            #expect(report.message == message && report.category == (hasDraft ? .data : .idea))
            #expect(rig.api.count("feedback") == 0)
        }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"] != nil))
    func capturesLiveProfileD1() async throws {
        let environment = ProcessInfo.processInfo.environment
        let folder = try #require(environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"])
        let language = environment["RYFT_SHOT_LANG"] ?? "en"
        let locale = Locale(identifier: language)
        let frames: [(String, DirectionProfileRoute?)] = [
            ("134-1268", nil), ("134-1384", nil), ("144-2569", nil), ("138-1667", .whatsNew), ("138-1698", .scores),
            ("138-1769", .help), ("138-1827", .legal), ("144-3458", .advanced), ("138-1576", .appleHealth),
            ("138-1122", .body), ("138-1175", .goal), ("138-1217", .account), ("138-1261", .notifications),
            ("138-1306", .units), ("138-1425", .bedtime), ("138-1508", .devices), ("138-1623", .privacy),
        ]
        for (frame, route) in frames {
            let rig = DirectionProfileTestRig()
            let hold = RequestHold()
            defer { hold.release() }
            let load: Task<Void, Never>?
            if frame == "144-2569" {
                rig.api.beforeMeRead = { await hold.wait() }
                load = Task { await rig.ready() }
                try #require(await eventually { hold.waiting == 1 })
            } else {
                load = nil
                await rig.ready()
                try seedProfile(rig)
            }
            rig.state.openProfile()
            try await HostedWindow.run(width: 402, height: 874, usesPreviewEnvironment: false, rig.root(at: route, locale: locale)) { window in
                if frame == "134-1384" {
                    let more = try await control("direction.profile.more", in: window)
                    try #require(more.activate())
                    _ = try await control("direction.profile.row.devices_and_sync", in: window)
                }
                try await window.waitForTransitions()
                try await window.settle()
                window.window.layoutIfNeeded()
                let renderer = UIGraphicsImageRenderer(bounds: window.window.bounds)
                let image = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
                let png = try #require(image.pngData())
                try png.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(frame)-\(language).png"), options: .atomic)
            }
            hold.release()
            await load?.value
        }
    }

    private func seedProfile(_ rig: DirectionProfileTestRig) throws {
        let current = try #require(rig.state.user)
        let today = rig.clock.now()
        let sources = [
            UserSource(name: "Account A sensor", bundleId: nil, kinds: [.sleep], lastSeen: today, origin: .healthkit),
            UserSource(name: "Garmin", bundleId: nil, kinds: [.workout], lastSeen: today, origin: .direct),
        ]
        let user = User(id: current.id, name: "Account A", email: current.email, provider: current.provider, tz: current.tz,
                        maxHr: current.maxHr, sleepBaseMin: current.sleepBaseMin, notifications: current.notifications,
                        consent: current.consent, sources: sources, goal: .strength, servesBodyFields: true)
        rig.api.meAnswer = user
        rig.state.user = user
        let status = SyncStatus(gate: nil, lastSyncAt: today, lastSyncDevice: nil, latest: [:],
                                today: .init(day: DayFormat.string(from: today), state: .scored, scoredAt: today, modelVersion: "test"),
                                pendingDays: [], expectedWithinSec: 0, resyncRequestedAt: nil)
        rig.state.syncStatus = status
        rig.status.served(.init(date: today, method: "GET", path: "/v1/me", status: 200, requestID: "account-a-request"))
    }

    private func withPage(_ page: DirectionProfileRoute, rig: DirectionProfileTestRig,
                          body: (HostedWindow) async throws -> Void) async throws {
        rig.state.openProfile()
        let root = rig.root(at: page)
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, root) { window in
            if page == .scores {
                try #require(try await control("intro.close", in: window).activate())
            }
            try await body(window)
        }
    }

    private func expectHitArea(_ id: String, in window: HostedWindow) async throws {
        let node = try await control(id, in: window)
        #expect(node.frame.width >= 44 && node.frame.height >= 44)
    }

    private func control(_ id: String, in window: HostedWindow) async throws -> HostedWindow.Node {
        try await window.wait(id) { node(id, in: window) != nil }
        return try #require(node(id, in: window))
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == id }
    }
}
#endif
