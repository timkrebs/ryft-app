import Foundation
import Observation

@MainActor
protocol HydrationHealthSink {
    func healthSaveAuthorization() -> HydrationHealthChange.Authorization?
    func logConfirmed(_ log: HydrationLog)
    func waterSampleID(for logID: UUID) -> UUID?
    func consentClosed()
    func retryPending()
}

extension HydrationHealthSink {
    func healthSaveAuthorization() -> HydrationHealthChange.Authorization? { nil }
    func logConfirmed(_ log: HydrationLog) {}
    func waterSampleID(for logID: UUID) -> UUID? { nil }
    func consentClosed() {}
    func retryPending() {}
}

@MainActor
protocol HydrationExternalWater {
    func waterMl(on date: String) -> Int
    func refreshExternalWater(for day: String) async
}

private struct NoHydrationHealthSink: HydrationHealthSink {}

private struct NoHydrationExternalWater: HydrationExternalWater {
    func waterMl(on date: String) -> Int { 0 }
    func refreshExternalWater(for day: String) async {}
}

@MainActor
@Observable
final class HydrationStore {
    enum SyncState: Equatable {
        case idle, queued, sending, waitingOffline, waitingForConsent, waitingForDecision, unavailable, failed(String)

        var issueMessage: String? {
            switch self {
            case .waitingForDecision: String(localized: "A sticker deletion needs your decision in Profile → Privacy and data.")
            case .unavailable: String(localized: "Hydration sync isn’t available yet.")
            case .failed(let message): message
            default: nil
            }
        }
    }

    enum Problem: Equatable {
        case tagLimit, tagDeleted(UUID), conflictResolved
    }

    enum Goal: Equatable {
        enum Source: Equatable { case served, local }

        case served(HydrationGoal)
        case local(HydrationGuideValue)

        var source: Source {
            switch self {
            case .served: return .served
            case .local: return .local
            }
        }

        var goalMl: Int {
            switch self {
            case .served(let goal): return goal.goalMl
            case .local(let goal): return goal.goalMl
            }
        }

        var sweatMl: Int {
            switch self {
            case .served(let goal): return goal.sweatMl
            case .local(let goal): return goal.sweatMl
            }
        }

        var baseMl: Int {
            switch self {
            case .served(let goal): return goal.baseMl
            case .local(let goal): return goal.baseMl
            }
        }

        var fallback: Bool {
            switch self {
            case .served(let goal): return goal.fallback
            case .local(let goal): return goal.fallback
            }
        }
    }

    struct Owner: Equatable {
        let binding: AccountBinding
        let generation: Int
    }

    struct DrinkStaging {
        let id: UUID
        let durable: Bool
    }

    struct Serving: Equatable {
        let volumeMl: Int
        let caffeineMg: Double?
    }

    private struct StorageFailure: Error {}
    private typealias Entry = HydrationStoreState.Entry

    private let env: AppEnvironment
    private let api: (any HydrationAPI)?
    private let storedWeightKg: () -> Double?
    private let healthSink: any HydrationHealthSink
    private let externalWater: any HydrationExternalWater
    private let refreshConsent: (Date) async throws -> Bool
    private var state = HydrationStoreState()
    // Failed writes remain editable in state. HealthKit only sees the committed snapshot.
    private var durableState = HydrationStoreState()
    private var binding: AccountBinding?
    private var generation = 0
    private var needsSave = false
    private var status: SyncState = .idle
    // The change feed can confirm support. A bare 404 on a route with no record lookup suspends data writes.
    private var serviceAvailable: Bool?
    private var deletingEntry: UUID?
    private var refusedDeletes: Set<UUID> = []
    // A rollout-gated lookup cannot establish absence. Only the decision is persisted across launches.
    private var deletionsWaitingForRollout: Set<UUID> = []
    @ObservationIgnored private var deletionLookupFlag: Bool?
    @ObservationIgnored private var deletionLookupFlagGeneration = 0
    private var problem: Problem?
    /// Two attempts can hit the same conflict. Logout needs to know whether this send lost a write.
    @ObservationIgnored private(set) var rejectionRevision = 0
    private var failureDetails: String?
    private var confirmedTagWrites: [UUID: HydrationTag] = [:]
    @ObservationIgnored private var syncTask: Task<Void, Never>?
    @ObservationIgnored private var syncAgain = false
    @ObservationIgnored private var dailyTasks: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private var retryUntil: Duration?
    @ObservationIgnored private var retryTask: Task<Void, Never>?
    @ObservationIgnored private var missingTargetBackoff = 30

    init(env: AppEnvironment, api: (any HydrationAPI)? = nil,
         storedWeightKg: @escaping () -> Double? = { nil },
         healthSink: (any HydrationHealthSink)? = nil, externalWater: (any HydrationExternalWater)? = nil,
         refreshConsent: @escaping (Date) async throws -> Bool = { _ in false }) {
        self.env = env
        self.api = api ?? (env.liveAPI as? any HydrationAPI)
        self.storedWeightKg = storedWeightKg
        self.healthSink = healthSink ?? NoHydrationHealthSink()
        self.externalWater = externalWater ?? NoHydrationExternalWater()
        self.refreshConsent = refreshConsent
        restoreAccount()
    }

    nonisolated static func stateKey(_ account: String) -> String { "hydration.state.\(account)" }
    nonisolated static func refusalKey(_ account: String) -> String { "hydration.refusals.\(account)" }
    nonisolated static func deletesKey(_ account: String) -> String { "hydration.deletes.\(account)" }

    var enabled: Bool { env.hydrationEnabled }
    var scanAvailable: Bool { enabled && hasActiveAccount && !env.waterWritesPaused }

    /// The diary cannot infer rollout from a local flag. Reading, logging and undo have distinct gates.
    var canReadFromDiary: Bool {
        hasSignedInAccount && !env.auth.isDeletingAccount && api != nil && dataRouteAvailable
    }

    /// A failed local write may already be staged. Show only the last durable total until retry succeeds.
    var diaryTotalMl: Int {
        guard canReadFromDiary else { return 0 }
        guard needsSave else { return todayTotalMl }
        let day = today
        return durableState.visibleLogs.values.reduce(todayHealthMl) { total, log in
            guard log.localDate == day else { return total }
            return total + HydrationGuide.effectiveMl(volumeMl: log.volumeMl ?? 0, drinkType: log.drinkType ?? "")
        }
    }

    var canLogFromDiary: Bool { canReadFromDiary && env.hydrationWriteHold(.data) == nil }

    var canUndoFromDiary: Bool {
        hasSignedInAccount && !env.auth.isDeletingAccount && env.hydrationWriteHold(.erasure) == nil
    }

    var scanConfigPending: Bool { hasActiveAccount && env.flags.known(.hydrationEnabled) == nil }
    var now: Date { env.clock.now() }
    var today: String { DayFormat.string(from: now) }
    var lastProblem: Problem? { hasCurrentAccount ? problem : nil }
    var syncFailureDetails: String? { hasCurrentAccount ? failureDetails : nil }
    var hasUnsavedWrites: Bool { hasCurrentAccount && needsSave }

    /// Still count memory-only changes while push unregisters and auth.isLeaving is true.
    func pendingChangesBeforeLogout(of account: String) -> Set<UUID> {
        guard let binding, binding.account == account, !binding.demo, binding.isCurrent(in: env) else { return [] }
        let queued = Set(state.queue.compactMap { $0.write.isErasure ? nil : $0.id })
        return queued.union(state.waterDrafts?.map(\.clientLogId) ?? [])
    }

    var canSendBeforeLogout: Bool {
        guard waterDrafts.isEmpty, canLogFromDiary, env.connectivity.isOnline, retryUntil.map({ env.clock.uptime() >= $0 }) != false else { return false }
        let grant = env.confirmedConsent()
        let pending = state.queue.filter { !$0.write.isErasure }
        return pending.contains { $0.unresolved != true } && pending.allSatisfy { $0.grant == nil || $0.grant == grant }
    }

