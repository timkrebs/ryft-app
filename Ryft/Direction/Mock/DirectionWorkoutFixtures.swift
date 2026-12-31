#if DEBUG
import SwiftUI

enum DirectionWorkoutFixtures {
    private static let ids = (0..<10).map { _ in UUID() }

    static func screen(rest: Bool = false, timed: Bool = false, paused: Bool = false, empty: Bool = false, done: Bool = false,
                       keypad: Bool = false, offline: Bool = false, failed: Bool = false, finishFailed: Bool = false, summary: Bool = false,
                       sheet: DirectionWorkoutSheet? = nil, catalog: DirectionWorkoutCatalog? = nil, locale: Locale = .current) -> some View {
        let sets = (0..<4).map { index in
            DirectionWorkoutSet(id: ids[index], weight: 60, reps: 8, checked: index < (done ? 4 : rest ? 2 : 1),
                                current: !done && index == (rest ? 2 : 1), focus: keypad && index == 1 ? .weight : nil, buffer: "60")
        }
        let bench = exercise(4, "Bench press", position: 1, sets: sets)
        let press = exercise(5, "Overhead press", position: 2, sets: Array(sets.prefix(3)))
        let rows = [choice(4, "Bench press", "Chest", recent: true), choice(5, "Overhead press", "Shoulders", recent: true),
                    choice(6, "Barbell row", "Upper back", recent: true), choice(7, "Back squat", "Legs"),
                    choice(8, "Biceps curl", "Arms")]
        let library = catalog ?? DirectionWorkoutCatalog(rows: rows, muscles: [.init(id: "chest", title: "Chest")], offline: offline)
        let status: DirectionWorkoutSync = offline ? .offline : failed ? .failed : .saved
        let title = timed ? DirectionUnwiredNotice.localized("outdoor_run", locale: locale) : "Strength · Upper Body"
        var data = DirectionWorkoutData(title: title, exercises: empty ? [] : [bench, press],
                                        currentID: bench.id, elapsed: { _ in empty ? 0 : timed ? 1930 : rest ? 1562 : 1458 },
                                        heartRate: timed ? 148 : rest ? 118 : 132, volume: empty ? 0 : rest ? 3320 : 2840,
                                        checked: empty ? 0 : done ? 7 : 1, allDone: done, finishing: false,
                                        rest: rest ? .init(end: .now.addingTimeInterval(72), total: 180) : nil, sync: status,
                                        timed: timed ? .init(paused: paused, distance: 5.02.formatted(.number.served(digits: 2).locale(locale)), pace: "6:24",
                                                             energy: 312, steps: 4180,
                                                             zone: 3, zoneMinutes: 12,
                                                             heartRateSeries: [120, 124, 132, 129, 137, 141, 138, 146, 150, 147, 149]) : nil)
        data.finishFailures = finishFailed ? 1 : 0
        let finished = DirectionWorkoutSummaryData(title: data.title, date: "Sat, Dec 12 · 18:00 – 18:55", minutes: 55, effort: 7,
                                                   sets: 14, volume: 7420, records: [choice(7, "Bench press", "62.5 kg × 8"),
                                                                                     choice(8, "Barbell row", "70 kg × 6")],
                                                   scoring: true, sync: status, health: true)
        let query = library.rows.isEmpty && !library.loading ? "Landmine press" : ""
        let selected = sheet == .picker && !library.rows.isEmpty ? [ids[4], ids[5]] : []
        return DirectionWorkout(data: data, catalog: library, summary: summary ? finished : nil, initialSheet: sheet,
                                initialQuery: query, initialSelection: selected)
            .directionPresented()
    }

    static var startSheet: some View { start(issue: nil) }

    static func start(issue: DirectionWorkoutStart.Issue?) -> some View {
        ZStack {
            DirectionSelectActivity(data: DirectionActivityFixture().data, effort: DirectionDeviceFixtures.device.effortData, query: "")
            DirectionWorkoutStart(data: .init(plan: "Upper Body · 5 exercises · about 55 min", last: "Strength · Upper Body · Thursday",
                                              startPlan: {}, repeatLast: {}, startEmpty: {}), initialIssue: issue, close: {})
        }
        .directionPresented()
    }

    private static func exercise(_ id: Int, _ title: String, position: Int, sets: [DirectionWorkoutSet]) -> DirectionWorkoutExercise {
        DirectionWorkoutExercise(id: ids[id], catalogID: ids[id], title: title, position: position,
                                 notes: "Elbows tucked. Pause on the chest for the last set.", restSeconds: 120, showsWeight: true,
                                 lastWeight: 60, lastReps: 8, sets: sets, canReplace: true, canChangePlan: true)
    }

    private static func choice(_ id: Int, _ title: String, _ detail: String, recent: Bool = false) -> DirectionWorkoutChoice {
        DirectionWorkoutChoice(id: ids[id], title: title, detail: detail, recent: recent)
    }
}
#endif
