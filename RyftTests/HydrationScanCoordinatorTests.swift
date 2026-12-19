import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct HydrationScanCoordinatorTests {
    @Test(arguments: [false, true])
    func hydrationAnalyticsCarryTheActionAndSourceWithoutStickerContents(half: Bool) async {
        let rig = HydrationRig()
        let scan = coordinator(rig)
        let stickerName = "Lemon water 0.5 l"
        let drinkKind = "coffee"
        let amount = 537
        let tag = rig.tag(name: stickerName, volume: amount, mode: .askHalf, type: drinkKind, caffeine: 83)
        rig.api.getTag = { id in
            guard id == tag.tagId else { throw APIError.http(404, "") }
            return tag
        }
        var tracked: [AnalyticsEvent] = []
        rig.env.analytics.onTrack = { tracked.append($0) }

        await scan.scanned(UUID())
        await scan.scanned(tag.tagId)
        scan.choose(half: half)
        scan.choose(half: !half)
        scan.undo()
        scan.undo()
        scan.quickAdd(volumeMl: amount, source: .card)
        scan.quickAdd(volumeMl: amount, source: .quickLog)
        scan.undo()

        #expect(tracked == [
            .hydrationAction(.tagScanUnknown, source: .nfc),
            .hydrationAction(.halfAnswered, source: .nfc),
            .hydrationAction(.tagScanLogged, source: .nfc),
            .hydrationAction(.undone, source: .nfc),
            .hydrationAction(.manualAdded, source: .card),
            .hydrationAction(.manualAdded, source: .quickLog),
            .hydrationAction(.undone, source: .quickLog),
        ])
        for event in tracked {
            for (key, value) in event.properties {
                #expect(AnalyticsCatalog.events[event.name]?[key]?.contains(value) == true)
                #expect(![stickerName, drinkKind, String(amount), "83", tag.tagId.uuidString].contains { value.contains($0) })
            }
        }
    }

    @Test(arguments: [false, true])
    func missingOrOtherAccountsStickerOffersSetupForThisAccount(_ configuredElsewhere: Bool) async throws {
        let rig = HydrationRig()
        let scan = coordinator(rig)
        let tag = rig.tag()
        let account = try #require(rig.env.auth.accountID)
        let otherAccount = UUID().uuidString
        let tags = configuredElsewhere ? [otherAccount: [tag.tagId: tag]] : [:]
        rig.api.getTag = { id in
            guard let tag = tags[account]?[id] else { throw APIError.http(404, "") }
            return tag
        }

        await scan.scanned(tag.tagId)

        #expect(rig.api.calls == [.getTag(tag.tagId)])
        #expect(scan.presented == .setup(tagID: tag.tagId, restoreRevision: nil))
        #expect(rig.store.liveTags.isEmpty)
        scan.completeSetup(rig.tagInput, logNow: false)
        await rig.store.sync()
        #expect(rig.api.calls.contains(.put(tag.tagId, 0)))
        #expect(rig.disk?.tags[tag.tagId]?.name == rig.tagInput.name)
        #expect(rig.store.todayLogs.isEmpty)
    }

    @Test func unknownOfflineStickerQueuesSetupAndLogsTheFirstDrinkByDefault() async {
        let rig = HydrationRig(online: false)
        let scan = coordinator(rig)
        let id = UUID()

        await scan.scanned(id)
        #expect(scan.presented == .setup(tagID: id, restoreRevision: nil))
        scan.completeSetup(rig.tagInput)

        #expect(scan.presented == nil)
        #expect(rig.api.calls.isEmpty)
        #expect(rig.disk?.queue.first?.write.tagID == id)
        #expect(rig.store.todayLogs.first?.tagId == id)
        #expect(rig.store.todayLogs.first?.source == .nfc)
        #expect(scan.banner?.volumeMl == 500)
    }

    @Test func fedTombstoneOffersRestoreWithItsRevision() async {
        let rig = HydrationRig()
        let tag = rig.tag(revision: 7, deleted: true)
        await rig.seed(tags: [tag])
        let scan = coordinator(rig)

        await scan.scanned(tag.tagId)
        #expect(scan.presented == .setup(tagID: tag.tagId, restoreRevision: 7))
        #expect(rig.api.calls.isEmpty)
        scan.completeSetup(rig.tagInput, logNow: false)
        await rig.store.sync()

        #expect(rig.api.calls.first == .restore(tag.tagId, 7))
        #expect(rig.store.tag(tag.tagId)?.revision == 8)
        #expect(rig.store.todayLogs.isEmpty)
    }

    @Test func setupAcceptsTheServerRevisionAndRebasesTheQueuedEditBeforeLogging() async throws {
        let rig = HydrationRig(online: false)
        let scan = coordinator(rig)
        let id = UUID()
        await scan.scanned(id)
        try #require(scan.presented == .setup(tagID: id, restoreRevision: nil))
        let setup = try #require(rig.store.setUpTag(id, input: rig.tagInput))
        #expect(rig.store.confirmedTag(for: setup) == nil)
        let edit = try #require(rig.store.updateTag(id, input: rig.tagInput.atRevision(1)))
        rig.api.put = { id, input in
            rig.tag(id: id, revision: input.revision == 0 ? 3 : input.revision + 1)
        }

        await rig.goOnline()

        #expect(rig.api.calls == [.put(id, 0), .put(id, 3), .changes(nil)])
        #expect(rig.store.confirmedTag(for: setup)?.revision == 3)
        #expect(rig.store.confirmedTag(for: edit)?.revision == 4)
        scan.finishSetup(logNow: true)
        await rig.store.sync()
        #expect(scan.presented == nil)
        #expect(scan.banner?.volumeMl == 500)
        #expect(rig.api.creates.map(\.tagId) == [id])
    }

    @Test func successfulLookupSavesTheStickerAndLogsIt() async {
        let rig = HydrationRig()
        let tag = rig.tag()
        rig.api.getTag = { _ in tag }
        let scan = coordinator(rig)

        await scan.scanned(tag.tagId)
        await rig.store.sync()

        #expect(rig.api.calls.first == .getTag(tag.tagId))
        #expect(rig.disk?.tags[tag.tagId] == tag)
        #expect(rig.api.creates.map(\.tagId) == [tag.tagId])
        #expect(scan.banner?.logID == rig.api.creates.first?.clientLogId)
    }

    @Test func lookupFailureLeavesSetupClosed() async {
        let rig = HydrationRig()
        rig.api.getTag = { _ in throw APIError.http(503, "", requestID: "test-request") }
        let scan = coordinator(rig)

        await scan.scanned(UUID())

        #expect(scan.presented == nil)
        #expect(scan.banner == nil)
        #expect(scan.notice == .configUnavailable)
        #expect(rig.store.syncFailureDetails?.contains("test-request") == true)
    }

    @Test(arguments: [false, true])
    func unknownPolicyKeepsUnknownStickersOutOfSetupAndLocalDrinksQueued(online: Bool) async throws {
        let rig = HydrationRig()
        let tag = rig.tag()
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(online)
        rig.env.hydrationGate = { _ in .policyUnknown }
        let scan = coordinator(rig)
        await scan.scanned(UUID())
        #expect(scan.notice == .configUnavailable && scan.presented == nil)
        #expect(rig.api.calls.isEmpty && rig.store.todayLogs.isEmpty)
        scan.dismissNotice()
        #expect(scan.notice == nil)

        rig.env.connectivityMonitor.update(false)
        await scan.scanned(tag.tagId)
        let logged = try #require(scan.banner?.logID)
        #expect(rig.disk?.queue.map(\.write.logID) == [logged])
        #expect(rig.api.calls.isEmpty)
    }

    @Test func lookupRechecksPolicyAtTheRequestBoundary() async {
        let rig = HydrationRig()
        let scan = coordinator(rig)
        let tag = rig.tag()
        rig.api.getTag = { _ in
            rig.env.hydrationGate = { _ in .policyUnknown }
            #expect(APIClient.hydrationRequestAllowed?() == false)
            return tag
        }
        await scan.scanned(tag.tagId)
        #expect(rig.api.calls == [.getTag(tag.tagId)])
        #expect(rig.store.liveTags.isEmpty && rig.store.todayLogs.isEmpty)
        #expect(scan.presented == nil && scan.notice == .configUnavailable)
    }

    @Test func anInviteGateCannotMaskAConsentRefusal() async {
        let rig = HydrationRig()
        let tag = rig.tag()
        await rig.seed(tags: [tag])
        rig.env.hydrationGate = { _ in .gate(.inviteRequired) }
        rig.env.consent.refused(.consentRequired, at: rig.clock.now())
        let scan = coordinator(rig)
        await scan.scanned(tag.tagId)
        await scan.scanned(UUID())
        #expect(rig.api.calls.isEmpty && rig.store.todayLogs.isEmpty && rig.disk?.queue.isEmpty == true)
        #expect(scan.banner == nil && scan.presented == nil)
        #expect(rig.env.hydrationWriteHold(.erasure) == .gate(.inviteRequired))
    }

    @Test func instantScanLogsOnceAndShowsProgress() async throws {
        let rig = HydrationRig()
        let tag = rig.tag(type: "tea", caffeine: 35)
        let previous = rig.log(volume: 250)
        await rig.seed(tags: [tag], logs: [previous])
        rig.env.connectivityMonitor.update(false)
        let scan = coordinator(rig)

        await scan.scanned(tag.tagId)

        let log = try #require(rig.store.recentLog(forTag: tag.tagId))
        let banner = try #require(scan.banner)
        #expect(rig.store.todayLogs.count == 2)
        #expect(rig.api.calls.isEmpty)
        #expect(log.source == .nfc && log.drinkType == "tea" && log.caffeineMg == 35)
        #expect(scan.hapticTrigger == 1)
        #expect(scan.presented == nil)
        #expect(banner.logID == log.clientLogId && banner.tagName == tag.name && banner.volumeMl == 500)
        #expect(banner.todayTotalMl == 750 && banner.goalMl == 2500 && banner.shownAt == rig.clock.now())
    }

    @Test(arguments: [true, false])
    func askModeWaitsForAPortionAndRoundsHalfAwayFromZero(_ half: Bool) async throws {
        let rig = HydrationRig()
        let tag = rig.tag(volume: 501, mode: .askHalf, type: "coffee", caffeine: 51)
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        let scan = coordinator(rig)

        await scan.scanned(tag.tagId)
        #expect(scan.presented == .askPortion(tag: tag))
        #expect(rig.store.todayLogs.isEmpty)
        scan.choose(half: half)

        let log = try #require(rig.store.todayLogs.first)
        #expect(log.volumeMl == (half ? 251 : 501))
        #expect(log.caffeineMg == (half ? 26 : 51))
        #expect(log.drinkType == "coffee")
        #expect(scan.banner?.volumeMl == log.volumeMl)
        #expect(scan.presented == nil)
    }

    @Test func scansAt120SecondsFindTheQueuedLogAndAt121SecondsLogAgain() async throws {
        let rig = HydrationRig()
        let tag = rig.tag()
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        let scan = coordinator(rig)
        await scan.scanned(tag.tagId)
        let first = try #require(scan.banner?.logID)

        rig.clock.advance(by: .seconds(120))
        await scan.scanned(tag.tagId)
        #expect(scan.presented == .duplicate(tag: tag, lastLogID: first))
        #expect(scan.banner == nil)
        #expect(rig.store.todayLogs.map(\.clientLogId) == [first])

        rig.clock.advance(by: .seconds(1))
        await scan.scanned(tag.tagId)
        #expect(scan.presented == nil)
        #expect(rig.store.todayLogs.count == 2)
        #expect(scan.hapticTrigger == 2)
    }

    enum DuplicateAction: CaseIterable, Sendable {
        case logAgain, changeLastToHalf, deleteLast
    }

    @Test(arguments: DuplicateAction.allCases)
    func duplicateActionsUseTheLastLog(_ action: DuplicateAction) async throws {
        let rig = HydrationRig()
        let tag = rig.tag(volume: 501, type: "coffee", caffeine: 51)
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        let scan = coordinator(rig)
        await scan.scanned(tag.tagId)
        let first = try #require(scan.banner?.logID)
        await scan.scanned(tag.tagId)

        switch action {
        case .logAgain:
            scan.logAgain()
            #expect(scan.banner?.logID != first)
            #expect(rig.store.todayLogs.count == 2)
            #expect(rig.store.todayTotalMl == 1002)
        case .changeLastToHalf:
            scan.changeLastToHalf()
            let log = try #require(rig.store.todayLogs.first)
            #expect(log.clientLogId == first && log.volumeMl == 251 && log.caffeineMg == 26)
        case .deleteLast:
            scan.deleteLast()
            #expect(rig.store.todayLogs.isEmpty)
        }
        #expect(scan.presented == nil)
    }

    @Test func quickAddLogsWaterAndBannerActionsAdjustAndUndo() async throws {
        let rig = HydrationRig(online: false)
        let scan = coordinator(rig)
        scan.quickAdd(volumeMl: 251)
        let first = try #require(scan.banner?.logID)
        let log = try #require(rig.store.todayLogs.first)
        #expect(log.source == .quickAdd && log.drinkType == "water" && log.tagId == nil && log.caffeineMg == nil)
        #expect(scan.banner?.tagName == nil)

        scan.adjustToHalf()
        #expect(scan.banner == nil)
        #expect(rig.store.todayLogs.first?.clientLogId == first && rig.store.todayTotalMl == 126)

        scan.quickAdd(volumeMl: 250)
        scan.undo()
        #expect(scan.banner == nil)
        #expect(rig.store.todayLogs.map(\.clientLogId) == [first])
    }

    @Test func halfStickerServingStaysAtHalfInTheBannerAndDuplicateSheet() async throws {
        let rig = HydrationRig()
        let tag = rig.tag(volume: 500, mode: .askHalf, type: "coffee", caffeine: 60)
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        let scan = coordinator(rig)
        await scan.scanned(tag.tagId)
        scan.choose(half: true)
        let banner = try #require(scan.banner)
        let before = try #require(rig.disk?.queue.first?.write)
        #expect(!rig.store.canAdjustToHalf(banner.logID, serving: banner.serving))
        scan.adjustToHalf()
        await scan.scanned(tag.tagId)
        #expect(scan.presented == .duplicate(tag: tag, lastLogID: banner.logID))
        #expect(!scan.canChangeLastToHalf)
        scan.changeLastToHalf()
        #expect(rig.disk?.queue.map(\.write) == [before])
        #expect(rig.store.todayLogs.first?.volumeMl == 250)
        #expect(rig.store.todayLogs.first?.caffeineMg == 30)

        await rig.goOnline()
        await scan.scanned(tag.tagId)
        #expect(scan.presented == .duplicate(tag: tag, lastLogID: banner.logID))
        #expect(!scan.canChangeLastToHalf)
        scan.changeLastToHalf()
        await rig.store.sync()
        #expect(rig.store.todayLogs.first?.volumeMl == 250)
        #expect(rig.store.todayLogs.first?.caffeineMg == 30)
        #expect(rig.api.creates.map(\.volumeMl) == [250])
        #expect(rig.api.patches.isEmpty)
    }

    @Test(arguments: [false, true])
    func failedDrinkSaveOnlyShowsSuccessAfterRetryPersistsIt(fromSticker: Bool) async throws {
        let disk = HydrationDocumentStore()
        let rig = HydrationRig(online: fromSticker, persistence: disk)
        let scan = coordinator(rig)
        let tag = rig.tag()
        if fromSticker {
            await rig.seed(tags: [tag])
            rig.env.connectivityMonitor.update(false)
        }
        var tracked: [AnalyticsEvent] = []
        rig.env.analytics.onTrack = { tracked.append($0) }
        disk.refusesWrites = true
        if fromSticker {
            await scan.scanned(tag.tagId)
        } else {
            scan.quickAdd(volumeMl: 250)
        }
        let log = try #require(rig.store.todayLogs.first)
        #expect(scan.banner == nil)
        #expect(scan.hapticTrigger == 0)
        #expect(scan.notice == .saveFailed)
        #expect(rig.store.hasUnsavedWrites)
        if fromSticker {
            #expect(rig.disk?.queue.isEmpty == true)
        } else {
            #expect(rig.disk == nil)
        }
        #expect(tracked.isEmpty)

        disk.refusesWrites = false
        scan.retrySave()
        scan.retrySave()
        #expect(scan.banner?.logID == log.clientLogId)
        #expect(scan.hapticTrigger == 1)
        #expect(scan.notice == nil)
        #expect(!rig.store.hasUnsavedWrites)
        #expect(rig.disk?.queue.map(\.write.logID) == [log.clientLogId])
        let event: AnalyticsEvent = fromSticker ? .hydrationAction(.tagScanLogged, source: .nfc)
            : .hydrationAction(.manualAdded, source: .quickLog)
        #expect(tracked == [event])
    }

    @Test(arguments: [AnalyticsHydrationSource.settings, .nfc], [false, true])
    func setupAndRestoreTrackTheSheetsSource(source: AnalyticsHydrationSource, restoring: Bool) async throws {
        let rig = HydrationRig(analyticsSink: FakeAnalyticsSink())
        let tag = rig.tag()
        if restoring { await rig.seed(tags: [rig.tag(id: tag.tagId, deleted: true)]) }
        var tracked: [AnalyticsEvent] = []
        rig.env.analytics.onTrack = { tracked.append($0) }
        let sheet = NFCTagSetupSheet(store: rig.store, tagID: tag.tagId, mode: restoring ? .restore(1) : .setup,
                                    source: source, preset: tag)
            .environment(\.appEnvironment, rig.env)
            .environment(\.locale, Locale(identifier: "en"))

        try await HostedWindow.run(width: 390, height: 844, sheet) { window in
            let title = restoring ? "Restore" : "Save"
            try await window.wait(title) { window.node(title, exactly: true) != nil }
            let button = try #require(window.node(title, exactly: true))
            #expect(button.activate())
            try await window.wait("confirmed sticker") { rig.store.tag(tag.tagId)?.revision == (restoring ? 2 : 1) }
            try await window.wait("sticker setup event") { !tracked.isEmpty }
            #expect(tracked == [.hydrationAction(.tagSetUp, source: source)])
        }
    }

    @Test(arguments: [false, true], [false, true])
    func anOfflineStickerSetupTracksOnceAfterTheSheetCloses(restoring: Bool, optedOut: Bool) async throws {
        let sink = FakeAnalyticsSink()
        let rig = HydrationRig(analyticsSink: sink)
        let tag = rig.tag()
        if restoring { await rig.seed(tags: [rig.tag(id: tag.tagId, deleted: true)]) }
        rig.env.connectivityMonitor.update(false)
        let source: AnalyticsHydrationSource = restoring ? .nfc : .settings
        let sheet = NFCTagSetupSheet(store: rig.store, tagID: tag.tagId, mode: restoring ? .restore(1) : .setup,
                                    source: source, preset: tag)
            .environment(\.appEnvironment, rig.env)
            .environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 390, height: 844, sheet) { window in
            let title = restoring ? "Restore" : "Save"
            try await window.wait(title) { window.node(title, exactly: true) != nil }
            let button = try #require(window.node(title, exactly: true))
            #expect(button.activate())
            try await window.wait("durable sticker write") { rig.disk?.queue.first?.write.tagID == tag.tagId }
            #expect(sink.captures.isEmpty)
            #expect(rig.disk?.queue.first?.setupAnalytics?.source == source)
        }

        if optedOut {
            rig.env.analytics.setOptIn(false)
            rig.env.analytics.setOptIn(true)
        }
        await rig.goOnline()
        await rig.store.sync()
        #expect(rig.store.tag(tag.tagId)?.revision == (restoring ? 2 : 1))
        #expect(rig.disk?.queue.isEmpty == true)
        let capture = FakeAnalyticsSink.Capture(name: "hydration_action", properties: ["action": "tag_set_up", "source": source.rawValue])
        #expect(sink.captures == (optedOut ? [] : [capture]))
    }

    @Test(arguments: [false, true])
    func bannerTimerStartsWhenTheBannerAppears(_ voiceOver: Bool) async throws {
        let rig = HydrationRig(online: false)
        let scan = coordinator(rig, voiceOver: voiceOver)
        let root = UUID()
        let workout = UUID()
        scan.surfaceAppeared(root)
        scan.surfaceAppeared(workout)
        #expect(scan.activeSurface == workout)
        scan.quickAdd(volumeMl: 250)
        rig.clock.advance(by: .seconds(31))
        await Task.yield()
        try #require(scan.banner != nil)
        #expect(rig.clock.pendingSleeps == 0)

        let seconds = voiceOver ? 30 : 4
        let deadline = rig.clock.now().addingTimeInterval(TimeInterval(seconds))
        scan.bannerAppeared()
        try #require(await eventually { rig.clock.pendingDeadlines == [deadline] })
        rig.clock.advance(by: .seconds(seconds - 1))
        #expect(scan.banner != nil)
        rig.clock.advance(by: .seconds(1))
        #expect(await eventually { scan.banner == nil })
        scan.surfaceDisappeared(workout)
        #expect(scan.activeSurface == root)
    }

    @Test(arguments: [false, true])
    func bannerExpiresAtFourSecondsOrThirtyWithVoiceOver(_ voiceOver: Bool) async throws {
        let rig = HydrationRig(online: false)
        let scan = coordinator(rig, voiceOver: voiceOver)
        let seconds = voiceOver ? 30 : 4
        let deadline = rig.clock.now().addingTimeInterval(TimeInterval(seconds))
        scan.quickAdd(volumeMl: 250)
        scan.bannerAppeared()
        try #require(await eventually { rig.clock.pendingDeadlines.contains(deadline) })

        rig.clock.advance(by: .seconds(seconds - 1))
        #expect(scan.banner != nil)
        rig.clock.advance(by: .seconds(1))
        #expect(await eventually { scan.banner == nil })
    }

    @Test func newerBannerSurvivesOlderBannersDeadline() async throws {
        let rig = HydrationRig()
        let tag = rig.tag()
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        let scan = coordinator(rig)
        scan.quickAdd(volumeMl: 250)
        scan.bannerAppeared()
        try #require(await eventually { rig.clock.pendingSleeps == 1 })

        rig.clock.advance(by: .seconds(3))
        let newDeadline = rig.clock.now().addingTimeInterval(4)
        await scan.scanned(tag.tagId)
        scan.bannerAppeared()
        try #require(await eventually { rig.clock.pendingDeadlines == [newDeadline] })
        rig.clock.advance(by: .seconds(1))
        #expect(scan.banner?.tagName == tag.name)
        rig.clock.advance(by: .seconds(3))
        #expect(await eventually { scan.banner == nil })
    }

    @Test func flagOffAndSignedOutScansDoNothing() async throws {
        let rig = HydrationRig()
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = false
        let scan = coordinator(rig)
        await scan.scanned(UUID())
        scan.quickAdd(volumeMl: 250)
        #expect(scan.presented == nil && scan.banner == nil && scan.hapticTrigger == 0)
        #expect(rig.api.calls.isEmpty)
        #expect(rig.store.todayLogs.isEmpty)

        let env = AppEnvironment.test(auth: .preview(signedIn: false), flags: [.hydrationEnabled: true])
        let signedOut = HydrationScanCoordinator(state: AppState(env: env), store: HydrationStore(env: env, api: rig.api))
        await signedOut.scanned(UUID())
        signedOut.quickAdd(volumeMl: 250)
        #expect(signedOut.presented == nil && signedOut.banner == nil && signedOut.hapticTrigger == 0)
        #expect(rig.api.calls.isEmpty)
    }

    @Test func signOutClearsThePresentationAndBanner() async throws {
        let harness = WipeHarness()
        harness.env.hydrationGate = { _ in nil }
        let flags = try #require(harness.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        harness.env.connectivityMonitor.update(false)
        let store = HydrationStore(env: harness.env, api: HydrationAPIFake())
        harness.state.forgetsAccountState { store.accountChanged() }
        let scan = HydrationScanCoordinator(state: harness.state, store: store, isVoiceOverRunning: { true })
        let tag = UUID()
        await scan.scanned(tag)
        try #require(scan.presented != nil)
        await harness.auth.signOut()
        await harness.signIn(WipeHarness.b)
        #expect(scan.presented == nil)

        scan.quickAdd(volumeMl: 250)
        try #require(scan.banner != nil)
        await harness.auth.signOut()
        await harness.signIn(WipeHarness.a)
        #expect(scan.banner == nil)
    }

    @Test func inFlightLookupCannotPresentForTheNextAccount() async throws {
        let harness = WipeHarness()
        harness.env.hydrationGate = { _ in nil }
        let flags = try #require(harness.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        let api = HydrationAPIFake()
        let store = HydrationStore(env: harness.env, api: api)
        harness.state.forgetsAccountState { store.accountChanged() }
        let scan = HydrationScanCoordinator(state: harness.state, store: store)
        let tag = HydrationRig().tag()
        let resume = AsyncStream<Void>.makeStream()
        defer { resume.continuation.finish() }
        api.getTag = { _ in
            for await _ in resume.stream {}
            return tag
        }

        let pending = Task { await scan.scanned(tag.tagId) }
        try #require(await eventually { api.calls == [.getTag(tag.tagId)] })
        await harness.auth.signOut()
        await harness.signIn(WipeHarness.b)
        resume.continuation.finish()
        await pending.value

        #expect(scan.presented == nil && scan.banner == nil && scan.hapticTrigger == 0)
        #expect(store.liveTags.isEmpty && store.todayLogs.isEmpty)
    }

    private func coordinator(_ rig: HydrationRig, voiceOver: Bool = false) -> HydrationScanCoordinator {
        HydrationScanCoordinator(state: AppState(env: rig.env), store: rig.store, isVoiceOverRunning: { voiceOver })
    }
}
