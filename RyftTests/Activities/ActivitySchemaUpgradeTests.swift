import Foundation
import SwiftData
import Testing
@testable import Ryft

/// The activity models as A1 shipped them (before `sentAt`), to write a store the way an A1 build did.
private enum ActivitySchemaA1 {
    @Model
    final class LocalActivity {
        @Attribute(.unique) var id: UUID
        var account: String
        var parkedAt: Date?
        var sportRaw: String
        var originRaw: String
        var phaseRaw: String
        var start: Date
        var end: Date?
        var movingSec: Double
        var distanceM: Double?
        var ascentM: Double?
        var descentM: Double?
        var perceivedEffort: Int?
        var notes: String
        var recordRoute: Bool
        var zoneCountAtRecording: Int
        var routeWithheld: Bool
        var routeDroppedAt: Date?
        var splitsData: Data?
        var pausesData: Data?
        var headerData: Data?
        var localRevision: Int
        var confirmedRevision: Int
        var deletedAt: Date?
        var lastAttemptData: Data?
        var healthStateRaw: String?
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID, account: String, start: Date, notes: String, localRevision: Int) {
            self.id = id
            self.account = account
            sportRaw = "running"
            originRaw = "manual"
            phaseRaw = "saved"
            self.start = start
            end = start.addingTimeInterval(1_800)
            movingSec = 1_800
            self.notes = notes
            recordRoute = false
            zoneCountAtRecording = 0
            routeWithheld = false
            self.localRevision = localRevision
            confirmedRevision = 0
            createdAt = start
            updatedAt = start
        }
    }

    @Model
    final class LocalManualSleep {
        @Attribute(.unique) var key: String
        var day: String
        var account: String
        var parkedAt: Date?
        var bed: Date
        var wake: Date
        var localRevision: Int
        var confirmedRevision: Int
        var deletedAt: Date?
        var lastAttemptData: Data?

        init(day: String, account: String, bed: Date, wake: Date) {
            key = "\(account)|\(day)"
            self.day = day
            self.account = account
            self.bed = bed
            self.wake = wake
            localRevision = 1
            confirmedRevision = 0
        }
    }
}

/// A2 adds `sentAt` to `LocalActivity` and `LocalManualSleep`. The store a build from A1 left on disk must open with
/// the new schema (a lightweight migration: an added optional attribute), keep every row, and read `sentAt` as nil.
///
/// Both stores are configured the way `TrainStore.init` configures its own (a name, the default location, the whole
/// schema), and the reopened container must be on disk: a migration that failed would leave `TrainStore` on its
/// in-memory fallback. `TrainStore` itself can't be pointed at a test store without a production change (its name is
/// fixed), so `isDurable` isn't asserted here.
@Suite("Activities: the A2 schema opens an A1 store")
@MainActor
struct ActivitySchemaUpgradeTests {
    @Test func anA1StoreOpensWithEveryRowAndNoSentMarker() throws {
        let name = "Train-upgrade-\(UUID().uuidString)"
        let id = UUID()
        let start = Date(timeIntervalSince1970: 1_792_390_000)
        var files: [URL] = []
        defer {
            for file in files {
                for suffix in ["", "-wal", "-shm"] {
                    try? FileManager.default.removeItem(at: URL(fileURLWithPath: file.path + suffix))
                }
            }
        }

        // An A1 build writes the store (its activity tables).
        do {
            let schema = Schema([ActivitySchemaA1.LocalActivity.self, ActivitySchemaA1.LocalManualSleep.self,
                                 ActivityTrackChunk.self])
            let configuration = ModelConfiguration(name, schema: schema, isStoredInMemoryOnly: false)
            files.append(configuration.url)
            let container = try ModelContainer(for: schema, configurations: configuration)
            let context = container.mainContext
            context.insert(ActivitySchemaA1.LocalActivity(id: id, account: "account-a", start: start, notes: "Hills",
                                                          localRevision: 2))
            context.insert(ActivitySchemaA1.LocalManualSleep(day: "2026-10-19", account: "account-a",
                                                             bed: start.addingTimeInterval(-28_800), wake: start))
            try context.save()
        }

        // This build opens it as `TrainStore` does: by name, with the whole app schema, on disk.
        let configuration = ModelConfiguration(name, schema: TrainStore.schema, isStoredInMemoryOnly: false)
        let container = try ModelContainer(for: TrainStore.schema, configurations: configuration)
        #expect(container.configurations.allSatisfy { !$0.isStoredInMemoryOnly })
        #expect(container.configurations.first?.url == files.first)
        #expect(FileManager.default.fileExists(atPath: configuration.url.path))
        let context = container.mainContext
        let rows = try context.fetch(FetchDescriptor<LocalActivity>())
        let nights = try context.fetch(FetchDescriptor<LocalManualSleep>())
        #expect(rows.map(\.id) == [id])
        #expect(rows.first?.notes == "Hills" && rows.first?.localRevision == 2 && rows.first?.sentAt == nil)
        #expect(nights.map(\.day) == ["2026-10-19"] && nights.first?.sentAt == nil)
        #expect(rows.first?.createdWithUploadSupport == nil)
        #expect(rows.first?.snapshot.localOnly == true)
        // And writes the new attribute.
        rows.first?.sentAt = start
        try context.save()
        #expect(try context.fetch(FetchDescriptor<LocalActivity>()).first?.sentAt == start)
    }
}

