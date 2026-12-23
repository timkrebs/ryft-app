#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionStudioFigureTests {
    private typealias Figure = DirectionStudioFigure

    @Test func studioMatchesLiveCatalog() {
        let entries = Muscle.allCases.map {
            MuscleFreshness(muscle: $0.rawValue, freshness: 90, state: .fresh, lastTrainedAt: nil, sets7D: 1)
        }
        let rows = DirectionLiveTrain.muscles(entries, day: Date()).rows
        for athlete in DirectionAthlete.allCases {
            let layers = Figure.Side.front.layers(for: athlete) + Figure.Side.back.layers(for: athlete)
            let keys = layers.compactMap(\.key)
            #expect(Set(keys).count == 21)
            #expect(Set(keys) == Set(rows.flatMap(\.regions)))
            #expect(layers.allSatisfy { !$0.path.isEmpty })
        }
        for row in rows {
            let target = DirectionExerciseTarget(name: "", region: row.id, slug: "", custom: false)
            #expect(row.regions.contains(target.studioKey ?? ""))
        }
    }

    @Test func overlaysRespectSourceAndFilter() throws {
        let biceps = try #require(Figure.maleFront.first { $0.key == "front/Biceps" })
        #expect(biceps.color(in: nil) == DirectionColor.color(hex: 0x24A567).opacity(0.65))
        #expect(biceps.color(in: [:]) == nil)
        for layer in Figure.maleFront + Figure.maleBack where layer.key == nil {
            #expect(layer.color(in: [:]) == layer.fill)
        }
        let data = DirectionLiveTrain.muscles([
            MuscleFreshness(muscle: "biceps", freshness: 90, state: .fresh, lastTrainedAt: nil, sets7D: 2),
            MuscleFreshness(muscle: "quads", freshness: 20, state: .fatigued, lastTrainedAt: nil, sets7D: 4)
        ], day: Date())
        let fresh = DirectionMuscleGroups.overlayColors(data: data, chip: 1, segment: 1)
        #expect(biceps.color(in: fresh) == DirectionColor.recovery)
        #expect(fresh?.count == 1)
        let loaded = DirectionMuscleGroups.overlayColors(data: data, chip: 3, segment: 1)
        #expect(biceps.color(in: loaded) == nil)
        let sets = DirectionMuscleGroups.overlayColors(data: data, chip: 1, segment: 0)
        #expect(biceps.color(in: sets) == DirectionColor.strain.opacity(0.5))
        let thumbnail = Figure(target: "front/Biceps")
        #expect(thumbnail.colors == ["front/Biceps": DirectionColor.volt])
        #expect(Figure(target: "back/Triceps").side == .back)
    }

    @Test func savedProfileAndAccountChanges() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        await rig.state.repository.settled()
        let owner = AccountBinding(rig.env)
        var user = MockData.user
        user.servesBodyFields = true
        for (sex, expected): (Sex?, DirectionAthlete) in [(nil, .neutral), (.female, .female), (.male, .male), (.unspecified, .neutral)] {
            user.sex = sex
            rig.state.user = user
            #expect(DirectionLiveAthlete.figure(state: rig.state, owner: owner) == expected)
        }
        try await rig.switchToB()
        let next = AccountBinding(rig.env)
        var second = try #require(rig.state.user)
        second.sex = .female
        rig.state.user = second
        #expect(DirectionLiveAthlete.figure(state: rig.state, owner: owner) == .neutral)
        #expect(DirectionLiveAthlete.figure(state: rig.state, owner: next) == .female)
        user.sex = .male
        rig.state.user = user
        #expect(DirectionLiveAthlete.figure(state: rig.state, owner: next) == .neutral)
    }

    @Test func liveCurlUsesCatalogIdentity() throws {
        let rig = DirectionLiveWorkoutTests.Rig()
        let curl = Exercise(slug: "dumbbell-curl", name: "Dumbbell curl", nameDe: "Kurzhantel-Curl",
                            kind: .dumbbell, primaryMuscles: [.biceps])
        rig.store.cache(exercises: [curl])
        rig.train.startEmpty()
        let controller = try #require(rig.train.live)
        defer { controller.stop() }
        controller.add(curl)
        let data = rig.adapter(controller, locale: Locale(identifier: "de")).data
        let row = try #require(data.current)
        #expect(row.catalogID == curl.id)
        #expect(row.title == "Kurzhantel-Curl")
        #expect(row.target?.studioKey == "front/Biceps")
        #expect(row.target?.showsCurl == true)
    }
}
#endif
