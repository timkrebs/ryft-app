import Foundation

enum DirectionTrainDestination: Hashable {
    case workout(Workout)
    case activity(ActivityRoute)
    case session(UUID)
}

struct DirectionTrainEntry {
    let row: DirectionTrainActivity
    let destination: DirectionTrainDestination?
}

extension DirectionLiveTrain {
    var historyDays: ClosedRange<Date> {
        let today = reads.calendar.startOfDay(for: reads.day)
        return DayFormat.shift(today, days: 1 - TrainLibrary.sessionsWindowDays, calendar: reads.calendar)...today
    }

    var showsSessions: Bool { env.flags.isOn(.trainEnabled) && env.flags.known(.trainEnabled) == true }
    var online: Bool { env.isDemo || env.connectivity.isOnline }

    func activityEntries(on date: Date, sessions: [SessionSummary]? = nil) -> [DirectionTrainEntry] {
        let day = reads.calendar.startOfDay(for: date)
        guard isCurrent, historyDays.contains(day) else { return [] }
        let detail = reads.state.repository.day(DayFormat.string(from: day, calendar: reads.calendar))
        var input = strain.dayInput(on: day, calendar: reads.calendar)
        let cached = sessions ?? library.cachedSessions(now: env.clock.now(), showLocalCompletion: true)
        let daySessions = cached.filter { reads.calendar.isDate($0.startedAt, inSameDayAs: day) }
        // The store includes the upper endpoint. Midnight belongs only to the next day.
        let local = input.localSessions.filter { reads.calendar.isDate($0.startedAt, inSameDayAs: day) }
        input.localSessions = TrainLibrary.merged(local: local, remote: daySessions)
        if !strain.showsMyDayList {
            input.server = .dayDetail(detail, activities: [])
            input.local = []
            input.uploads = [:]
        }
        let now = env.clock.now()
        let items = MyDayAssembler.items(input, catalog: input.catalog(env, ready: false), now: now, includingSleep: false)
        let summaries = TrainLibrary.merged(local: input.localSessions, remote: detail?.strain?.sessions ?? [])
        return items.compactMap { item in
            var destination: DirectionTrainDestination?
            var minutes: Int? = StrainFormat.minutes(item.duration)
            var sets: Int?
            var waiting = false
            let running = item.isRecording || item.end > now
            switch item.kind {
            case .workout(let id):
                guard var workout = detail?.workouts.first(where: { $0.id == id }) else { return nil }
                let linked = summaries.first { $0.id == workout.sessionId || $0.workoutId == id }
                if linked?.status == .completed { sets = linked?.setCount }
                waiting = linked?.status == .inProgress
                // My Day also links a session whose workoutId arrived before the workout's sessionId.
                workout.sessionId = showsSessions ? (workout.sessionId ?? linked?.id) : nil
                if !running { destination = .workout(workout) }
            case .session(let id):
                guard let session = summaries.first(where: { $0.id == id }) else { return nil }
                // A locally finished session still has an in-progress wire status until complete succeeds.
                waiting = session.status == .inProgress && library.store.session(id: id)?.pendingCompletion == true
                guard waiting || session.status == .completed else { return nil }
                sets = session.setCount
                minutes = session.durationMin
                if showsSessions && !running { destination = .session(id) }
            case .activity(let id):
                if strain.showsMyDayList && item.opensDetail && !running { destination = .activity(.init(id: id, day: day)) }
            case .sleep, .missingSleep: return nil
            }
            let status = item.start > now ? String(localized: "Pending", locale: locale)
                : activityStatus(item, running: running, waiting: waiting, scoring: detail?.score.scoringState)
            var row = activity(item, minutes: minutes, status: status)
            if let sets, sets > 0 {
                row.measurement = Self.localized("training_sets", locale: locale, sets)
            }
            row.completed = status == nil
            row.canOpen = destination != nil
            return DirectionTrainEntry(row: row, destination: destination)
        }
    }

    private func activityStatus(_ item: MyDayItem, running: Bool, waiting: Bool, scoring: ScoringState?) -> String? {
        if running { return String(localized: "In progress", locale: locale) }
        if case .failed = item.upload { return String(localized: "Last sync failed", locale: locale) }
        if case .pending(.notAvailableYet) = item.upload {
            return DirectionDetailFormat.text("agenda_local", locale: locale)
        }
        if case .pending = item.upload { return String(localized: "Waiting to sync", locale: locale) }
        if waiting { return String(localized: "Waiting to sync", locale: locale) }
        if item.strain == .pending {
            // A missing tracker value alone tells us nothing about the scoring queue.
            if case .workout = item.kind, scoring != .pending {
                return DirectionDetailFormat.text("train_strain_unavailable", locale: locale)
            }
            return String(localized: "Strain pending", locale: locale)
        }
        return nil
    }

    private func activity(_ item: MyDayItem, minutes: Int?, status: String?) -> DirectionTrainActivity {
        let strength = item.sources.contains(.train) || item.symbol.hasPrefix("dumbbell")
        let icon = Self.icon(item.symbol)
        let time = DirectionDetailFormat.clock(reads.calendar.dateComponents([.hour, .minute], from: item.start))
        let duration = minutes.map { Self.localized("train_activity_minutes", locale: locale, $0) }
        let effort = item.effort.map { Self.localized("train_activity_effort", locale: locale, DirectionDetailFormat.decimal($0, locale: locale)) }
        let missing = DirectionUnwiredNotice.localized("train_duration_unavailable", locale: locale)
        let pace = icon == .run ? ActivityFormat.pace(movingSec: item.duration, distanceM: item.distanceM, locale: locale) : nil
        let detail = [time, duration ?? missing, effort, pace, status].compactMap { $0 }.joined(separator: " · ")
        var row = DirectionTrainActivity(id: item.id, title: item.title, detail: detail, icon: icon, strength: strength)
        row.startTime = time
        row.durationText = duration
        let origins = item.sources.map(\.title)
        row.activityState = (origins + [status].compactMap { $0 }).joined(separator: " · ")
        if let distance = item.distanceM, distance > 0, distance.isFinite {
            row.measurement = Fmt.distance(meters: distance, locale: locale)
        }
        return row
    }
}
