import Foundation
import Testing
@testable import Ryft

struct TrainFixesTests {
    private let english = Locale(identifier: "en_US")
    private let start = Date(timeIntervalSince1970: 1_792_400_000)

    private func session(_ exercise: Exercise, sets: [SessionSet], bodyweightKg: Double? = nil) -> TrainSession {
        TrainSession(title: exercise.name, startedAt: start, endedAt: start.addingTimeInterval(3_600), status: .completed,
                     bodyweightKg: bodyweightKg,
                     exercises: [SessionExercise(exerciseId: exercise.id, position: 0, sets: sets)])
    }

    @Test("F-02 unloaded pull-ups use the known body weight and show a dash when it is missing")
    func bodyweightVolume() {
        let pullUp = Exercise(slug: "pull-up", name: "Pull-up", kind: .bodyweight, primaryMuscles: [.lats],
                              loadType: .bodyweight, bodyweightFactor: 1)
        let sets = (0..<3).map { SessionSet(setIndex: $0, reps: 8, completedAt: start) }
        let workout = session(pullUp, sets: sets)
        let lookup = { (_: UUID) in pullUp }
        #expect(Volume.of(workout, bodyweightKg: 80, exercise: lookup) == 1_920)
        #expect(Volume.of(workout, exercise: lookup) == nil)
        #expect(Volume.of(workout, bodyweightKg: 80, exercise: { _ in nil }) == nil)
        let summary = SessionSummaryContent(session: workout, answered: false, pendingCompletion: true, locale: english, exercise: lookup)
        #expect(summary.tiles.first { $0.id == "volume" }?.value == Fmt.placeholder)
        // Never the profile's weight: the platform scores with the session's (review 5).
        let detail = SessionDetailContent(summary: nil, session: workout, loaded: true, locale: english, exercise: lookup)
        #expect(detail.tiles.first { $0.id == "volume" }?.value == Fmt.placeholder)
        var weighed = workout
        weighed.bodyweightKg = 80
        let known = SessionDetailContent(summary: nil, session: weighed, loaded: true, locale: english, exercise: lookup)
        #expect(known.tiles.first { $0.id == "volume" }?.value == "1,920")

        var served = workout
        served.volumeKg = 2_000
        #expect(Volume.of(served, exercise: { _ in nil }) == 2_000)
    }

    @Test("F-02 unilateral volume counts both sides and only completed working sets")
    func unilateralVolume() {
        let unilateral = Exercise(slug: "row", name: "Row", kind: .dumbbell, primaryMuscles: [.lats], isUnilateral: true)
        var sets = (0..<3).map { SessionSet(setIndex: $0, reps: 10, weightKg: 20, completedAt: start) }
        sets.append(SessionSet(setIndex: 3, reps: 10, weightKg: 20))
        sets.append(SessionSet(setIndex: 4, reps: 10, weightKg: 20, isWarmup: true, completedAt: start))
        #expect(Volume.of(sets, exercise: unilateral) == 1_200)
        let bilateral = Exercise(slug: "press", name: "Press", kind: .barbell, primaryMuscles: [.chest])
        let working = (0..<3).map { SessionSet(setIndex: $0, reps: 5, weightKg: 100, completedAt: start) }
        #expect(Volume.of(working, exercise: bilateral) == 1_500)
    }

    @Test("F-02 assistance is subtracted before counting both sides and moved weight floors at zero")
    func assistedVolume() {
        let exercise = Exercise(slug: "pull-up", name: "Pull-up", kind: .bodyweight, primaryMuscles: [.lats],
                                loadType: .bodyweight, bodyweightFactor: 0.75, isUnilateral: true)
        let assisted = SessionSet(setIndex: 0, reps: 8, assistKg: 30, completedAt: start)
        let overAssisted = SessionSet(setIndex: 1, reps: 8, assistKg: 80, completedAt: start)
        let loaded = SessionSet(setIndex: 2, reps: 8, weightKg: 10, completedAt: start)
        let workout = session(exercise, sets: [assisted, overAssisted, loaded], bodyweightKg: 80)
        #expect(Volume.of(workout, bodyweightKg: 100) { _ in exercise } == 1_600)
    }

