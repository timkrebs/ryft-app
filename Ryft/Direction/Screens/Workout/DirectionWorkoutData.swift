import SwiftUI

enum DirectionWorkoutField: Hashable {
    case weight, reps
}

struct DirectionWorkoutSet: Identifiable {
    let id: UUID
    let weight: Double?
    let reps: Int?
    let checked: Bool
    let current: Bool
    let focus: DirectionWorkoutField?
    let buffer: String
    let storedValue: String?
    /// What the set recorded, without the suggestion (`weight`/`reps` show last time's or the row above's values in an
    /// empty field). Summaries of done sets read these.
    let loggedWeight: Double?
    let loggedReps: Int?
    let warmup: Bool

    /// `logged`: the recorded values when `weight`/`reps` carry suggestions; nil when they are the recorded values.
    init(id: UUID, weight: Double?, reps: Int?, checked: Bool, current: Bool, focus: DirectionWorkoutField? = nil,
         buffer: String = "", storedValue: String? = nil, logged: (weight: Double?, reps: Int?)? = nil, warmup: Bool = false) {
        self.id = id
        self.weight = weight
        self.reps = reps
        self.checked = checked
        self.current = current
        self.focus = focus
        self.buffer = buffer
        self.storedValue = storedValue
        self.warmup = warmup
        if let logged {
            loggedWeight = logged.weight
            loggedReps = logged.reps
        } else {
            loggedWeight = weight
            loggedReps = reps
        }
    }
}

struct DirectionWorkoutExercise: Identifiable {
    let id: UUID
    let catalogID: UUID
    let title: String
    let position: Int
    let notes: String
    let restSeconds: Int
    let showsWeight: Bool
    let optionalWeight: Bool
    let lastWeight: Double?
    let lastReps: Int?
    let sets: [DirectionWorkoutSet]
    let canReplace: Bool
    let canChangePlan: Bool
    let target: DirectionExerciseTarget?

    init(id: UUID, catalogID: UUID, title: String, position: Int, notes: String, restSeconds: Int, showsWeight: Bool,
         lastWeight: Double?, lastReps: Int?, sets: [DirectionWorkoutSet], canReplace: Bool, canChangePlan: Bool,
         target: DirectionExerciseTarget? = nil, optionalWeight: Bool = false) {
        self.id = id
        self.catalogID = catalogID
        self.title = title
        self.position = position
        self.notes = notes
        self.restSeconds = restSeconds
        self.showsWeight = showsWeight
        self.optionalWeight = optionalWeight
        self.lastWeight = lastWeight
        self.lastReps = lastReps
        self.sets = sets
        self.canReplace = canReplace
        self.canChangePlan = canChangePlan
        self.target = target
    }
}

enum DirectionWorkoutSync: Equatable {
    case saved, pending, offline, failed
}

struct DirectionWorkoutRest {
    let end: Date
    let total: TimeInterval

    // swiftlint:disable:next unneeded_synthesized_initializer
    init(end: Date, total: TimeInterval) {
        self.end = end
        self.total = total
    }

    func remaining(at date: Date) -> TimeInterval { max(0, end.timeIntervalSince(date)) }
}

struct DirectionWorkoutData {
    let title: String
    let exercises: [DirectionWorkoutExercise]
    let currentID: UUID?
    let elapsed: (Date) -> TimeInterval
    let heartRate: Int?
    let volume: Double?
    let checked: Int
    let allDone: Bool
    let finishing: Bool
    let rest: DirectionWorkoutRest?
    let sync: DirectionWorkoutSync
    let undo: String?
    let timed: DirectionWorkoutTimed?
    var finishFailures = 0
    var restsEnded = 0
    var initialOffset: CGFloat = 0
    var initialUndo: UUID?

    var openCount: Int { exercises.reduce(0) { count, row in count + row.sets.filter { !$0.checked }.count } }

    var activeSet: DirectionWorkoutSet? {
        current?.sets.first { $0.current && !$0.checked } ?? current?.sets.first { !$0.checked }
    }

