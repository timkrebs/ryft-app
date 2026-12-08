import Foundation
import Testing
@testable import Ryft

@Suite("Hydration in Apple Health")
@MainActor
struct HealthKitHydrationSyncTests {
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

    @Test func theSwitchAndSampleIDsAreRestoredFromTheAccountDocument() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 35)
        await rig.store.refreshExternalWater()
        let saved = try #require(health.saved[id])

        let restored = HealthKitHydrationSync(env: rig.env, health: health)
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

    @Test func halfReplacesInOrderAndMergesTheNewUUIDIntoTheOfflinePortionPatch() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let id = rig.drink(caffeine: 81)
        await rig.store.refreshExternalWater()
        let original = try #require(health.saved[id])
        let caffeine = try #require(original.caffeine)
        await rig.goOnline()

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
    func switchingAccountsOrSigningOutDropsPendingWritesAndDeletes(_ switchAccount: Bool) async throws {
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
        } else {
            await harness.auth.signOut()
        }
        resume.continuation.finish()
        await rig.store.refreshExternalWater()
        if !switchAccount {
            #expect(health.reads == 0)
            await harness.signIn(WipeHarness.b)
            await rig.store.refreshExternalWater()
        }

        #expect(health.saves.map(\.log) == [saving])
        #expect(health.deleted.isEmpty)
        #expect(!sync.writesEnabled)
        #expect(sync.waterSampleID(for: saving) == nil)
    }

    @Test func withdrawingConsentDropsWaitingOperationsAndLateAnswersEvenAfterRegrant() async throws {
        let health = Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        await sync.setWritesEnabled(true)
        let kept = rig.drink(caffeine: 30)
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
        rig.store.undo(kept)
        rig.env.confirmedConsent = { nil }
        rig.store.consentClosed()
        let newGrant = Consent(policyVersion: "2026-12-08", grantedAt: rig.clock.now().addingTimeInterval(1))
        rig.env.confirmedConsent = { newGrant }
        resume.continuation.finish()
        await rig.store.refreshExternalWater()

        #expect(health.saves.map(\.log) == [kept, saving])
        #expect(health.deleted.isEmpty)
        #expect(sync.waterSampleID(for: saving) == nil)
        #expect(sync.waterSampleID(for: kept) == health.saved[kept]?.water)
        #expect(rig.disk?.queue.isEmpty == true)
    }
}

private extension HealthKitHydrationSyncTests {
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

        var isAvailable = true
        var allowsWater = true
        var allowsCaffeine = true
        var requests = 0
        var saves: [Save] = []
        var saved: [UUID: HydrationSampleIDs] = [:]
        var deleted: [[UUID]] = []
        var events: [Event] = []
        var beforeSave: (() async -> Void)?
        var water: [HydrationWaterSample] = []
        var lastExclusions: Set<UUID> = []
        var reads = 0
        var readFails = false

        func requestHydrationAccess() async throws { requests += 1 }
        func canWrite(_ kind: HydrationHealthKind) -> Bool { kind == .water ? allowsWater : allowsCaffeine }

        func save(waterMl: Int, caffeineMg: Double?, at date: Date, logID: UUID) async throws -> HydrationSampleIDs {
            await beforeSave?()
            let ids = HydrationSampleIDs(water: UUID(), caffeine: caffeineMg == nil ? nil : UUID())
            saves.append(.init(log: logID, waterMl: waterMl, caffeineMg: caffeineMg, date: date))
            saved[logID] = ids
            events.append(.save(logID))
            return ids
        }

        func deleteOwnSamples(_ ids: [UUID]) async throws {
            deleted.append(ids)
            events.append(.delete(ids))
        }

        func otherAppsWaterMl(from start: Date, to end: Date, excluding ids: Set<UUID>) async throws -> Int {
            reads += 1
            lastExclusions = ids
            if readFails { throw ReadFailure() }
            return HydrationWaterSample.total(water, from: start, to: end, excluding: ids, ownBundle: "com.example.ryft")
        }
    }
}
