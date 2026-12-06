// Local-first Train data (SwiftData). A session is logged here first and
// survives app kills; TrainSyncService uploads the whole document. Ids are the
// client-generated UUIDs the API uses.
import Foundation
import SwiftData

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
    /// Sets removed while logging, so a 409 merge doesn't bring them back.
    var deletedSetIDs: [UUID] = []
    /// Exercises removed while logging (removed, or inserted by a replace and taken back by Undo), so neither a 409
    /// merge nor `apply` brings them back. Added in beta feedback 2 (ADR 0009); older stores open with `[]`.
    var deletedExerciseIDs: [UUID] = []
    /// Finished offline; `POST …/complete` runs on reconnect ("will sync").
    var pendingCompletion = false
    /// The server confirmed it has a copy. A discard needs a `DELETE` for this or for a possible copy (`putTarget`).
    var uploaded = false
    /// Whose session it is (an account's ID or `TrainSyncService.demoOwner`), recorded when it starts.
    /// Nil for sessions from before RFT-124.
    var owner: String?
    /// A quarantined workout (no owner on record) a session expiry kept, for the account whose session expired
    /// (`TrainStore.wipe`): hidden from every query and from the outbox until that account signs in again
    /// (`TrainStore.unpark`), then quarantined again until the user claims it. Optional: older stores open with nil.
    var parkedFor: String?
    /// When it was parked (the wipe's first attempt, `AuthService.Wipe.since`): 30 days later it goes
    /// (`TrainStore.deleteExpiredParked`), as parked activities do. Optional: older stores open with nil.
    var parkedAt: Date?
    /// Whose platform has it: the binding its uploads went to (an account's ID, or `TrainSyncService.demoOwner` for
    /// the in-memory platform). A discard's `DELETE` is bound there. Nil from builds before P2.
    var uploadedTo: String?
    /// The binding that may have received a `PUT`, saved before sending so a discard can queue erasure before the answer.
    /// Optional so older stores open with nil.
    var putTarget: String?
    /// Copies and unanswered PUTs kept when a different account becomes the latest target.
    var earlierPutsData: Data?
    /// Codex r2 on #197, finding 1. Keep evidence of older writes when recovery or parking replaces their ops.
    /// Optional so older stores open with nil.
    var legacyWriteEvidenceData: Data?
    /// `[PersonalRecord]` returned by the completion.
    var prsData: Data?
    /// The running rest timer, so it survives the app being killed.
    var restEndsAt: Date?
    var restTotal: Double = 0
    /// The exercise the Focused layout shows (ADR 0014). Local only: never on `wire`, and written with `store.save()`
    /// alone (`SessionController.showPage`), so a page change reaches neither `updatedAt` nor the outbox. Nil from
    /// builds before it and from the List layout: `SessionPage.resolve` picks the page, and the screen pins that.
    var currentExerciseID: UUID?
    /// `UploadAttempt`: the platform refused this session's `PUT` or `…/complete` (O2). Its ops stay queued and wait
    /// until Retry or an edit clears it (`TrainSyncService.retry(sessionID:)`, `sessionChanged`); other sessions' go.
    /// Status, code, request ID and time only, never a body. Added in O2: optional, so older stores open with nil
    /// (`TrainOutboxSchemaUpgradeTests`).
    var lastAttemptData: Data?
    var updatedAt: Date

    init(id: UUID = UUID(), title: String, startedAt: Date = .now, planDayId: UUID? = nil) {
        self.id = id
        self.title = title
        self.startedAt = startedAt
        self.statusRaw = SessionStatus.inProgress.rawValue
        self.planDayId = planDayId
        self.notes = ""
        self.updatedAt = startedAt
    }

    var status: SessionStatus {
        get { SessionStatus(rawValue: statusRaw) ?? .completed }
        set { statusRaw = newValue.rawValue }
    }

    var orderedExercises: [LocalSessionExercise] { exercises.sorted { $0.position < $1.position } }

    var prs: [PersonalRecord] {
        get { prsData.flatMap { try? APIClient.jsonDecoder.decode([PersonalRecord].self, from: $0) } ?? [] }
        set { prsData = try? APIClient.jsonEncoder.encode(newValue) }
    }

    var lastAttempt: UploadAttempt? {
        get { WireCoding.decode(UploadAttempt.self, lastAttemptData) }
        set { lastAttemptData = newValue.flatMap { WireCoding.encode($0) } }
    }

    struct EarlierPuts: Codable {
        var confirmed: Set<String> = []
        var unresolved: Set<String> = []
        var targets: Set<String> { confirmed.union(unresolved) }
    }

    var earlierPuts: EarlierPuts {
        get { WireCoding.decode(EarlierPuts.self, earlierPutsData) ?? EarlierPuts() }
        set { earlierPutsData = newValue.targets.isEmpty ? nil : WireCoding.encode(newValue) }
    }

    func confirmPut(to account: String?) {
        var earlier = earlierPuts
        if let uploadedTo, uploadedTo != account { earlier.confirmed.insert(uploadedTo) }
        if let account { earlier.unresolved.remove(account) }
        earlierPuts = earlier
        uploaded = true
        uploadedTo = account
        if putTarget == account { putTarget = nil }
    }

    /// The account of a confirmed copy on this workout's record.
    var legacyErasureAccount: String? {
        guard uploaded, let account = uploadedTo ?? owner, account != TrainSyncService.demoOwner else { return nil }
        return account
    }

    struct LegacyWriteEvidence: Codable, Equatable {
        var accounts: Set<String> = []
        var unbound = false
    }

    func legacyWriteEvidence(in ops: [PendingTrainOp]) -> LegacyWriteEvidence {
        var evidence = WireCoding.decode(LegacyWriteEvidence.self, legacyWriteEvidenceData) ?? LegacyWriteEvidence()
        for op in ops where op.sessionId == id && op.writesSession && op.tracksPutTarget == nil {
            if let account = op.account {
                if account != TrainSyncService.demoOwner {
                    evidence.accounts.insert(account)
                }
            } else if op.createdAt < TrainSyncService.ownerRequired {
                // Later unbound writes were already ineligible for replay.
                evidence.unbound = true
            }
        }
        return evidence
    }

    /// Save this with the queue change so a rewrite can't erase the only evidence of a possible server copy.
    func preserveLegacyWrites(in ops: [PendingTrainOp], resolvedBy owner: String? = nil) {
        var evidence = legacyWriteEvidence(in: ops)
        if evidence.unbound, let owner {
            evidence.unbound = false
            if owner != TrainSyncService.demoOwner { evidence.accounts.insert(owner) }
        }
        let previous = WireCoding.decode(LegacyWriteEvidence.self, legacyWriteEvidenceData) ?? LegacyWriteEvidence()
        if evidence != previous {
            legacyWriteEvidenceData = evidence == LegacyWriteEvidence() ? nil : WireCoding.encode(evidence)
        }
    }

    var allSets: [LocalSet] { exercises.flatMap(\.sets) }

    var completedSetCount: Int { allSets.filter { $0.completedAt != nil }.count }

    /// What a session finished on the phone sends as `volume_kg` until `…/complete` answers: Σ reps × kg of the
    /// completed working sets, as before RFT-173. Wire only — the screens show `Volume.of` (SCORING.md) or the served
    /// volume; the platform scores its own. Kept so this PR doesn't change the PUT body.
    private var wireVolumeEstimateKg: Double? {
        guard pendingCompletion else { return nil }
        return allSets.map(\.wire).filter { !$0.isWarmup && $0.completedAt != nil }
            .reduce(0) { $0 + Double($1.reps ?? 0) * ($1.weightKg ?? 0) }
    }

    /// The whole document for `PUT /v1/sessions/{id}`. The platform takes
    /// `completed` only for a session it already completed, so one finished
    /// here but waiting for `…/complete` goes up as `in_progress`.
    var wire: TrainSession {
        TrainSession(id: id, title: title, startedAt: startedAt, endedAt: endedAt, status: wireStatus,
                     planDayId: planDayId, workoutId: workoutId, notes: notes, bodyweightKg: bodyweightKg,
                     muscularTrimp: muscularTrimp, strain: strain, volumeKg: volumeKg ?? wireVolumeEstimateKg,
                     deviceId: Settings.shared.deviceId, exercises: orderedExercises.map(\.wire), prs: prs)
    }

    var wireStatus: SessionStatus {
        status == .completed && pendingCompletion ? .inProgress : status
    }

    /// What the screens read of a session logged here (History's rows and detail, the finish sheet, Strain, My Day): the
    /// PUT document without its volume estimate. The volume is the platform's `volume_kg` once `…/complete` answered;
    /// until then SCORING.md's (`Volume.of`) from the logged sets and the session's own body weight (the one the
    /// platform scores with), nil (a dash) when an input is missing: an exercise `exercise` doesn't know, or a
    /// body-weight exercise without a body weight. A pending session's stored `volume_kg` is never shown: one finished
    /// offline before RFT-173 kept the phone's old estimate there.
    func read(exercise: (UUID) -> Exercise?) -> TrainSession {
        var doc = wire
        doc.volumeKg = pendingCompletion ? nil : volumeKg
        if doc.volumeKg == nil { doc.volumeKg = Volume.of(doc, exercise: exercise) }
        return doc
    }

    /// `read`'s summary (History's rows).
    func summary(exercise: (UUID) -> Exercise?) -> SessionSummary { SessionSummary(read(exercise: exercise)) }

    /// Takes a server document into the local copy. Sets and exercises are
    /// upserted by id and never removed: anything logged locally while the
    /// request was in flight stays.
    func apply(_ doc: TrainSession, names: (UUID) -> Exercise?, in context: ModelContext) {
        title = doc.title
        endedAt = doc.endedAt ?? endedAt
        applyPlatformFields(doc)
        for remote in doc.exercises where !deletedExerciseIDs.contains(remote.id) {
            let local: LocalSessionExercise
            if let existing = exercises.first(where: { $0.id == remote.id }) {
                local = existing
            } else {
                let ex = names(remote.exerciseId)
                local = LocalSessionExercise(id: remote.id, exerciseId: remote.exerciseId,
                                             name: ex?.name ?? String(localized: "Exercise"),
                                             kind: ex?.kind ?? .machine, loadType: ex?.loadType ?? .weight,
                                             position: remote.position)
                context.insert(local)
                exercises.append(local)
            }
            local.position = remote.position
            local.notes = remote.notes
            for set in remote.sets where !deletedSetIDs.contains(set.id) {
                if let existing = local.sets.first(where: { $0.id == set.id }) {
                    existing.update(from: set)
                } else {
                    let s = LocalSet(set)
                    context.insert(s)
                    local.sets.append(s)
                }
            }
        }
    }

    /// Only what the platform owns of a server document: the status (never back to in progress: a session finished
    /// here goes up as in_progress until `…/complete`, see `wireStatus`), the workout, the records, the scores and the
    /// body weight they used. Everything logged here (title, notes, times, exercises, sets) stays as it is: a
    /// completion of an older copy than this one (ADR 0022 §5) changes none of it.
    func applyPlatformFields(_ doc: TrainSession) {
        if !(status == .completed && doc.status == .inProgress) { status = doc.status }
        if !doc.prs.isEmpty { prs = doc.prs }
        workoutId = doc.workoutId ?? workoutId
        bodyweightKg = doc.bodyweightKg ?? bodyweightKg
        muscularTrimp = doc.muscularTrimp ?? muscularTrimp
        strain = doc.strain ?? strain
        volumeKg = doc.volumeKg ?? volumeKg
    }
}

