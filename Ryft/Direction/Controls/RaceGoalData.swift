#if DEBUG
import Foundation

extension RaceDraft {
    var distanceTitle: String { Self.distanceLabel(distance) }
    var targetTitle: String { targetLabel(target) }
    var title: String { summit("race_goal_pair", distanceTitle, targetTitle) }

    var approvalSummary: String {
        let schedule = days.map { weekdayName($0) }.joined(separator: ", ")
        let longDay = summit("race_week_long_value", weekdayName(long), run(1, long)?.minutes ?? 0)
        let frequency = [summit("race_goal_new"), summit("race_goal_regular"), summit("race_goal_frequent")][experience]
        let effort = light ? summit("race_goal_easy") : summit("race_goal_variety")
        return [eventSummary, schedule, longDay, frequency, summit("race_goal_minutes", limit), effort].joined(separator: " · ")
    }

    static func distanceLabel(_ index: Int) -> String {
        switch index {
        case 0: summit("race_goal_five_km")
        case 1: summit("race_goal_ten_km")
        case 2: summit("race_goal_half")
        default: summit("race_goal_distance")
        }
    }

    func targetLabel(_ index: Int) -> String {
        switch (distance, index) {
        case (0, 1): summit("race_goal_under", 25)
        case (0, 2): summit("race_goal_under", 30)
        case (1, 1): summit("race_goal_under", 50)
        case (1, 2): summit("race_goal_under", 60)
        case (2, 1): summit("race_goal_two_hours")
        case (2, 2): summit("race_goal_two_quarter")
        default: summit("race_goal_finish")
        }
    }

    /// Keep a finish-only goal on a new course until the runner explicitly selects a new time.
    func changingCourse(to index: Int) -> Self {
        guard distance != index, (0 ... 2).contains(index) else { return self }
        var copy = self
        copy.distance = index
        copy.target = 0
        return copy
    }

    var startExplanation: String {
        let key: String
        if experience == 0 {
            key = "race_goal_explain_walk"
        } else if light || target == 0 {
            key = "race_goal_explain_easy"
        } else {
            key = experience == 1 ? "race_goal_explain_regular" : "race_goal_explain_often"
        }
        return summit(key, limit)
    }
}
#endif
