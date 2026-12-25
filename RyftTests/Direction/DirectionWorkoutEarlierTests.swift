#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

/// The owner's prototype after U1: earlier exercises as narrow tiles above the current exercise's card.
@MainActor
@Suite(.serialized)
struct DirectionWorkoutEarlierTests {
    private static let names = ["Bench press", "Overhead press", "Barbell row", "Back squat", "Romanian deadlift",
                                "Biceps curl", "Leg press", "Calf raise"]

    private static func exercise(_ index: Int, title: String? = nil, sets: [DirectionWorkoutSet]? = nil,
                                 showsWeight: Bool = true) -> DirectionWorkoutExercise {
        DirectionWorkoutExercise(id: UUID(), catalogID: UUID(), title: title ?? names[index], position: index + 1, notes: "",
                                 restSeconds: 120, showsWeight: showsWeight, lastWeight: nil, lastReps: nil,
                                 sets: sets ?? (0..<3).map { _ in set(80, 8, checked: true) }, canReplace: true, canChangePlan: true)
    }

    private static func set(_ weight: Double?, _ reps: Int?, checked: Bool, stored: String? = nil) -> DirectionWorkoutSet {
        DirectionWorkoutSet(id: UUID(), weight: weight, reps: reps, checked: checked, current: false, storedValue: stored)
    }

    private static func data(count: Int, current: Int, exercises: [DirectionWorkoutExercise]? = nil) -> DirectionWorkoutData {
        let rows = exercises ?? (0..<count).map { exercise($0) }
        return DirectionWorkoutData(title: "Strength", exercises: rows, currentID: rows[current].id, elapsed: { _ in 600 },
                                    heartRate: nil, volume: 0, checked: 0, allDone: false, finishing: false, rest: nil, sync: .saved)
    }

    private static let english = Locale(identifier: "en_US")

    // MARK: - T1