@Model
final class LocalSessionExercise {
    @Attribute(.unique) var id: UUID
    var exerciseId: UUID
    /// Cached so the session renders offline without the library.
    var name: String
    var kindRaw: String
    var loadTypeRaw: String
    var position: Int
    var notes: String
    var restSec: Int
    var supersetGroup: Int?
    // The plan's prescription, from `/v1/plans/today` (local only).
    var planExerciseId: UUID?
    var targetSets: Int?
    var targetRepsMin: Int?
    var targetRepsMax: Int?
    var targetKg: Double?
    var targetKindRaw: String?
    var targetValue: Double?
    /// `[SessionSet]` from last time, shown ghosted.
    var lastTimeData: Data?
    var session: LocalSession?
    @Relationship(deleteRule: .cascade, inverse: \LocalSet.exercise)
    var sets: [LocalSet] = []

    init(id: UUID = UUID(), exerciseId: UUID, name: String, kind: ExerciseKind, loadType: LoadType,
         position: Int, restSec: Int = 120, supersetGroup: Int? = nil) {
        self.id = id
        self.exerciseId = exerciseId
        self.name = name
        self.kindRaw = kind.rawValue
        self.loadTypeRaw = loadType.rawValue
        self.position = position
        self.notes = ""
        self.restSec = restSec
        self.supersetGroup = supersetGroup
    }

