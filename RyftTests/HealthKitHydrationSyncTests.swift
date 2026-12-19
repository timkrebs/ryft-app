import Foundation
import Testing
@testable import Ryft

@Suite("Hydration in Apple Health")
@MainActor
struct HealthKitHydrationSyncTests {
    @Test func aDrinkErasureRemovesAppleHealthSamplesWithHydrationOff() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 30)
        await rig.store.refreshExternalWater()
        let saved = try #require(health.saved[id])
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = false
        rig.store.undo(id)
        sync.retryPending()
        #expect(await eventually { Set(health.deleted.flatMap { $0 }) == Set(saved.all) })
        #expect(health.requests == 1 && !sync.writesEnabled)
    }

    @Test func stoppingHealthWritesAfterRollbackCancelsPendingSavesAcrossRelaunch() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        rig.clock.set(MockData.today)
        let sync = try #require(rig.healthSync)
        let flags = try #require(rig.env.flags as? StaticFlags)
        await sync.setWritesEnabled(true)
        _ = rig.drink(caffeine: 50)
        flags.overrides[.hydrationEnabled] = false
        #expect(sync.hasStoredWriteOptIn && !sync.writesEnabled)
        await sync.setWritesEnabled(false)
        let reopened = HealthKitHydrationSync(env: rig.env, health: health, journal: rig.healthJournal)
        flags.overrides[.hydrationEnabled] = true
        reopened.connect(to: rig.store)
        await reopened.refreshExternalWater(for: rig.today)
        #expect(!reopened.hasStoredWriteOptIn && !reopened.writesEnabled)
        #expect(health.saves.isEmpty && health.requests == 1)
    }

    @Test func aFreshLaunchWithHydrationOffStillOffersTheStoredHealthOptOut() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        rig.clock.set(MockData.today)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        #expect(sync.hasStoredWriteOptIn && !sync.offersPrivacyOptOut)
        (rig.env.flags as? StaticFlags)?.overrides[.hydrationEnabled] = false
        let fresh = HealthKitHydrationSync(env: rig.env, health: health, journal: rig.healthJournal)
        try #require(fresh.hasStoredWriteOptIn && fresh.offersPrivacyOptOut)
        fresh.stopWriting()
        #expect(!fresh.offersPrivacyOptOut && !fresh.hasStoredWriteOptIn && health.requests == 1)
    }

    @Test func aFailedHealthOptOutStaysVisibleAndCanBeSavedOnRetry() async throws {
        let disk = HydrationDocumentStore()
        let health = Health()
        let rig = HydrationRig(online: false, persistence: disk, healthStore: health)
        rig.clock.set(MockData.today)
        let sync = try #require(rig.healthSync)
        let flags = try #require(rig.env.flags as? StaticFlags)
        await sync.setWritesEnabled(true)
        flags.overrides[.hydrationEnabled] = false
        disk.refusesWrites = true
        sync.stopWriting()
        #expect(sync.offersPrivacyOptOut && sync.optOutError == String(localized: "RYFT couldn't save this change. Try again."))
        let reopened = HealthKitHydrationSync(env: rig.env, health: health, journal: rig.healthJournal)
        #expect(reopened.hasStoredWriteOptIn)
        flags.overrides[.hydrationEnabled] = true
        #expect(!sync.writesEnabled && sync.healthSaveAuthorization() == nil)
        disk.refusesWrites = false
        sync.stopWriting()
        #expect(!sync.hasStoredWriteOptIn && sync.optOutError == nil)
        let saved = HealthKitHydrationSync(env: rig.env, health: health, journal: rig.healthJournal)
        #expect(!saved.hasStoredWriteOptIn)
    }

    @Test func writeAnalyticsOnlyTrackChanges() async throws {
        let rig = HydrationRig(online: false, healthStore: Health())
        let sync = try #require(rig.healthSync)
        var tracked: [AnalyticsEvent] = []
        rig.env.analytics.onTrack = { tracked.append($0) }

        await sync.setWritesEnabled(false)
        #expect(tracked.isEmpty)
        await sync.setWritesEnabled(true)
        await sync.setWritesEnabled(true)
        #expect(tracked == [.hydrationAction(.healthWriteOn, source: .settings)])
        await sync.setWritesEnabled(false)
        await sync.setWritesEnabled(false)
        #expect(tracked == [.hydrationAction(.healthWriteOn, source: .settings),
                            .hydrationAction(.healthWriteOff, source: .settings)])
    }

    @Test func writesOnStageWithTheLoggedTimeAndOnlyPositiveCaffeine() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let date = rig.clock.now()
        let first = rig.drink(volume: 500, caffeine: 75.5)
        let second = rig.drink(volume: 250, caffeine: 0)
        let third = rig.drink(volume: 100)
        await rig.store.refreshExternalWater()

        #expect(health.saves == [
            .init(log: first, waterMl: 500, caffeineMg: 75.5, date: date),
            .init(log: second, waterMl: 250, caffeineMg: nil, date: date),
            .init(log: third, waterMl: 100, caffeineMg: nil, date: date),
        ])
        #expect(sync.waterSampleID(for: first) == health.saved[first]?.water)
        #expect(health.saved[first]?.caffeine != nil)
        #expect(health.saved[second]?.caffeine == nil)
        #expect(health.saved[third]?.caffeine == nil)
        #expect(rig.api.calls.isEmpty)
    }

    @Test func permissionIsAskedOnceInSettingsAndDenialLeavesWritesOff() async throws {
        let health = Health()
        health.allowsWater = false
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        _ = rig.drink()
        await rig.store.refreshExternalWater()
        #expect(health.requests == 0)
        #expect(!sync.writesEnabled)
        #expect(!sync.writeAccessDenied)

        await sync.setWritesEnabled(true)
        #expect(!sync.writesEnabled)
        #expect(sync.writeAccessDenied)
        _ = rig.drink(caffeine: 50)
        await rig.store.refreshExternalWater()
        #expect(health.saves.isEmpty)

        await sync.setWritesEnabled(true)
        #expect(health.requests == 1)
        health.allowsWater = true
        await sync.setWritesEnabled(true)
        #expect(sync.writesEnabled)
        #expect(!sync.writeAccessDenied)
        health.allowsCaffeine = false
        let waterOnly = rig.drink(caffeine: 40)
        await rig.store.refreshExternalWater()
        #expect(health.saves.map(\.log) == [waterOnly])
        #expect(health.saved[waterOnly]?.caffeine == nil)
    }

    @Test func theSwitchAndSampleIDsAreRestoredFromTheirStores() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 35)
        await rig.store.refreshExternalWater()
        let saved = try #require(health.saved[id])

        let restored = HealthKitHydrationSync(env: rig.env, health: health, journal: rig.healthJournal)
        #expect(restored.writesEnabled)
        #expect(restored.waterSampleID(for: id) == saved.water)
        #expect(health.requests == 1)
    }

    @Test func undoWaitsForSaveAndDeletesOnlyThatDrinksIDsEvenWithTheSwitchOff() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let kept = rig.drink(caffeine: 12)
        await rig.store.refreshExternalWater()
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        health.beforeSave = {
            started.continuation.finish()
            for await _ in resume.stream {}
        }
        let undone = rig.drink(caffeine: 25)
        for await _ in started.stream {}
        await sync.setWritesEnabled(false)
        rig.store.undo(undone)
        resume.continuation.finish()
        await rig.store.refreshExternalWater()

        let ids = try #require(health.saved[undone])
        let caffeine = try #require(ids.caffeine)
        #expect(health.deleted == [[ids.water, caffeine]])
        #expect(sync.waterSampleID(for: undone) == nil)
        #expect(sync.waterSampleID(for: kept) == health.saved[kept]?.water)
        #expect(rig.store.todayLogs.map(\.clientLogId) == [kept])
    }

    @Test func aFeedTombstoneRemovesTheLocalSamples() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 30)
        await rig.store.refreshExternalWater()
        await rig.goOnline()
        let ids = try #require(health.saved[id])
        let caffeine = try #require(ids.caffeine)
        await sync.setWritesEnabled(false)

        let otherDeviceID = UUID()
        rig.api.pages = [.success(rig.page("tombstone", logs: [
            rig.log(id: id, revision: 3, deleted: true),
            rig.log(revision: 3, deleted: true, sampleID: otherDeviceID),
        ]))]
        await rig.store.sync()
        await rig.store.refreshExternalWater()

        #expect(health.deleted == [[ids.water, caffeine]])
        #expect(sync.waterSampleID(for: id) == nil)
    }

    @Test func halfReplacesALegacySampleInOrderAndMergesTheNewUUIDIntoTheOfflinePortionPatch() async throws {
        let health = Health()
        let originalRig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(originalRig.healthSync)
        await sync.setWritesEnabled(true)
        let id = originalRig.drink(caffeine: 81)
        await originalRig.store.refreshExternalWater()
        let original = try #require(health.saved[id])
        let caffeine = try #require(original.caffeine)
        await originalRig.goOnline()
        // Simulate an upgrade with the original UUID-only document and samples.
        let account = try #require(originalRig.env.auth.accountID)
        let identify = originalRig.healthJournal.accountKey(account)
        health.makeLegacy(.init(accountKey: identify, logID: id))
        struct LegacySettings: Encodable {
            let writesEnabled = true
            let requestedAccess = true
            let samples: [UUID: HydrationSampleIDs]
        }
        originalRig.env.persistence.saveDocument(LegacySettings(samples: [id: original]),
                                                key: HealthKitHydrationSync.stateKey(account), at: originalRig.clock.now())
        let rig = HydrationRig(online: false, persistence: originalRig.env.persistence, healthStore: health,
                               auth: originalRig.env.auth)

        rig.env.connectivityMonitor.update(false)
        rig.clock.advance(by: .seconds(60))
        rig.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: 81))
        await rig.store.refreshExternalWater()
        let replacement = try #require(health.saved[id])
        #expect(replacement != original)
        #expect(health.events == [.save(id), .delete([original.water, caffeine]), .save(id)])
        #expect(health.saves.last?.waterMl == 250)
        #expect(health.saves.last?.caffeineMg == 41)
        #expect(health.saves.last?.date == health.saves.first?.date)
        #expect(rig.disk?.queue.map(\.write) == [
            .patchLog(id, .init(revision: 2, volumeMl: 250, caffeineMg: .some(41),
                                healthkitSampleUuid: .some(replacement.water)))
        ])
        await rig.goOnline()
        #expect(rig.api.patches.last?.healthkitSampleUuid == .some(replacement.water))
    }

    @Test func halfWithTheSwitchOffRemovesTheFullSizeSamplesAndWritesNone() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 80)
        await rig.store.refreshExternalWater()
        let original = try #require(health.saved[id])
        let caffeine = try #require(original.caffeine)
        await sync.setWritesEnabled(false)

        rig.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: 80))
        await rig.store.refreshExternalWater()

        #expect(health.events == [.save(id), .delete([original.water, caffeine])])
        #expect(sync.waterSampleID(for: id) == nil)
    }

    @Test func anInFlightPortionPatchKeepsItsPayloadAndGetsAFollowUpWithTheNewUUID() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink()
        await rig.store.refreshExternalWater()
        await rig.goOnline()

        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        let rigAPI = rig.api
        // Suspend the API after the outbox has started the portion PATCH.
        rigAPI.beforePatch = {
            started.continuation.finish()
            for await _ in resume.stream {}
        }
        let saveStarted = AsyncStream<Void>.makeStream()
        let saveResume = AsyncStream<Void>.makeStream()
        health.beforeSave = {
            saveStarted.continuation.finish()
            for await _ in saveResume.stream {}
        }
        rig.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: nil))
        for await _ in saveStarted.stream {}
        for await _ in started.stream {}
        saveResume.continuation.finish()
        await rig.store.refreshExternalWater()
        let replacement = try #require(health.saved[id])
        let queue = try #require(rig.disk?.queue)
        #expect(queue.first?.attempted == true)
        #expect(queue.map(\.write) == [
            .patchLog(id, .init(revision: 2, volumeMl: 250)),
            .patchLog(id, .init(revision: 2, healthkitSampleUuid: .some(replacement.water))),
        ])
        resume.continuation.finish()
        await rig.store.sync()
        #expect(rig.api.patches.last?.healthkitSampleUuid == .some(replacement.water))
    }

    @Test func anOfflineCreateGetsItsUUIDPatchOnlyAfterTheServerKnowsIt() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink()
        await rig.store.refreshExternalWater()
        #expect(rig.disk?.queue.count == 1)
        #expect(rig.api.patches.isEmpty)

        await rig.goOnline()
        let uuid = try #require(health.saved[id]?.water)
        #expect(rig.api.calls.prefix(2).elementsEqual([.create(id), .patch(id)]))
        #expect(rig.api.patches == [.init(revision: 1, healthkitSampleUuid: .some(uuid))])
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func aSaveThatReturnsAfterConfirmationQueuesItsPatchOffline() async throws {
        let health = Health()
        let rig = HydrationRig(healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        health.beforeSave = {
            started.continuation.finish()
            for await _ in resume.stream {}
        }
        let id = rig.drink()
        for await _ in started.stream {}
        await rig.store.sync()
        #expect(rig.disk?.logs[id] != nil)
        rig.env.connectivityMonitor.update(false)
        resume.continuation.finish()
        await rig.store.refreshExternalWater()

        let uuid = try #require(health.saved[id]?.water)
        #expect(rig.api.patches.isEmpty)
        #expect(rig.disk?.queue.map(\.write) == [.patchLog(id, .init(revision: 1, healthkitSampleUuid: .some(uuid)))])
        await rig.goOnline()
        #expect(rig.api.patches.map(\.healthkitSampleUuid) == [.some(uuid)])
    }

    @Test func readsOnlyOtherAppsWaterWithinTheDayAndFallsBackSilently() async throws {
        let health = Health()
        let rig = HydrationRig(healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 30)
        await rig.store.refreshExternalWater()
        await rig.store.sync()
        let local = try #require(health.saved[id])
        let caffeine = try #require(local.caffeine)
        await sync.setWritesEnabled(false)
        let liveID = UUID()
        let deletedID = UUID()
        await rig.seed(logs: [rig.log(sampleID: liveID), rig.log(deleted: true, sampleID: deletedID)])
        let from = try #require(DayFormat.date(from: rig.today))
        let to = try #require(Calendar.current.date(byAdding: .day, value: 1, to: from))
        let other = "com.example.water"
        let own = "com.example.ryft"
        health.water = [
            .init(id: UUID(), bundle: other, start: from, ml: 100.25),
            .init(id: UUID(), bundle: other, start: to.addingTimeInterval(-1), ml: 200.25),
            .init(id: UUID(), bundle: other, start: from.addingTimeInterval(-1), ml: 900),
            .init(id: UUID(), bundle: other, start: to, ml: 900),
            .init(id: UUID(), bundle: own, start: from, ml: 900),
            .init(id: UUID(), bundle: own + ".widget", start: from, ml: 900),
        ] + [local.water, caffeine, liveID, deletedID].map {
            .init(id: $0, bundle: other, start: from, ml: 900)
        }
        await rig.store.refreshExternalWater()
        #expect(health.lastExclusions == Set([local.water, caffeine, liveID, deletedID]))
        #expect(rig.store.todayRyftMl == 1_000)
        #expect(rig.store.todayHealthMl == 301)
        #expect(rig.store.todayTotalMl == 1_301)

        health.readFails = true
        await rig.store.refreshExternalWater()
        #expect(rig.store.todayTotalMl == rig.store.todayRyftMl)
        health.readFails = false
        await rig.store.refreshExternalWater()
        #expect(rig.store.todayHealthMl == 301)
        health.water = []
        await rig.store.refreshExternalWater()
        #expect(rig.store.todayTotalMl == rig.store.todayRyftMl)
        #expect(rig.store.syncState == .idle)
    }

    @Test func demoNeverAsksReadsOrWrites() async throws {
        let health = Health()
        let rig = HydrationRig(healthStore: health, demo: true)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        _ = rig.drink()
        await rig.store.refreshExternalWater()
        #expect(health.requests == 0)
        #expect(health.reads == 0)
        #expect(health.saves.isEmpty)
    }

    @Test(arguments: [false, true])
    func signOutDrainsAnUndoneSaveWhileASwitchKeepsItForCleanupOnReturn(_ switchAccount: Bool) async throws {
        let harness = WipeHarness()
        let health = Health()
        let rig = HydrationRig(online: false, persistence: harness.persistence, healthStore: health, auth: harness.auth)
        let sync = try #require(rig.healthSync)
        harness.state.forgetsAccountState {
            sync.accountChanged()
            rig.store.accountChanged()
        }
        await sync.setWritesEnabled(true)
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        health.beforeSave = {
            started.continuation.finish()
            for await _ in resume.stream {}
        }
        let saving = rig.drink(caffeine: 30)
        for await _ in started.stream {}
        _ = rig.drink()
        rig.store.undo(saving)
        if switchAccount {
            await harness.signIn(WipeHarness.b)
            resume.continuation.finish()
        } else {
            let leaving = Task { await harness.auth.signOut() }
            defer { resume.continuation.finish() }
            try #require(await eventually { !rig.clock.pendingUptimeDeadlines.isEmpty || !harness.auth.isSignedIn })
            resume.continuation.finish()
            await leaving.value
        }
        await rig.store.refreshExternalWater()
        if !switchAccount {
            #expect(health.reads == 0)
            await harness.signIn(WipeHarness.b)
            await rig.store.refreshExternalWater()
        }

        #expect(health.saves.map(\.log) == [saving])
        #expect(!sync.writesEnabled)
        #expect(sync.waterSampleID(for: saving) == nil)
        let late = try #require(health.saved[saving])
        let caffeine = try #require(late.caffeine)
        #expect(health.lastExclusions.isDisjoint(with: [late.water, caffeine]))
        #expect(health.deleted == (switchAccount ? [] : [[late.water, caffeine]]))
        #expect(health.live.values.contains { $0.id == late.water } == switchAccount)

        await harness.signIn(WipeHarness.a)
        await rig.store.refreshExternalWater()

        #expect(health.deleted == [[late.water, caffeine]])
        #expect(health.saves.map(\.log) == [saving])
        #expect(health.live.isEmpty)
        #expect(sync.waterSampleID(for: saving) == nil)
    }

    @Test func withdrawingConsentErasesLateSavesAndKeepsExistingUndosPending() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let undone = rig.drink(caffeine: 30)
        let kept = rig.drink()
        await rig.store.refreshExternalWater()
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        health.beforeSave = {
            started.continuation.finish()
            for await _ in resume.stream {}
        }
        let saving = rig.drink()
        for await _ in started.stream {}
        _ = rig.drink()
        rig.store.undo(undone)
        rig.env.confirmedConsent = { nil }
        rig.store.consentClosed()
        let newGrant = Consent(policyVersion: "2026-12-08", grantedAt: rig.clock.now().addingTimeInterval(1))
        rig.env.confirmedConsent = { newGrant }
        resume.continuation.finish()
        await rig.store.refreshExternalWater()

        let removed = try #require(health.saved[undone])
        let late = try #require(health.saved[saving])
        #expect(health.saves.map(\.log) == [undone, kept, saving])
        #expect(Set(health.deleted.flatMap { $0 }) == Set(removed.all + late.all))
        #expect(sync.waterSampleID(for: saving) == nil)
        #expect(sync.waterSampleID(for: undone) == nil)
        #expect(sync.waterSampleID(for: kept) == health.saved[kept]?.water)
        #expect(Set(health.live.values.map(\.id)) == Set(health.saved[kept]?.all ?? []))
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func aCommittedSaveWithNoRecordedUUIDIsRecoveredAfterRelaunch() async throws {
        let directory = journalDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let journal = HydrationHealthJournal(directory: directory)
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health, healthJournal: journal)
        let sync = try #require(rig.healthSync)
        let account = try #require(rig.env.auth.accountID)
        let key = journal.accountKey(account)
        await sync.setWritesEnabled(true)
        health.cannotResolveSavedSamples = true
        let id = rig.drink(caffeine: 30)
        await rig.store.refreshExternalWater()
        let stored = try #require(health.saved[id])
        #expect(sync.waterSampleID(for: id) == nil)
        #expect(try journal.logs(for: key)[id]?[.water]?.intent == .save)
        #expect(key.count == 32)
        #expect(!key.contains(account))
        #expect(Set(health.live.keys) == Set(["water", "caffeine"].map {
            "ryft.hydration.\(id.uuidString.lowercased()).\($0)"
        }))

        health.cannotResolveSavedSamples = false
        let reopenedJournal = HydrationHealthJournal(directory: directory)
        let restored = HealthKitHydrationSync(env: rig.env, health: health, journal: reopenedJournal)
        await restored.refreshExternalWater(for: rig.today)

        #expect(restored.waterSampleID(for: id) == stored.water)
        #expect(try reopenedJournal.logs(for: key)[id]?[.caffeine]?.sampleID == stored.caffeine)
        #expect(health.saves.map(\.log) == [id])
    }

    @Test func aLateKeptSaveIsAttributableOnlyToTheAccountThatStartedIt() async throws {
        let harness = WipeHarness()
        let health = Health()
        let rig = HydrationRig(online: false, persistence: harness.persistence, healthStore: health, auth: harness.auth)
        let sync = try #require(rig.healthSync)
        harness.state.forgetsAccountState {
            sync.accountChanged()
            rig.store.accountChanged()
        }
        await sync.setWritesEnabled(true)
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        health.beforeSave = {
            started.continuation.finish()
            for await _ in resume.stream {}
        }
        let id = rig.drink()
        for await _ in started.stream {}
        await rig.goOnline()
        await harness.signIn(WipeHarness.b)
        resume.continuation.finish()
        await rig.store.refreshExternalWater()
        let waterID = try #require(health.saved[id]?.water)

        #expect(sync.waterSampleID(for: id) == nil)
        #expect(!health.lastExclusions.contains(waterID))
        #expect(rig.api.patches.isEmpty)

        await harness.signIn(WipeHarness.a)
        await rig.seed(logs: [rig.log(id: id)])
        await rig.store.refreshExternalWater()
        await rig.store.sync()

        #expect(sync.waterSampleID(for: id) == nil)
        #expect(health.saves.map(\.log) == [id])
        #expect(health.deleted == [[waterID]])
        #expect(health.live.isEmpty)
        #expect(rig.api.patches.isEmpty)
    }

    enum CancelledSave: CaseIterable {
        case switchOff, signOut, failedHalfOnSwitchOff, failedHalfOnSignOut, missingAfterSignOut
    }

    @Test(arguments: CancelledSave.allCases)
    func b2r2F1CancellingASaveRemovesOnlyTheCancelledVersion(_ scenario: CancelledSave) async throws {
        let signOut = scenario == .signOut || scenario == .failedHalfOnSignOut || scenario == .missingAfterSignOut
        let replacing = scenario != .switchOff && scenario != .signOut
        let harness = WipeHarness()
        let health = Health()
        let rig = HydrationRig(online: false, persistence: harness.persistence, healthStore: health, auth: harness.auth)
        let sync = try #require(rig.healthSync)
        let key = rig.healthJournal.accountKey(try #require(rig.env.auth.accountID))
        harness.state.forgetsAccountState {
            sync.accountChanged()
            rig.store.accountChanged()
        }
        await sync.setWritesEnabled(true)
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        let pauseSave: () async throws -> Void = {
            started.continuation.finish()
            for await _ in resume.stream {}
            if replacing { throw Health.SharingDenied() }
        }
        let id: UUID
        let full: HydrationSampleIDs?
        if replacing {
            id = rig.drink(caffeine: 80)
            await rig.store.refreshExternalWater()
            await rig.goOnline()
            let saved = try #require(health.saved[id])
            full = saved
            health.beforeSave = pauseSave
            rig.env.connectivityMonitor.update(false)
            rig.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: 80))
        } else {
            full = nil
            health.beforeSave = pauseSave
            id = rig.drink(caffeine: 80)
        }
        for await _ in started.stream {}
        defer { resume.continuation.finish() }
        health.beforeSave = nil
        if !replacing { await rig.goOnline() }
        let confirmed = try #require(rig.disk?.logs[id])
        let patchesBeforeCancel = rig.api.patches
        rig.env.connectivityMonitor.update(false)

        if signOut {
            await harness.auth.signOut()
        } else {
            await sync.setWritesEnabled(false)
        }
        resume.continuation.finish()
        if signOut {
            await harness.signIn(WipeHarness.a)
            await rig.store.refreshExternalWater()
            if let full { #expect(Set(health.live.values.map(\.id)) == Set(full.all)) }
            rig.env.connectivityMonitor.update(true)
            await rig.seed(logs: scenario == .missingAfterSignOut ? [] : [confirmed])
        }
        await rig.store.refreshExternalWater()

        #expect(rig.api.patches == patchesBeforeCancel)
        #expect(rig.disk?.queue.contains {
            if case .patchLog(_, let patch) = $0.write { return patch.healthkitSampleUuid != nil }
            return false
        } == false)
        if signOut {
            #expect(health.deleted.isEmpty)
            #expect(try rig.healthJournal.logs(for: key).isEmpty)
            #expect(sync.waterSampleID(for: id) == nil)
            let saved = try #require(full ?? health.saved[id])
            #expect(Set(health.live.values.map(\.id)) == Set(saved.all))
        } else if let full {
            #expect(health.deleted.isEmpty)
            #expect(Set(health.live.values.map(\.id)) == Set(full.all))
            #expect(sync.waterSampleID(for: id) == full.water)
            #expect(try rig.healthJournal.logs(for: key)[id]?[.water]?.intent == .saved)
        } else {
            let late = try #require(health.saved[id])
            #expect(health.deleted == [late.all])
            #expect(health.live.isEmpty)
            #expect(sync.waterSampleID(for: id) == nil)
        }
    }

    @Test func b2r2F2AFailedLocalCreateDoesNotWriteUntilRetried() async throws {
        let disk = HydrationDocumentStore()
        let health = Health()
        let rig = HydrationRig(online: false, persistence: disk, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        disk.refusesWrites = true

        let id = rig.drink(caffeine: 80)
        await rig.store.refreshExternalWater()

        #expect(rig.store.hasUnsavedWrites)
        #expect(health.saves.isEmpty)

        disk.refusesWrites = false
        #expect(rig.store.retryDrinkSave(id))
        await rig.store.refreshExternalWater()

        #expect(health.saves.map(\.log) == [id])
        #expect(health.saves.last?.waterMl == 500)
        #expect(health.saves.last?.caffeineMg == 80)
    }

    @Test func b2r2F2RestartReplaysAHalfPersistedBeforeReplacement() async throws {
        let directory = journalDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let journal = HydrationHealthJournal(directory: directory)
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health, healthJournal: journal)
        let sync = try #require(rig.healthSync)
        let key = journal.accountKey(try #require(rig.env.auth.accountID))
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 80)
        await rig.store.refreshExternalWater()
        let full = try #require(health.saved[id])

        let reading = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        health.beforeRead = {
            reading.continuation.finish()
            for await _ in resume.stream {}
        }
        let refresh = Task { await rig.store.refreshExternalWater() }
        for await _ in reading.stream {}
        defer { resume.continuation.finish() }
        health.beforeRead = nil
        rig.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: 80))
        #expect(rig.disk?.visibleLogs[id]?.volumeMl == 250)
        #expect(rig.disk?.visibleLogs[id]?.caffeineMg == 40)
        #expect(try journal.logs(for: key)[id]?[.water]?.intent == .saved)
        #expect(health.saves.count == 1)

        // The new graph starts from disk with the old graph's queued work discarded.
        sync.consentGateClosed()
        let restored = HydrationRig(online: false, persistence: rig.env.persistence, healthStore: health,
                                    auth: rig.env.auth, healthJournal: HydrationHealthJournal(directory: directory))
        await restored.store.refreshExternalWater()
        resume.continuation.finish()
        await refresh.value

        #expect(health.saves.last?.waterMl == 250)
        #expect(health.saves.last?.caffeineMg == 40)
        let half = try #require(health.saved[id])
        #expect(half != full)
        #expect(Set(health.live.values.map(\.id)) == Set(half.all))
        #expect(health.live.count == 2)
    }

    @Test func b2r2F3ASecondPhoneReplacesAndDeletesTheSameSamples() async throws {
        let health = Health()
        let first = HydrationRig(online: false, healthStore: health)
        let firstSync = try #require(first.healthSync)
        await firstSync.setWritesEnabled(true)
        let id = first.drink(caffeine: 80)
        await first.store.refreshExternalWater()
        let full = try #require(health.saved[id])
        await first.goOnline()
        let confirmed = try #require(first.disk?.logs[id])

        let second = HydrationRig(healthStore: health, auth: first.env.auth)
        let secondSync = try #require(second.healthSync)
        await second.seed(logs: [confirmed])
        await secondSync.setWritesEnabled(true)
        second.env.connectivityMonitor.update(false)
        second.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: 80))
        await second.store.refreshExternalWater()

        let half = try #require(health.saved[id])
        let waterKey = "ryft.hydration.\(id.uuidString.lowercased()).water"
        let caffeineKey = "ryft.hydration.\(id.uuidString.lowercased()).caffeine"
        #expect(health.writes.map(\.waterKey) == [waterKey, waterKey])
        #expect(Set(health.live.keys) == Set([waterKey, caffeineKey]))
        #expect(half != full)
        #expect(health.saves.last?.waterMl == 250)
        #expect(health.saves.last?.caffeineMg == 40)

        second.store.undo(id)
        await second.store.refreshExternalWater()

        #expect(health.deleted == [half.all])
        #expect(health.live.isEmpty)
    }

    @Test func anEqualVersionSaveUsesTheUUIDAlreadyStoredInHealthKit() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        let key = rig.healthJournal.accountKey(try #require(rig.env.auth.accountID))
        await sync.setWritesEnabled(true)
        let id = rig.drink()
        let identity = HydrationSampleIdentity(accountKey: key, logID: id)
        let stored = HydrationStoredSample(id: UUID(), version: 1)
        health.beforeSave = { [weak health] in health?.live[identity.syncIdentifier(for: .water)] = stored }
        await rig.store.refreshExternalWater()

        #expect(health.writes.last?.waterVersion == stored.version)
        #expect(sync.waterSampleID(for: id) == stored.id)
    }

    @Test func signingBackInRecoversSamplesForAnOfflineHalfAndUndo() async throws {
        let harness = WipeHarness()
        let health = Health()
        let rig = HydrationRig(persistence: harness.persistence, healthStore: health, auth: harness.auth)
        let sync = try #require(rig.healthSync)
        harness.state.forgetsAccountState {
            sync.accountChanged()
            rig.store.accountChanged()
        }
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 80)
        await rig.store.refreshExternalWater()
        await rig.store.sync()
        let original = try #require(health.saved[id])
        let first = try #require(health.writes.last)
        let account = try #require(rig.env.auth.accountID)
        let key = rig.healthJournal.accountKey(account)

        await harness.auth.signOut()
        #expect(harness.persistence.documentKeys(prefix: HealthKitHydrationSync.stateKey(account)).isEmpty)
        // The metadata must suffice after the sign-out removed the completed journal entry.
        #expect(try rig.healthJournal.logs(for: key).isEmpty)
        await harness.signIn(WipeHarness.a)
        await rig.seed(logs: [rig.log(id: id, revision: 1, sampleID: original.water)])
        await sync.setWritesEnabled(true)
        rig.env.connectivityMonitor.update(false)
        let lookupsBefore = health.lookups.count
        rig.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: 80))
        await rig.store.refreshExternalWater()

        let half = try #require(health.writes.last)
        #expect(health.lookups.dropFirst(lookupsBefore).contains(half.waterKey))
        #expect(half.waterKey == first.waterKey)
        #expect(half.waterVersion > first.waterVersion)
        #expect(half.caffeineVersion > first.caffeineVersion)
        #expect(health.live.count == 2)
        #expect(health.saves.last?.waterMl == 250)
        #expect(health.deleted.isEmpty)

        try rig.healthJournal.save([:], account: key)
        await sync.setWritesEnabled(false)
        rig.store.undo(id)
        #expect(try rig.healthJournal.logs(for: key)[id]?[.water]?.intent == .delete)
        #expect(try rig.healthJournal.logs(for: key)[id]?[.caffeine]?.intent == .delete)
        await rig.store.refreshExternalWater()

        #expect(health.live.isEmpty)
        #expect(health.deleted == [health.saved[id]?.all ?? []])
    }

    @Test func aTombstoneKeepsTheFailedCaffeineDeletionPendingAcrossRelaunch() async throws {
        let directory = journalDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let journal = HydrationHealthJournal(directory: directory)
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health, healthJournal: journal)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 30)
        await rig.store.refreshExternalWater()
        await rig.goOnline()
        let saved = try #require(health.saved[id])
        let caffeine = try #require(saved.caffeine)
        let key = journal.accountKey(try #require(rig.env.auth.accountID))
        health.allowsCaffeine = false
        rig.api.pages = [.success(rig.page("erased", logs: [rig.log(id: id, revision: 3, deleted: true)]))]
        await rig.store.sync()
        await rig.store.refreshExternalWater()

        #expect(rig.disk?.cursor == "erased")
        #expect(rig.store.todayLogs.isEmpty)
        #expect(health.deleted == [[saved.water]])
        let reopenedJournal = HydrationHealthJournal(directory: directory)
        let pending = try reopenedJournal.logs(for: key)[id]
        #expect(pending?[.water]?.intent == .removed)
        #expect(pending?[.caffeine]?.intent == .delete)
        #expect(pending?[.caffeine]?.sampleID == caffeine)

        let attempts = health.deleteAttempts.count
        health.allowsCaffeine = true
        let restored = HealthKitHydrationSync(env: rig.env, health: health, journal: reopenedJournal)
        await restored.refreshExternalWater(for: rig.today)

        #expect(Array(health.deleteAttempts.dropFirst(attempts)) == [.caffeine])
        #expect(health.live.isEmpty)
        #expect(try reopenedJournal.logs(for: key)[id]?[.caffeine]?.intent == .removed)
    }

    @Test(arguments: [false, true])
    func failedJournalRemovalHidesTheOldFileUntilLaunchOrReadRetriesIt(relaunch: Bool) async throws {
        let directory = journalDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let suite = "ryft.test.journal.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var blocked = true
        let journal = HydrationHealthJournal(directory: directory, defaults: defaults) { file in
            if blocked { throw CocoaError(.fileWriteNoPermission) }
            try FileManager.default.removeItem(at: file)
        }
        let harness = WipeHarness(hydrationJournal: journal)
        let key = journal.accountKey(WipeHarness.a.uuidString)
        let id = HydrationSampleIdentity(accountKey: key, logID: UUID())
        let other = HydrationSampleIdentity(accountKey: journal.accountKey(WipeHarness.b.uuidString), logID: UUID())
        let file = directory.appendingPathComponent(key + ".json")
        try journal.update(.init(intent: .saved, sampleID: UUID()), kind: .water, for: id)
        let original = try Data(contentsOf: file)
        await harness.auth.signOut()
        await harness.signIn(WipeHarness.a)
        #expect(harness.auth.accountID == WipeHarness.a.uuidString)
        #expect(try journal.samples(for: id).isEmpty)
        #expect(throws: CocoaError.self) { try journal.update(.init(intent: .delete), kind: .water, for: id) }
        #expect(try Data(contentsOf: file) == original)
        try journal.update(.init(intent: .saved), kind: .water, for: other)

        blocked = false
        let retry = relaunch ? HydrationHealthJournal(directory: directory, defaults: defaults) : journal
        if relaunch { #expect(!FileManager.default.fileExists(atPath: file.path)) }
        #expect(try retry.logs(for: key).isEmpty)
        #expect(!FileManager.default.fileExists(atPath: file.path))
        try retry.update(.init(intent: .saved), kind: .water, for: id)
        let reopened = HydrationHealthJournal(directory: directory, defaults: defaults)
        #expect(try reopened.samples(for: id)[.water]?.intent == .saved)
        #expect(try reopened.samples(for: other)[.water]?.intent == .saved)
    }

    @Test(arguments: [false, true])
    func pendingUndoGetsOneLastAttemptEvenWhenHealthWritesAreOff(deleting: Bool) async throws {
        let harness = WipeHarness()
        let health = Health()
        let rig = HydrationRig(online: false, persistence: harness.persistence, healthStore: health, auth: harness.auth)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 30)
        await rig.store.refreshExternalWater()
        let saved = try #require(health.saved[id])
        await sync.setWritesEnabled(false)
        health.allowsWater = false
        health.allowsCaffeine = false
        rig.store.undo(id)
        await rig.store.refreshExternalWater()
        let key = rig.healthJournal.accountKey(WipeHarness.a.uuidString)
        try #require(try rig.healthJournal.logs(for: key)[id]?[.water]?.intent == .delete)
        health.allowsWater = true
        health.allowsCaffeine = true
        if deleting {
            #expect(await harness.auth.deleteAccount())
        } else {
            await harness.auth.signOut()
        }
        #expect(health.deleted == [saved.all])
        #expect(try rig.healthJournal.logs(for: key).isEmpty)
    }

    @Test func timedOutUndoCannotResumeAgainstTheIncomingAccount() async throws {
        let harness = WipeHarness()
        let health = Health()
        let rig = HydrationRig(online: false, persistence: harness.persistence, healthStore: health, auth: harness.auth)
        let sync = try #require(rig.healthSync)
        harness.state.forgetsAccountState {
            sync.accountChanged()
            rig.store.accountChanged()
        }
        await sync.setWritesEnabled(true)
        let resume = AsyncStream<Void>.makeStream()
        defer { resume.continuation.finish() }
        var started = false
        health.beforeSave = {
            started = true
            for await _ in resume.stream {}
        }
        let id = rig.drink(caffeine: 30)
        try #require(await eventually { started })
        rig.store.undo(id)
        let leaving = Task { await harness.auth.signOut() }
        try #require(await eventually { rig.clock.pendingUptimeDeadlines == [.seconds(2)] })
        rig.clock.advance(by: .seconds(2))
        try #require(await eventually { !harness.auth.isSignedIn })
        await leaving.value
        let key = rig.healthJournal.accountKey(WipeHarness.a.uuidString)
        #expect(try rig.healthJournal.logs(for: key).isEmpty)
        await harness.signIn(WipeHarness.b)
        let other = HydrationSampleIdentity(accountKey: rig.healthJournal.accountKey(WipeHarness.b.uuidString), logID: UUID())
        health.beforeSave = nil
        try await health.save([.water: .init(amount: 500, version: 1)], at: rig.clock.now(), for: other)
        resume.continuation.finish()
        await rig.store.refreshExternalWater()
        #expect(health.saved[id] != nil && health.deleteAttempts.isEmpty)
        #expect(health.live[other.syncIdentifier(for: .water)] != nil)
        #expect(try rig.healthJournal.logs(for: key).isEmpty)
    }

    @Test func signOutForgetsHealthIDsDespiteALateSave() async throws {
        try await checkJournalWipe(deleting: false)
    }

    @Test func confirmedDeletionForgetsHealthIDsDespiteALateSave() async throws {
        try await checkJournalWipe(deleting: true)
    }

    private func checkJournalWipe(deleting: Bool) async throws {
        let directory = journalDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let journal = HydrationHealthJournal(directory: directory)
        let harness = WipeHarness(hydrationJournal: journal)
        let auth = harness.auth
        let health = Health()
        let rig = HydrationRig(online: false, persistence: harness.persistence, healthStore: health, auth: auth)
        let sync = try #require(rig.healthSync)
        harness.state.forgetsAccountState {
            sync.accountChanged()
            rig.store.accountChanged()
        }
        let key = journal.accountKey(try #require(auth.accountID))
        let file = directory.appendingPathComponent(key + ".json")
        let other = HydrationSampleIdentity(accountKey: journal.accountKey("other"), logID: UUID())
        try journal.update(.init(intent: .saved, sampleID: UUID()), kind: .water, for: other)
        await sync.setWritesEnabled(true)
        let first = rig.drink()
        await rig.store.refreshExternalWater()
        try #require(try journal.logs(for: key)[first]?[.water]?.sampleID != nil)
        let resume = AsyncStream<Void>.makeStream()
        defer { resume.continuation.finish() }
        var started = false
        health.beforeSave = {
            started = true
            for await _ in resume.stream {}
        }
        let late = rig.drink()
        try #require(await eventually { started })
        try #require(FileManager.default.fileExists(atPath: file.path))
        if deleting {
            try #require(await auth.deleteAccount())
        } else {
            await auth.signOut()
        }
        #expect(!FileManager.default.fileExists(atPath: file.path))
        #expect(try journal.logs(for: key).isEmpty)
        resume.continuation.finish()
        try #require(await eventually { health.saved[late] != nil })
        sync.retryPending()
        #expect(!FileManager.default.fileExists(atPath: file.path))
        #expect(try journal.logs(for: key).isEmpty)
        let reopened = HydrationHealthJournal(directory: directory)
        #expect(try reopened.logs(for: key).isEmpty)
        #expect(try reopened.samples(for: other)[.water]?.sampleID != nil)
        #expect(health.deleted.isEmpty)
    }

    private func journalDirectory() -> URL {
        URL.cachesDirectory.appendingPathComponent("ryft-hydration-health-test-\(UUID().uuidString)", isDirectory: true)
    }
}

