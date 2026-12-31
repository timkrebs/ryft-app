import Foundation

enum HydrationWrite: Codable, Equatable, Sendable {
    case putTag(UUID, HydrationTagInput)
    case restoreTag(UUID, HydrationTagInput)
    case deleteTag(UUID, revision: Int)
    case createLog(HydrationLogInput)
    case patchLog(UUID, HydrationLogPatch)
    case deleteLog(UUID)

    var isErasure: Bool {
        switch self {
        case .deleteTag, .deleteLog: return true
        default: return false
        }
    }

    var tagID: UUID? {
        switch self {
        case .putTag(let id, _), .restoreTag(let id, _), .deleteTag(let id, _): return id
        default: return nil
        }
    }

    var logID: UUID? {
        switch self {
        case .createLog(let input): return input.clientLogId
        case .patchLog(let id, _), .deleteLog(let id): return id
        default: return nil
        }
    }

    var canHaveMissingTarget: Bool {
        switch self {
        case .patchLog, .restoreTag: return true
        case .putTag(_, let input): return input.revision > 0
        default: return false
        }
    }
}

struct HydrationHealthChange: Codable, Equatable {
    struct Authorization: Codable, Equatable {
        // The document coder converts keys to snake case and back: `grant_id` returns as `grantId`.
        private enum CodingKeys: String, CodingKey { case grantID = "grantId", writeSession }

        let grantID: String
        let writeSession: UUID?
    }

    struct Drink: Codable, Equatable {
        let revision: Int
        let volumeMl: Int
        let caffeineMg: Double?
        let date: Date
        let replacing: Bool
        let authorization: Authorization

        subscript(kind: HydrationHealthKind) -> Double? {
            kind == .water ? Double(volumeMl) : caffeineMg
        }
    }

    enum Operation: Codable, Equatable {
        case save(Drink)
        case delete
    }

    private enum CodingKeys: String, CodingKey { case id, logID = "logId", operation }

    var id = UUID()
    let logID: UUID
    let operation: Operation
}

struct HydrationStoreState: Codable {
    struct SetupAnalytics: Codable, Equatable, Sendable {
        let source: AnalyticsHydrationSource
        let period: UUID
    }

    struct Entry: Codable, Identifiable, Equatable, Sendable {
        var id = UUID()
        let queuedAt: Date
        var write: HydrationWrite
        var grant: Consent?
        var setupAnalytics: SetupAnalytics?
        var attempted = false
        var unresolved: Bool?
        var rebased = false
        /// A conflict must finish its feed read before the write can be resolved, even after relaunch.
        var conflict: APIErrorCode?

        /// A new conflict after a confirmed retry needs a new decision. Older entries use their queue ID.
        var decisionToken: UUID?

        var conflictedDeletion: UUID? {
            guard conflict == .revisionConflict, case .deleteTag(let tagID, _) = write else { return nil }
            return tagID
        }
    }

    struct GoalInputs: Codable {
        var bodyMassKg: Double?
        let sweatMl: Int
        let localDate: String
    }

    struct DailyRead: Codable {
        let day: HydrationDay
        let readAt: Date
    }

    var tags: [UUID: HydrationTag] = [:]
    var logs: [UUID: HydrationLog] = [:]
    var cursor: String?
    var queue: [Entry] = []
    /// Refused manual entries have no grant and no queue position. Never project them into visibleLogs.
    var waterDrafts: [HydrationLogInput]?

    mutating func keepWaterDrafts(from entries: [Entry]) {
        let visible = visibleLogs
        var known = Set(waterDrafts?.map(\.clientLogId) ?? [])
        for entry in entries {
            guard case .createLog(let input) = entry.write, input.source != .nfc, input.drinkType == "water" else { continue }
            let id = input.clientLogId
            guard visible[id] != nil, logs[id] == nil, !confirmedLogDeletes.contains(id),
                  known.insert(id).inserted else { continue }
            if waterDrafts == nil { waterDrafts = [] }
            waterDrafts?.append(input)
            stageHealthChange(.delete, for: id)
        }
    }

    var deletedTagSnapshots: [UUID: HydrationTag] = [:]
    var lastGoal: GoalInputs?
    var days: [String: DailyRead] = [:]
    /// DELETE has no response body. Mask earlier feed records until the feed supplies the tombstone
    /// (or, for tags, a later live revision). Restore always needs an actual fed tombstone.
    var confirmedTagDeletes: [UUID: Int] = [:]
    var confirmedLogDeletes: Set<UUID> = []
    var healthChanges: [HydrationHealthChange]?
    var hasLoadedMirror: Bool?

    mutating func stageHealthChange(_ operation: HydrationHealthChange.Operation, for id: UUID) {
        var changes = healthChanges ?? []
        changes.removeAll { $0.logID == id }
        changes.append(.init(logID: id, operation: operation))
        healthChanges = changes
    }

    func hasLiveTarget(for write: HydrationWrite) -> Bool {
        switch write {
        case .patchLog(let id, _):
            guard let log = logs[id] else { return false }
            return log.deletedAt == nil && !confirmedLogDeletes.contains(id)
        case .putTag(let id, let input) where input.revision > 0:
            guard let tag = tags[id] else { return false }
            return tag.deletedAt == nil
        default:
            return false
        }
    }

    var visibleTags: [UUID: HydrationTag] {
        var visible = tags.filter { $0.value.deletedAt == nil && confirmedTagDeletes[$0.key] == nil }
        for entry in queue {
            switch entry.write {
            case .putTag(let id, let input), .restoreTag(let id, let input):
                visible[id] = HydrationTag(tagId: id, revision: input.revision + 1, deletedAt: nil,
                                          name: input.name, volumeMl: input.volumeMl, drinkType: input.drinkType,
                                          defaultMode: input.defaultMode, caffeineMg: input.caffeineMg,
                                          createdAt: visible[id]?.createdAt ?? entry.queuedAt, updatedAt: entry.queuedAt)
            case .deleteTag(let id, _):
                visible[id] = nil
            default:
                break
            }
        }
        return visible
    }