    var kind: ExerciseKind { ExerciseKind(rawValue: kindRaw) ?? .machine }
    var loadType: LoadType { LoadType(rawValue: loadTypeRaw) ?? .weight }
    var targetKind: TargetKind? { targetKindRaw.flatMap(TargetKind.init(rawValue:)) }

    var orderedSets: [LocalSet] { sets.sorted { $0.setIndex < $1.setIndex } }

    var lastTime: [SessionSet] {
        get { lastTimeData.flatMap { try? APIClient.jsonDecoder.decode([SessionSet].self, from: $0) } ?? [] }
        set { lastTimeData = newValue.isEmpty ? nil : try? APIClient.jsonEncoder.encode(newValue) }
    }

    /// "3 × 5 @ 100 kg", "3 × 8–12 @ RPE 8"; nil without a plan.
    var targetText: String? {
        guard let sets = targetSets, let lo = targetRepsMin, let hi = targetRepsMax else { return nil }
        let base = Fmt.prescription(sets: sets, repsMin: lo, repsMax: hi)
        if let kg = targetKg { return "\(base) @ \(Fmt.kg(kg))" }
        switch targetKind {
        case .rpe: return targetValue.map { "\(base) @ RPE \(Fmt.kgNumber($0))" } ?? base
        case .pct1rm: return targetValue.map { "\(base) @ \(Fmt.kgNumber($0))\u{00A0}%\u{00A0}1RM" } ?? base
        default: return base
        }
    }

