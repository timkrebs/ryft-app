import Foundation
import SwiftData
import Testing
@testable import Ryft

/// Train's outbox op and logged session as builds before P2 wrote them (no `account`, no `uploadedTo`).
private enum TrainOutboxSchemaBeforeP2 {
    @Model
    final class LocalSession {
        @Attribute(.unique) var id: UUID
        var title: String
        var startedAt: Date
        var endedAt: Date?
        var statusRaw: String
        var planDayId: UUID?
        var workoutId: UUID?
        var notes: String
        var bodyweightKg: Double?
        var muscularTrimp: Double?
        var strain: Double?
        var volumeKg: Double?
        @Relationship(deleteRule: .cascade, inverse: \LocalSessionExercise.session)
        var exercises: [LocalSessionExercise] = []
        var deletedSetIDs: [UUID] = []
        var pendingCompletion = false
        var uploaded = false
        var prsData: Data?
        var restEndsAt: Date?
        var restTotal: Double = 0
        var updatedAt: Date

        init(id: UUID, title: String, startedAt: Date) {
            self.id = id
            self.title = title
            self.startedAt = startedAt
            statusRaw = "completed"
            notes = ""
            uploaded = true
            updatedAt = startedAt
        }
    }

    @Model
    final class LocalSessionExercise {
        @Attribute(.unique) var id: UUID
        var exerciseId: UUID
        var name: String
        var kindRaw: String
        var loadTypeRaw: String
        var position: Int
        var notes: String
        var restSec: Int
        var supersetGroup: Int?
        var planExerciseId: UUID?
        var targetSets: Int?
        var targetRepsMin: Int?
        var targetRepsMax: Int?
        var targetKg: Double?
        var targetKindRaw: String?
        var targetValue: Double?
        var lastTimeData: Data?
        var session: LocalSession?
        @Relationship(deleteRule: .cascade, inverse: \LocalSet.exercise)
        var sets: [LocalSet] = []

        init(id: UUID, name: String) {
            self.id = id
            exerciseId = UUID()
            self.name = name
            kindRaw = "barbell"
            loadTypeRaw = "weight"
            position = 0
            notes = ""
            restSec = 120
        }
    }

    @Model
    final class LocalSet {
        @Attribute(.unique) var id: UUID
        var setIndex: Int
        var reps: Int?
        var weightKg: Double?
        var rpe: Double?
        var durationSec: Int?
        var distanceM: Double?
        var isWarmup: Bool
        var completedAt: Date?
        var updatedAt: Date
        var exercise: LocalSessionExercise?

        init(id: UUID, reps: Int, weightKg: Double, updatedAt: Date) {
            self.id = id
            setIndex = 0
            self.reps = reps
            self.weightKg = weightKg
            isWarmup = false
            self.updatedAt = updatedAt
        }
    }

    @Model
    final class PendingTrainOp {
        var seq: Int
        var kindRaw: String
        var sessionId: UUID
        var bodyweightKg: Double?
        var createdAt: Date

        init(seq: Int, kindRaw: String, sessionId: UUID, createdAt: Date) {
            self.seq = seq
            self.kindRaw = kindRaw
            self.sessionId = sessionId
            self.createdAt = createdAt
        }
    }
}

/// Train's outbox op and logged session as `main` wrote them before O2 (no `lastAttemptData` on either): the models as
/// of #107, copied attribute for attribute.
private enum TrainOutboxSchemaBeforeO2 {
    @Model
    final class LocalSession {
        @Attribute(.unique) var id: UUID
        var title: String
        var startedAt: Date
        var endedAt: Date?
        var statusRaw: String
        var planDayId: UUID?
        var workoutId: UUID?
        var notes: String
        var bodyweightKg: Double?
        var muscularTrimp: Double?
        var strain: Double?
        var volumeKg: Double?
        @Relationship(deleteRule: .cascade, inverse: \LocalSessionExercise.session)
        var exercises: [LocalSessionExercise] = []
        var deletedSetIDs: [UUID] = []
        var deletedExerciseIDs: [UUID] = []
        var pendingCompletion = false
        var uploaded = false
        var uploadedTo: String?
        var prsData: Data?
        var restEndsAt: Date?
        var restTotal: Double = 0
        var currentExerciseID: UUID?
        var updatedAt: Date