    var nextOpen: DirectionWorkoutExercise? {
        let open = exercises.filter { row in row.sets.contains { !$0.checked && !$0.warmup } }
        return open.first { $0.position > (current?.position ?? 0) } ?? open.first
    }

    func completed(_ id: UUID) -> Bool {
        exercises.contains { row in row.sets.contains { $0.id == id && $0.checked } }
    }

    init(title: String, exercises: [DirectionWorkoutExercise], currentID: UUID?, elapsed: @escaping (Date) -> TimeInterval,
         heartRate: Int?, volume: Double?, checked: Int, allDone: Bool, finishing: Bool, rest: DirectionWorkoutRest?,
         sync: DirectionWorkoutSync, undo: String? = nil, timed: DirectionWorkoutTimed? = nil) {
        self.title = title
        self.exercises = exercises
        self.currentID = currentID
        self.elapsed = elapsed
        self.heartRate = heartRate
        self.volume = volume
        self.checked = checked
        self.allDone = allDone
        self.finishing = finishing
        self.rest = rest
        self.sync = sync
        self.undo = undo
        self.timed = timed
    }

    var current: DirectionWorkoutExercise? { exercises.first { $0.id == currentID } ?? exercises.first }
    var next: DirectionWorkoutExercise? {
        guard let current else { return nil }
        return exercises.dropFirst(current.position).first
    }

    var focus: DirectionWorkoutField? { current?.sets.compactMap(\.focus).first }
    var canFinish: Bool { checked > 0 || timed != nil }
}

struct DirectionWorkoutTimed {
    let paused: Bool
    let distance: String?
    let pace: String?
    let energy: Int?
    let steps: Int?
    let zone: Int?
    let zoneMinutes: Int?
    let heartRateSeries: [Double]

    init(paused: Bool, distance: String? = nil, pace: String? = nil, energy: Int? = nil, steps: Int? = nil,
         zone: Int? = nil, zoneMinutes: Int? = nil, heartRateSeries: [Double] = []) {
        self.paused = paused
        self.distance = distance
        self.pace = pace
        self.energy = energy
        self.steps = steps
        self.zone = zone
        self.zoneMinutes = zoneMinutes
        self.heartRateSeries = heartRateSeries
    }
}

struct DirectionWorkoutActions {
    func showNeighbour(_ step: Int, in data: DirectionWorkoutData) {
        guard let current = data.current else { return }
        let index = current.position - 1 + step
        guard data.exercises.indices.contains(index) else { return }
        show(data.exercises[index].id)
    }

    var minimise: () -> Void = {}
    var remember: (CGFloat, UUID?) -> Void = { _, _ in }
    var undoSet: (UUID) -> Void = { _ in }
    var show: (UUID) -> Void = { _ in }
    var check: (UUID) -> Void = { _ in }
    var addSet: (UUID) -> Void = { _ in }
    var deleteSet: (UUID) -> Void = { _ in }
    var edit: (UUID, DirectionWorkoutField) -> Void = { _, _ in }
    var type: (String) -> Void = { _ in }
    var backspace: () -> Void = {}
    var step: (Double) -> Void = { _ in }
    var setWeight: (Double) -> Void = { _ in }
    var nextField: () -> Void = {}
    var closeKeypad: () -> Void = {}
    var picker: () -> Void = {}
    var add: ([UUID]) -> Int = { _ in 0 }
    var replace: (UUID, UUID, Bool) -> Void = { _, _, _ in }
    var create: (String, DirectionWorkoutCustomKind, String) async -> Bool = { _, _, _ in false }
    var remove: (UUID) -> Void = { _ in }
    var move: (IndexSet, Int) -> Void = { _, _ in }
    var notes: (UUID, String) -> Void = { _, _ in }
    var setRest: (UUID, Int) -> Void = { _, _ in }
    var startRest: () -> Void = {}
    var adjustRest: (TimeInterval) -> Void = { _ in }
    var skipRest: () -> Void = {}
    var finish: () -> Void = {}
    var discard: () -> Bool = { false }
    var pause: () -> Void = {}
    var resume: () -> Void = {}
    var retry: () -> Void = {}
    var undo: () -> Void = {}
    var done: () -> Void = {}
    var effort: (() -> Void)?
    var health: (Bool) -> Void = { _ in }
}

