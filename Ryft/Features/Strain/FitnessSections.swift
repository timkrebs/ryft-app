import Foundation

struct FitnessSections: Equatable {
    static let minimumDays = 21

    var load: FitnessLoad?
    var cardio: FitnessCardio?
    var muscles: FitnessMuscles?

    /// `score` is the day's newest score (`AppState.newestScore`): a range refresh can be newer than the cached detail,
    /// and the load is computed on read, so a backfill changes it without rescoring the day. Without one, the detail's.
    /// The muscles are the detail's only (`DayDetail.muscles`).
    init(detail: DayDetail?, score: DailyScore? = nil, locale: Locale = .autoupdatingCurrent) {
        let score = score ?? detail?.score
        load = score?.trainingLoad.flatMap { FitnessLoad($0, locale: locale) }
        cardio = score.flatMap { FitnessCardio($0, locale: locale) }
        muscles = detail?.muscles.flatMap { FitnessMuscles($0, locale: locale) }
    }

    var isEmpty: Bool { load == nil && cardio == nil && muscles == nil }
}

struct FitnessLoad: Equatable {
    enum Part: Equatable {
        case band(Band)
        case building(daysWithData: Int, needed: Int)
        case unavailable

        /// The 21-day minimum first (C1 withholds the band below it, so a `state` sent anyway is ignored); a count that
        /// is missing or outside 0…`window_days` is unavailable, never baseline progress.
        init(_ part: LoadPart?, label: String, locale: Locale) {
            guard let part, let days = part.daysWithData, let window = part.windowDays, days >= 0, days <= window else {
                self = .unavailable
                return
            }
            if days < FitnessSections.minimumDays {
                self = .building(daysWithData: days, needed: FitnessSections.minimumDays)
            } else if let state = part.state {
                self = .band(Band(part, state: state, label: label, locale: locale))
            } else {
                self = .unavailable
            }
        }
    }

    struct Band: Equatable {
        let acute: Double
        let low: Double?
        let high: Double?
        let ratio: Double?
        let state: LoadState
        let display: String
        let status: String
        let guide: String?
        let comparison: String?
        let accessibilityLabel: String
        let accessibilityValue: String

        init(_ part: LoadPart, state: LoadState, label: String, locale: Locale) {
            acute = part.acute7D
            low = part.optimalLow
            high = part.optimalHigh
            ratio = part.ratio
            self.state = state
            let number = FloatingPointFormatStyle<Double>.number.locale(locale).precision(.fractionLength(0...1))
            display = part.acute7D.formatted(number)
            switch state {
            case .below: status = String(localized: "Below optimal", locale: locale, comment: "Training load below the optimal band.")
            case .optimal: status = String(localized: "Optimal", locale: locale, comment: "Training load within the optimal band.")
            case .above: status = String(localized: "Above optimal", locale: locale, comment: "Training load above the optimal band.")
            }
            if let low = part.optimalLow, let high = part.optimalHigh, low <= high {
                guide = String(localized: "Optimal band from \(low.formatted(number)) to \(high.formatted(number))",
                               locale: locale, comment: "Lower and upper bounds of the optimal training-load band.")
            } else {
                guide = nil
            }
            comparison = part.ratio.map {
                let value = $0.formatted(number.precision(.fractionLength(2)))
                return String(localized: "\(value)× weekly average",
                              locale: locale, comment: "Training load as a multiple of the previous 28 days’ weekly average.")
            }
            accessibilityLabel = label
            accessibilityValue = [display, status, guide, comparison].compactMap { $0 }.joined(separator: ", ")
        }
    }

    let cardio: Part
    let muscular: Part
    let cardioLabel: String
    let muscularLabel: String
    let explanation: String

    /// Nil when neither part decoded; a part that didn't shows as unavailable beside its valid sibling.
    init?(_ load: TrainingLoad, locale: Locale) {
        guard load.cardio != nil || load.muscular != nil else { return nil }
        cardioLabel = String(localized: "Cardio load", locale: locale, comment: "The cardio part of training load.")
        muscularLabel = String(localized: "Muscular load", locale: locale, comment: "The muscular part of training load.")
        cardio = Part(load.cardio, label: cardioLabel, locale: locale)
        muscular = Part(load.muscular, label: muscularLabel, locale: locale)
        explanation = String(localized: "Your last 7 days against your weekly average of the last 28. The optimal band is a training guide.",
                             locale: locale, comment: "Explains the training-load comparison and what the band represents.")
    }
}

struct FitnessCardio: Equatable {
    struct Tile: Equatable {
        let value: String
        let unit: String
        /// "+0.4 vs 7 d" on screen.
        let delta: String?
        /// "+0.4 versus 7 days ago": VoiceOver reads the reference spelled out.
        var spokenDelta: String? = nil
        let explanation: String
        let accessibilityLabel: String