    /// Review 5: with no session body weight in the file the platform scores with the last earlier session's weight or
    /// 75 kg, never the profile's (the builder no longer takes it), so the preview can't know the volume: a dash, not
    /// 2,400 kg from a 100 kg profile. The payload carries no body weight either.
    @Test("F-02 / review 5: import preview with no session body weight shows a dash, not a profile-weight volume")
    func importPreviewVolume() throws {
        let bundle = ImportBuildFixture.bundle([
            ImportBuildFixture.session(exercises: [("Pull-Ups", [(nil, 8), (nil, 8), (nil, 8)])]),
        ])
        let decisions = ImportBuildFixture.decisions()
        let unknown = try ImportBuildFixture.build(bundle, decisions)
        let preview = try #require(unknown.sessions.first)
        #expect(preview.volumeKg == nil)
        #expect(preview.session?.bodyweightKg == nil)
        #expect(ImportBuilder.totals(of: unknown, including: [preview.id]).volumeKg == nil)
        #expect(ImportPreviewText.counts(preview).hasSuffix(Fmt.placeholder))

        let existing = ImportExisting(checked: true, plans: [:], sessionIDs: [preview.id], logged: [],
                                      sessionVolumes: [preview.id: 2_000])
        let imported = try ImportBuildFixture.build(bundle, decisions, existing: existing)
        #expect(imported.sessions.first?.volumeKg == 2_000)
    }

    @MainActor
    private func recentRows(sets: [SessionSet], calendar: Calendar) -> [ExerciseDetailViewModel.RecentRow] {
        let exerciseID = UUID()
        let entry = ExerciseHistorySession(sessionId: UUID(), date: "2026-12-01",
                                           startedAt: start, sets: sets)
        return rows(entry, exerciseID: exerciseID, calendar: calendar)
    }

    @MainActor
    private func rows(_ entry: ExerciseHistorySession, exerciseID: UUID, calendar: Calendar) -> [ExerciseDetailViewModel.RecentRow] {
        let history = ExerciseHistory(exerciseId: exerciseID, prs: [], sessions: [entry], e1rm: [])
        let model = ExerciseDetailViewModel(exerciseID: exerciseID, history: history, library: TrainPreview.library, clock: TestClock())
        return model.recentRows(locale: english, calendar: calendar)
    }

    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    @Test("F-03 the unticked heavier set cannot set a Recent Sets best")
    @MainActor
    func recentBestUsesOnlyCompletedSets() throws {
        let done = SessionSet(setIndex: 0, reps: 5, weightKg: 60, completedAt: start)
        let unticked = SessionSet(setIndex: 1, reps: 5, weightKg: 100)
        let warmup = SessionSet(setIndex: 2, reps: 5, weightKg: 150, isWarmup: true, completedAt: start)
        let row = try #require(recentRows(sets: [done, unticked, warmup], calendar: utc).first)
        #expect(row.best == 70)
        #expect(row.bestText == "70")
    }

    @Test("F-11 live and history show the same tenth of a kilogram", arguments: [(80.0, "93.3"), (83.5, "97.4")])
    @MainActor
    func e1rmTenth(_ weight: Double, _ shown: String) throws {
        let set = SessionSet(setIndex: 0, reps: 5, weightKg: weight, completedAt: start)
        let row = try #require(recentRows(sets: [set], calendar: utc).first)
        #expect(SetColumn.e1rm.text(weightKg: weight, reps: 5, rpe: nil, locale: english) == shown)
        #expect(row.bestText == shown)
    }

    @Test("F-13 the keypad accepts empty RPE and the committed range of 1 to 10")
    @MainActor
    func rpeRange() {
        for value in ["0", "0.5", "0.9", "10.1"] {
            #expect(!SessionController.accepts(value, field: .rpe))
        }
        for value in ["", "1", "1.", "1.5", "9.5", "10"] {
            #expect(SessionController.accepts(value, field: .rpe))
        }
    }

