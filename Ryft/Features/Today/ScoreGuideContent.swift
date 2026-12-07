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
struct ScoreGuideContent: Equatable {
    struct Value: Equatable {
        let title: String
        let text: String
        var detail: String?
    }

    struct Section: Equatable {
        let id: ScoreGuideSection
        let measures: String
        let scale: String
        let inputs: String
        var notes: [String] = []
        let values: [Value]
    }

    let comparisonTitle: String
    // `internal/scoring`: Readiness = round(0.6 × Recovery + 0.4 × sleep performance), Recovery alone without a measured
    // night (none, or `sleep_estimated`); minus up to 10 points, growing from yesterday's Strain 14 to 21, when that Strain
    // was above 14 and today's Recovery is below 50; kept within 1–100. An estimated night is no Recovery input either.
    let comparison: [String]
    private(set) var sections: [Section]

    func keepingValues(in shown: Set<ScoreGuideSection>) -> Self {
        var guide = self
        guide.sections = sections.map { section in
            guard !shown.contains(section.id) else { return section }
            return Section(id: section.id, measures: section.measures, scale: section.scale, inputs: section.inputs, values: [])
        }
        return guide
    }

    /// The guide's words in `locale`'s language and its numbers in `locale`'s formats. In the app that is the app's own
    /// language and the region's formats (`Locale.current`, as `String(localized:)`); tests ask for German.
    struct Words {
        let locale: Locale

        func callAsFunction(_ resource: LocalizedStringResource) -> String {
            var resource = resource
            resource.locale = locale
            return String(localized: resource)
        }

        /// "82%", in German "82 %" with a no-break space.
        func percent(_ value: Int) -> String {
            value.formatted(.percent.locale(locale))
        }
    }

