import SwiftUI

struct DirectionLiveActivityDetail: View {
    @State var model: ActivityDetailViewModel
    let adapter: DirectionLiveTrain
    @Environment(TrainCoordinator.self) private var coordinator
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var editing: DirectionLiveActivity?
    @State private var confirmsDelete = false
    @State private var workout: Workout?

    var body: some View {
        page
            .analyticsScreen(.activityDetail)
            .sheet(item: $editing) { editor in
                DirectionAddActivity { editor.form(locale: locale) }
                    .directionPresented().presentedRoot()
            }
            .navigationDestination(item: $workout) { selected in
                DirectionLiveWorkoutDetail(model: WorkoutDetailViewModel(workout: selected, state: adapter.reads.state), adapter: adapter)
            }
            .confirmationDialog(Text("Delete this activity?"), isPresented: $confirmsDelete, titleVisibility: .visible) {
                Button(role: .destructive) {
                    if adapter.isCurrent, model.delete() { dismiss() }
                } label: { Text("Delete") }
                    .accessibilityIdentifier("activityDetail.confirmDelete")
                Button(role: .cancel) {} label: { Text("Keep") }
            } message: {
                if model.isOnlyOnDevice {
                    Text("activity_local_delete", tableName: "Direction")
                } else {
                    Text(model.isRecorded
                         ? String(localized: "It's removed from RYFT, including its route, and your strain for the day is recalculated.")
                         : String(localized: "It's removed from RYFT and your strain for the day is recalculated."))
                }
            }
    }

    private func edit() {
        guard adapter.isCurrent, let draft = model.editModel(locale: locale) else { return }
        editing = DirectionLiveActivity(model: draft, env: adapter.env) { await coordinator.quickStart(.auto) }
    }

    private var page: DirectionTrainDetail {
        var page = DirectionTrainDetail.activity(model, locale: locale)
        guard let activity = model.activity else { return page }
        if let tracker = model.mergedWorkout {
            page.links.append(.init(id: "activityDetail.mergedWorkout", title: Text("Heart rate and zones"),
                                    subtitle: model.mergeSource, icon: .heart) {
                var selected = tracker
                if !adapter.showsSessions { selected.sessionId = nil }
                workout = selected
            })
        }
        if adapter.showsSessions && model.suggestsTrain {
            page.actions.append(.init(id: "activityDetail.train", title: Text("Log this in Train"),
                                      subtitle: String(localized: "Strength is best logged in Train. Your sets, reps and load count toward muscular load.")) {
                Task { if adapter.isCurrent && adapter.showsSessions { await coordinator.quickStart(.auto) } }
            })
        }
        if model.isEditable {
            if activity.notes?.isEmpty != false {
                page.actions.append(.init(id: "activityDetail.addNote", title: Text("Add a note"), open: edit))
            }
            page.actions.append(.init(id: "activityDetail.edit", title: Text("Edit"), open: edit))
        }
        if model.canDelete {
            page.actions.append(.init(id: "activityDetail.delete", title: Text("Delete activity")) { confirmsDelete = true })
        }
        return page
    }
}

extension DirectionTrainDetail {
    static func activity(_ model: ActivityDetailViewModel, locale: Locale) -> Self {
        let title = model.local?.treadmillTimer == true && model.activity?.sport == .indoorRunning
            ? DirectionDetailFormat.text("indoor_run", locale: locale) : model.title
        var page = Self(prefix: "activityDetail", title: title)
        guard let activity = model.activity else {
            page.notice = String(localized: "This activity isn't on this iPhone any more.")
            return page
        }
        page.subtitle = model.subtitle(locale: locale)
        page.spokenSubtitle = model.when(locale: locale)
        page.section = Text("activity", tableName: "Direction")
        page.source = model.item?.sources.map(\.title).joined(separator: " · ")
        page.metrics = model.stats(locale: locale).sorted { $0.id == "duration" && $1.id != "duration" }.map {
            .init(id: $0.id, label: $0.title, value: $0.value, unit: $0.unit, spoken: $0.spoken)
        }
        if activity.origin == .recorded {
            page.recordedTimes(activity, entered: model.local?.hasEnteredDistance == true, locale: locale)
        }
        if model.local?.hasEnteredDistance == true, model.serverCopy == nil {
            page.notice = DirectionDetailFormat.text("recording_treadmill_local", locale: locale)
        } else {
            page.syncMessage(model)
            page.strainMessage(model, locale: locale)
        }
        if let splits = activity.splits, !splits.isEmpty {
            let lines = splitLines(splits, style: activity.sport.paceStyle, locale: locale)
            var group = Grouping(id: "splits", title: Text("Splits"), lines: lines)
            if splits.count > SplitsTable.collapseOver {
                group.collapsed = (SplitsTable.collapsedCount, Text("Show all \(splits.count)"))
            }
            page.groups.append(group)
        }
        if let text = activity.notes, !text.isEmpty {
            page.groups.append(.init(id: "notes", title: Text("Notes"), message: text))
        }
        return page
    }