    var hasOfflineWrites: Bool {
        hasSignedInAccount && !env.connectivity.isOnline && !state.queue.isEmpty && !needsSave
    }

    var syncState: SyncState {
        guard hasSignedInAccount else { return .idle }
        if !env.connectivity.isOnline && (!state.queue.isEmpty || status != .idle) { return .waitingOffline }
        if status == .idle {
            if state.queue.contains(where: { $0.conflictedDeletion != nil && ($0.decisionToken != nil || env.knownHydrationFlag == false) && !$0.rebased }) {
                return .waitingForDecision
            }
            if state.queue.contains(where: { $0.decisionToken != nil }) { return .queued }
        }
        if enabled, serviceAvailable == false, !needsSave { return .unavailable }
        return status
    }

    private var dataRouteAvailable: Bool {
        let configured = env.flags.remoteValue(.hydrationEnabled)
        return enabled && configured != false && (serviceAvailable ?? (configured == true))
    }

    var liveTags: [HydrationTag] {
        guard hasCurrentAccount else { return [] }
        return state.visibleTags.values.sorted {
            let first = $0.createdAt ?? .distantPast
            let second = $1.createdAt ?? .distantPast
            return first == second ? $0.tagId.uuidString < $1.tagId.uuidString : first > second
        }
    }

    func tag(_ id: UUID) -> HydrationTag? { hasCurrentAccount ? state.visibleTags[id] : nil }

    func isTombstoned(_ tagID: UUID) -> Bool {
        guard hasCurrentAccount, tag(tagID) == nil else { return false }
        return state.tags[tagID]?.deletedAt != nil || state.confirmedTagDeletes[tagID] != nil
            || state.queue.contains { $0.write.isErasure && $0.write.tagID == tagID }
    }

    func tombstoneRevision(_ id: UUID) -> Int? {
        guard hasCurrentAccount, let tag = state.tags[id], tag.deletedAt != nil else { return nil }
        return tag.revision
    }

    func deletedTagSnapshot(_ id: UUID) -> HydrationTag? { hasCurrentAccount ? state.deletedTagSnapshots[id] : nil }

    var recentlyDeletedTags: [HydrationTag] {
        guard hasCurrentAccount else { return [] }
        let visible = state.visibleTags
        return state.deletedTagSnapshots.values.filter { visible[$0.tagId] == nil }.sorted {
            let first = deletionDate(for: $0)
            let second = deletionDate(for: $1)
            return first == second ? $0.tagId.uuidString < $1.tagId.uuidString : first > second
        }
    }

    private func deletionDate(for tag: HydrationTag) -> Date {
        state.tags[tag.tagId]?.deletedAt
            ?? state.queue.last { $0.write.tagID == tag.tagId && $0.write.isErasure }?.queuedAt
            ?? tag.updatedAt ?? .distantPast
    }

    struct DeletionConflict: Identifiable {
        let id: UUID
        let name: String?
        var decided = false
        var message: String?
    }

    var deletionConflicts: [DeletionConflict] {
        guard hasSignedInAccount else { return [] }
        return state.queue.compactMap { entry in
            guard case .deleteTag(let tagID, _) = entry.write,
                  entry.decisionToken != nil || (entry.conflictedDeletion != nil && env.knownHydrationFlag == false) else { return nil }
            let name = state.deletedTagSnapshots[tagID]?.name ?? state.tags[tagID]?.name
            return DeletionConflict(id: entry.decisionToken ?? entry.id, name: name, decided: entry.rebased,
                                    message: deletionMessage(for: entry))
        }
    }

    private func deletionMessage(for entry: Entry) -> String? {
        guard entry.rebased else {
            if case .failed(let message) = status { return message }
            return nil
        }
        if deletionsWaitingForRollout.contains(entry.id), deletionLookupFlag == env.knownHydrationFlag {
            return String(localized: "RYFT will retry when stickers are available again. You can also try deleting this sticker on another device.")
        }
        if !env.connectivity.isOnline { return String(localized: "Deletes when you're back online.") }
        if deletingEntry == entry.id { return String(localized: "Deleting…") }
        if refusedDeletes.contains(entry.id) { return String(localized: "RYFT can't delete this sticker right now. Try again later.") }
        if case .failed(let message) = status { return message }
        return String(localized: "Waiting to sync")
    }

    /// Ignore actions from a prompt superseded by a second revision conflict.
    func resolveDeletion(_ id: UUID, deleteAnyway: Bool) {
        guard hasSignedInAccount, let index = state.queue.firstIndex(where: { ($0.decisionToken ?? $0.id) == id }),
              !state.queue[index].rebased, let tagID = state.queue[index].conflictedDeletion,
              state.queue[index].decisionToken != nil || env.knownHydrationFlag == false else { return }
        if deleteAnyway {
            state.queue[index].decisionToken = id
            state.queue[index].rebased = true
        } else {
            // The erasure ledger survives even a failed document save or an account wipe.
            let entryID = state.queue[index].id
            guard let account = binding?.account else { return }
            do {
                try storeErasures(savedErasures(account).filter { $0.id != entryID }, account: account)
            } catch {
                showFailure(error)
                return
            }
            state.queue.remove(at: index)
            state.deletedTagSnapshots[tagID] = nil
            if !enabled && !state.queue.contains(where: { $0.write.isErasure }) {
                status = .idle
                failureDetails = nil
            }
        }
        staged()
    }

    func restoreRevision(for id: UUID) -> Int? {
        guard tag(id) == nil,
              !state.queue.contains(where: { $0.write.isErasure && $0.write.tagID == id }) else { return nil }
        return tombstoneRevision(id)
    }

    func recentLog(forTag tagID: UUID, within seconds: TimeInterval = 120) -> HydrationLog? {
        let now = now
        return sortedLogs { log, date in
            guard let date else { return false }
            let age = now.timeIntervalSince(date)
            return log.tagId == tagID && age >= 0 && age <= seconds
        }.first
    }

    var todayLogs: [HydrationLog] {
        let today = today
        return sortedLogs { log, _ in log.localDate == today }
    }

    var unresolvedDrinks: [HydrationLog] {
        guard hasCurrentAccount else { return [] }
        return state.queue.compactMap { entry in
            guard entry.unresolved == true, case .createLog(let input) = entry.write else { return nil }
            return input.localLog
        }
    }

    func resendUnresolvedDrink(_ id: UUID) {
        guard !env.waterWritesPaused, prepareAccount(), let index = unresolvedCreate(id) else { return }
        state.queue[index].unresolved = nil
        state.queue[index].attempted = false
        staged()
    }

    func discardUnresolvedDrink(_ id: UUID) {
        guard prepareAccount(), unresolvedCreate(id) != nil else { return }
        state.stageHealthChange(.delete, for: id)
        state.queue.removeAll { $0.write.logID == id && !$0.write.isErasure }
        staged()
    }

    var todayRyftMl: Int {
        todayLogs.reduce(0) { total, log in
            total + HydrationGuide.effectiveMl(volumeMl: log.volumeMl ?? 0, drinkType: log.drinkType ?? "")
        }
    }

    var todayHealthMl: Int { hasSignedInAccount && enabled ? externalWater.waterMl(on: today) : 0 }
    var todayTotalMl: Int { todayRyftMl + todayHealthMl }

    var mirroredHealthSampleIDs: Set<UUID> {
        guard hasSignedInAccount else { return [] }
        return Set(state.logs.values.compactMap(\.healthkitSampleUuid))
    }

    func refreshExternalWater() async {
        guard prepareAccount(), hasSignedInAccount, enabled, !Task.isCancelled else { return }
        await externalWater.refreshExternalWater(for: today)
    }