        var accessibilityValue: String {
            ["\(value) \(unit)", spokenDelta ?? delta, explanation].compactMap { $0 }.joined(separator: ", ")
        }
    }

    /// The change rounded to the shown decimal first, so a change under 0.05 reads "0.0", never "+0.0" or "-0.0".
    static func signedChange(_ delta: Double, locale: Locale) -> String {
        let rounded = (delta * 10).rounded() / 10
        let style = FloatingPointFormatStyle<Double>.number.locale(locale).precision(.fractionLength(1))
        return rounded == 0 ? (0.0).formatted(style) : rounded.formatted(style.sign(strategy: .always()))
    }

    let vo2max: Tile?
    let hrr: Tile?

    init?(_ score: DailyScore, locale: Locale) {
        guard score.vo2max != nil || score.hrrBpm != nil else { return nil }
        let number = FloatingPointFormatStyle<Double>.number.locale(locale)
        let decimal = number.precision(.fractionLength(1))
        vo2max = score.vo2max.map { value in
            let change = score.vo2maxDelta7D.map { Self.signedChange($0, locale: locale) }
            let delta = change.map {
                String(localized: "\($0) vs 7 d", locale: locale, comment: "Signed VO₂ max change from seven days earlier.")
            }
            let spoken = change.map {
                String(localized: "\($0) versus 7 days ago", locale: locale,
                       comment: "VoiceOver: the signed VO₂ max change from seven days earlier (\"+0.4 versus 7 days ago\").")
            }
            return Tile(value: value.formatted(decimal),
                        unit: String(localized: "ml/kg/min", locale: locale, comment: "VO₂ max unit, millilitres per kilogram per minute."),
                        delta: delta, spokenDelta: spoken,
                        explanation: String(localized: "Newest Apple Health estimate in the last 30 days.",
                                            locale: locale, comment: "Explains where the VO₂ max value comes from."),
                        accessibilityLabel: String(localized: "VO₂ max", locale: locale, comment: "Cardio fitness tile for maximal oxygen uptake."))
        }
        hrr = score.hrrBpm.map {
            Tile(value: $0.formatted(number.precision(.fractionLength(0))),
                 unit: String(localized: "bpm", locale: locale, comment: "Heart-rate recovery unit, beats per minute."),
                 delta: nil,
                 explanation: String(localized: "Heart-rate drop in the minute after a workout, averaged over the day.",
                                     locale: locale, comment: "Explains how the heart-rate recovery value is averaged."),
                 accessibilityLabel: String(localized: "Heart-rate recovery", locale: locale, comment: "Cardio fitness tile for heart-rate recovery."))
        }
    }
}

struct FitnessMuscles: Equatable {
    struct Row: Equatable, Identifiable {
        let muscle: Muscle
        let state: String
        let freshness: String
        let accessibilityLabel: String
        let accessibilityValue: String

        var id: Muscle { muscle }

        init(_ entry: MuscleFreshness, muscle: Muscle, locale: Locale) {
            self.muscle = muscle
            switch entry.state {
            case .fresh: state = String(localized: "Fresh", locale: locale, comment: "Highest muscle freshness state.")
            case .recovering: state = String(localized: "Recovering", locale: locale, comment: "Middle muscle freshness state.")
            case .fatigued: state = String(localized: "Fatigued", locale: locale, comment: "Lowest muscle freshness state.")
            }
            freshness = entry.freshness.formatted(.number.locale(locale))
            accessibilityLabel = muscle.title
            let sets = String(localized: "\(entry.sets7D) sets", locale: locale, comment: "Number of completed sets that loaded a muscle.")
            accessibilityValue = String(localized: "\(state), freshness \(freshness) of 100, \(sets) in 7 days",
                                        locale: locale, comment: "VoiceOver: muscle state, freshness score and recent set count.")
        }
    }

    private static let frontOrder: [Muscle] = [.chest, .frontDelts, .sideDelts, .biceps, .forearms, .abs, .obliques, .quads, .adductors]
    private static let backOrder: [Muscle] = [.lats, .upperBack, .traps, .rearDelts, .triceps, .lowerBack, .glutes, .hamstrings, .calves]

    let front: [Row]
    let back: [Row]
    let explanation: String

    init?(_ muscles: [MuscleFreshness], locale: Locale) {
        let entries = muscles.compactMap { entry in entry.known.map { ($0, entry) } }
        guard !entries.isEmpty else { return nil }
        let byMuscle = Dictionary(entries, uniquingKeysWith: { first, _ in first })
        front = Self.frontOrder.compactMap { muscle in byMuscle[muscle].map { Row($0, muscle: muscle, locale: locale) } }
        back = Self.backOrder.compactMap { muscle in byMuscle[muscle].map { Row($0, muscle: muscle, locale: locale) } }
        explanation = String(localized: "Estimated from your logged sets; 100 is fully fresh.",
                             locale: locale, comment: "Explains where muscle freshness comes from and what 100 means.")
    }
}
