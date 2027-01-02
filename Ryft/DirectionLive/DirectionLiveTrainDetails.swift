import SwiftUI

extension DirectionTrainDetail.Metric {
    init(_ stat: WorkoutStat) {
        self.init(id: stat.id, label: stat.label, value: stat.value, unit: stat.unit, spoken: stat.spoken)
    }
}

extension DirectionTrainDetail {
    mutating func apply(_ hero: StrainHero) {
        strain = Metric(id: "strain", label: String(localized: "Strain"), value: hero.numeral ?? "—",
                        unit: hero.numeral == nil ? hero.missingCaption : nil, spoken: hero.numeralLabel)
    }

    mutating func failure(_ text: String, details: String?, title: LocalizedStringKey = "Try again", retry: (() async -> Void)?) {
        notice = [text, details].compactMap { $0 }.joined(separator: "\n")
        if let retry {
            links.append(.init(id: prefix + ".retry", title: Text(title)) { Task { await retry() } })
        }
    }

    static func workout(_ board: WorkoutBoard, locale: Locale) -> Self {
        var page = Self(prefix: "workout", title: board.title, subtitle: board.when(locale: locale),
                        spokenSubtitle: board.spokenWhen(locale: locale), source: board.sourceText, loading: board.isLoading,
                        metrics: board.stats(locale: locale).map(Metric.init))
        page.section = Text("activity", tableName: "Direction")
        page.trainingImpulse = page.metrics.first { $0.id == "trimp" }
        page.metrics.removeAll { $0.id == "trimp" }
        let workout = board.workout
        if ["running", "walking"].contains(workout.activity),
           let pace = ActivityFormat.pace(movingSec: workout.duration, distanceM: workout.distanceM, locale: locale) {
            let spoken = ActivityFormat.spokenPace(movingSec: workout.duration, distanceM: workout.distanceM, locale: locale)
            page.metrics.append(.init(id: "pace", label: String(localized: "Pace"), value: pace, spoken: spoken))
        }
        let order = ["duration", "distance", "pace", "energy", "averageHR", "maxHR"]
        page.metrics.sort { (order.firstIndex(of: $0.id) ?? order.count) < (order.firstIndex(of: $1.id) ?? order.count) }
        var hero = board.hero
        hero.locale = locale
        page.apply(hero)
        if let plot = board.plot {
            page.curve = .init(title: String(localized: "Heart rate"), points: plot.points.map { .init(time: $0.t, value: $0.bpm) },
                               domain: plot.domain, spoken: plot.spokenValue, unit: StrainFormat.bpmUnit)
        } else if board.lacksSeries {
            page.groups.append(.init(id: "series", message: String(localized: "No heart-rate series available for this workout.")))
        }
        if let minutes = board.zones.minutes {
            let maximum = max(minutes.max() ?? 0, 1)
            page.zones = board.zones.rows.reversed().map {
                Line(id: String($0.zone), label: String($0.zone), value: "\($0.value) \(UnitDuration.minutes.symbol)",
                     spoken: $0.spoken, share: ($0.minutes ?? 0) / maximum)
            }
        } else if board.lacksZones {
            page.groups.append(.init(id: "zones", message: WorkoutBoard.noZonesSentence))
        }
        return page
    }