    func goal(for date: String) -> Goal {
        guard hasCurrentAccount else { return .local(HydrationGuide.goal(bodyMassKg: nil, sweatMl: 0)) }
        if env.connectivity.isOnline, let read = state.days[date] {
            let age = now.timeIntervalSince(read.readAt)
            if age >= 0, age < 15 * 60 { return .served(read.day.goal) }
        }
        let weight = storedWeightKg() ?? state.lastGoal?.bodyMassKg
        return .local(HydrationGuide.goal(bodyMassKg: weight, sweatMl: state.sweatMl(on: date)))
    }

    func goal(for date: Date) -> Goal { goal(for: DayFormat.string(from: date)) }

    @discardableResult
    func logDrink(tag: HydrationTag?, volumeMl: Int, drinkType: String, caffeineMg: Double?,
                  source: HydrationLogSource) -> DrinkStaging {
        let id = UUID()
        guard !env.waterWritesPaused, prepareAccount() else { return DrinkStaging(id: id, durable: false) }
        let zone = TimeZone.current
        let now = now
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.calendar = Calendar(identifier: .gregorian)
        format.timeZone = zone
        // RFC 3339 with the device's offset, as API.md's example (`2026-12-07T10:15:00+01:00`).
        format.dateFormat = "yyyy-MM-dd'T'HH:mm:ssxxx"
        let input = HydrationLogInput(clientLogId: id, tagId: tag?.tagId, volumeMl: volumeMl, drinkType: drinkType,
                                      caffeineMg: caffeineMg, loggedAt: format.string(from: now),
                                      timezone: zone.identifier, source: source)
        stageHealthSave(for: input.localLog, volumeMl: volumeMl, caffeineMg: caffeineMg, replacing: false)
        let durable = enqueue(.createLog(input)).durable
        return DrinkStaging(id: id, durable: durable)
    }

    var waterDrafts: [HydrationLogInput] {
        guard hasSignedInAccount, !env.consentWithdrawn else { return [] }
        return (state.waterDrafts ?? []).filter {
            state.logs[$0.clientLogId] == nil && !state.confirmedLogDeletes.contains($0.clientLogId)
        }
    }

    /// The only path from a draft to the send queue is an explicit action on that exact draft.
    func resolveWaterDraft(_ id: UUID, save: Bool) {
        guard let input = waterDrafts.first(where: { $0.clientLogId == id }),
              !env.auth.isDeletingAccount, !env.auth.isLeaving else { return }
        let previous = state
        if save {
            guard canLogFromDiary, enabled, !env.waterWritesPaused, let grant = env.confirmedConsent(),
                  !state.queue.contains(where: { $0.write.logID == id }) else { return }
            stageHealthSave(for: input.localLog, volumeMl: input.volumeMl, caffeineMg: input.caffeineMg, replacing: false)
            state.queue.append(Entry(queuedAt: now, write: .createLog(input), grant: grant))
        }
        state.waterDrafts?.removeAll { $0.clientLogId == id }
        guard !staged() else { return }
        // A failed save can leave the new queue or removal pending in the shared SwiftData
        // context. Restore just this account's document before any other tab can save it.
        state = previous
        if let account = binding?.account, let data = WireCoding.encode(previous) {
            env.accountDocuments?.saveDocumentData(data, key: Self.stateKey(account), at: now)
        }
    }

    func retryDrinkSave(_ id: UUID) -> Bool {
        guard prepareAccount(), state.visibleLogs[id] != nil else { return false }
        return staged()
    }

    func canAdjustToHalf(_ logID: UUID, serving: Serving) -> Bool {
        guard !env.waterWritesPaused, hasCurrentAccount, let volume = state.visibleLogs[logID]?.volumeMl else { return false }
        return volume > Self.halfPortion(volumeMl: serving.volumeMl, caffeineMg: serving.caffeineMg).volumeMl
    }

    func adjustToHalf(_ logID: UUID, serving: Serving) {
        guard prepareAccount(), canAdjustToHalf(logID, serving: serving), let log = state.visibleLogs[logID] else { return }
        let half = Self.halfPortion(volumeMl: serving.volumeMl, caffeineMg: serving.caffeineMg)
        stageHealthSave(for: log, volumeMl: half.volumeMl, caffeineMg: half.caffeineMg, replacing: true)
        if let index = unattemptedCreate(logID), case .createLog(let input) = state.queue[index].write {
            state.queue[index].write = .createLog(input.withPortion(volumeMl: half.volumeMl, caffeineMg: half.caffeineMg))
            staged()
        } else {
            var patch = HydrationLogPatch(revision: log.revision, volumeMl: half.volumeMl)
            if let caffeine = half.caffeineMg { patch.caffeineMg = .some(caffeine) }
            enqueue(.patchLog(logID, patch))
        }
    }

    static func halfPortion(volumeMl: Int, caffeineMg: Double?) -> (volumeMl: Int, caffeineMg: Double?) {
        (max(1, Int((Double(volumeMl) / 2).rounded(Rounding.rule))),
         caffeineMg.map { ($0 / 2).rounded(Rounding.rule) })
    }

    @discardableResult
    func undo(_ logID: UUID) -> Bool {
        guard prepareAccount(), state.visibleLogs[logID] != nil else { return false }
        state.stageHealthChange(.delete, for: logID)
        if let index = unattemptedCreate(logID) {
            state.queue.remove(at: index)
            return staged()
        } else {
            return enqueue(.deleteLog(logID)).durable
        }
    }

    private func stageHealthSave(for log: HydrationLog, volumeMl: Int, caffeineMg: Double?, replacing: Bool) {
        guard let authorization = healthSink.healthSaveAuthorization() else {
            if replacing { state.stageHealthChange(.delete, for: log.clientLogId) }
            return
        }
        guard let date = log.loggedAt.flatMap(DateParsing.rfc3339) else { return }
        let drink = HydrationHealthChange.Drink(revision: log.revision, volumeMl: volumeMl, caffeineMg: caffeineMg,
                                                date: date, replacing: replacing, authorization: authorization)
        state.stageHealthChange(.save(drink), for: log.clientLogId)
    }

    var healthChanges: [HydrationHealthChange] { hasSignedInAccount ? durableState.healthChanges ?? [] : [] }
    var hasLoadedHealthMirror: Bool { hasSignedInAccount && durableState.hasLoadedMirror == true }

    func healthChangeCompleted(_ change: HydrationHealthChange) {
        guard hasSignedInAccount, !needsSave, state.healthChanges?.contains(change) == true else { return }
        try? commitState { $0.healthChanges?.removeAll { $0.id == change.id } }
    }

    func healthLog(for id: UUID) -> HydrationLog? {
        hasSignedInAccount ? durableState.visibleLogs[id] : nil
    }

    func healthSampleChanged(logID: UUID, sampleID: UUID?) {
        guard hasSignedInAccount, let grant = env.confirmedConsent(),
              env.hydrationWriteHold(.data) != .gate(.consentRequired),
              let log = state.logs[logID], log.deletedAt == nil, !state.confirmedLogDeletes.contains(logID),
              !state.queue.contains(where: { $0.write.logID == logID && $0.write.isErasure }) else { return }
        let patches = state.queue.indices.reversed().compactMap { index -> (index: Int, patch: HydrationLogPatch)? in
            guard case .patchLog(let id, let patch) = state.queue[index].write, id == logID else { return nil }
            return (index, patch)
        }
        let pendingSampleID = patches.lazy.compactMap { $0.patch.healthkitSampleUuid }.first
        guard (pendingSampleID ?? log.healthkitSampleUuid) != sampleID else { return }
        if let last = patches.first, !state.queue[last.index].attempted, state.queue[last.index].conflict == nil,
           state.queue[last.index].grant == nil || state.queue[last.index].grant == grant {
            var patch = last.patch
            patch.healthkitSampleUuid = .some(sampleID)
            state.queue[last.index].write = .patchLog(logID, patch)
            staged()
        } else {
            enqueue(.patchLog(logID, HydrationLogPatch(revision: log.revision, healthkitSampleUuid: .some(sampleID))))
        }
    }