        init(id: UUID, title: String, startedAt: Date) {
            self.id = id
            self.title = title
            self.startedAt = startedAt
            statusRaw = "completed"
            notes = ""
            pendingCompletion = true
            updatedAt = startedAt
        }
    }

    @Model
    final class LocalSessionExercise {
        @Attribute(.unique) var id: UUID
        var exerciseId: UUID
        var name: String
        var kindRaw: String
        var loadTypeRaw: String
        var position: Int
        var notes: String
        var restSec: Int
        var supersetGroup: Int?
        var planExerciseId: UUID?
        var targetSets: Int?
        var targetRepsMin: Int?
        var targetRepsMax: Int?
        var targetKg: Double?
        var targetKindRaw: String?
        var targetValue: Double?
        var lastTimeData: Data?
        var session: LocalSession?
        @Relationship(deleteRule: .cascade, inverse: \LocalSet.exercise)
        var sets: [LocalSet] = []

        init(id: UUID, exerciseId: UUID, name: String) {
            self.id = id
            self.exerciseId = exerciseId
            self.name = name
            kindRaw = "barbell"
            loadTypeRaw = "weight"
            position = 0
            notes = ""
            restSec = 120
        }
    }

    @Model
    final class LocalSet {
        @Attribute(.unique) var id: UUID
        var setIndex: Int
        var reps: Int?
        var weightKg: Double?
        var rpe: Double?
        var durationSec: Int?
        var distanceM: Double?
        var isWarmup: Bool
        var completedAt: Date?
        var updatedAt: Date
        var exercise: LocalSessionExercise?

        init(id: UUID, reps: Int, weightKg: Double, updatedAt: Date) {
            self.id = id
            setIndex = 0
            self.reps = reps
            self.weightKg = weightKg
            isWarmup = false
            self.updatedAt = updatedAt
        }
    }

    @Model
    final class PendingTrainOp {
        var seq: Int
        var kindRaw: String
        var sessionId: UUID
        var bodyweightKg: Double?
        var createdAt: Date
        var account: String?

        init(seq: Int, kindRaw: String, sessionId: UUID, createdAt: Date, account: String?) {
            self.seq = seq
            self.kindRaw = kindRaw
            self.sessionId = sessionId
            self.createdAt = createdAt
            self.account = account
        }
    }
}