    @Test("F-36 Recent Sets shows the served day in every phone zone", arguments: ["America/New_York", "Asia/Tokyo"])
    @MainActor
    func recentDateUsesServedDay(_ zone: String) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zone))
        let timestamp = try #require(ISO8601DateFormatter().date(from: "2026-12-01T03:30:00Z"))
        let entry = ExerciseHistorySession(sessionId: UUID(), date: "2026-12-01", startedAt: timestamp, sets: [])
        #expect(rows(entry, exerciseID: UUID(), calendar: calendar).first?.date == "Dec 1")
    }

    /// Review 2: three sets of eight unloaded pull-ups, 80 kg body weight, finished offline (waiting for `…/complete`).
    /// History's row and its detail show SCORING.md's 1,920 kg, as the finish sheet does, not the PUT's 0 kg estimate;
    /// without a body weight the tile shows a dash and the row no volume.
    @Test("Review 2: offline History shows the corrected volume, a dash when an input is missing", arguments: [80.0, nil])
    @MainActor
    func offlineHistoryVolume(_ bodyweight: Double?) {
        let store = TrainStore(inMemory: true)
        let workout = LocalSession(title: "Pull")
        store.insert(workout)
        for set in SessionFactory.add(MockTrain.pullUp, to: workout, sets: 3, in: store).orderedSets {
            set.reps = 8
            set.weightKg = nil
            set.completedAt = start
        }
        workout.endedAt = start.addingTimeInterval(1_800)
        workout.status = .completed
        workout.pendingCompletion = true
        workout.bodyweightKg = bodyweight
        let lookup = { (id: UUID) in MockTrain.exercises.first { $0.id == id } }

        // A `volume_kg` stored on a pending session (the old estimate, finished offline before RFT-173) isn't shown.
        workout.volumeKg = 123_456

        // History's row (`TrainLibrary.cachedSessions`/`sessionsRead`), its detail (`sessionRead`) and the finish sheet
        // all read `LocalSession.read`.
        let summary = workout.summary(exercise: lookup)
        let row = TrainHistoryRows.row(summary, locale: english)
        let detail = SessionDetailContent(summary: summary, session: workout.read(exercise: lookup), loaded: true,
                                          locale: english, exercise: lookup)
        let sheet = SessionSummaryContent(session: workout.read(exercise: lookup), answered: false, pendingCompletion: true,
                                          locale: english, exercise: lookup)
        let tiles = [detail.tiles, sheet.tiles].map { $0.first { $0.id == "volume" }?.value }
        if bodyweight != nil {
            #expect(row.meta?.contains("1,920") == true)
            #expect(tiles == ["1,920", "1,920"])
        } else {
            #expect(!(row.meta ?? "").contains("kg"))
            #expect(tiles == [Fmt.placeholder, Fmt.placeholder])
        }
        workout.volumeKg = nil
        #expect(workout.wire.volumeKg == 0, "the PUT body keeps its estimate")
        workout.pendingCompletion = false
        workout.volumeKg = 2_000
        #expect(workout.read(exercise: lookup).volumeKg == 2_000, "the platform's once `…/complete` answered")
    }

    /// F-02 changes what the screens show, not the PUT: a session finished on the phone and waiting for `…/complete`
    /// still sends Σ reps × kg of its completed working sets as `volume_kg`, as before; an open one sends none.
    @Test("F-02 the PUT body's volume_kg is unchanged")
    @MainActor func wireVolumeUnchanged() {
        let store = TrainStore(inMemory: true)
        let workout = LocalSession(title: "Upper")
        store.insert(workout)
        let sets = SessionFactory.add(MockTrain.bench, to: workout, sets: 3, in: store).orderedSets
        for (index, set) in sets.enumerated() {
            set.reps = 5
            set.weightKg = 100
            set.completedAt = index < 2 ? start : nil
        }
        #expect(workout.wire.volumeKg == nil, "an open session sends no volume")
        workout.status = .completed
        workout.pendingCompletion = true
        #expect(workout.wire.volumeKg == 1_000)
        workout.volumeKg = 1_234
        #expect(workout.wire.volumeKg == 1_234, "the platform's volume once it answered")
    }
}