    @Test("T1: five exercises, current = 3: tiles for 1 and 2 in order, and a tap selects index 0")
    func currentThirdShowsFirstTwoAndTapSelectsFirst() async throws {
        let data = Self.data(count: 5, current: 2)
        let tiles = DirectionWorkoutEarlier.tiles(in: data)
        #expect(tiles.hidden == 0)
        #expect(tiles.shown.map(\.index) == [0, 1])
        #expect(tiles.shown.map(\.exercise.id) == data.exercises.prefix(2).map(\.id))

        var shown: [UUID] = []
        var actions = DirectionWorkoutActions()
        actions.show = { shown.append($0) }
        let page = DirectionWorkout(data: data, actions: actions).environment(\.locale, Self.english)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("the earlier tiles") { node("direction.workout.earlier.1", in: window) != nil }
            let first = try #require(node("direction.workout.earlier.0", in: window))
            let second = try #require(node("direction.workout.earlier.1", in: window))
            #expect(first.frame.minY < second.frame.minY, "workout order, top to bottom")
            #expect(node("direction.workout.earlier.2", in: window) == nil, "the current exercise has no tile")
            #expect(node("direction.workout.earlier.3", in: window) == nil, "later exercises have no tile")
            #expect(node("direction.workout.earlier.more", in: window) == nil)
            let card = try #require(node("direction.workout.exerciseList", in: window))
            #expect(second.frame.maxY <= card.frame.minY, "the tiles sit above the current exercise's card")
            #expect(first.label == "Earlier exercise, Bench press, 3 × 8 · 80 kg, all sets done.")
            #expect(first.hint == "Opens it.")
            #expect(first.activate())
            #expect(shown == [data.exercises[0].id])
        }
    }

    @Test("The first exercise has no earlier tiles")
    func firstExerciseHasNone() async throws {
        let data = Self.data(count: 3, current: 0)
        #expect(DirectionWorkoutEarlier.tiles(in: data).shown.isEmpty)
        let page = DirectionWorkout(data: data).environment(\.locale, Self.english)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("the card") { node("direction.workout.exerciseList", in: window) != nil }
            #expect(!window.nodes().contains { $0.identifier?.hasPrefix("direction.workout.earlier") == true })
        }
    }

    // MARK: - T2

    @Test("T2: current = 6 of 8: three tiles and \"+2 earlier\", which opens the exercise list")
    func sixOfEightShowsThreeTilesAndMore() async throws {
        let data = Self.data(count: 8, current: 5)
        let tiles = DirectionWorkoutEarlier.tiles(in: data)
        #expect(tiles.hidden == 2)
        #expect(tiles.shown.map(\.index) == [2, 3, 4])

        let page = DirectionWorkout(data: data).environment(\.locale, Self.english)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("the earlier tiles") { node("direction.workout.earlier.more", in: window) != nil }
            let more = try #require(node("direction.workout.earlier.more", in: window))
            #expect(more.label == "+2 earlier")
            let ids = window.nodes().compactMap(\.identifier).filter { $0.hasPrefix("direction.workout.earlier.") && $0 != "direction.workout.earlier.more" }
            #expect(Set(ids) == ["direction.workout.earlier.2", "direction.workout.earlier.3", "direction.workout.earlier.4"])
            let first = try #require(node("direction.workout.earlier.2", in: window))
            #expect(more.frame.maxY <= first.frame.minY, "the older ones come first")
            try Self.capture(window, name: "earlier-six-of-eight-en")
            #expect(more.activate())
            try await window.wait("the exercise list") { node("direction.workout.exerciseList.row.0", in: window) != nil }
        }
    }

    // MARK: - Summary

    @Test("All done: \"3 × 8 · 80 kg\" with the check")
    func allDone() {
        let summary = DirectionWorkoutEarlier.summary(Self.exercise(0), locale: Self.english)
        #expect(summary == .init(text: "3 × 8 · 80 kg", spoken: "3 × 8 · 80 kg, all sets done", allDone: true))
    }

    @Test("None done: \"—\", spoken as no sets done")
    func noneDone() {
        let exercise = Self.exercise(0, sets: [Self.set(80, 8, checked: false), Self.set(nil, nil, checked: false)])
        #expect(DirectionWorkoutEarlier.summary(exercise, locale: Self.english) == .init(text: "—", spoken: "No sets completed yet", allDone: false))
    }

    @Test("Some done: only the done sets, ranges where they differ, no check")
    func partialWithRanges() {
        let exercise = Self.exercise(0, sets: [Self.set(70, 10, checked: true), Self.set(82.5, 8, checked: true), Self.set(85, 6, checked: false)])
        let summary = DirectionWorkoutEarlier.summary(exercise, locale: Self.english)
        #expect(summary == .init(text: "2 × 8–10 · 70–82.5 kg", spoken: "2 × 8–10 · 70–82.5 kg", allDone: false))
        let german = DirectionWorkoutEarlier.summary(exercise, locale: Locale(identifier: "de_DE"))
        #expect(german.text == "2 × 8–10 · 70–82,5 kg")
    }

    @Test("Bodyweight and stored values: no kg, and a set count where reps don't apply")
    func bodyweightAndStored() {
        let bodyweight = Self.exercise(0, sets: [Self.set(nil, 12, checked: true)], showsWeight: false)
        #expect(DirectionWorkoutEarlier.summary(bodyweight, locale: Self.english).text == "1 × 12")
        let timed = Self.exercise(0, sets: [Self.set(nil, nil, checked: true, stored: "1:00"), Self.set(nil, nil, checked: true, stored: "1:00")],
                                  showsWeight: false)
        #expect(DirectionWorkoutEarlier.summary(timed, locale: Self.english).text == "2 sets")
    }

    @Test("Bodyweight as the live adapter maps it (kg shown): a load only when every done set logged one")
    func mixedLoadsClaimNoLoad() {
        let mixed = Self.exercise(0, sets: [Self.set(nil, 8, checked: true), Self.set(10, 8, checked: true)])
        #expect(DirectionWorkoutEarlier.summary(mixed, locale: Self.english) == .init(text: "2 × 8", spoken: "2 × 8, all sets done", allDone: true))
        let unweighted = Self.exercise(0, sets: [Self.set(nil, 12, checked: true), Self.set(nil, 10, checked: true)])
        #expect(DirectionWorkoutEarlier.summary(unweighted, locale: Self.english).text == "2 × 10–12")
        let weighted = Self.exercise(0, sets: [Self.set(10, 8, checked: true), Self.set(10, 8, checked: true)])
        #expect(DirectionWorkoutEarlier.summary(weighted, locale: Self.english).text == "2 × 8 · 10 kg")
    }

    @Test("A suggestion is never summarised: only the recorded values of done sets")
    func suggestionsAreNotLogged() {
        let set = DirectionWorkoutSet(id: UUID(), weight: 80, reps: 8, checked: true, current: false, logged: (nil, 8))
        #expect(DirectionWorkoutEarlier.summary(Self.exercise(0, sets: [set]), locale: Self.english).text == "1 × 8")
        let cleared = DirectionWorkoutSet(id: UUID(), weight: 80, reps: 8, checked: true, current: false, logged: (nil, nil))
        #expect(DirectionWorkoutEarlier.summary(Self.exercise(0, sets: [cleared]), locale: Self.english)
            == .init(text: "1 set", spoken: "1 set, all sets done", allDone: true))
    }

    @Test("Live adapter: an unchecked row's weight never becomes a done set's load (Codex review 1, blocker)")
    func liveAdapterSummarisesOnlyLoggedValues() async throws {
        let rig = DirectionLiveWorkoutTests.Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        let exercise = try #require(controller.exercises.first)
        let sets = exercise.orderedSets
        try #require(sets.count >= 2)
        controller.edit(sets[1], .reps)
        controller.type("8")
        controller.toggleCheck(sets[1], in: exercise)
        try #require(sets[1].isCompleted && sets[1].weightKg == nil)
        controller.edit(sets[0], .kg)
        controller.setWeight(80)
        controller.focus = nil
        try #require(!sets[0].isCompleted && sets[0].weightKg == 80)
        let row = try #require(rig.adapter(controller).data.exercises.first)
        #expect(row.sets[1].weight != nil, "the card still suggests a load in the empty field")
        #expect(DirectionWorkoutEarlier.summary(row, locale: Self.english).text == "1 × 8")
    }

    @Test("German VoiceOver label")
    func germanLabel() async throws {
        let data = Self.data(count: 3, current: 1)
        let page = DirectionWorkout(data: data).environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("the earlier tile") { node("direction.workout.earlier.0", in: window) != nil }
            let tile = try #require(node("direction.workout.earlier.0", in: window))
            #expect(tile.label == "Frühere Übung, Bench press, 3 × 8 · 80 kg, alle Sätze erledigt.")
            #expect(tile.hint == "Öffnet sie.")
        }
    }

    // MARK: - AX5 German

    @Test("Word wrap keeps words whole")
    func wordsStayWhole() {
        #expect(DirectionWorkoutWordWrap.words("Schulterdrücken mit  Kurzhanteln ") == ["Schulterdrücken ", "mit ", "Kurzhanteln"])
        #expect(DirectionWorkoutWordWrap.words("Einarmiges-Kurzhantel-Rudern im/am Stehen")
            == ["Einarmiges-", "Kurzhantel-", "Rudern ", "im/", "am ", "Stehen"])
        #expect(DirectionWorkoutWordWrap.words("Push / Pull A - B C‐D") == ["Push ", "/ ", "Pull ", "A ", "- ", "B ", "C‐", "D"])
        #expect(DirectionWorkoutWordWrap.words("Push / Pull").joined() == "Push / Pull")
    }

    /// Holds the selection the way the live root does, so a tile tap re-renders the opened exercise.
    private struct Stateful: View {
        let exercises: [DirectionWorkoutExercise]
        @State var selected: UUID

        var body: some View {
            var actions = DirectionWorkoutActions()
            actions.show = { selected = $0 }
            return DirectionWorkout(data: DirectionWorkoutData(title: "Strength", exercises: exercises, currentID: selected,
                                                               elapsed: { _ in 600 }, heartRate: nil, volume: 0, checked: 0,
                                                               allDone: false, finishing: false, rest: nil, sync: .saved),
                                    actions: actions)
        }
    }

    @Test("AX5 German: a jump from a tile brings the opened card's counter on screen (Codex review 1)")
    func accessibilityFiveJumpRevealsCard() async throws {
        let long = "Schulterdrücken mit Kurzhanteln im Stehen"
        let rows = (0..<6).map { Self.exercise($0, title: $0 < 2 ? long : nil) }
        let page = Stateful(exercises: rows, selected: rows[5].id).environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 393, height: 852, typeSize: .accessibility5, category: .accessibilityExtraExtraExtraLarge,
                                   page) { window in
            try await window.wait("the earlier tiles") { node("direction.workout.earlier.2", in: window) != nil }
            try #require(node("direction.workout.earlier.2", in: window)?.activate() == true)
            let viewport = try #require(window.pageViewport())
            let footer = try #require(node("direction.workout.exerciseNavigation", in: window)).frame.minY
            let shown = await (try? window.wait("the opened card's counter is on screen") {
                guard node("direction.workout.earlier.1", in: window) != nil, node("direction.workout.earlier.2", in: window) == nil,
                      let counter = node("direction.workout.exerciseList", in: window) else { return false }
                return counter.frame.minY >= viewport.minY && counter.frame.maxY <= min(viewport.maxY, footer)
            }) != nil
            try Self.capture(window, name: "earlier-ax5-de-jump")
            let counter = node("direction.workout.exerciseList", in: window)
            let offset = window.pageScrollView()?.contentOffset
            #expect(shown, "counter \(String(describing: counter?.frame)) viewport \(viewport) footer \(footer) offset \(String(describing: offset))")
        }
    }

    @Test("AX5 German: a long name stays inside the screen and the tile grows")
    func accessibilityFiveGerman() async throws {
        let rows = [Self.exercise(0, title: "Schulterdrücken mit Kurzhanteln im Stehen"), Self.exercise(1)]
        let data = Self.data(count: 2, current: 1, exercises: rows)
        let page = DirectionWorkout(data: data).environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 393, height: 852, typeSize: .accessibility5, category: .accessibilityExtraExtraExtraLarge,
                                   page) { window in
            try await window.wait("the earlier tile") { node("direction.workout.earlier.0", in: window) != nil }
            let tile = try #require(node("direction.workout.earlier.0", in: window))
            #expect(tile.frame.minX >= 0 && tile.frame.maxX <= 393)
            #expect(tile.frame.height > 88, "the name wraps and the summary sits under it")
            try Self.capture(window, name: "earlier-ax5-de")
        }
    }

    /// Opt-in: a marker file `build/scratch/earlier-shots/enabled` in this checkout writes the AX5 capture (never on CI).
    nonisolated private static let shots = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("build/scratch/earlier-shots", isDirectory: true)

    private static func capture(_ window: HostedWindow, name: String) throws {
        guard FileManager.default.fileExists(atPath: shots.appendingPathComponent("enabled").path) else { return }
        window.window.layoutIfNeeded()
        let bounds = window.window.bounds
        let renderer = UIGraphicsImageRenderer(bounds: bounds)
        let shot = renderer.image { _ in window.window.drawHierarchy(in: bounds, afterScreenUpdates: true) }
        try #require(shot.pngData()).write(to: shots.appendingPathComponent("\(name).png"), options: .atomic)
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == id }
    }
}
#endif
