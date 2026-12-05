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
    // `internal/scoring`: Readiness = 0.6 × Recovery + 0.4 × sleep performance, Recovery alone without a scored night;
    // minus up to 10 points when yesterday's Strain was above 14 and today's Recovery is below 50.
    let comparison = [
        String(localized: "Readiness is today's overall score: 60% Recovery and 40% last night's sleep performance. When sleep is missing or estimated, it starts from Recovery alone."),
        Self.readinessStrainAdjustment,
        String(localized: "Recovery compares last night's HRV and resting heart rate with your usual levels, and also weighs your breathing rate and sleep performance."),
    ]
    let sections: [Section]

    /// What Today's tiles show for Recovery, Sleep and which day, so the guide never says more or less than the tiles:
    /// no Recovery beside the baselines counter, the check-in estimate with its source, the night's minutes from the
    /// opened detail, an earlier day by its name.
    struct Shown: Equatable {
        /// The tile's Recovery (`TodayContent.recovery`): nil where the tile shows "–".
        var recovery: Int?
        /// A check-in estimate's confidence (`TodayContent.recoveryConfidence`): its source is the value's detail, as on
        /// the tile. nil: Recovery from the nights.
        var recoveryConfidence: RecoveryConfidence?
        /// The Sleep tile's minutes (`TodayContent.sleepMinutes`): nil where the tile shows "–".
        var sleepMinutes: Int?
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
        let estimate = recovery == nil ? nil : shown?.recoveryConfidence
        let sleptMinutes = shown.map(\.sleepMinutes) ?? score?.sleepActualMin
        let higherIsBetter = String(localized: "1 to 100. Higher is better.")
        sections = [
            Section(id: .readiness,
                    measures: String(localized: "Your overall score for the day."),
                    scale: higherIsBetter,
                    inputs: String(localized: "Readiness blends Recovery (60%) and sleep performance (40%). When sleep is missing or estimated, it starts from Recovery alone.")
                        + " " + Self.readinessStrainAdjustment,
                    values: score?.readiness.map { [Value(title: dayTitle, text: $0.formatted())] } ?? []),
            Section(id: .recovery,
                    measures: String(localized: "How your body is doing overnight against your own usual levels."),
                    scale: higherIsBetter,
                    // swiftlint:disable:next line_length
                    inputs: String(localized: "HRV above your usual level, a resting heart rate below your usual level and better sleep performance raise it; a higher breathing rate lowers it. Recovery needs at least one of HRV, resting heart rate or breathing rate: sleep alone gives no Recovery."),
                    notes: (estimate == nil ? [] : [Self.checkInNote])
                        + Self.recoveryNotes(Self.missingSignals(score, blocker: blocker), blocker: blocker),
                    values: [
                        recovery.map { Value(title: dayTitle, text: Self.percent($0), detail: estimate.map(RecoveryRing.source)) },
                        Self.measurement(String(localized: "Heart rate variability"), score?.hrvMs, baseline: score?.hrvBaselineMs, unit: "ms"),
                        Self.measurement(String(localized: "Resting heart rate"), score?.rhr, baseline: score?.rhrBaseline, unit: "bpm"),
                        Self.measurement(String(localized: "Breathing rate"), score?.respRate, unit: "/min"),
                        sleepPerformance,
                    ].compactMap { $0 }),
            Section(id: .sleep,
                    measures: String(localized: "How much you slept against how much sleep you needed."),
                    scale: String(localized: "Sleep performance is the time you slept as a share of your need, from 0 to 100%."),
                    // The need's served terms (`sleep_need_*_min`): base + strain + debt − nap; the strain term is
                    // 3 minutes per point of the day's Strain, at most 60 (`internal/scoring`).
                    inputs: String(localized: "Your need starts from your baseline. Each point of a day's Strain adds 3 minutes to the following night's need, at most 60. Sleep debt adds to it; a nap lowers it."),
                    values: [
                        Self.duration(String(localized: "Slept"), sleptMinutes),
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

    private static var readinessStrainAdjustment: String {
        String(localized: "Readiness can lose up to 10 points when yesterday's Strain was above 14 and today's Recovery is below 50.")
    }

    /// Under a check-in estimate, whose value detail is the tile's source ("From your check-in").
    private static var checkInNote: String {
        String(localized: "This Recovery is estimated from your morning check-in, not scored overnight.")
    }

    /// The row's `calibrating_reason` names them; a `short_history` row names none, so the resolved blocker's (N1 early)
    /// or, without one, the signals no night has brought (`absentSignals`).
    private static func missingSignals(_ score: DailyScore?, blocker: CalibrationBlocker?) -> [CalibrationSignal] {
        guard let score else { return [] }
        let named = score.missingSignals
        guard named.isEmpty else { return named }
        return blocker?.signals ?? score.absentSignals
    }

    /// About Recovery from the nights only: a check-in estimate doesn't use these inputs.
    private static func recoveryNotes(_ signals: [CalibrationSignal], blocker: CalibrationBlocker?) -> [String] {
        let missing: String
        switch signals {
        case [.hrv]:
            missing = String(localized: "No HRV has reached RYFT from your nights.")
        case [.hrv, .restingHR]:
            missing = String(localized: "No HRV or resting heart rate has reached RYFT from your nights.")
        case [.restingHR]:
            missing = String(localized: "No resting heart rate has reached RYFT from your nights.")
        default:
            return []
        }
        let note = missing + " " + String(localized: "Recovery from your nights uses the other inputs that arrived.")
        if let blocker, blocker.source.isKnownNotToSend { return [note, blocker.text] }
        return [note]
    }
}