/// P2 adds `account` to `PendingTrainOp` and `uploadedTo` to `LocalSession` (ADR 0008: every op bound to its account
/// or demo, a delete to where the uploads went). A store an earlier build left on disk must open with the new schema
/// (a lightweight migration: added optional attributes) and keep every queued op and logged session, unbound:
/// `TrainSyncService` counts those ops as the signed-in account's, and a session's `PUT` and completion go only once its
/// owner is known (RFT-124: adopted, or claimed; `TrainOpOwnerTests`). Configured as `TrainStore.init` configures its own (see
/// `ActivitySchemaUpgradeTests`).
@Suite("Train: the P2 schema opens an earlier outbox")
@MainActor
struct TrainOutboxSchemaUpgradeTests {
    @Test func queuedOpsSurviveUnbound() throws {
        let name = "Train-outbox-upgrade-\(UUID().uuidString)"
        let session = UUID()
        let created = Date(timeIntervalSince1970: 1_792_390_000)
        var files: [URL] = []
        defer {
            for file in files {
                for suffix in ["", "-wal", "-shm"] {
                    try? FileManager.default.removeItem(at: URL(fileURLWithPath: file.path + suffix))
                }
            }
        }

        // An earlier build logs a session (one exercise, one set) and queues a put and a complete.
        do {
            let schema = Schema([TrainOutboxSchemaBeforeP2.LocalSession.self, TrainOutboxSchemaBeforeP2.LocalSessionExercise.self,
                                 TrainOutboxSchemaBeforeP2.LocalSet.self, TrainOutboxSchemaBeforeP2.PendingTrainOp.self])
            let configuration = ModelConfiguration(name, schema: schema, isStoredInMemoryOnly: false)
            files.append(configuration.url)
            let container = try ModelContainer(for: schema, configurations: configuration)
            let context = container.mainContext
            let logged = TrainOutboxSchemaBeforeP2.LocalSession(id: session, title: "Upper A", startedAt: created)
            let exercise = TrainOutboxSchemaBeforeP2.LocalSessionExercise(id: UUID(), name: "Bench press")
            let set = TrainOutboxSchemaBeforeP2.LocalSet(id: UUID(), reps: 5, weightKg: 100, updatedAt: created)
            context.insert(logged)
            exercise.session = logged
            set.exercise = exercise
            context.insert(TrainOutboxSchemaBeforeP2.PendingTrainOp(seq: 1, kindRaw: "put", sessionId: session,
                                                                    createdAt: created))
            context.insert(TrainOutboxSchemaBeforeP2.PendingTrainOp(seq: 2, kindRaw: "complete", sessionId: session,
                                                                    createdAt: created))
            try context.save()
        }

        // This build opens it as `TrainStore` does: by name, with the whole app schema, on disk.
        let configuration = ModelConfiguration(name, schema: TrainStore.schema, isStoredInMemoryOnly: false)
        let container = try ModelContainer(for: TrainStore.schema, configurations: configuration)
        #expect(container.configurations.allSatisfy { !$0.isStoredInMemoryOnly })
        #expect(container.configurations.first?.url == files.first)
        let context = container.mainContext
        let ops = try context.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        #expect(ops.map(\.kind) == [.put, .complete] && ops.allSatisfy { $0.sessionId == session })
        #expect(ops.allSatisfy { $0.account == nil })
        // Unbound: the account's, never demo's.
        let first = try #require(ops.first)
        #expect(TrainSyncService.belongs(first, to: "account-a"))
        #expect(!TrainSyncService.belongs(first, to: TrainSyncService.demoOwner))
        // The session and its sets are all there, with no binding yet.
        let sessions = try context.fetch(FetchDescriptor<LocalSession>())
        #expect(sessions.map(\.id) == [session] && sessions.first?.uploaded == true && sessions.first?.uploadedTo == nil)
        #expect(sessions.first?.allSets.map(\.weightKg) == [100])
        // Beta feedback 2 (ADR 0009): the exercise tombstones open empty.
        #expect(sessions.first?.deletedExerciseIDs == [])
        // The focused session's page (ADR 0014): nil until the screen pins it.
        #expect(sessions.first?.currentExerciseID == nil)
        // O2's refusals: none yet, on the session or the ops.
        let opened = try #require(sessions.first)
        #expect(opened.lastAttemptData == nil)
        #expect(ops.map(\.lastAttemptData) == [nil, nil])
        // And it writes the new attributes.
        first.account = "account-a"
        sessions.first?.uploadedTo = "account-a"
        let tombstone = UUID()
        sessions.first?.deletedExerciseIDs = [tombstone]
        let page = UUID()
        sessions.first?.currentExerciseID = page
        try context.save()
        #expect(try context.fetch(FetchDescriptor<LocalSession>()).first?.uploadedTo == "account-a")
        #expect(try context.fetch(FetchDescriptor<LocalSession>()).first?.deletedExerciseIDs == [tombstone])
        #expect(try context.fetch(FetchDescriptor<LocalSession>()).first?.currentExerciseID == page)
        #expect(try context.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)])).first?.account == "account-a")
    }