    private func patchLocalHealthSample(for logID: UUID) {
        guard let id = healthSink.waterSampleID(for: logID) else { return }
        healthSampleChanged(logID: logID, sampleID: id)
    }

    @discardableResult
    func setUpTag(_ id: UUID, input: HydrationTagInput, source: AnalyticsHydrationSource? = nil) -> UUID? {
        guard !env.waterWritesPaused, prepareAccount() else { return nil }
        problem = nil
        return enqueue(.putTag(id, input.atRevision(0)), setupSource: source).id
    }

    @discardableResult
    func updateTag(_ id: UUID, input: HydrationTagInput) -> UUID? {
        guard !env.waterWritesPaused, prepareAccount(), tag(id) != nil else { return nil }
        problem = nil
        return enqueue(.putTag(id, input)).id
    }

    func deleteTag(_ id: UUID, revision: Int? = nil) {
        guard prepareAccount(), let live = tag(id) else { return }
        problem = nil
        state.deletedTagSnapshots[id] = live
        enqueue(.deleteTag(id, revision: revision ?? live.revision))
    }

    @discardableResult
    func restoreTag(_ id: UUID, input: HydrationTagInput, source: AnalyticsHydrationSource? = nil) -> UUID? {
        guard !env.waterWritesPaused, prepareAccount(), let revision = restoreRevision(for: id) else { return nil }
        problem = nil
        return enqueue(.restoreTag(id, input.revision == 0 ? input.atRevision(revision) : input), setupSource: source).id
    }

    func confirmedTag(for entryID: UUID) -> HydrationTag? {
        guard hasCurrentAccount, problem == nil, !hasUnsavedWrites else { return nil }
        return confirmedTagWrites[entryID]
    }

    func isTrackingTagWrite(_ entryID: UUID) -> Bool {
        hasCurrentAccount && (confirmedTagWrites[entryID] != nil || state.queue.contains { $0.id == entryID })
    }

    func consentClosed() {
        healthSink.consentClosed()
        guard prepareAccount(), state.waterDrafts?.isEmpty == false || state.queue.contains(where: { !$0.write.isErasure }) else { return }
        rememberRefusal(state.queue, withdraw: true)
        state.waterDrafts = nil
        dropDataWrites()
        staged()
    }

    private func dropDataWrites() {
        rejectionRevision += 1
        state.queue.removeAll { !$0.write.isErasure }
    }

    private func dropObsoleteGrants(comparedTo grant: Consent?) throws {
        let count = state.queue.count
        state.queue.removeAll { !$0.write.isErasure && $0.grant.map { $0 != grant } == true }
        if state.queue.count != count {
            rejectionRevision += 1
            try persist()
        }
    }

    func accountChanged() {
        generation += 1
        syncTask?.cancel()
        syncTask = nil
        syncAgain = false
        for task in dailyTasks.values { task.cancel() }
        dailyTasks = [:]
        clearRetry()
        missingTargetBackoff = 30
        status = .idle
        serviceAvailable = nil
        problem = nil
        failureDetails = nil
        refusedDeletes = []
        deletionsWaitingForRollout = []
        deletingEntry = nil
        confirmedTagWrites = [:]
        needsSave = false
        restoreAccount()
    }

    private var hasActiveAccount: Bool {
        env.isDemo || (env.auth.accountID != nil && env.auth.isSignedIn && !env.auth.isLeaving)
    }

    private var hasCurrentAccount: Bool { binding?.isCurrent(in: env) == true && hasActiveAccount }

    private var hasSignedInAccount: Bool { hasCurrentAccount && !env.isDemo && binding?.account != nil }

    private var owner: Owner? {
        guard hasSignedInAccount, let binding else { return nil }
        return Owner(binding: binding, generation: generation)
    }

    private func owns(_ owner: Owner) -> Bool { owner == self.owner && !Task.isCancelled }

    @discardableResult
    private func prepareAccount() -> Bool {
        if binding?.isCurrent(in: env) != true { accountChanged() }
        return hasCurrentAccount
    }

    private func restoreAccount() {
        let binding = AccountBinding(env)
        self.binding = binding
        if binding.demo {
            state = MockData.hydration(at: now)
        } else if let account = binding.account, !env.auth.isLeaving {
            state = env.accountDocuments?.document(HydrationStoreState.self, key: Self.stateKey(account)) ?? .init()
            // The defaults are authoritative for which erasures are still owed. Keep their place in the document's
            // queue, and recover defaults-only erasures after a crash or a sign-out wipe.
            let erasures = savedErasures(account)
            let ids = Set(erasures.map(\.id))
            state.queue.removeAll { $0.write.isErasure && !ids.contains($0.id) }
            let present = Set(state.queue.map(\.id))
            state.queue += erasures.filter { !present.contains($0.id) }
            restoreRefusal(account)
        } else {
            state = .init()
        }
        durableState = state
        holdDeletionConflictsAfterRollback()
    }

    func holdDeletionConflictsAfterRollback() {
        guard hasSignedInAccount, env.knownHydrationFlag == false else { return }
        let pending = state.queue.indices.filter { state.queue[$0].conflictedDeletion != nil && state.queue[$0].decisionToken == nil }
        guard !pending.isEmpty else { return }
        for index in pending { state.queue[index].decisionToken = state.queue[index].id }
        do { try persist() } catch { showFailure(error) }
    }

    private func sortedLogs(where includes: (HydrationLog, Date?) -> Bool) -> [HydrationLog] {
        guard hasCurrentAccount else { return [] }
        return state.visibleLogs.values.compactMap { log -> (HydrationLog, Date)? in
            let loggedAt = log.loggedAt.flatMap(DateParsing.rfc3339)
            guard includes(log, loggedAt) else { return nil }
            return (log, loggedAt ?? .distantPast)
        }.sorted { first, second in
            first.1 == second.1 ? first.0.clientLogId.uuidString < second.0.clientLogId.uuidString : first.1 > second.1
        }.map(\.0)
    }

    private func unattemptedCreate(_ id: UUID) -> Int? {
        state.queue.firstIndex { entry in
            guard !entry.attempted, case .createLog(let input) = entry.write else { return false }
            return input.clientLogId == id
        }
    }

    private func unresolvedCreate(_ id: UUID) -> Int? {
        state.queue.firstIndex { $0.unresolved == true && $0.write.logID == id }
    }

    @discardableResult
    private func enqueue(_ write: HydrationWrite, setupSource: AnalyticsHydrationSource? = nil) -> (id: UUID, durable: Bool) {
        let setup = setupSource.flatMap { source in
            env.analytics.deferredPeriod(for: .hydrationAction(.tagSetUp, source: source)).map {
                HydrationStoreState.SetupAnalytics(source: source, period: $0)
            }
        }
        let entry = Entry(queuedAt: now, write: write, grant: write.isErasure || env.isDemo ? nil : env.confirmedConsent(),
                          setupAnalytics: setup)
        state.queue.append(entry)
        return (entry.id, staged())
    }

    @discardableResult
    private func staged() -> Bool {
        do {
            try persist()
        } catch {
            showFailure(error)
            return false
        }
        if syncTask != nil {
            syncAgain = true
        } else {
            _ = startSync()
        }
        return true
    }

    // A failed document save leaves the pre-refusal grant and queue on disk. Keep only
    // opaque queue IDs here. An explicit retry uses a new queue ID for the same drink.
    private struct Refusal: Codable {
        var ids: Set<UUID> = []
        var withdrawn = false
    }