    /// What Today's gauge and tiles show, including a check-in estimate or an earlier day's values.
    struct Shown: Equatable {
        var readiness: Int?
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
    init(score: DailyScore?, blocker: CalibrationBlocker? = nil, shown: Shown? = nil, locale: Locale = .current) {
        let w = Words(locale: locale)
        // A night with only time in bed: its Sleep values are shown as estimates and it is no input to Recovery or
        // Readiness (`sleep_estimated`).
        let sleepEstimated = score?.sleepEstimated == true
        let estimatedSleep = sleepEstimated ? w("Estimated from time in bed") : nil
        let sleepPerformance = score?.sleepPerformance.map {
            Value(title: w("Sleep performance"), text: w.percent($0), detail: estimatedSleep)
        }
        let dayTitle = shown?.day ?? w("Today")
        let readiness = shown.map(\.readiness) ?? score?.readiness
        let recovery = shown.map(\.recovery) ?? score?.recovery
        let estimate = recovery == nil ? nil : shown?.recoveryConfidence
        let sleptMinutes = shown.map(\.sleepMinutes) ?? score?.sleepActualMin
        let strainAdjustment = Self.readinessStrainAdjustment(w)
        comparisonTitle = w("Readiness and Recovery")
        comparison = [
            w("Readiness is today's overall score: 60% Recovery and 40% last night's sleep performance. Only measured sleep counts: when sleep is missing or estimated from time in bed, Readiness starts from Recovery alone."),
            strainAdjustment,
            w("Recovery compares last night's HRV and resting heart rate with your usual levels, and also weighs your breathing rate and the sleep performance of a measured night."),
        ]
        let readinessFromRecovery = sleepEstimated && readiness != nil
        let recoveryWithoutSleep = sleepEstimated && recovery != nil && estimate == nil
        sections = [
            Section(id: .readiness,
                    measures: w("Your overall score for the day."),
                    scale: w("1 to 100. Higher is better."),
                    inputs: w("Readiness blends Recovery (60%) and sleep performance (40%). Only measured sleep counts: when sleep is missing or estimated from time in bed, Readiness starts from Recovery alone.")
                        + " " + strainAdjustment,
                    notes: readinessFromRecovery
                        ? [w("The night's sleep was only estimated from time in bed, so this Readiness starts from Recovery alone.")] : [],
                    values: readiness.map { [Value(title: dayTitle, text: $0.formatted())] } ?? []),
            Section(id: .recovery,
                    measures: w("How your body is doing overnight against your own usual levels."),
                    scale: w("1 to 100. Higher is better: 67 and up is high, 34 to 66 moderate, under 34 low. RYFT needs 7 days to learn your baseline; until then Recovery is still calibrating."),
                    // swiftlint:disable:next line_length
                    inputs: w("HRV above your usual level, a resting heart rate below your usual level and better sleep performance raise it; a higher breathing rate lowers it. Only measured sleep counts: a night estimated from time in bed leaves sleep out. Recovery needs at least one of HRV, resting heart rate or breathing rate: sleep alone gives no Recovery."),
                    notes: (estimate == nil ? [] : [w("This Recovery is estimated from your morning check-in, not scored overnight.")])
                        + (recoveryWithoutSleep
                           ? [w("The night's sleep was only estimated from time in bed, so this Recovery leaves it out.")] : [])
                        + Self.recoveryNotes(Self.missingSignals(score, blocker: blocker), blocker: blocker, w),
                    values: [
                        recovery.map { Value(title: dayTitle, text: w.percent($0), detail: estimate.map(RecoveryRing.source)) },
                        Self.measurement(w("Heart rate variability"), score?.hrvMs, baseline: score?.hrvBaselineMs, unit: "ms", w),
                        Self.measurement(w("Resting heart rate"), score?.rhr, baseline: score?.rhrBaseline, unit: "bpm", w),
                        Self.measurement(w("Breathing rate"), score?.respRate, unit: "/min", w),
                        sleepEstimated ? nil : sleepPerformance,
                    ].compactMap { $0 }),
            Section(id: .sleep,
                    measures: w("How much you slept against how much sleep you needed."),
                    scale: w("Sleep performance is the time you slept as a share of your need, from 0 to 100%."),
                    // The need's served terms (`sleep_need_*_min`): base + strain + debt − nap; the strain term is
                    // 3 minutes per point of the day's Strain, at most 60 (`internal/scoring`).
                    inputs: w("Your need starts from your baseline. Each point of a day's Strain adds 3 minutes to the following night's need, at most 60. Sleep debt adds to it; a nap lowers it."),
                    values: [
                        Self.duration(w("Slept"), sleptMinutes, detail: estimatedSleep, w),
                        Self.duration(w("Need"), score?.sleepNeedMin, w),
                        sleepPerformance,
                    ].compactMap { $0 }),
            Section(id: .strain,
                    measures: w("The load of your day: the intensity and duration of your heart-rate activity plus logged strength work."),
                    scale: w("0 to 21. Higher means more load; 18 and up is all out. A full ring means all out, not a goal."),
                    inputs: w("Time at higher heart rates, longer sessions and logged strength work add to it through the day."),
                    values: score?.strain.map {
                        [Value(title: dayTitle, text: "\(Fmt.strain($0)) \(TodayStrainBand($0).caption)")]
                    } ?? []),
        ]
    }

    private static func duration(_ title: String, _ minutes: Int?, detail: String? = nil, _ w: Words) -> Value? {
        guard let minutes else { return nil }
        return Value(title: title, text: "\(Fmt.clock(minutes: minutes)) \(w("h"))", detail: detail)
    }

    private static func measurement(_ title: String, _ value: Double?, baseline: Double? = nil, unit: String, _ w: Words) -> Value? {
        guard let value else { return nil }
        return Value(title: title, text: "\(NutritionDisplay.number(value)) \(unit)",
                     detail: baseline.map { w("Usual: \(NutritionDisplay.number($0)) \(unit)") })
    }

    private static func readinessStrainAdjustment(_ w: Words) -> String {
        w("When yesterday's Strain was above 14 and today's Recovery is below 50, Readiness loses up to 10 points: the loss grows as that Strain goes from 14 to 21. Readiness always stays between 1 and 100.")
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
    private static func recoveryNotes(_ signals: [CalibrationSignal], blocker: CalibrationBlocker?, _ w: Words) -> [String] {
        let missing: String
        switch signals {
        case [.hrv]:
            missing = w("No HRV has reached RYFT from your nights.")
        case [.hrv, .restingHR]:
            missing = w("No HRV or resting heart rate has reached RYFT from your nights.")
        case [.restingHR]:
            missing = w("No resting heart rate has reached RYFT from your nights.")
        default:
            return []
        }
        let note = missing + " " + w("Recovery from your nights uses the other inputs that arrived.")
        if let blocker, blocker.source.isKnownNotToSend { return [note, blocker.text] }
        return [note]
    }
}