enum DirectionWorkoutCustomKind: String, Identifiable, CaseIterable {
    case weight, bodyweight, time
    var id: Self { self }

    var label: LocalizedStringKey {
        switch self {
        case .weight: "workout_weight_and_reps"
        case .bodyweight: "workout_bodyweight"
        case .time: "workout_time"
        }
    }
}

struct DirectionWorkoutChoice: Identifiable {
    let id: UUID
    let title: String
    let detail: String
    let recent: Bool
    let similarRank: Int?
    let target: DirectionExerciseTarget?
    let muscleIDs: [String]
    let searchTerms: [String]
    let history: (@MainActor (Bool) async -> DirectionExerciseHistory)?

    init(id: UUID, title: String, detail: String, recent: Bool = false, similarRank: Int? = nil,
         target: DirectionExerciseTarget? = nil, muscleIDs: [String] = [], searchTerms: [String] = [],
         history: (@MainActor (Bool) async -> DirectionExerciseHistory)? = nil) {
        self.target = target
        self.muscleIDs = muscleIDs
        self.searchTerms = searchTerms
        self.history = history
        self.id = id
        self.title = title
        self.detail = detail
        self.recent = recent
        self.similarRank = similarRank
    }
}

struct DirectionWorkoutCatalog {
    let rows: [DirectionWorkoutChoice]
    let muscles: [DirectionWorkoutMuscle]
    let loading: Bool
    let offline: Bool
    let refreshFailed: Bool

    init(rows: [DirectionWorkoutChoice] = [], muscles: [DirectionWorkoutMuscle] = [], loading: Bool = false,
         offline: Bool = false, refreshFailed: Bool = false) {
        self.rows = rows
        self.muscles = muscles
        self.loading = loading
        self.offline = offline
        self.refreshFailed = refreshFailed
    }

    var showsLoading: Bool { loading && rows.isEmpty && !offline }

    var readNotice: LocalizedStringKey {
        guard offline else { return "workout_catalog_refresh_failed" }
        return rows.isEmpty ? "workout_catalog_offline_empty" : "workout_catalog_offline"
    }

    func matching(_ query: String, excluding id: UUID? = nil, muscle: String? = nil) -> [DirectionWorkoutChoice] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return rows.filter { row in
            guard row.id != id, muscle.map(row.muscleIDs.contains) ?? true else { return false }
            return term.isEmpty || row.title.localizedStandardContains(term) || row.detail.localizedStandardContains(term)
                || row.searchTerms.contains { $0.localizedStandardContains(term) }
        }
    }

    struct PickerResults {
        let featured: [DirectionWorkoutChoice]
        let remaining: [DirectionWorkoutChoice]
        var isEmpty: Bool { featured.isEmpty && remaining.isEmpty }
    }

    func pickerResults(_ query: String, replacing id: UUID?, muscle: String? = nil) -> PickerResults {
        let matches = matching(query, excluding: id, muscle: muscle)
        let featured: [DirectionWorkoutChoice]
        if id != nil {
            featured = matches.compactMap { row in row.similarRank.map { ($0, row) } }
                .sorted { $0.0 < $1.0 }.prefix(3).map(\.1)
        } else if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            featured = Array(matches.lazy.filter(\.recent).prefix(3))
        } else {
            featured = []
        }
        let remaining = featured.isEmpty ? matches : matches.filter { row in !featured.contains { $0.id == row.id } }
        return PickerResults(featured: featured, remaining: remaining)
    }
}

struct DirectionWorkoutMuscle: Identifiable {
    let id: String
    let title: String

    // swiftlint:disable:next unneeded_synthesized_initializer
    init(id: String, title: String) {
        self.id = id
        self.title = title
    }
}

struct DirectionWorkoutSummaryData {
    let title: String
    let date: String
    let minutes: Int
    let effort: Double?
    let sets: Int
    let volume: Double?
    let records: [DirectionWorkoutChoice]
    let scoring: Bool
    let sync: DirectionWorkoutSync
    let health: Bool?