/// Exact LocalActivity columns at #384. The other tables use the production schema.
private enum BeforeActivitySummaries {
    @Model
    final class LocalActivity {
        @Attribute(.unique) var id: UUID
        var account: String
        var parkedAt: Date?
        var sportRaw: String
        var originRaw: String
        var phaseRaw: String
        var start: Date
        var end: Date?
        var movingSec: Double
        var distanceM: Double?
        var treadmillTimer: Bool?
        var partialGPS: Bool?
        var ascentM: Double?
        var descentM: Double?
        var perceivedEffort: Int?
        var notes: String
        var recordRoute: Bool
        var zoneCountAtRecording: Int
        var routeWithheld: Bool
        var routeDroppedAt: Date?
        var splitsData: Data?
        var pausesData: Data?
        var headerData: Data?
        var localRevision: Int
        var confirmedRevision: Int
        var deletedAt: Date?
        var lastAttemptData: Data?
        var sentAt: Date?
        var createdWithUploadSupport: Bool?
        var healthStateRaw: String?
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID, account: String, start: Date, notes: String, localRevision: Int) {
            self.id = id
            self.account = account
            sportRaw = "running"
            originRaw = "manual"
            phaseRaw = "saved"
            self.start = start
            end = start.addingTimeInterval(1_800)
            movingSec = 1_800
            self.notes = notes
            recordRoute = false
            zoneCountAtRecording = 0
            routeWithheld = false
            self.localRevision = localRevision
            confirmedRevision = 0
            createdAt = start
            updatedAt = start
        }
    }
}

extension ActivitySchemaUpgradeTests {
    @Test func preSummaryDiskRowsStayLocalAndNewTimingSurvivesReopening() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Train.store")
        let clock = TestClock()
        let start = clock.now().addingTimeInterval(-3600)
        let legacyID = UUID()
        let acknowledgedID = UUID()
        let recordingID = UUID()
        do {
            let previous = Schema(TrainStore.models.filter { $0 != LocalActivity.self } + [BeforeActivitySummaries.LocalActivity.self])
            let config = ModelConfiguration(schema: previous, url: url, cloudKitDatabase: .none)
            let container = try ModelContainer(for: previous, configurations: config)
            let old = BeforeActivitySummaries.LocalActivity(id: legacyID, account: "owner", start: start, notes: "Before", localRevision: 3)
            old.createdWithUploadSupport = false
            old.perceivedEffort = 6
            old.sportRaw = "unrecognized"
            container.mainContext.insert(old)
            let supported = BeforeActivitySummaries.LocalActivity(id: acknowledgedID, account: "owner", start: start,
                                                                  notes: "", localRevision: 7)
            supported.createdWithUploadSupport = true
            container.mainContext.insert(supported)
            try container.mainContext.save()
        }
        let pause = DateInterval(start: start.addingTimeInterval(10.125), duration: 7.5)
        do {
            let disk = TrainStore(url: url)
            try #require(disk.isDurable)
            let store = ActivityStore(store: disk, clock: clock, account: { "owner" })
            try #require(store.confirmSummary(acknowledgedID, owner: "owner", localRevision: 6, serverRevision: 12))
            let old = try #require(store.snapshot(id: legacyID))
            #expect(old.timezone == nil && old.inputRaw == nil && old.pauses == nil && old.serverRevision == nil)
            #expect(old.localOnly && old.rpe == 6 && old.localRevision == 3 && old.unknownSport == "unrecognized")
            let edit = ActivityDraft(sport: .other, start: start, end: start.addingTimeInterval(1800), perceivedEffort: 6, notes: "After")
            try #require(store.update(legacyID, edit) != nil)
            let recorder = ActivityRouteRecorder()
            recorder.start(.yoga, gps: false, at: start, timezone: try #require(TimeZone(identifier: "Europe/Berlin")))
            recorder.pause(at: pause.start)
            recorder.resume(at: pause.end)
            recorder.finish(at: clock.now())
            let snapshot = try #require(recorder.snapshot(at: clock.now()))
            try #require(store.saveRecording(id: recordingID, owner: "owner", sport: .yoga, startedAt: start, endedAt: clock.now(),
                                             snapshot: snapshot, gps: false) != nil)
        }
        let disk = TrainStore(url: url)
        try #require(disk.isDurable)
        let store = ActivityStore(store: disk, clock: clock, account: { "owner" })
        let old = try #require(store.snapshot(id: legacyID))
        #expect(old.localOnly && old.localRevision == 4 && old.unknownSport == "unrecognized" && old.notes == "After")
        #expect(old.timezone == nil && old.pauses == nil && old.baseRevision == nil && old.rpe == 6)
        let synced = try #require(store.snapshot(id: acknowledgedID))
        #expect(synced.confirmedRevision == 6 && synced.localRevision == 7 && synced.baseRevision == 12 && synced.needsUpload)
        let saved = try #require(store.snapshot(id: recordingID))
        #expect(saved.pauses == [pause] && saved.timezone == "Europe/Berlin" && saved.movingSec == 3592.5)
        #expect(saved.inputRaw == "timer" && saved.localOnly && saved.serverRevision == nil)
    }
}