    private func rememberRefusal(_ entries: [Entry], withdraw: Bool = false) {
        guard let account = binding?.account else { return }
        let key = Self.refusalKey(account)
        var refusal = WireCoding.decode(Refusal.self, env.defaults.data(forKey: key)) ?? Refusal()
        let ids = Set(entries.filter { !$0.write.isErasure }.map(\.id))
        refusal.ids.formUnion(ids)
        refusal.withdrawn = refusal.withdrawn || withdraw
        env.defaults.set(WireCoding.encode(refusal), forKey: key)
        // A failed save falls back to this snapshot for the diary total.
        durableState.queue.removeAll { ids.contains($0.id) }
    }

    private func restoreRefusal(_ account: String) {
        guard let refusal = WireCoding.decode(Refusal.self, env.defaults.data(forKey: Self.refusalKey(account))) else { return }
        let rejected = state.queue.filter { !$0.write.isErasure && refusal.ids.contains($0.id) }
        if refusal.withdrawn || env.consentWithdrawn {
            state.waterDrafts = nil
        } else {
            state.keepWaterDrafts(from: rejected)
        }
        state.queue.removeAll { !$0.write.isErasure && refusal.ids.contains($0.id) }
        needsSave = true
    }

    private func savedErasures(_ account: String) -> [Entry] {
        WireCoding.decode([Entry].self, env.defaults.data(forKey: Self.deletesKey(account))) ?? []
    }

    private func storeErasures(_ entries: [Entry], account: String) throws {
        let key = Self.deletesKey(account)
        if entries.isEmpty {
            env.defaults.removeObject(forKey: key)
        } else {
            guard let data = WireCoding.encode(entries) else { throw StorageFailure() }
            env.defaults.set(data, forKey: key)
        }
    }

    private func persist() throws {
        guard let account = binding?.account, let disk = env.accountDocuments else { return }
        needsSave = true
        let erasures = state.queue.filter { $0.write.isErasure }
        let saved = savedErasures(account)
        let savedIDs = Set(saved.map(\.id))
        let added = erasures.filter { !savedIDs.contains($0.id) }
        // New erasures survive a failed document save. Confirmed erasures leave the defaults only after the
        // document records the answer, so a crash between the two commits can safely replay the DELETE.
        if !added.isEmpty { try storeErasures(saved + added, account: account) }
        guard let data = WireCoding.encode(state) else { throw StorageFailure() }
        disk.saveDocumentData(data, key: Self.stateKey(account), at: now)
        guard disk.save(), !env.isLive || disk.isDurable else { throw StorageFailure() }
        let key = Self.refusalKey(account)
        if env.defaults.data(forKey: key) != nil {
            guard try disk.committedDocumentData(key: Self.stateKey(account)) == data else { throw StorageFailure() }
            env.defaults.removeObject(forKey: key)
        }
        if erasures != saved + added {
            try storeErasures(erasures, account: account)
        }
        needsSave = false
        let oldChanges = Set(durableState.healthChanges?.map(\.id) ?? [])
        // The confirmation consumes the durable entry before analytics can claim it.
        let confirmedSetups = durableState.queue.compactMap { entry in
            confirmedTagWrites[entry.id] != nil ? entry.setupAnalytics : nil
        }
        durableState = state
        for setup in confirmedSetups {
            env.analytics.track(.hydrationAction(.tagSetUp, source: setup.source), deferredFrom: setup.period)
        }
        if state.healthChanges?.contains(where: { !oldChanges.contains($0.id) }) == true {
            healthSink.retryPending()
        }
    }

    private func commitState(_ update: (inout HydrationStoreState) -> Void) throws {
        let previous = state
        update(&state)
        do {
            try persist()
        } catch {
            state = previous
            throw error
        }
    }
}

extension HydrationStore {
    /// Resolves a sticker locally first, then saves any live preset returned by the account's lookup.
    func tagForScan(_ id: UUID) async throws -> HydrationTag? {
        guard scanAvailable, prepareAccount(), !Task.isCancelled else { throw CancellationError() }
        if let local = tag(id) { return local }
        guard !isTombstoned(id), !env.isDemo, env.connectivity.isOnline else { return nil }
        guard let owner, let api else { throw CancellationError() }
        do {
            let fetched = try await request(as: owner, allowed: { self.enabled }) {
                try await api.hydrationTag(id: id)
            }
            guard enabled else { throw CancellationError() }
            try commitState { $0.upsert(fetched) }
        } catch {
            guard owns(owner), enabled else { throw CancellationError() }
            if (error as? APIError)?.status != 404 {
                if !error.isCancellation { showFailure(error) }
                throw error
            }
        }
        // The feed or a queued edit may have changed the visible tag during the lookup.
        return tag(id)
    }

    /// Joins an in-flight flush. Writes staged during the feed get another pass after a successful read.
    func sync() async {
        guard prepareAccount(), !Task.isCancelled else { return }
        await startSync()?.value
    }

    func pauseForFlag() {
        holdDeletionConflictsAfterRollback()
        for task in dailyTasks.values { task.cancel() }
        if state.queue.contains(where: { $0.write.isErasure }) {
            Task { await syncAfterGateChange() }
        } else {
            clearRetry()
            syncTask?.cancel()
        }
    }

    func refreshDeletionLookupFlag() {
        let flag = env.knownHydrationFlag
        guard deletionLookupFlag != flag else { return }
        deletionLookupFlag = flag
        deletionLookupFlagGeneration += 1
        deletionsWaitingForRollout.removeAll()
    }

    func retrySync() async {
        guard prepareAccount(), !Task.isCancelled else { return }
        clearRetry()
        await sync()
    }

    private func clearRetry() {
        retryTask?.cancel()
        retryTask = nil
        retryUntil = nil
    }

    private func scheduleRetry(after seconds: Int, as owner: Owner) {
        retryTask?.cancel()
        let clock = env.clock
        let deadline = clock.uptime() + .seconds(seconds)
        retryUntil = deadline
        retryTask = Task { @MainActor [weak self] in
            do {
                try await clock.sleep(for: deadline - clock.uptime())
            } catch {
                return
            }
            guard let self, self.owns(owner) else { return }
            self.retryTask = nil
            self.retryUntil = nil
            _ = self.startSync()
        }
    }

    private func startSync() -> Task<Void, Never>? {
        holdDeletionConflictsAfterRollback()
        guard enabled || state.queue.contains(where: { $0.write.isErasure }) else { return nil }
        if let syncTask { return syncTask }
        guard let owner, let api, env.connectivity.isOnline,
              retryUntil.map({ env.clock.uptime() >= $0 }) != false else { return nil }
        clearRetry()
        let task = Task { @MainActor in
            defer { if self.owner == owner { syncTask = nil } }
            repeat {
                syncAgain = false
                guard await syncPass(as: owner, api: api) else { break }
            } while owns(owner) && syncAgain
        }
        syncTask = task
        return task
    }

    func syncAfterGateChange() async {
        let binding = AccountBinding(env)
        if let syncTask { await syncTask.value }
        guard binding.isCurrent(in: env) else { return }
        await sync()
    }

    /// The Nutrition tab's appearance refreshes both the mirror and today's guide value.
    func refresh() async {
        guard prepareAccount(), let owner else { return }
        await sync()
        guard owns(owner) else { return }
        await refreshDaily()
    }

    func refreshDaily() async {
        guard prepareAccount(), let api, let owner, enabled, env.connectivity.isOnline, !Task.isCancelled else { return }
        let date = today
        if let task = dailyTasks[date] {
            await task.value
            return
        }
        let task = Task { @MainActor in
            defer { if self.owner == owner { dailyTasks[date] = nil } }
            do {
                let daily = try await request(as: owner, allowed: { self.enabled }) {
                    try await api.hydrationDaily(date: date)
                }
                guard daily.localDate == date else { return }
                let readAt = now
                try commitState { $0.record(daily, at: readAt) }
            } catch {
                // A failed daily read leaves the last successful guide and its inputs available.
                guard owns(owner), error is StorageFailure else { return }
                showFailure(error)
            }
        }
        dailyTasks[date] = task
        await task.value
    }