    /// O1 and O2 add `PendingTrainOp.lastAttemptData`, `LocalSession.lastAttemptData` and the op kind `exercise`. A store
    /// `main` wrote (#107's models) opens with them, lightweight: every op keeps its binding, the session keeps what
    /// later builds added, and the new attributes read nil and save.
    @Test func refusalsOpenEmptyOnTheStoreMainWrote() throws {
        let name = "Train-outbox-o2-\(UUID().uuidString)"
        let session = UUID(), tombstone = UUID(), page = UUID(), exercise = UUID()
        let created = Date(timeIntervalSince1970: 1_795_000_000)
        var files: [URL] = []
        defer {
            for file in files {
                for suffix in ["", "-wal", "-shm"] {
                    try? FileManager.default.removeItem(at: URL(fileURLWithPath: file.path + suffix))
                }
            }
        }

        // `main` logs a session finished offline (one exercise, one set) and queues its put and complete for an account.
        do {
            let schema = Schema([TrainOutboxSchemaBeforeO2.LocalSession.self, TrainOutboxSchemaBeforeO2.LocalSessionExercise.self,
                                 TrainOutboxSchemaBeforeO2.LocalSet.self, TrainOutboxSchemaBeforeO2.PendingTrainOp.self])
            let configuration = ModelConfiguration(name, schema: schema, isStoredInMemoryOnly: false)
            files.append(configuration.url)
            let container = try ModelContainer(for: schema, configurations: configuration)
            let context = container.mainContext
            let logged = TrainOutboxSchemaBeforeO2.LocalSession(id: session, title: "Push", startedAt: created)
            logged.uploadedTo = "account-a"
            logged.deletedExerciseIDs = [tombstone]
            logged.currentExerciseID = page
            let row = TrainOutboxSchemaBeforeO2.LocalSessionExercise(id: UUID(), exerciseId: exercise, name: "Landmine press")
            let set = TrainOutboxSchemaBeforeO2.LocalSet(id: UUID(), reps: 10, weightKg: 20, updatedAt: created)
            context.insert(logged)
            row.session = logged
            set.exercise = row
            for (seq, kind) in [(1, "put"), (2, "complete")] {
                context.insert(TrainOutboxSchemaBeforeO2.PendingTrainOp(seq: seq, kindRaw: kind, sessionId: session,
                                                                        createdAt: created, account: "account-a"))
            }
            try context.save()
        }

        // This build opens it as `TrainStore` does: by name, with the whole app schema, on disk.
        let configuration = ModelConfiguration(name, schema: TrainStore.schema, isStoredInMemoryOnly: false)
        let container = try ModelContainer(for: TrainStore.schema, configurations: configuration)
        #expect(container.configurations.allSatisfy { !$0.isStoredInMemoryOnly })
        #expect(container.configurations.first?.url == files.first)
        let context = container.mainContext
        let ops = try context.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        #expect(ops.map(\.kind) == [.put, .complete])
        #expect(ops.map(\.account) == ["account-a", "account-a"])
        #expect(ops.map(\.lastAttemptData) == [nil, nil])
        let sessions = try context.fetch(FetchDescriptor<LocalSession>())
        let opened = try #require(sessions.first)
        #expect(sessions.count == 1 && opened.id == session && opened.pendingCompletion)
        #expect(opened.uploadedTo == "account-a" && opened.deletedExerciseIDs == [tombstone] && opened.currentExerciseID == page)
        #expect(opened.allSets.map(\.weightKg) == [20])
        #expect(opened.lastAttemptData == nil)

        // And it writes them: a refusal on the session, and an exercise's op ahead of the rest with its own.
        let refusal = UploadAttempt(at: created, request: .put, status: 422, code: nil, requestID: "req-o2", kind: .other)
        opened.lastAttempt = refusal
        let first = PendingTrainOp(seq: 0, kind: .exercise, sessionId: exercise, account: "account-a")
        first.lastAttempt = UploadAttempt(at: created, request: .create, status: 422, code: nil, requestID: "req-ex",
                                          kind: .other)
        context.insert(first)
        try context.save()
        let fresh = ModelContext(container)
        let reread = try fresh.fetch(FetchDescriptor<LocalSession>())
        #expect(reread.map(\.lastAttempt) == [refusal])
        let queue = try fresh.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        #expect(queue.map(\.kind) == [.exercise, .put, .complete])
        #expect(queue.map { $0.lastAttempt?.requestID } == ["req-ex", nil, nil])
        // The rows above are read through these: neither may go before the last read.
        withExtendedLifetime((container, fresh)) {}
    }