extension HealthKitHydrationSyncTests {
    @MainActor
    final class Health: HydrationHealthStore {
        struct Save: Equatable {
            let log: UUID
            let waterMl: Int
            let caffeineMg: Double?
            let date: Date
        }

        enum Event: Equatable {
            case save(UUID), delete([UUID])
        }

        struct ReadFailure: Error {}
        struct SharingDenied: Error {}

        struct Versions {
            let waterKey: String
            let waterVersion: Int
            let caffeineVersion: Int
        }

        var isAvailable = true
        var allowsWater = true
        var allowsCaffeine = true
        var requests = 0
        var saves: [Save] = []
        var saved: [UUID: HydrationSampleIDs] = [:]
        var deleted: [[UUID]] = []
        var events: [Event] = []
        var beforeSave: (() async throws -> Void)?
        var beforeRead: (() async -> Void)?
        var water: [HydrationWaterSample] = []
        var lastExclusions: Set<UUID> = []
        var reads = 0
        var readFails = false
        var live: [String: HydrationStoredSample] = [:]
        var cannotResolveSavedSamples = false
        var lookups: [String] = []
        var writes: [Versions] = []
        var deleteAttempts: [HydrationHealthKind] = []
        private var legacy: Set<UUID> = []
        private var lastDeletedLog: UUID?

