#if DEBUG
import SwiftUI

/// The three muscle rows, their drawn ruler lengths, and the frozen date in 133:1101.
struct DirectionMuscleFixture {
    struct DirectionRow {
        let title: LocalizedStringKey
        let state: String.LocalizationValue
        let format: String.LocalizationValue
        let sets: Int
        let length: CGFloat
        let tint: Color

        var subtitle: String {
            String.localizedStringWithFormat(String(localized: format, table: "Direction"), sets, DirectionDeviceFixtures.device.comparisonDays,
                                             String(localized: state, table: "Direction"))
        }
    }

    let title: LocalizedStringKey = "muscle_groups"
    let segments: [LocalizedStringKey] = ["muscular_load", "muscle_freshness"]
    let initialSegment = 1
    let listTitle: LocalizedStringKey = "all_muscles"
    let chips: [(title: LocalizedStringKey, color: Color?, width: CGFloat)] = [
        ("all", nil, 44), ("fresh", DirectionColor.recovery, 73), ("recovering", DirectionColor.sleep, 108), ("loaded", DirectionColor.strain, 85),
    ]
    let rows: [DirectionRow] = [
        .init(title: "quads", state: "loaded", format: "loaded_14_sets_in_7_days", sets: 14, length: 87, tint: DirectionColor.strain),
        .init(title: "chest", state: "fresh", format: "fresh_9_sets_in_7_days", sets: 9, length: 77, tint: DirectionColor.recovery),
        .init(title: "abs", state: "recovering", format: "recovering_6_sets_in_7_days", sets: 6, length: 61, tint: DirectionColor.sleep),
    ]

    func date(locale: Locale) -> String {
        let formatter = DateFormatter()
        formatter.locale = DirectionDeviceFixtures.dateLocale(locale)
        formatter.timeZone = .gmt
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        return DirectionDetailFormat.text("today_dec_12", formatter.string(from: DirectionDeviceFixtures.device.day))
    }
}

/// 133:1278. Chip selection changes only the chip. Most frequent is the only section with a destination.
struct DirectionActivityFixture {
    struct DirectionGroup {
        let title: LocalizedStringKey
        let rows: [(title: LocalizedStringKey, icon: DirectionIcon, tint: Color)]
    }

    let title: LocalizedStringKey = "select_activity"
    let search: LocalizedStringKey = "search_activities"
    let chips: [(title: LocalizedStringKey, width: CGFloat)] = [
        ("running", 83), ("walking", 81), ("cycling", 78), ("strength", 87), ("swimming", 98),
    ]
    let groups: [DirectionGroup] = [
        .init(title: "most_frequent", rows: [("strength_training", .dumbbell, DirectionColor.strain), ("outdoor_run", .run, DirectionColor.recovery),
                                             ("outdoor_walk", .walk, DirectionColor.sleep)]),
        .init(title: "running", rows: [("indoor_run", .run, DirectionColor.recovery), ("trail_run", .mountain, DirectionColor.recovery),
                                       ("track_run", .target, DirectionColor.recovery)]),
        .init(title: "cycling", rows: [("outdoor_ride", .bike, DirectionColor.strain), ("indoor_ride", .bike, DirectionColor.strain)]),
        .init(title: "walking", rows: [("indoor_walk", .walk, DirectionColor.sleep), ("hike", .mountain, DirectionColor.sleep)]),
    ]
}

enum DirectionEffortFixture {
    static let range = 1...10
    static let drawn = DirectionDeviceFixtures.device.exertion
    static let question: LocalizedStringKey = "how_hard_was_it"
    static let hard: LocalizedStringKey = "hard"
    static let description: LocalizedStringKey = "heavy_breathing_short_sentences_only"
    static let hint: LocalizedStringKey = "drag_to_change"
    static var session: String { DirectionDetailFormat.text("strength_upper_body_55_min", DirectionDeviceFixtures.device.workoutMinutes.formatted()) }
    static var maximum: String { DirectionDetailFormat.text("of_10", range.upperBound) }
}
#endif
