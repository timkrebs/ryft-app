import Foundation

enum ScoreGuideSection: String, Hashable, CaseIterable {
    case readiness, recovery, sleep, strain

    var title: String {
        switch self {
        case .readiness: String(localized: "Readiness")
        case .recovery: String(localized: "Recovery")
        case .sleep: String(localized: "Sleep")
        case .strain: String(localized: "Strain")
        }
    }

    var about: String {
        String(localized: "About \(title)", comment: "Accessibility label and action for score help. The argument is the score's name.")
    }
}

/// The guide's copy and served values for the same day as the Today tiles.
struct ScoreGuideContent {
    struct Value: Equatable {
        let title: String
        let text: String
        var detail: String?
    }

    struct Section {
        let id: ScoreGuideSection
        let measures: String
        let scale: String
        let inputs: String
        var notes: [String] = []
        let values: [Value]
    }

    let comparisonTitle = String(localized: "Readiness and Recovery")
    let comparison = [
        String(localized: "Readiness is today's overall score: it combines Recovery with last night's sleep performance."),
        String(localized: "Recovery compares last night's HRV, resting heart rate and breathing rate with your usual levels, together with your sleep performance."),
    ]
    let sections: [Section]

    /// What Today's tiles show for Recovery and which day, so the guide never says more than the tile does: no Recovery
    /// beside the baselines counter, the check-in estimate with its caption, an earlier day by its name.
    struct Shown: Equatable {
        /// The tile's Recovery (`TodayContent.recovery`): nil where the tile shows "–".
        var recovery: Int?
        /// "Estimated" for a check-in estimate; nil otherwise.
        var recoveryDetail: String?
        /// "Yesterday" while the tiles show an earlier day; nil for today.
        var day: String?
    }

    /// `shown` nil: the row's own values, as today's (tests, previews).
    init(score: DailyScore?, blocker: CalibrationBlocker? = nil, shown: Shown? = nil) {
        let sleepPerformance = score?.sleepPerformance.map {
            Value(title: String(localized: "Sleep performance"), text: Self.percent($0))
        }
        let dayTitle = shown?.day ?? String(localized: "Today")
        let recovery = shown.map(\.recovery) ?? score?.recovery
        let higherIsBetter = String(localized: "1 to 100. Higher is better.")
        sections = [
            Section(id: .readiness,
                    measures: String(localized: "Your overall score for the day."),
                    scale: higherIsBetter,
                    inputs: String(localized: "Readiness combines Recovery and sleep performance. High strain yesterday can lower it when today's Recovery is low."),
                    values: score?.readiness.map { [Value(title: dayTitle, text: $0.formatted())] } ?? []),
            Section(id: .recovery,
                    measures: String(localized: "How your body is doing overnight against your own usual levels."),
                    scale: higherIsBetter,
                    inputs: String(localized: "HRV above your usual level and a resting heart rate below your usual level tend to raise it."),
                    notes: Self.recoveryNotes(score?.missingSignals ?? [], blocker: blocker),
                    values: [
                        recovery.map { Value(title: dayTitle, text: Self.percent($0), detail: shown?.recoveryDetail) },
                        Self.measurement(String(localized: "Heart rate variability"), score?.hrvMs, baseline: score?.hrvBaselineMs, unit: "ms"),
                        Self.measurement(String(localized: "Resting heart rate"), score?.rhr, baseline: score?.rhrBaseline, unit: "bpm"),
                        Self.measurement(String(localized: "Breathing rate"), score?.respRate, unit: "/min"),
                        sleepPerformance,
                    ].compactMap { $0 }),
            Section(id: .sleep,
                    measures: String(localized: "How much you slept against how much sleep you needed."),
                    scale: String(localized: "Sleep performance is the time you slept as a share of your need. Higher means closer to your full need."),
                    inputs: String(localized: "Your need starts from your baseline and grows after high strain and with sleep debt; a nap lowers the next night's need."),
                    values: [
                        Self.duration(String(localized: "Slept"), score?.sleepActualMin),
                        Self.duration(String(localized: "Need"), score?.sleepNeedMin),
                        sleepPerformance,
                    ].compactMap { $0 }),
            Section(id: .strain,
                    measures: String(localized: "The load of your day: the intensity and duration of your heart-rate activity plus logged strength work."),
                    scale: String(localized: "0 to 21. Higher means more load; 18 and up is all out. A full ring means all out, not a goal."),
                    inputs: String(localized: "Time at higher heart rates, longer sessions and logged strength work add to it through the day."),
                    values: score?.strain.map {
                        [Value(title: dayTitle, text: "\(Fmt.strain($0)) \(TodayStrainBand($0).caption)")]
                    } ?? []),
        ]
    }

    private static func percent(_ value: Int) -> String { String(localized: "\(value)%") }

    private static func duration(_ title: String, _ minutes: Int?) -> Value? {
        guard let minutes else { return nil }
        return Value(title: title, text: "\(Fmt.clock(minutes: minutes)) \(String(localized: "h"))")
    }

    private static func measurement(_ title: String, _ value: Double?, baseline: Double? = nil, unit: String) -> Value? {
        guard let value else { return nil }
        return Value(title: title, text: "\(NutritionDisplay.number(value)) \(unit)",
                     detail: baseline.map { String(localized: "Usual: \(NutritionDisplay.number($0)) \(unit)") })
    }

    private static func recoveryNotes(_ signals: [CalibrationSignal], blocker: CalibrationBlocker?) -> [String] {
        let missing: String
        switch signals {
        case [.hrv]:
            missing = String(localized: "No HRV has reached RYFT from your nights. When Recovery is shown, it uses the other inputs that arrived.")
        case [.hrv, .restingHR]:
            missing = String(localized: "No HRV or resting heart rate has reached RYFT from your nights. When Recovery is shown, it uses the other inputs that arrived.")
        case [.restingHR]:
            missing = String(localized: "No resting heart rate has reached RYFT from your nights. When Recovery is shown, it uses the other inputs that arrived.")
        default:
            return []
        }
        if let blocker, blocker.source.isKnownNotToSend { return [missing, blocker.text] }
        return [missing]
    }
}