    static func session(_ content: SessionDetailContent, session: TrainSession? = nil, workout: Workout? = nil,
                        locale: Locale = .autoupdatingCurrent, open: @escaping (UUID) -> Void) -> Self {
        var page = Self(prefix: "sessionDetail", title: content.title ?? String(localized: "Workout"),
                        section: Text("workout_title", tableName: "Direction"), subtitle: content.subtitle,
                        spokenSubtitle: content.spokenSubtitle, loading: content.state == .loading)
        guard content.state == .loaded || content.title != nil else { return page }
        page.apply(content.hero)
        if let session {
            if let end = session.endedAt {
                let start = session.startedAt
                let day = start.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(locale))
                page.subtitle = "\(day) · \(Fmt.time(start, locale: locale)) – \(Fmt.time(end, locale: locale))"
                let range = String(localized: "\(Fmt.time(start, locale: locale)) to \(Fmt.time(end, locale: locale))",
                                   locale: locale, comment: "VoiceOver: a time range.")
                page.spokenSubtitle = [content.spokenSubtitle, range].compactMap { $0 }.joined(separator: ", ")
                let minutes = StrainFormat.minutes(end.timeIntervalSince(start))
                let duration = StrainFormat.duration(minutes: minutes)
                page.metrics.append(.init(id: "duration", label: String(localized: "Duration"), value: duration.value, unit: duration.unit,
                                          spoken: Fmt.spokenDuration(minutes: minutes, locale: locale)))
            }
            if let workout, session.workoutId == workout.id || workout.sessionId == session.id, let effort = workout.sessionRpe {
                page.metrics.append(.init(id: "effort", label: DirectionWorkoutFormat.text("workout_effort", locale: locale),
                                          value: effort.formatted(.number.servedPrecision(.fractionLength(0...1)).locale(locale)), unit: "/ 10"))
            }
            page.metrics.append(.init(id: "sets", label: DirectionWorkoutFormat.text("workout_total_sets", locale: locale),
                                      value: DirectionWorkoutFormat.count(SessionDetailContent.completedWorkingSets(session), locale: locale)))
        }
        page.metrics += content.tiles.map(Metric.init)
        let records = session?.prs ?? []
        let best = Set(records.compactMap(\.setId))
        let rows = records.enumerated().map { index, record in
            let name = content.exercises.first { $0.exerciseID == record.exerciseId }?.name
            let label = [name, record.kind.title].compactMap { $0 }.joined(separator: " · ")
            return Line(id: String(index), label: label, value: record.kind.format(record.value),
                        spoken: [name, record.kind.sentence(record.value)].compactMap { $0 }.joined(separator: ", "))
        }
        if !rows.isEmpty { page.groups.append(.init(id: "records", title: Text("Personal records"), lines: rows)) }
        for block in content.exercises {
            let link = Link(id: "sessionDetail.exercise.\(block.exerciseID.uuidString).open", title: Text(verbatim: block.name)) { open(block.exerciseID) }
            let lines = block.sets.map { set in
                let isRecord = best.contains(set.id)
                let spoken = [set.spokenPosition, set.spokenValue, isRecord ? String(localized: "Personal records") : nil]
                return Line(id: set.id.uuidString, label: set.text, value: set.rpe ?? "", spoken: spoken.compactMap { $0 }.joined(separator: ", "),
                            position: set.position, record: isRecord)
            }
            page.groups.append(.init(id: block.id.uuidString, count: DirectionWorkoutFormat.setCount(lines.count, locale: locale),
                                     link: link, lines: lines))
        }
        if let notes = content.notes, !notes.isEmpty {
            page.groups.append(.init(id: "notes", title: Text("Notes"), message: notes))
        }
        return page
    }
}

extension WorkoutDetailViewModel {
    /// Follow the same owner, feature gate and pending edits as the workout's scale.
    var directionSessionWorkout: Workout {
        var current = workout
        current.sessionRpe = sessionRPE.isVisible ? sessionRPE.rating : nil
        return current
    }
}

struct DirectionLiveWorkoutDetail: View {
    @State var model: WorkoutDetailViewModel
    let adapter: DirectionLiveTrain
    @Environment(\.locale) private var locale
    @State private var sessionID: UUID?

    var body: some View {
        page
            .analyticsScreen(.workoutDetail)
            .task { await model.load() }
            .navigationDestination(item: $sessionID) { id in
                DirectionLiveSessionDetail(model: SessionDetailViewModel(sessionID: id, library: adapter.library), adapter: adapter, linkedWorkout: model)
            }
    }

    private var page: DirectionTrainDetail {
        let board = model.board
        var page = DirectionTrainDetail.workout(board, locale: locale)
        if model.isOffline { page.notice = String(localized: "Offline") }
        if let error = board.failure {
            page.failure(error.message, details: error.details, title: error.action.title,
                         retry: error.action.button(retry: { await model.load() }, signIn: { await model.signIn() }))
        }
        // A missing identifier must never be used for a rating or a stale session link.
        guard !model.missingOnServer else { return page }
        let rating = model.sessionRPE
        if rating.isVisible {
            let prompt = rating.showsPrompt ? String(localized: "Rate it so RYFT can count this workout's load.") : nil
            let error = rating.error.map { [$0.message, $0.details].compactMap { $0 }.joined(separator: "\n") }
            page.rating = .init(value: rating.rating, prompt: prompt, saving: rating.saving, error: error, save: { value in
                Task { if adapter.isCurrent { await rating.save(value) } }
            }, clear: {
                Task { if adapter.isCurrent { await rating.clear() } }
            })
        }
        if adapter.showsSessions, let row = board.sessionRow, let id = board.workout.sessionId {
            page.links.append(.init(id: "workout.session", title: Text(verbatim: row.title), subtitle: row.meta,
                                    icon: .dumbbell) { sessionID = id })
        }
        return page
    }
}