    /// ADR 0022 §8, the other way: an older build installed over this one (TestFlight lets a tester pick one) opens the
    /// store this build wrote with #107's models, and keeps its rows. What it can't read goes: the refusals (no
    /// attribute for them there), and an `exercise` op it would read as a `PUT` of no session and drop (O1b queues it
    /// again). Then this build opens it once more.
    @Test func anOlderBuildOpensTheStoreThisOneWrote() throws {
        let name = "Train-outbox-downgrade-\(UUID().uuidString)"
        let session = UUID(), exercise = UUID()
        let created = Date(timeIntervalSince1970: 1_795_000_000)
        var files: [URL] = []
        defer {
            for file in files {
                for suffix in ["", "-wal", "-shm"] {
                    try? FileManager.default.removeItem(at: URL(fileURLWithPath: file.path + suffix))
                }
            }
        }

        // This build: a workout refused (`422`), with an exercise's op ahead of its put and complete.
        do {
            let configuration = ModelConfiguration(name, schema: TrainStore.schema, isStoredInMemoryOnly: false)
            files.append(configuration.url)
            let container = try ModelContainer(for: TrainStore.schema, configurations: configuration)
            let context = container.mainContext
            let logged = LocalSession(id: session, title: "Push", startedAt: created)
            logged.pendingCompletion = true
            logged.lastAttempt = UploadAttempt(at: created, request: .put, status: 422, code: nil, requestID: "req-o2",
                                               kind: .other)
            context.insert(logged)
            let row = LocalSessionExercise(exerciseId: exercise, name: "Landmine press", kind: .barbell, loadType: .weight,
                                           position: 0, restSec: 90)
            context.insert(row)
            logged.exercises.append(row)
            let set = LocalSet(setIndex: 0, reps: 10, weightKg: 20)
            context.insert(set)
            row.sets.append(set)
            let ahead = PendingTrainOp(seq: 0, kind: .exercise, sessionId: exercise, account: "account-a")
            ahead.lastAttempt = UploadAttempt(at: created, request: .create, status: 422, code: nil, requestID: "req-ex",
                                              kind: .other)
            context.insert(ahead)
            context.insert(PendingTrainOp(seq: 1, kind: .put, sessionId: session, account: "account-a"))
            context.insert(PendingTrainOp(seq: 2, kind: .complete, sessionId: session, bodyweightKg: 82.5, account: "account-a"))
            try context.save()
        }

        // #107 opens it: its four Train outbox models, and the rest of its schema, which O1 and O2 didn't change.
        do {
            let older = Schema([TrainOutboxSchemaBeforeO2.LocalSession.self, TrainOutboxSchemaBeforeO2.LocalSessionExercise.self,
                                TrainOutboxSchemaBeforeO2.LocalSet.self, TrainOutboxSchemaBeforeO2.PendingTrainOp.self,
                                CachedExercise.self, CachedPlan.self, ImportMapping.self, PendingImport.self]
                               + TrainStore.readModels + TrainStore.activityModels)
            let configuration = ModelConfiguration(name, schema: older, isStoredInMemoryOnly: false)
            let container = try ModelContainer(for: older, configurations: configuration)
            #expect(container.configurations.allSatisfy { !$0.isStoredInMemoryOnly })
            #expect(container.configurations.first?.url == files.first)
            let context = container.mainContext
            let sessions = try context.fetch(FetchDescriptor<TrainOutboxSchemaBeforeO2.LocalSession>())
            #expect(sessions.map(\.id) == [session] && sessions.first?.pendingCompletion == true)
            let sets = try context.fetch(FetchDescriptor<TrainOutboxSchemaBeforeO2.LocalSet>())
            #expect(sets.map(\.weightKg) == [20] && sets.first?.exercise?.session?.id == session)
            let ops = try context.fetch(FetchDescriptor<TrainOutboxSchemaBeforeO2.PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
            #expect(ops.map(\.kindRaw) == ["exercise", "put", "complete"])
            #expect(ops.map(\.account) == ["account-a", "account-a", "account-a"])
            #expect(ops.last?.bodyweightKg == 82.5)
            // It writes too (an older build keeps logging).
            sessions.first?.title = "Push, older build"
            try context.save()
            withExtendedLifetime(container) {}
        }

        // This build again: the rows are there; the refusals didn't survive the older build.
        let configuration = ModelConfiguration(name, schema: TrainStore.schema, isStoredInMemoryOnly: false)
        let container = try ModelContainer(for: TrainStore.schema, configurations: configuration)
        let context = container.mainContext
        let sessions = try context.fetch(FetchDescriptor<LocalSession>())
        let reopened = try #require(sessions.first)
        #expect(sessions.count == 1 && reopened.title == "Push, older build" && reopened.allSets.map(\.weightKg) == [20])
        let ops = try context.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        #expect(ops.map(\.kind) == [.exercise, .put, .complete])
        #expect(reopened.lastAttempt == nil && ops.allSatisfy { $0.lastAttempt == nil })
        withExtendedLifetime(container) {}
    }

    // MARK: recovery of an older build's workouts (Codex round 1 on #164)

    private static let account = "acct-a"
    private static let finishedAt = Date(timeIntervalSince1970: 1_795_000_000)

    /// A folder of its own for one store file; removed by the caller.
    private func storeFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ryft-train-recovery-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// What an older build (#107's models: no owner, no demo list) leaves at `url`: a workout finished at `finishedAt`
    /// and still to be completed, one bench set of `reps` changed then, and `ops` (kind, account) queued for it.
    private func olderBuildStore(at url: URL, session id: UUID, reps: Int, ops: [(kind: String, account: String?)]) throws {
        let schema = Schema([TrainOutboxSchemaBeforeO2.LocalSession.self, TrainOutboxSchemaBeforeO2.LocalSessionExercise.self,
                             TrainOutboxSchemaBeforeO2.LocalSet.self, TrainOutboxSchemaBeforeO2.PendingTrainOp.self])
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url,
                                                                                            cloudKitDatabase: .none))
        let context = container.mainContext
        let at = Self.finishedAt
        let logged = TrainOutboxSchemaBeforeO2.LocalSession(id: id, title: "Push", startedAt: at.addingTimeInterval(-3_600))
        logged.endedAt = at
        let row = TrainOutboxSchemaBeforeO2.LocalSessionExercise(id: UUID(), exerciseId: MockTrain.bench.id, name: "Bench press")
        let set = TrainOutboxSchemaBeforeO2.LocalSet(id: UUID(), reps: reps, weightKg: 60, updatedAt: at)
        set.completedAt = at
        context.insert(logged)
        row.session = logged
        set.exercise = row
        for (index, op) in ops.enumerated() {
            context.insert(TrainOutboxSchemaBeforeO2.PendingTrainOp(seq: index + 1, kindRaw: op.kind, sessionId: id,
                                                                    createdAt: at, account: op.account))
        }
        try context.save()
    }

    private func makeOutbox(on store: TrainStore, to source: SideTrainSource,
                            owner: String? = nil) -> TrainSyncService {
        // Read here, not as the default: a default argument is evaluated outside the main actor.
        let owner = owner ?? Self.account
        let outbox = TrainSyncService(store: store, remote: { source }, owner: { owner }, debounce: .seconds(3_600),
                                      monitorsNetwork: false, defaults: UserDefaults.isolated())
        outbox.gate = { _ in nil }
        return outbox
    }

    /// Finding 1: an older build's finished workout with no ops, no owner and not on the demo list (a demo workout from
    /// before the list looks exactly so) is never queued for the signed-in account by O1b: nothing vouches for it, and
    /// no session list was read. It stays, quarantined. With an owner on record (an adoption or a claim wrote it), O1b
    /// queues it for that owner, and it goes.
    @Test(arguments: [false, true])
    func anOlderBuildsOwnerlessWorkoutWithNoOpsIsRequeuedOnlyForAnOwnerOnRecord(_ ownerOnRecord: Bool) async throws {
        let folder = try storeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Train.store")
        let id = UUID()
        try olderBuildStore(at: url, session: id, reps: 5, ops: [])

        let store = TrainStore(url: url)
        try #require(!store.lostItsFile)
        let platform = SideTrainSource(.empty)
        let outbox = makeOutbox(on: store, to: platform)
        let session = try #require(store.session(id: id))
        #expect(session.owner == nil && session.pendingCompletion && session.status == .completed)
        #expect(store.pendingOps().isEmpty && !outbox.demoSessionIDs.contains(id))
        if ownerOnRecord {
            session.owner = Self.account
            store.save()
        }
        outbox.requeueOrphans()
        await outbox.flush()

        if ownerOnRecord {
            #expect(platform.order == [.put, .complete])
            #expect(platform.putDocuments.first?.exercises.flatMap(\.sets).compactMap(\.reps) == [5])
            #expect(store.pendingOps().isEmpty && !session.pendingCompletion)
        } else {
            #expect(platform.calls == 0 && platform.order.isEmpty)
            #expect(store.pendingOps().isEmpty && session.pendingCompletion && session.owner == nil)
            #expect(await eventually { outbox.quarantinedCount == 1 })
            #expect(outbox.state(of: id) == .failed(.ownerUnknown(at: session.updatedAt)))
        }
    }

    /// How an older build's workout finds its owner now (RFT-124, Codex round 2): the user's "Send to my account" for the
    /// account (an account's session list is no evidence any more), or the demo list for demo.
    enum Recovery: CaseIterable {
        case claim, demoList
    }

    /// What the older build queued: only the completion, or PUT and completion, tagged unbound or demo's.
    struct OlderQueue: Sendable {
        let withPut: Bool
        let tag: String?
    }

    /// Finding 2: an older build's queue for a workout whose last set changed after the platform's copy. Claimed for the
    /// account, or adopted by demo from its list, a PUT of the local sets goes before the completion, and the local sets
    /// stay.
    @Test(arguments: Recovery.allCases, [OlderQueue(withPut: false, tag: nil), OlderQueue(withPut: true, tag: nil),
                                         OlderQueue(withPut: false, tag: TrainSyncService.demoOwner),
                                         OlderQueue(withPut: true, tag: TrainSyncService.demoOwner)])
    func anOlderBuildsCompletionGoesBehindAPutOfTheNewerLocalSets(_ recovery: Recovery, _ queued: OlderQueue) async throws {
        let withPut = queued.withPut, tag = queued.tag
        let folder = try storeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Train.store")
        let id = UUID()
        let ops: [(kind: String, account: String?)] = (withPut ? [(kind: "put", account: tag)] : [])
            + [(kind: "complete", account: tag)]
        try olderBuildStore(at: url, session: id, reps: 8, ops: ops)

        let store = TrainStore(url: url)
        try #require(!store.lostItsFile)
        let platform = SideTrainSource(.empty)
        let session = try #require(store.session(id: id))
        // The platform's copy, from an earlier PUT: 5 reps, ten minutes older.
        var older = session.wire
        older.status = .inProgress
        older.exercises[0].sets[0].reps = 5
        older.exercises[0].sets[0].updatedAt = Self.finishedAt.addingTimeInterval(-600)
        _ = try await platform.putSession(older)

        let owner = recovery == .claim ? Self.account : TrainSyncService.demoOwner
        let outbox = makeOutbox(on: store, to: platform, owner: owner)
        switch recovery {
        case .claim:
            // Quarantined until the user claims it: nothing goes before.
            await outbox.flush()
            #expect(platform.order == [.put] && session.owner == nil)
            #expect(await eventually { outbox.quarantinedCount == 1 })
            await outbox.claimUnownedSessions()
        case .demoList:
            // On the demo list (as `sessionStarting` lists one with demo's binding): adopted by the next pass.
            #expect(outbox.sessionStarting(id) == TrainSyncService.demoOwner && outbox.demoSessionIDs.contains(id))
            await outbox.flush()
        }

        #expect(platform.order == [.put, .put, .complete])
        #expect(platform.putDocuments.last?.exercises.flatMap(\.sets).compactMap(\.reps) == [8])
        #expect(session.allSets.compactMap(\.reps) == [8])
        #expect(session.owner == owner && !session.pendingCompletion && store.pendingOps().isEmpty)
    }

    /// Finding 2: the claim (as every recovery) deletes the older build's ops and queues the new ones in one save: a kill
    /// can't leave the workout with neither. The file has the new ones.
    @Test func aClaimRewritesTheOlderBuildsQueueInOneSave() async throws {
        let folder = try storeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Train.store")
        let id = UUID()
        try olderBuildStore(at: url, session: id, reps: 8, ops: [("put", nil), ("complete", nil)])

        let store = TrainStore(url: url)
        try #require(!store.lostItsFile)
        let platform = SideTrainSource(.empty)
        let outbox = makeOutbox(on: store, to: platform)
        // The gate closed: nothing goes, so no answer saves anything.
        outbox.gate = { _ in .gate(.consentRequired) }
        let saves = SaveCounter(store.context)
        await outbox.claimUnownedSessions()

        #expect(saves.count == 1)
        #expect(platform.calls == 0)
        let onDisk = try ModelContext(store.container).fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        #expect(onDisk.map(\.kind) == [.put, .complete])
        #expect(onDisk.map(\.account) == [Self.account, Self.account] && onDisk.allSatisfy { $0.sessionId == id })
        #expect(onDisk.map(\.seq) == [3, 4])
    }
}