    private func syncPass(as owner: Owner, api: any HydrationAPI) async -> Bool {
        guard owns(owner), env.connectivity.isOnline else { return false }
        let startedAt = now
        let apiStatus = (api as? APIClient)?.statusSink()
        status = .sending
        failureDetails = nil
        var rejected: Error?
        var probeFailure: Error?
        var feedIsCurrent = false
        var checkedGrant = false
        var canSendData = true
        var deferredErasures: Set<UUID> = []
        do {
            if needsSave { try persist() }
            if env.consent.purposeNeedsRefresh(water: true), state.queue.contains(where: { !$0.write.isErasure }) {
                try? await env.consent.refreshPurposes()
                guard owns(owner) else { return false }
            }
            if enabled && !dataRouteAvailable {
                do {
                    _ = try await pullChanges(as: owner, api: api)
                    feedIsCurrent = true
                } catch {
                    guard owns(owner) else { return false }
                    if error is StorageFailure { throw error }
                    // A feed failure holds data writes for this pass. Erasures can still proceed independently.
                    probeFailure = error
                    canSendData = false
                }
            }
            if canSendData, enabled, heldBy(.data) == .policyUnknown, state.queue.contains(where: { !$0.write.isErasure }) {
                try? await env.consent.revalidate()
            }
            while owns(owner), env.connectivity.isOnline {
                guard let index = nextWriteIndex(canSendData: canSendData, canReadFeed: probeFailure == nil,
                                                 deferredErasures: deferredErasures) else { break }
                var entry = state.queue[index]
                if entry.decisionToken != nil, entry.rebased { deletingEntry = entry.id }
                defer { if deletingEntry == entry.id { deletingEntry = nil } }
                if let tagID = entry.conflictedDeletion, entry.decisionToken != nil {
                    do {
                        try await refreshDeletionRevision(entry: entry, tagID: tagID, as: owner, api: api)
                    } catch {
                        if error.isCancellation || Task.isCancelled { throw CancellationError() }
                        guard owns(owner) else { return false }
                        guard state.queue.contains(where: { $0.id == entry.id }) else { continue }
                        if (error as? APIError)?.status == 403 { refusedDeletes.insert(entry.id) }
                        if error is StorageFailure { throw error }
                        deferredErasures.insert(entry.id)
                        rejected = error
                        if let seconds = (error as? APIError)?.retryAfter, seconds > 0 { throw error }
                    }
                    continue
                }
                if let conflict = entry.conflict {
                    try await resolve(conflict, entry: entry, as: owner, api: api)
                    feedIsCurrent = true
                    continue
                }
                if !entry.write.isErasure {
                    if !checkedGrant {
                        checkedGrant = true
                        do {
                            canSendData = try await refreshConsent(startedAt)
                        } catch {
                            rejected = error
                            canSendData = false
                        }
                        guard owns(owner) else { return false }
                        if enabled && canSendData { try dropObsoleteGrants(comparedTo: env.confirmedConsent()) }
                        // The read can change both the gate and which writes are still queued.
                        continue
                    }
                    let grant = env.confirmedConsent()
                    if let bound = entry.grant, bound != grant {
                        try dropObsoleteGrants(comparedTo: grant)
                        continue
                    }
                    if entry.grant == nil, let grant {
                        try commitState { $0.queue[index].grant = grant }
                        entry.grant = grant
                    }
                    if entry.attempted, case .createLog(let input) = entry.write {
                        if !feedIsCurrent {
                            let available = try await pullChanges(as: owner, api: api)
                            guard owns(owner) else { return false }
                            feedIsCurrent = true
                            guard available else { continue }
                        }
                        guard let current = state.queue.first(where: { $0.id == entry.id }),
                              current.attempted, current.unresolved != true else { continue }
                        let id = input.clientLogId
                        if state.logs[id] != nil || state.confirmedLogDeletes.contains(id) {
                            try remove(entry)
                            continue
                        }
                    }
                }
                let requestEpoch = apiStatus?.epoch
                do {
                    feedIsCurrent = false
                    try await send(entry, as: owner, api: api)
                } catch {
                    guard owns(owner) else { return false }
                    if error is StorageFailure { throw error }
                    let entryIsQueued = state.queue.contains { $0.id == entry.id }
                    let response = error as? APIError
                    if entryIsQueued, entry.decisionToken != nil, entry.rebased, response?.status == 403 {
                        refusedDeletes.insert(entry.id)
                    }
                    if response?.gate == .consentRequired, entryIsQueued || !entry.write.isErasure {
                        guard requestEpoch == apiStatus?.epoch else { throw CancellationError() }
                        let rejectedGrant = entry.grant
                        let hasReplacement = !entry.write.isErasure
                            && env.confirmedConsent().map { $0 != rejectedGrant } == true
                        if !hasReplacement {
                            env.consent.refused(.consentRequired, at: now)
                            if !entry.write.isErasure, let apiStatus, let requestEpoch {
                                apiStatus.observe([.consentRequired], enforced: true, epoch: requestEpoch)
                            }
                        }
                        if !entry.write.isErasure {
                            let refused = state.queue.filter { !$0.write.isErasure && ($0.grant == rejectedGrant || $0.grant == nil) }
                            if !refused.isEmpty {
                                rememberRefusal(refused, withdraw: env.consentWithdrawn)
                                if !env.consentWithdrawn { state.keepWaterDrafts(from: refused) }
                                let ids = Set(refused.map(\.id))
                                state.queue.removeAll { ids.contains($0.id) }
                                rejectionRevision += 1
                                try persist()
                            }
                        }
                        if hasReplacement { continue }
                        status = .waitingForConsent
                        failureDetails = error.diagnosticDetails
                        return false
                    }
                    // Consent withdrawal can remove an in-flight write while its answer is on the way.
                    guard entryIsQueued else { continue }
                    if error.isCancellation, !entry.write.isErasure,
                       !dataRouteAvailable || heldBy(.data) != nil || entry.grant != env.confirmedConsent() { continue }
                    guard let response, let code = response.status else { throw error }
                    if case .deleteTag(let id, let revision) = entry.write, response.code == .hydrationTagDeleted {
                        try confirmTagErasure(entry, id: id, revision: revision)
                        continue
                    }
                    if entry.write.isErasure, code == 404 || code == 403 {
                        if let seconds = response.retryAfter, seconds > 0 { throw error }
                        // The server returns 204 even for an unknown ID. Keep the erasure owed and try the others.
                        deferredErasures.insert(entry.id)
                        rejected = error
                        continue
                    }
                    if code == 404, response.code == nil {
                        if env.consent.purposes != nil, case .createLog(let input) = entry.write,
                           input.source != .nfc, input.drinkType == "water", !env.consentWithdrawn {
                            rememberRefusal(state.queue.filter { $0.write.logID == input.clientLogId })
                            state.keepWaterDrafts(from: [entry])
                            state.queue.removeAll { !$0.write.isErasure && $0.write.logID == input.clientLogId }
                            rejectionRevision += 1
                            try persist()
                            canSendData = false
                            continue
                        }
                        guard entry.write.canHaveMissingTarget else {
                            serviceAvailable = false
                            continue
                        }
                        let available = try await pullChanges(as: owner, api: api)
                        guard owns(owner) else { return false }
                        feedIsCurrent = true
                        guard available else { continue }
                        guard state.queue.contains(where: { $0.id == entry.id }) else { continue }
                        if state.hasLiveTarget(for: entry.write) {
                            scheduleRetry(after: max(missingTargetBackoff, response.retryAfter ?? 0), as: owner)
                            missingTargetBackoff = min(missingTargetBackoff * 2, 15 * 60)
                            showFailure(error)
                            return false
                        }
                        recordRejection(.conflictResolved)
                        try remove(entry)
                        continue
                    }
                    if code == 409, let conflict = response.code, try recordConflict(conflict, for: entry) { continue }
                    guard Self.isDefinitive(response) else { throw error }
                    if case .deleteTag = entry.write {
                        deferredErasures.insert(entry.id)
                        rejected = error
                        continue
                    }
                    rejectionRevision += 1
                    try remove(entry)
                    rejected = error
                }
            }
            if let probeFailure { throw probeFailure }
            guard owns(owner), env.connectivity.isOnline else { return false }
            syncAgain = false
            if enabled && !feedIsCurrent && serviceAvailable != false {
                _ = try await pullChanges(as: owner, api: api)
            }
            guard owns(owner) else { return false }
            missingTargetBackoff = 30
            if let rejected {
                if let seconds = (rejected as? APIError)?.retryAfter, seconds > 0 { throw rejected }
                showFailure(rejected)
            } else {
                status = enabled && heldBy(.data) != nil && state.queue.contains { !$0.write.isErasure }
                    ? .waitingForConsent : .idle
            }
            return true
        } catch {
            guard self.owner == owner else { return false }
            if error.isCancellation || Task.isCancelled {
                status = .idle
            } else {
                if let seconds = (error as? APIError)?.retryAfter, seconds > 0 {
                    scheduleRetry(after: seconds, as: owner)
                }
                showFailure(error)
            }
            return false
        }
    }