    private mutating func recordedTimes(_ activity: SportActivity, entered: Bool, locale: Locale) {
        let active = activity.movingSec
        let elapsed = activity.end.timeIntervalSince(activity.start)
        guard active.isFinite, active >= 0, active <= elapsed, elapsed <= 86_400 else { return }
        func time(_ id: String, _ key: String, _ value: Double) -> Metric {
            let spoken = Duration.seconds(Int(value)).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale))
            return Metric(id: id, label: DirectionDetailFormat.text(key, locale: locale),
                          value: DirectionWorkoutFormat.clock(value, padded: true), spoken: spoken)
        }
        let other = metrics.filter { $0.id != "duration" }.map { item in
            guard entered else { return item }
            if item.id == "pace" {
                return Metric(id: item.id, label: DirectionDetailFormat.text("workout_pace", locale: locale),
                              value: item.value, unit: item.unit, spoken: item.spoken)
            }
            guard item.id == "distance" else { return item }
            return Metric(id: item.id, label: DirectionDetailFormat.text("recording_treadmill", locale: locale),
                          value: ActivityFormat.treadmillInput(activity.distanceM, locale: locale), unit: ActivityFormat.distanceSymbol(locale),
                          spoken: item.spoken)
        }
        metrics = [time("duration", "recording_active_time", active), time("pauses", "recording_pauses", elapsed - active),
                   time("elapsed", "recording_total_time", elapsed)] + other
    }

    private mutating func syncMessage(_ model: ActivityDetailViewModel) {
        guard let sync = model.syncLine else { return }
        guard case .upload(let note) = sync else {
            notice = String(localized: "Showing what's saved on this iPhone.")
            return
        }
        switch note {
        case .uploading: notice = String(localized: "Saved on this iPhone. Uploading to RYFT.")
        case .offline: notice = String(localized: "Saved on this iPhone. It will upload when you're online.")
        case .notAvailableYet: notice = String(localized: "Saved on this iPhone. Uploading activities to RYFT isn't available yet.")
        case .gated: notice = String(localized: "Saved on this iPhone. It uploads once your account is ready.")
        case .accountDeleting: notice = String(localized: "Your account is being deleted. This activity is deleted with it.")
        case .retrying:
            failure(String(localized: "Saved on this iPhone. RYFT will try again, or tap Retry."), details: nil, title: "Retry") {
                await model.retry()
            }
        case .refused(let attempt):
            failure(String(localized: "RYFT couldn't accept this activity. It is still saved on this iPhone."), details: attempt.details) {
                await model.retry()
            }
        case .failed(let attempt):
            failure(String(localized: "Couldn't upload. It is still saved on this iPhone."), details: attempt.details, title: "Retry") {
                await model.retry()
            }
        }
    }

    private mutating func strainMessage(_ model: ActivityDetailViewModel, locale: Locale) {
        var note: String?
        var strain: Double?
        switch model.strainLine {
        case .heartRate(let value, let source):
            strain = value
            if !model.isMerged { note = source.map { String(localized: "Heart rate from \($0)") } }
        case .value(let value): strain = value
        case .effort(let value, let rating):
            strain = value
            note = rating.map { String(localized: "From your effort rating (\($0) of 10). Strain becomes more precise when heart rate arrives.") }
                ?? String(localized: "From your effort rating. Strain becomes more precise when heart rate arrives.")
        case .noHeartRate: strainNote = String(localized: "Without heart rate there is no strain for this activity.")
        case .waiting: note = String(localized: "Waiting for heart rate")
        case .notAtRYFT:
            if !model.isOnlyOnDevice { note = String(localized: "Strain arrives once RYFT has this activity.") }
        }
        let text = [note, model.isMerged ? model.mergeText : nil].compactMap { $0 }.joined(separator: "\n")
        if let strain { apply(StrainHero(strain: strain, namesStrain: true, locale: locale)) }
        if !text.isEmpty { groups.append(.init(id: "strain", message: text)) }
    }

    private static func splitLines(_ splits: [ActivitySplit], style: TrackProfile.PaceStyle, locale: Locale) -> [Line] {
        let fastest = SplitsTable.fastest(splits, paceStyle: style)
        let top = splits.filter { $0.durationSec > 0 }.map { $0.distanceM / $0.durationSec }.max() ?? 0
        return splits.map { split in
            let rate = style == .speed
                ? ActivityFormat.speed(movingSec: split.durationSec, distanceM: split.distanceM, locale: locale, inKilometres: true)
                : ActivityFormat.pace(movingSec: split.durationSec, distanceM: split.distanceM, locale: locale, inKilometres: true)
            let climb = split.ascentM.flatMap { ActivityFormat.elevation($0, locale: locale, inMetres: true) }.map { "+\($0)" }
            let best = fastest.contains(split.index) ? String(localized: "Fastest") : nil
            let share = split.durationSec > 0 && top > 0 ? split.distanceM / split.durationSec / top : nil
            let value = [rate, best, climb].compactMap { $0 }.joined(separator: " · ")
            let spokenRate = style == .speed
                ? ActivityFormat.spokenSpeed(movingSec: split.durationSec, distanceM: split.distanceM, locale: locale, inKilometres: true)
                : ActivityFormat.spokenPace(movingSec: split.durationSec, distanceM: split.distanceM, locale: locale, inKilometres: true)
            let spokenClimb = ActivityFormat.spokenClimb(split.ascentM, locale: locale, inMetres: true)
            let spoken = [ActivityFormat.spokenSplit(split, locale: locale), spokenRate, best, spokenClimb].compactMap { $0 }
            return Line(id: String(split.index), label: ActivityFormat.splitLabel(split, locale: locale), value: value,
                        spoken: spoken.joined(separator: ", "), share: share)
        }
    }
}

#if DEBUG
#Preview("Train · Activity") {
    let state = AppState.preview(flags: [.todayMyDay: true, .activitiesManual: true])
    if let run = MockActivitiesSource.demo().first(where: { $0.splits != nil }) {
        let _ = state.repository.seed(.activities([run], day: DayFormat.string(from: run.start)))
        let route = ActivityRoute(id: run.id, day: run.start)
        DirectionTrainDetail.activity(ActivityDetailViewModel(route: route, state: state), locale: .current).directionPresented()
    }
}
#endif