    // swiftlint:disable:next unneeded_synthesized_initializer
    init(title: String, date: String, minutes: Int, effort: Double?, sets: Int, volume: Double?,
         records: [DirectionWorkoutChoice], scoring: Bool, sync: DirectionWorkoutSync, health: Bool?) {
        self.title = title
        self.date = date
        self.minutes = minutes
        self.effort = effort
        self.sets = sets
        self.volume = volume
        self.records = records
        self.scoring = scoring
        self.sync = sync
        self.health = health
    }
}

struct DirectionWorkoutStartData {
    enum OpenResult {
        case resume(() -> Void)
        case choices, confirmedNone, unavailable, cancelled
    }

    enum RepeatResult {
        case ready(start: () -> Void)
        case missing(names: [String], startWithout: () -> Void)
        case unavailable
        case gone
    }

    let plan: String?
    let last: String?
    let onOpen: @MainActor (Bool) async -> OpenResult
    let startPlan: () -> Void
    let repeatLast: @MainActor () async -> RepeatResult
    let canRepeat: @MainActor () -> Bool
    let startEmpty: () -> Void

    var library: DirectionExerciseLibraryInput?
    var planName: String?
    var planCounts: String?
    var lastCounts: String?

    var hasChoices: Bool { plan != nil || last != nil }

    init(plan: String?, last: String?, startPlan: @escaping () -> Void, repeatLast: @escaping @MainActor () async -> RepeatResult,
         canRepeat: @escaping @MainActor () -> Bool = { true }, startEmpty: @escaping () -> Void,
         onOpen: @escaping @MainActor (Bool) async -> OpenResult) {
        self.plan = plan
        self.last = last
        self.onOpen = onOpen
        self.startPlan = startPlan
        self.repeatLast = repeatLast
        self.canRepeat = canRepeat
        self.startEmpty = startEmpty
    }

    init(plan: String?, last: String?, startPlan: @escaping () -> Void, repeatLast: @escaping () -> Void,
         startEmpty: @escaping () -> Void) {
        self.init(plan: plan, last: last, startPlan: startPlan, repeatLast: { .ready(start: repeatLast) }, startEmpty: startEmpty) { _ in
            plan != nil || last != nil ? .choices : .confirmedNone
        }
    }
}

enum DirectionWorkoutFormat {
    static func clock(_ interval: TimeInterval, padded: Bool = false) -> String {
        let seconds = Int(max(0, interval))
        if seconds >= 3600 { return String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60) }
        return String(format: padded ? "%02d:%02d" : "%d:%02d", seconds / 60, seconds % 60)
    }

    static func number(_ number: Double, locale: Locale) -> String {
        number.formatted(.number.servedPrecision(.fractionLength(0...2)).locale(locale))
    }

    static func count(_ number: Int, locale: Locale) -> String {
        Double(number).formatted(.number.served(digits: 0).locale(locale))
    }

    static func exerciseCount(_ count: Int, locale: Locale) -> String {
        text(count == 1 ? "workout_exercise_count_one" : "workout_exercise_count", locale: locale, count)
    }

    static func addTitle(_ count: Int, locale: Locale) -> String {
        count <= 1 ? text("workout_add_exercise", locale: locale) : text("workout_add_count", locale: locale, count)
    }

    static func counts(exercises: Int, sets: Int, locale: Locale) -> String {
        text("workout_counts", locale: locale, exerciseCount(exercises, locale: locale), setCount(sets, locale: locale))
    }

    static func setCount(_ count: Int, locale: Locale) -> String {
        text(count == 1 ? "workout_set_count_one" : "workout_set_count", locale: locale, count)
    }

    static func text(_ key: String, locale: Locale, _ arguments: CVarArg...) -> String {
        let fallback = String(localized: String.LocalizationValue(key), table: "Direction", locale: locale)
        let language = locale.language.languageCode?.identifier
        let bundle = language.flatMap { Bundle.main.path(forResource: $0, ofType: "lproj") }.flatMap(Bundle.init(path:))
        let template = bundle?.localizedString(forKey: key, value: fallback, table: "Direction") ?? fallback
        return String(format: template, locale: locale, arguments: arguments)
    }
}