    private func heldBy(_ write: UploadWrite) -> UploadGate? {
        env.hydrationWriteHold(write)
    }

    private func nextWriteIndex(canSendData: Bool, canReadFeed: Bool, deferredErasures: Set<UUID>) -> Int? {
        refreshDeletionLookupFlag()
        let dataAllowed = enabled && canSendData && dataRouteAvailable && heldBy(.data) == nil
        let erasuresAllowed = heldBy(.erasure) == nil
        let unresolvedIDs = Set(state.queue.compactMap { $0.unresolved == true ? $0.write.logID : nil })
        let deletingTags = Set(state.queue.compactMap { entry -> UUID? in
            guard case .deleteTag(let id, _) = entry.write, entry.decisionToken != nil else { return nil }
            return id
        })
        return state.queue.firstIndex { entry in
            if deferredErasures.contains(entry.id) || deletionsWaitingForRollout.contains(entry.id) { return false }
            if entry.conflictedDeletion != nil, entry.decisionToken != nil { return entry.rebased && erasuresAllowed }
            if !entry.write.isErasure, let id = entry.write.tagID, deletingTags.contains(id) { return false }
            if entry.conflict != nil { return enabled && canReadFeed && dataRouteAvailable }
            if entry.write.isErasure { return erasuresAllowed }
            return dataAllowed && entry.write.logID.map { !unresolvedIDs.contains($0) } != false
        }
    }

    private func request<Value>(as owner: Owner, allowed: @escaping @MainActor @Sendable () -> Bool,
                                _ send: () async throws -> Value) async throws -> Value {
        guard owns(owner), env.connectivity.isOnline, allowed() else { throw CancellationError() }
        let value = try await env.auth.withBoundAccount(owner.binding) {
            try await APIClient.$hydrationRequestAllowed.withValue({
                self.owns(owner) && self.env.connectivity.isOnline && allowed()
            }) {
                try await APIClient.$singleAttempt.withValue(true) { try await send() }
            }
        }
        guard owns(owner) else { throw CancellationError() }
        return value
    }

    private func send(_ entry: Entry, as owner: Owner, api: any HydrationAPI) async throws {
        let write: UploadWrite = entry.write.isErasure ? .erasure : .data
        let allowed: @MainActor @Sendable () -> Bool = {
            (write == .erasure || (self.enabled && self.dataRouteAvailable)) && self.heldBy(write) == nil
                && (write == .erasure || entry.grant == self.env.confirmedConsent())
                && self.state.queue.contains { $0.id == entry.id }
        }
        guard allowed(), let index = state.queue.firstIndex(where: { $0.id == entry.id }) else { throw CancellationError() }
        func sendData<Value>(_ send: () async throws -> Value) async throws -> Value {
            try await APIClient.$deferredConsentGate.withValue(true) {
                try await request(as: owner, allowed: allowed, send)
            }
        }
        switch entry.write {
        case .createLog(let input):
            if !entry.attempted { try commitState { $0.queue[index].attempted = true } }
            let log = try await sendData { try await api.createHydrationLog(input) }
            guard state.queue.contains(where: { $0.id == entry.id }) else { return }
            state.upsert(log)
            try remove(entry)
            if state.visibleLogs[log.clientLogId] != nil {
                healthSink.logConfirmed(log)
                patchLocalHealthSample(for: log.clientLogId)
            }
        case .patchLog(let id, let patch):
            if !entry.attempted { try commitState { $0.queue[index].attempted = true } }
            let log = try await sendData { try await api.patchHydrationLog(id: id, patch: patch) }
            guard state.queue.contains(where: { $0.id == entry.id }) else { return }
            state.upsert(log)
            try remove(entry)
        case .putTag(let id, let input):
            let tag = try await sendData { try await api.putHydrationTag(id: id, input: input) }
            try confirmTag(tag, input: input, entry: entry)
        case .restoreTag(let id, let input):
            let tag = try await sendData { try await api.restoreHydrationTag(id: id, input: input) }
            try confirmTag(tag, input: input, entry: entry)
        case .deleteTag(let id, let revision):
            // A gated edit can be ahead of this delete. Use the revision the edit started from.
            let skippedRevision = state.queue[..<index].lazy.compactMap { entry -> Int? in
                switch entry.write {
                case .putTag(let tag, let input), .restoreTag(let tag, let input):
                    return tag == id ? input.revision : nil
                default:
                    return nil
                }
            }.first
            let sendingRevision = entry.rebased ? revision : (skippedRevision.map { max(1, $0) } ?? revision)
            try await request(as: owner, allowed: allowed) { try await api.deleteHydrationTag(id: id, revision: sendingRevision) }
            try confirmTagErasure(entry, id: id, revision: sendingRevision)
        case .deleteLog(let id):
            try await request(as: owner, allowed: allowed) { try await api.deleteHydrationLog(id: id) }
            if state.logs[id]?.deletedAt == nil {
                state.logs[id] = nil
                state.confirmedLogDeletes.insert(id)
            }
            try confirmErasure(entry)
        }
    }

    private func confirmTag(_ tag: HydrationTag, input: HydrationTagInput, entry: Entry) throws {
        guard let index = state.queue.firstIndex(where: { $0.id == entry.id }) else { return }
        let id = tag.tagId
        state.confirmedTagDeletes[id] = nil
        state.upsert(tag)
        var optimistic = input.revision + 1
        var confirmed = tag.revision
        if optimistic != confirmed {
            rebase: for later in state.queue.indices.dropFirst(index + 1) where state.queue[later].write.tagID == id {
                switch state.queue[later].write {
                case .putTag(_, let queued) where queued.revision == optimistic:
                    state.queue[later].write = .putTag(id, queued.atRevision(confirmed))
                case .restoreTag(_, let queued) where queued.revision == optimistic:
                    state.queue[later].write = .restoreTag(id, queued.atRevision(confirmed))
                case .deleteTag(_, let revision) where revision == optimistic:
                    state.queue[later].write = .deleteTag(id, revision: confirmed)
                    break rebase
                default:
                    break rebase
                }
                optimistic += 1
                confirmed += 1
            }
        }
        confirmedTagWrites[entry.id] = tag
        try remove(entry)
    }