        func requestHydrationAccess() async throws { requests += 1 }
        func canWrite(_ kind: HydrationHealthKind) -> Bool { kind == .water ? allowsWater : allowsCaffeine }

        func save(_ samples: [HydrationHealthKind: HydrationSampleWrite], at date: Date,
                  for identity: HydrationSampleIdentity) async throws {
            try await beforeSave?()
            for (kind, write) in samples {
                let key = identity.syncIdentifier(for: kind)
                if write.version > (live[key]?.version ?? 0) {
                    live[key] = HydrationStoredSample(id: UUID(), version: write.version)
                }
            }
            let waterKey = identity.syncIdentifier(for: .water)
            let caffeineKey = identity.syncIdentifier(for: .caffeine)
            writes.append(.init(waterKey: waterKey, waterVersion: samples[.water]?.version ?? 0,
                                caffeineVersion: samples[.caffeine]?.version ?? 0))
            if let water = live[waterKey] {
                saved[identity.logID] = HydrationSampleIDs(water: water.id, caffeine: live[caffeineKey]?.id)
            }
            saves.append(.init(log: identity.logID, waterMl: Int(samples[.water]?.amount ?? 0),
                               caffeineMg: samples[.caffeine]?.amount, date: date))
            lastDeletedLog = nil
            events.append(.save(identity.logID))
        }

