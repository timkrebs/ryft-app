import SwiftUI

extension DirectionTrainDetail.Metric {
    init(_ stat: WorkoutStat) {
        self.init(id: stat.id, label: stat.label, value: stat.value, unit: stat.unit, spoken: stat.spoken)
    }
}

extension DirectionTrainDetail {
    mutating func apply(_ hero: StrainHero) {
        score = hero.numeral
        caption = hero.caption
        spokenScore = hero.numeralLabel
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
            let lines = board.zones.rows.map {
                Line(id: String($0.zone), label: $0.label, value: "\($0.value) \(UnitDuration.minutes.symbol)",
                     spoken: $0.spoken, share: ($0.minutes ?? 0) / maximum)
            }
            page.groups.append(.init(id: "zones", title: Text("Heart rate and zones"), lines: lines))
        } else if board.lacksZones {
            page.groups.append(.init(id: "zones", message: WorkoutBoard.noZonesSentence))
        }
        return page
    }

    static func session(_ content: SessionDetailContent, open: @escaping (UUID) -> Void) -> Self {
        var page = Self(prefix: "sessionDetail", title: content.title ?? String(localized: "Workout"),
                        subtitle: content.subtitle, spokenSubtitle: content.spokenSubtitle,
                        loading: content.state == .loading, metrics: content.tiles.map(Metric.init))
        page.apply(content.hero)
        if let notes = content.notes, !notes.isEmpty {
            page.groups.append(.init(id: "notes", title: Text("Notes"), message: notes))
        }
        for block in content.exercises {
            let link = Link(id: "sessionDetail.exercise.\(block.exerciseID.uuidString).open", title: Text(verbatim: block.name),
                            icon: .dumbbell) { open(block.exerciseID) }
            let lines = block.sets.map {
                Line(id: $0.id.uuidString, label: "\($0.position)    \($0.text)", value: $0.rpe ?? "",
                     spoken: "\($0.spokenPosition), \($0.spokenValue)")
            }
            page.groups.append(.init(id: block.id.uuidString, link: link, lines: lines))
        }
        return page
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
                DirectionLiveSessionDetail(model: SessionDetailViewModel(sessionID: id, library: adapter.library), adapter: adapter)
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
        var page = DirectionTrainDetail.session(content) { exerciseID = $0 }
        if content.state == .failed {
            page.failure(model.failureText, details: model.failureDetails) { await model.load(userInitiated: true) }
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
    DirectionTrainDetail.session(SessionDetailPreview.scored) { _ in }.directionPresented()
}

#Preview("Train · Session · Loading") {
    DirectionTrainDetail.session(SessionDetailPreview.loading) { _ in }.directionPresented()
}
#endif