    private func confirmTagErasure(_ entry: Entry, id: UUID, revision: Int) throws {
        if state.tags[id]?.deletedAt == nil {
            state.tags[id] = nil
            state.confirmedTagDeletes[id] = revision
        }
        try confirmErasure(entry)
    }

    private func confirmErasure(_ entry: Entry) throws {
        if let index = state.queue.firstIndex(where: { $0.id == entry.id }) {
            // An erasure that overtook a held edit takes that earlier edit too. A later restore is independent.
            let superseded = state.queue[..<index].filter { prior in
                guard !prior.write.isErasure else { return false }
                if let tag = entry.write.tagID { return prior.write.tagID == tag }
                if let log = entry.write.logID { return prior.write.logID == log }
                return false
            }
            let ids = Set(superseded.map(\.id))
            state.queue.removeAll { ids.contains($0.id) }
        }
        try remove(entry)
    }

    private func remove(_ entry: Entry) throws {
        refusedDeletes.remove(entry.id)
        state.queue.removeAll { $0.id == entry.id }
        try persist()
    }

    private static func isDefinitive(_ error: APIError) -> Bool {
        guard let status = error.status, (400..<500).contains(status), ![401, 408, 429].contains(status) else { return false }
        if status == 403 && (error.code == .appAttestRequired || error.code == .inviteRequired) { return false }
        if status == 404 && error.code == nil { return false }
        return true
    }

    private func recordRejection(_ reason: Problem) {
        rejectionRevision += 1
        problem = reason
    }

    private func recordConflict(_ code: APIErrorCode, for entry: Entry) throws -> Bool {
        switch (code, entry.write) {
        case (.hydrationTagLimit, .putTag), (.hydrationTagLimit, .restoreTag):
            recordRejection(.tagLimit)
            try remove(entry)
        case (.hydrationTagDeleted, .putTag),
             (.hydrationConflict, .createLog), (.hydrationConflict, .patchLog),
             (.revisionConflict, .patchLog), (.revisionConflict, .putTag),
             (.revisionConflict, .restoreTag), (.revisionConflict, .deleteTag):
            guard let index = state.queue.firstIndex(where: { $0.id == entry.id }) else { return false }
            if case .deleteTag = entry.write, env.knownHydrationFlag == false || entry.decisionToken != nil {
                refusedDeletes.remove(entry.id)
                state.queue[index].decisionToken = UUID()
                state.queue[index].rebased = false
            }
            state.queue[index].conflict = code
            try persist()
        default:
            return false
        }
        return true
    }

    /// Reconcile just the sticker the user confirmed, without opening the feed or other hydration reads.
    private func refreshDeletionRevision(entry: Entry, tagID: UUID, as owner: Owner, api: any HydrationAPI) async throws {
        let allowed: @MainActor @Sendable () -> Bool = {
            self.heldBy(.erasure) == nil && self.state.queue.contains { $0.id == entry.id && $0.conflictedDeletion == tagID && $0.rebased }
        }
        let flagGeneration = deletionLookupFlagGeneration
        let tag: HydrationTag
        do {
            tag = try await request(as: owner, allowed: allowed) {
                try await APIClient.$hydrationDeletionLookup.withValue(tagID) { try await api.hydrationTag(id: tagID) }
            }
        } catch let error as APIError where error.status == 404 || error.code == .hydrationTagDeleted {
            guard owns(owner), allowed(), case .deleteTag(_, let revision) = entry.write else { throw CancellationError() }
            if error.code == .hydrationTagDeleted {
                try confirmTagErasure(entry, id: tagID, revision: state.tags[tagID]?.revision ?? revision)
                return
            }
            // A disabled route and an absent sticker both answer 404, even while the phone still has the old flag, so
            // the 404 never confirms the erasure.
            refreshDeletionLookupFlag()
            guard deletionLookupFlag == true else {
                deletionsWaitingForRollout.insert(entry.id)
                return
            }
            // After reopening, only a lookup made under the new flag counts.
            guard flagGeneration == deletionLookupFlagGeneration,
                  let index = state.queue.firstIndex(where: { $0.id == entry.id }) else { return }
            // The confirmed DELETE settles it: 204 for a sticker that is gone, `409 revision_conflict` (the decision
            // is asked again) for one that still exists behind a rollback.
            state.queue[index].conflict = nil
            try persist()
            return
        }
        guard allowed(), let index = state.queue.firstIndex(where: { $0.id == entry.id }) else { return }
        guard tag.tagId == tagID else { throw APIError.transport(URLError(.cannotParseResponse)) }
        refusedDeletes.remove(entry.id)
        state.upsert(tag)
        if state.tags[tagID]?.deletedAt != nil {
            try confirmErasure(entry)
        } else {
            state.queue[index].write = .deleteTag(tagID, revision: state.tags[tagID]?.revision ?? tag.revision)
            state.queue[index].conflict = nil
            try persist()
        }
    }

    private func resolve(_ conflict: APIErrorCode, entry: Entry, as owner: Owner, api: any HydrationAPI) async throws {
        let available = try await pullChanges(as: owner, api: api)
        guard available, owns(owner), let index = state.queue.firstIndex(where: { $0.id == entry.id }) else { return }
        if state.queue[index].conflictedDeletion != nil, !enabled || state.queue[index].decisionToken != nil {
            holdDeletionConflictsAfterRollback()
            return
        }
        if conflict == .revisionConflict, case .patchLog(let id, let patch) = entry.write, !entry.rebased,
           let log = state.logs[id], log.deletedAt == nil, !state.confirmedLogDeletes.contains(id) {
            state.queue[index].write = .patchLog(id, HydrationLogPatch(revision: log.revision, volumeMl: patch.volumeMl,
                                                                      caffeineMg: patch.caffeineMg,
                                                                      healthkitSampleUuid: patch.healthkitSampleUuid))
            state.queue[index].rebased = true
            state.queue[index].conflict = nil
            try persist()
        } else {
            if conflict == .hydrationTagDeleted, let id = entry.write.tagID {
                recordRejection(.tagDeleted(id))
            } else {
                recordRejection(.conflictResolved)
            }
            try remove(entry)
        }
    }

    private func pullChanges(as owner: Owner, api: any HydrationAPI) async throws -> Bool {
        var reset = false
        while true {
            let since = state.cursor
            do {
                let page = try await request(as: owner, allowed: { self.enabled }) {
                    try await api.hydrationChanges(since: since, limit: 200)
                }
                let pendingCreates = Set(state.queue.compactMap { entry -> UUID? in
                    if case .createLog(let input) = entry.write { return input.clientLogId }
                    return nil
                })
                var next = state
                next.apply(page)
                for log in page.logs where log.deletedAt != nil && next.logs[log.clientLogId] == log {
                    next.stageHealthChange(.delete, for: log.clientLogId)
                }
                try commitState { $0 = next }
                for log in page.logs where log.deletedAt == nil && state.logs[log.clientLogId] == log {
                    if pendingCreates.contains(log.clientLogId) || log.healthkitSampleUuid == nil {
                        patchLocalHealthSample(for: log.clientLogId)
                    }
                }
                if !page.hasMore {
                    serviceAvailable = true
                    healthSink.retryPending()
                    return true
                }
            } catch let error as APIError where error.status == 404 && error.code == nil {
                guard owns(owner) else { throw CancellationError() }
                serviceAvailable = false
                return false
            } catch let error as APIError where error.status == 409 && error.code == .hydrationSyncReset && !reset {
                guard owns(owner) else { throw CancellationError() }
                try commitState { $0.resetMirror() }
                reset = true
            }
        }
    }

    private func showFailure(_ error: Error) {
        let message = error is StorageFailure
            ? String(localized: "This couldn't be saved on your iPhone. Free up some storage and try again.")
            : String(localized: "Hydration couldn’t sync. Try again later.")
        status = .failed(message)
        failureDetails = error.diagnosticDetails
    }
}