    /// Ghost values for set `index`: last time's set, else the target.
    func ghost(forSetAt index: Int) -> (reps: Int?, kg: Double?) {
        ghost(forSetAt: index, lastTime: lastTime)
    }

    var wire: SessionExercise {
        SessionExercise(id: id, exerciseId: exerciseId, planExerciseId: planExerciseId, position: position,
                        notes: notes, sets: orderedSets.map(\.wire))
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

    init(id: UUID = UUID(), setIndex: Int, reps: Int? = nil, weightKg: Double? = nil, isWarmup: Bool = false,
         updatedAt: Date = .now) {
        self.id = id
        self.setIndex = setIndex
        self.reps = reps
        self.weightKg = weightKg
        self.isWarmup = isWarmup
        self.updatedAt = updatedAt
    }

    convenience init(_ s: SessionSet) {
        self.init(id: s.id, setIndex: s.setIndex)
        update(from: s)
    }

    var isCompleted: Bool { completedAt != nil }

    /// Something was typed in (a delete then asks first; Edit targets never removes it).
    var hasValues: Bool { reps != nil || weightKg != nil || rpe != nil || durationSec != nil || distanceM != nil }

    func update(from s: SessionSet) {
        setIndex = s.setIndex
        reps = s.reps
        weightKg = s.weightKg
        rpe = s.rpe
        durationSec = s.durationSec
        distanceM = s.distanceM
        isWarmup = s.isWarmup
        completedAt = s.completedAt
        updatedAt = s.updatedAt
    }

    var wire: SessionSet {
        SessionSet(id: id, setIndex: setIndex, reps: reps, weightKg: weightKg, rpe: rpe, durationSec: durationSec,
                 distanceM: distanceM, isWarmup: isWarmup, completedAt: completedAt, updatedAt: updatedAt)
    }
}