    var visibleLogs: [UUID: HydrationLog] {
        var visible = logs.filter { $0.value.deletedAt == nil && !confirmedLogDeletes.contains($0.key) }
        for entry in queue {
            switch entry.write {
            case .createLog(let input):
                if logs[input.clientLogId] == nil, !confirmedLogDeletes.contains(input.clientLogId) {
                    visible[input.clientLogId] = input.localLog
                }
            case .patchLog(let id, let patch):
                visible[id] = visible[id]?.applying(patch)
            case .deleteLog(let id):
                visible[id] = nil
            default:
                break
            }
        }
        return visible
    }

    mutating func apply(_ page: HydrationChanges) {
        for tag in page.tags { upsert(tag) }
        for log in page.logs { upsert(log) }
        let knownLogs = logs
        queue.removeAll { entry in
            entry.unresolved == true && entry.write.logID.map { knownLogs[$0] != nil } == true
        }
        cursor = page.nextCursor
        if !page.hasMore { hasLoadedMirror = true }
    }

    mutating func upsert(_ tag: HydrationTag) {
        guard tag.revision >= (tags[tag.tagId]?.revision ?? 0) else { return }
        if let erasedRevision = confirmedTagDeletes[tag.tagId] {
            guard tag.deletedAt != nil || tag.revision > erasedRevision else { return }
            confirmedTagDeletes[tag.tagId] = nil
        }
        tags[tag.tagId] = tag
    }

    mutating func upsert(_ log: HydrationLog) {
        guard log.revision >= (logs[log.clientLogId]?.revision ?? 0) else { return }
        if confirmedLogDeletes.contains(log.clientLogId) {
            guard log.deletedAt != nil else { return }
            confirmedLogDeletes.remove(log.clientLogId)
        }
        waterDrafts?.removeAll { $0.clientLogId == log.clientLogId }
        logs[log.clientLogId] = log
    }

    mutating func resetMirror() {
        // A full read can outlive this pass. Keep the replay hold even if that read is interrupted.
        let alreadyErased = confirmedLogDeletes
        queue.removeAll { entry in
            entry.attempted && entry.write.logID.map { alreadyErased.contains($0) } == true
        }
        for index in queue.indices where queue[index].attempted && queue[index].conflict == nil {
            if case .createLog = queue[index].write { queue[index].unresolved = true }
        }
        tags = [:]
        logs = [:]
        cursor = nil
        hasLoadedMirror = false
        confirmedTagDeletes = [:]
        confirmedLogDeletes = []
    }

    mutating func record(_ day: HydrationDay, at now: Date) {
        days[day.localDate] = DailyRead(day: day, readAt: now)
        for date in days.keys.sorted().dropLast(7) { days[date] = nil }
        lastGoal = GoalInputs(bodyMassKg: day.goal.bodyMassKg ?? lastGoal?.bodyMassKg,
                              sweatMl: day.goal.sweatMl, localDate: day.localDate)
    }

    func sweatMl(on date: String) -> Int {
        if let read = days[date] { return read.day.goal.sweatMl }
        return lastGoal?.localDate == date ? lastGoal?.sweatMl ?? 0 : 0
    }
}

extension HydrationTagInput {
    func atRevision(_ revision: Int) -> Self {
        Self(revision: revision, name: name, volumeMl: volumeMl, drinkType: drinkType,
             defaultMode: defaultMode, caffeineMg: caffeineMg)
    }
}

extension HydrationLogInput {
    var localLog: HydrationLog {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timezone) ?? .current
        let date = DateParsing.rfc3339(loggedAt)
        return HydrationLog(clientLogId: clientLogId, revision: 1, deletedAt: nil, tagId: tagId,
                            volumeMl: volumeMl, drinkType: drinkType, caffeineMg: caffeineMg,
                            effectiveHydrationMl: HydrationGuide.effectiveMl(volumeMl: volumeMl, drinkType: drinkType),
                            factorVersion: nil, loggedAt: loggedAt, timezone: timezone,
                            localDate: date.map { DayFormat.string(from: $0, calendar: calendar) }, source: source,
                            healthkitSampleUuid: nil, createdAt: date, updatedAt: date)
    }

    func withPortion(volumeMl: Int, caffeineMg: Double?) -> Self {
        Self(clientLogId: clientLogId, tagId: tagId, volumeMl: volumeMl, drinkType: drinkType, caffeineMg: caffeineMg,
             loggedAt: loggedAt, timezone: timezone, source: source)
    }
}

private extension HydrationLog {
    func applying(_ patch: HydrationLogPatch) -> Self {
        let volume = patch.volumeMl ?? volumeMl
        return Self(clientLogId: clientLogId, revision: revision + 1, deletedAt: deletedAt, tagId: tagId,
                    volumeMl: volume, drinkType: drinkType, caffeineMg: patch.caffeineMg ?? caffeineMg,
                    effectiveHydrationMl: volume.map { HydrationGuide.effectiveMl(volumeMl: $0, drinkType: drinkType ?? "") },
                    factorVersion: factorVersion, loggedAt: loggedAt, timezone: timezone, localDate: localDate,
                    source: source, healthkitSampleUuid: patch.healthkitSampleUuid ?? healthkitSampleUuid,
                    createdAt: createdAt, updatedAt: updatedAt)
    }
}
