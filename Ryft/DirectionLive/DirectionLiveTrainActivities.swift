import SwiftUI

extension DirectionLiveTrain {
    struct ActivityListState {
        let showsToday: Bool
        let unavailable: Bool
        let loading: Bool
    }

    func activityBrowser(entries: [DirectionTrainEntry], list: ActivityListState,
                         catalog: ((String, String?, Bool) -> DirectionActivityData?)?,
                         choose: @escaping (String, Bool) -> Void, retry: @escaping () -> Void) -> DirectionTrainBrowser {
        let source = activitySource
        return DirectionTrainBrowser(source: source, entries: browserRows(entries), showsToday: list.showsToday,
                                     unavailable: list.unavailable, loading: list.loading, catalog: catalog, choose: choose, retry: retry)
    }

    /// The session history is the same input for each day of this render. The per-day reader
    /// still verifies the owner, local day and bounds and reads the day's own activities.
    func prepareWeek() -> TodayAgenda.ReadDay {
        guard isCurrent else { return { _ in [] } }
        let sessions = library.cachedSessions(now: env.clock.now(), showLocalCompletion: true)
        return { date in browserRows(activityEntries(on: date, sessions: sessions)) }
    }

    var activitySource: DirectionTrainBrowserSource {
        DirectionTrainBrowserSource(
            calendar: reads.calendar, historyDays: historyDays, isCurrent: { isCurrent },
            access: {
                guard reads.state.hasDataSource else { return .unavailable }
                return online ? .available : .offline
            },
            includesActivities: { strain.showsMyDayList },
            rows: { date in browserRows(activityEntries(on: date)) },
            refresh: { day, manual in await readActivities(on: day, userInitiated: manual) },
            history: Text("History"), activities: Text("Activities"), date: Text("Date"),
            empty: Text("agenda_empty", tableName: "Direction")
        )
    }

    func browserRows(_ entries: [DirectionTrainEntry]) -> [DirectionTrainBrowserRow] {
        entries.map { entry in
            let link = entry.destination.map { target in
                DirectionTrainBrowserLink { close in
                    guard self.isCurrent else { return AnyView(Color.clear.onAppear(perform: close)) }
                    return AnyView(TrainActivityDetail(adapter: self, target: target, close: close).environment(library))
                }
            }
            return DirectionTrainBrowserRow(row: entry.row, destination: link)
        }
    }
}

private struct TrainActivityDetail: View {
    let adapter: DirectionLiveTrain
    let target: DirectionTrainDestination
    let close: () -> Void

    private func visibleWorkout(_ workout: Workout) -> Workout {
        var visible = workout
        if !adapter.showsSessions { visible.sessionId = nil }
        return visible
    }

    var body: some View {
        switch target {
        case .workout(let workout):
            DirectionLiveWorkoutDetail(model: WorkoutDetailViewModel(workout: visibleWorkout(workout), state: adapter.reads.state), adapter: adapter)
                .id(adapter.showsSessions)
        case .activity(let route) where adapter.strain.showsMyDayList:
            DirectionLiveActivityDetail(model: ActivityDetailViewModel(route: route, state: adapter.reads.state), adapter: adapter)
        case .session(let id) where adapter.showsSessions:
            DirectionLiveSessionDetail(model: SessionDetailViewModel(sessionID: id, library: adapter.library), adapter: adapter)
        default:
            Color.clear.onAppear(perform: close)
        }
    }
}

extension DirectionLiveTrain {
    /// History only asks for the visible day. Each read is independent, so a failed feed cannot hide the other.
    func readActivities(on day: Date, userInitiated: Bool) async -> Bool {
        guard isCurrent, historyDays.contains(day), !Task.isCancelled else { return false }
        let repo = reads.state.repository
        let key = DayFormat.string(from: day, calendar: reads.calendar)
        let myDay = strain.showsMyDayList
        if !online || !reads.state.hasDataSource {
            return repo.day(key) != nil && (!myDay || repo.activitiesFetchedAt(day: key) != nil)
        }
        let detail = try? await repo.refreshDay(day, mode: userInitiated ? .latest : .ifStale, userInitiated: userInitiated)
        guard isCurrent, !Task.isCancelled else { return false }
        if myDay && strain.showsMyDayList {
            do {
                _ = try await repo.refreshActivities(key, mode: userInitiated ? .latest : .ifStale, userInitiated: userInitiated)
            } catch {
                return false
            }
        }
        return isCurrent && !Task.isCancelled && detail?.score.day == key
    }
}
