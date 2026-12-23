// What the preview says for each goal, rhythm and stage, as catalog keys (table Direction), and the fictional values its
// examples draw. Pure: the views read it, and a test can walk all five goals and three rhythms without a view.
import SwiftUI

/// The five goals the preview asks about, in card order. The Profile's other goals are not offered here.
enum DirectionPreviewTopic: String, CaseIterable, Sendable {
    case fitter, strength, event, sleep, healthy

    init?(_ goal: DirectionProfileGoal?) {
        switch goal {
        case .fitter: self = .fitter
        case .strength: self = .strength
        case .event: self = .event
        case .sleep: self = .sleep
        case .healthy: self = .healthy
        case .endurance, .bodyComposition, .performance, nil: return nil
        }
    }

    var goal: DirectionProfileGoal {
        switch self {
        case .fitter: .fitter
        case .strength: .strength
        case .event: .event
        case .sleep: .sleep
        case .healthy: .healthy
        }
    }

    /// The card's title, and the eyebrow of the example and the rhythm question.
    var title: String { "week_goal_" + rawValue }
    var detail: String { "week_goal_" + rawValue + "_detail" }

    var tile: DirectionChoiceTile {
        switch self {
        case .fitter: DirectionChoiceTile(.run, fill: DirectionWeekMetrics.fitterTile)
        case .strength: DirectionChoiceTile(.dumbbell, fill: DirectionWeekMetrics.strengthTile)
        case .event: DirectionChoiceTile(.mountain, ink: DirectionColor.sleep, fill: DirectionWeekMetrics.eventTile)
        case .sleep: DirectionChoiceTile(.moon, ink: DirectionColor.sleep)
        case .healthy: DirectionChoiceTile(.heart, ink: DirectionColor.strain)
        }
    }

    var exampleTitle: String { "week_example_" + rawValue + "_title" }
    var exampleLead: String { "week_example_" + rawValue + "_lead" }
    /// What VoiceOver reads for the example's picture. It starts by saying the data is fictional.
    var exampleSpoken: String { "week_example_" + rawValue + "_spoken" }

    /// How long the example's chart takes to draw, which is when its explanation follows.
    var chartDuration: Double {
        self == .strength ? DirectionMotion.Week.chartMarkDuration : DirectionMotion.Week.chartDuration
    }

    var resultLead: String { "week_result_lead_" + rawValue }
    /// The week card's line under the rhythm.
    var resultDays: String { "week_result_days_" + rawValue }
    var stepTitle: String { "week_step_" + rawValue + "_title" }
    var stepBody: String { "week_step_" + rawValue + "_body" }
}

extension DirectionPreviewRhythm {
    var title: String { "week_rhythm_" + rawValue }
}

extension Locale.Weekday {
    /// The two-letter label of the chips and the day circles.
    var directionPreviewLabel: String { "week_day_" + rawValue }

    /// The weekday's full name in `locale`, for VoiceOver.
    func directionPreviewName(locale: Locale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        let order: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        let names = calendar.standaloneWeekdaySymbols
        guard let index = order.firstIndex(of: self), names.indices.contains(index) else { return rawValue }
        return names[index]
    }
}

/// The preview's own words per stage.
enum DirectionPreviewCopy {
    static let fictional = "week_fictional"

    static func eyebrow(_ stage: DirectionPreviewStage, topic: DirectionPreviewTopic?) -> String {
        switch stage {
        case .goal: "week_goal_eyebrow"
        case .goalExample, .rhythm: topic?.title ?? "week_goal_eyebrow"
        case .week: "week_result_eyebrow"
        }
    }

    static func title(_ stage: DirectionPreviewStage, topic: DirectionPreviewTopic?) -> String {
        switch stage {
        case .goal: "week_goal_title"
        case .goalExample: topic?.exampleTitle ?? "week_goal_title"
        case .rhythm: "week_rhythm_title"
        case .week: "week_result_title"
        }
    }

    static func lead(_ stage: DirectionPreviewStage, topic: DirectionPreviewTopic?) -> String {
        switch stage {
        case .goal: "week_goal_lead"
        case .goalExample: topic?.exampleLead ?? "week_goal_lead"
        case .rhythm: "week_rhythm_lead"
        case .week: topic?.resultLead ?? "week_rhythm_lead"
        }
    }

    static func primary(_ stage: DirectionPreviewStage) -> String {
        switch stage {
        case .goal: "continue"
        case .goalExample: "week_choose_rhythm"
        case .rhythm: "week_view_week"
        case .week: "week_sign_in_and_start"
        }
    }

    static func quiet(_ stage: DirectionPreviewStage) -> (title: String, identifier: String) {
        switch stage {
        case .goal: ("week_choose_later", "direction.preview.later")
        case .goalExample: ("week_change_goal", "direction.preview.changeGoal")
        case .rhythm: ("week_back_to_example", "direction.preview.backToExample")
        case .week: ("week_change_rhythm", "direction.preview.changeRhythm")
        }
    }

    /// The weekdays a rhythm marks, spoken: "Tuesday and Friday".
    static func spokenDays(_ rhythm: DirectionPreviewRhythm, locale: Locale) -> String {
        rhythm.weekdays.map { $0.directionPreviewName(locale: locale) }.formatted(.list(type: .and).locale(locale))
    }
}

/// The fictional values of the five examples. One place, so a figure and its chart always agree.
enum DirectionPreviewSample {
    /// Active minutes, Monday to Sunday: 155 in all, which the card shows as 2 h 35 min.
    static let activeMinutes = [8, 36, 11, 44, 20, 32, 4]
    /// The day the chart sets apart: its bar and its label together (Saturday).
    static let activeDay = 5

    static let sets = 3
    static let reps = 8
    static let muscle = "front/Chest"

    static let strain = 12.4
    static let strainFloor = 0
    static let strainScale = 21
    static let strainTarget = 10...14

    static let lastCoffee = DateComponents(hour: 14, minute: 30)

    static let sleepDuration = Duration.seconds(7 * 3600 + 32 * 60)

    /// One night as the Today sleep card draws it: stage starts on its 284 pt plot.
    static var night: DirectionNightData {
        DirectionNightData(
            score: 91, duration: sleepDuration, bedBy: DateComponents(hour: 22, minute: 50),
            ticks: [DateComponents(hour: 23, minute: 38), DateComponents(hour: 3, minute: 0), DateComponents(hour: 7, minute: 10)],
            stages: [
                .init(start: 0, stage: .light), .init(start: 19.6, stage: .deep), .init(start: 46.4, stage: .light),
                .init(start: 66.1, stage: .rem), .init(start: 85.7, stage: .light), .init(start: 105.4, stage: .deep),
                .init(start: 130.4, stage: .light), .init(start: 148.3, stage: .rem), .init(start: 169.7, stage: .awake),
                .init(start: 175, stage: .light), .init(start: 198.3, stage: .deep), .init(start: 219.7, stage: .light),
                .init(start: 234, stage: .rem), .init(start: 253.6, stage: .awake), .init(start: 259, stage: .light),
                .init(start: 271.5, stage: .rem),
            ])
    }
}