struct DirectionLiveSessionDetail: View {
    @State var model: SessionDetailViewModel
    let adapter: DirectionLiveTrain
    var linkedWorkout: WorkoutDetailViewModel?
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var exerciseID: UUID?

    var body: some View {
        if adapter.showsSessions {
            page
                .task(id: adapter.online) { await model.load() }
                .navigationDestination(item: $exerciseID) { id in
                    DirectionLiveExerciseHistory(model: ExerciseDetailViewModel(exerciseID: id, library: adapter.library, clock: adapter.env.clock))
                }
        } else {
            Color.clear.onAppear { dismiss() }
        }
    }

    private var page: DirectionTrainDetail {
        let content = model.content(locale: locale)
        var page = DirectionTrainDetail.session(content, session: model.session, workout: linkedWorkout?.directionSessionWorkout,
                                               locale: locale) { exerciseID = $0 }
        if content.state == .failed {
            page.notice = [model.failureText, model.failureDetails].compactMap { $0 }.joined(separator: "\n")
            page.retry = { Task { await model.load(userInitiated: true) } }
        }
        return page
    }
}

/// Keep the drill-down from a session's sets in the same navigation stack and design.
struct DirectionLiveExerciseHistory: View {
    @State var model: ExerciseDetailViewModel
    @Environment(\.locale) private var locale
    @Environment(\.appEnvironment) private var env

    var body: some View {
        page.task(id: env.connectivity.isOnline) { await model.load() }
    }

    private var page: DirectionTrainDetail {
        var page = DirectionTrainDetail(prefix: "exerciseDetail", title: model.title, subtitle: model.subtitle, loading: model.isLoading)
        if model.failed {
            page.failure(model.failureText, details: model.failureDetails) { await model.load(userInitiated: true) }
        }
        guard model.history != nil else { return page }
        if model.isOffline || model.isStale { page.notice = String(localized: "Showing what's saved on this iPhone.") }
        if model.lead == .estimate {
            page.score = model.latest.map { E1RMChange.number($0, locale: locale) }
            page.caption = String(localized: "Estimated 1RM · kg")
            page.source = model.heroDate(locale: locale)
            let values = model.points.map(\.value)
            if model.hasTrend, let low = values.min(), let high = values.max() {
                let title = String(localized: "Estimated 1RM")
                page.curve = .init(title: title, points: model.points.map { .init(time: $0.date, value: $0.value) },
                                   domain: (low - 1)...(high + 1), spoken: model.change.map { E1RMChange.spoken($0, locale: locale) } ?? title,
                                   unit: UnitMass.kilograms.symbol, byDay: true)
            } else {
                page.groups.append(.init(id: "trend", message: model.emptyChartText))
            }
        } else if model.lead == .noAddedWeight {
            page.groups.append(.init(id: "weight", message: model.noAddedWeightText))
        }
        if !model.records.isEmpty {
            let records = model.records.enumerated().map { index, record in
                let date = record.achievedAt.formatted(date: .abbreviated, time: .omitted)
                return DirectionTrainDetail.Line(id: String(index), label: "\(record.kind.title) · \(date)", value: record.kind.format(record.value),
                                                 spoken: "\(record.kind.sentence(record.value)), \(date)")
            }
            page.groups.append(.init(id: "records", title: Text("Personal records"), lines: records))
        }
        let recent = model.recentRows(locale: locale).map { row in
            DirectionTrainDetail.Line(id: String(row.id), label: "\(row.date) · \(row.sets)", value: row.bestSpoken ?? "",
                                      spoken: [row.date, row.spokenSets, row.bestSpoken].compactMap { $0 }.joined(separator: ", "))
        }
        page.groups.append(.init(id: "sets", title: Text("Recent sets"), message: recent.isEmpty ? model.emptySetsText : nil, lines: recent))
        return page
    }
}

#if DEBUG
#Preview("Train · Exercise") {
    DirectionLiveExerciseHistory(model: ExerciseDetailPreview.model(MockTrain.firstTimeHistory(for: MockTrain.bench.id)))
        .previewEnvironment().directionPresented()
}

#Preview("Train · Workout") {
    DirectionTrainDetail.workout(WorkoutPreview.board(), locale: .current).directionPresented()
}

#Preview("Train · Session") {
    DirectionTrainDetail.session(SessionDetailPreview.scored, session: MockTrain.completed) { _ in }.directionPresented()
}

#Preview("Train · Session · Loading") {
    DirectionTrainDetail.session(SessionDetailPreview.loading) { _ in }.directionPresented()
}
#endif
