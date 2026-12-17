#if DEBUG
import SwiftUI

/// The three muscle rows and their drawn ruler lengths in 133:1101.
struct DirectionMuscleFixture {
    let rows: [DirectionMuscleRow] = [
        .init(title: "quads", state: "loaded", format: "loaded_muscle_set_history", sets: 14, length: 87, tint: DirectionColor.strain, filter: 3),
        .init(title: "chest", state: "fresh", format: "fresh_muscle_set_history", sets: 9, length: 77, tint: DirectionColor.recovery, filter: 1),
        .init(title: "abs", state: "recovering", format: "recovering_muscle_set_history", sets: 6, length: 61, tint: DirectionColor.sleep, filter: 2),
    ]

    func data(day: Date, comparisonDays: Int) -> DirectionMuscleData {
        DirectionMuscleData(day: day, comparisonDays: comparisonDays, rows: rows)
    }
}

/// 133:1278. Chip selection changes only the chip. Most frequent is the only section with a destination.
struct DirectionActivityFixture {
    let chips: [DirectionActivityChip] = [
        .init(title: "running", width: 83), .init(title: "walking", width: 81), .init(title: "cycling", width: 78),
        .init(title: "strength", width: 87), .init(title: "swimming", width: 98),
    ]
    let groups: [DirectionActivityGroup] = [
        .init(title: "most_frequent", rows: [.init(title: "strength_training", icon: .dumbbell, tint: DirectionColor.strain),
                                             .init(title: "outdoor_run", icon: .run, tint: DirectionColor.recovery),
                                             .init(title: "outdoor_walk", icon: .walk, tint: DirectionColor.sleep)]),
        .init(title: "running", rows: [.init(title: "indoor_run", icon: .run, tint: DirectionColor.recovery),
                                       .init(title: "trail_run", icon: .mountain, tint: DirectionColor.recovery),
                                       .init(title: "track_run", icon: .target, tint: DirectionColor.recovery)]),
        .init(title: "cycling", rows: [.init(title: "outdoor_ride", icon: .bike, tint: DirectionColor.strain),
                                       .init(title: "indoor_ride", icon: .bike, tint: DirectionColor.strain)]),
        .init(title: "walking", rows: [.init(title: "indoor_walk", icon: .walk, tint: DirectionColor.sleep),
                                       .init(title: "hike", icon: .mountain, tint: DirectionColor.sleep)]),
    ]

    var data: DirectionActivityData { DirectionActivityData(chips: chips, groups: groups) }
}

enum DirectionEffortFixture {
    static let range = 1...10

    static func data(initial: Int, workoutMinutes: Int) -> DirectionEffortData {
        DirectionEffortData(range: range, initial: Double(initial), workoutTitle: DirectionDeviceFixtures.workoutTitle, workoutMinutes: workoutMinutes)
    }
}
#endif