        func ownSample(_ kind: HydrationHealthKind, for identity: HydrationSampleIdentity) async throws -> HydrationStoredSample? {
            let key = identity.syncIdentifier(for: kind)
            lookups.append(key)
            if cannotResolveSavedSamples, live[key] != nil { throw ReadFailure() }
            return live[key]
        }

        func makeLegacy(_ identity: HydrationSampleIdentity) {
            for kind in HydrationHealthKind.allCases {
                if let sample = live.removeValue(forKey: identity.syncIdentifier(for: kind)) {
                    legacy.insert(sample.id)
                }
            }
        }

        func deleteOwnSample(_ kind: HydrationHealthKind, for identity: HydrationSampleIdentity,
                             legacyID: UUID?, minimumVersion: Int?) async throws {
            deleteAttempts.append(kind)
            guard canWrite(kind) else { throw SharingDenied() }
            let id: UUID?
            if let legacyID {
                id = legacy.remove(legacyID)
            } else {
                let key = identity.syncIdentifier(for: kind)
                guard (live[key]?.version ?? 0) >= (minimumVersion ?? 0) else { return }
                id = live.removeValue(forKey: key)?.id
            }
            guard let id else { return }
            if lastDeletedLog == identity.logID, let last = deleted.popLast() {
                let ids = last + [id]
                deleted.append(ids)
                events[events.count - 1] = .delete(ids)
            } else {
                deleted.append([id])
                events.append(.delete([id]))
            }
            lastDeletedLog = identity.logID
        }

        func otherAppsWaterMl(from start: Date, to end: Date, excluding ids: Set<UUID>) async throws -> Int {
            await beforeRead?()
            reads += 1
            lastExclusions = ids
            if readFails { throw ReadFailure() }
            return HydrationWaterSample.total(water, from: start, to: end, excluding: ids, ownBundle: "com.example.ryft")
        }
    }
}
