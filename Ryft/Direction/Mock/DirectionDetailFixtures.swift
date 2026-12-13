#if DEBUG
import SwiftUI

enum DirectionDetailFormat {
    static func text(_ key: String.LocalizationValue, _ arguments: CVarArg...) -> String {
        String(format: String(localized: key, table: "Direction"), locale: Locale.current, arguments: arguments)
    }

    static func decimal(_ value: Double, locale: Locale) -> String {
        value.formatted(.number.served(digits: 1).locale(locale)).replacingOccurrences(of: "-", with: "−")
    }

    static func signed(_ value: Int, locale: Locale) -> String {
        let style = IntegerFormatStyle<Int>(locale: locale).sign(strategy: .always(includingZero: false))
        return value.formatted(style).replacingOccurrences(of: "-", with: "−")
    }

    static func percentChange(_ value: Int, locale: Locale) -> String {
        value.formatted(.percent.scale(1).sign(strategy: .always()).locale(locale))
    }

    // The stage and debt rows use compact h/m unit labels in both frame languages.
    static func duration(minutes: Int, locale: Locale, includeZeroHours: Bool = false) -> String {
        let remainder = DirectionDeviceFixtures.integer(minutes % 60, locale: locale)
        if minutes < 60, !includeZeroHours { return text("compact_minutes", remainder) }
        return text("compact_hours_minutes", DirectionDeviceFixtures.integer(minutes / 60, locale: locale), remainder)
    }
}

struct DirectionDetailMetric {
    let title: LocalizedStringKey
    let icon: DirectionIcon
    let value: String
    let unit: String
    let delta: String
    let state: DirectionMetricState?
}

/// 133:841 and 125:761 share the frozen Today measurements.
struct DirectionRecoveryFixture {
    let locale: Locale
    init(locale: Locale) { self.locale = locale }

    let recoveryLabel: LocalizedStringKey = "recovery"
    let whatMovedItLabel: LocalizedStringKey = "what_moved_it"
    let todayFormat: String.LocalizationValue = "today_sat_dec_12"
    var briefingTitle: String { DirectionDetailFormat.text("recovery_is_high") }
    var briefingSubtitle: String { DirectionDetailFormat.text("a_good_day_for_a_hard_session") }
    var scoreState: String { DirectionDetailFormat.text("high") }
    let increaseFormat: String.LocalizationValue = "up_6_from_yesterday"
    let periodFormat: String.LocalizationValue = "last_14_days"
    var rangeNote: String { DirectionDetailFormat.text("against_your_usual_range") }

    let device = DirectionDeviceFixtures.device
    let increase = 6
    let days = 14
    let bars: [CGFloat] = [27, 32, 29, 38, 35, 45, 33, 42, 47, 38, 45, 51, 46, 58]
    let respiratoryRate = 14.2

    struct DirectionDriver {
        let title: LocalizedStringKey
        let band: ClosedRange<CGFloat>
        let needle: CGFloat
        let tint: Color
        let value: String
    }

    var drivers: [DirectionDriver] {
        let format = DirectionDetailFormat.self
        return [
            .init(title: "hrv", band: 59...98, needle: 107, tint: DirectionColor.recovery,
                  value: device.hrv.formatted() + " " + UnitDuration.milliseconds.symbol),
            .init(title: "resting_hr", band: 46...85, needle: 55, tint: DirectionColor.recovery,
                  value: format.text("heart_rate_bpm", device.health.restingHeartRate.formatted())),
            .init(title: "sleep", band: 65...104, needle: 117, tint: DirectionColor.sleep,
                  value: device.sleepScore.formatted() + " " + NumberFormatter().percentSymbol),
            .init(title: "strain_yesterday", band: 39...91, needle: 81, tint: DirectionColor.strain,
                  value: format.decimal(device.train.performance, locale: locale)),
        ]
    }

    var skinTempTile: DirectionDetailMetric {
        .init(title: "skin_temp", icon: .thermo, value: DirectionDetailFormat.decimal(device.health.temperatureDelta, locale: locale),
              unit: UnitTemperature.celsius.symbol, delta: DirectionDetailFormat.text("in_range"), state: .recovery)
    }

    var respiration: DirectionDetailMetric {
        .init(title: "resp_rate", icon: .wind, value: DirectionDetailFormat.decimal(respiratoryRate, locale: locale),
              unit: DirectionDetailFormat.text("per_minute"), delta: DirectionDetailFormat.text("stable"), state: .stable)
    }
}

struct DirectionSleepFixture {
    let locale: Locale
    init(locale: Locale) { self.locale = locale }

    let sleepLabel: LocalizedStringKey = "sleep"
    let stagesLabel: LocalizedStringKey = "stages"
    let lastNightFormat: String.LocalizationValue = "last_night_sat_dec_12"
    let bedByFormat: String.LocalizationValue = "bed_by_22_50"
    let recommendedWakeFormat: String.LocalizationValue = "recommended_for_a_07_10_wake_up"

    let device = DirectionDeviceFixtures.device
    let stages: [(stage: DirectionSleepStage, minutes: Int, percent: Int, bar: CGFloat)] = [
        (.awake, 14, 3, 0.06), (.rem, 104, 23, 0.46), (.light, 226, 50, 1), (.deep, 108, 24, 0.48),
    ]
    let efficiency = 97
    let efficiencyChange = 2
    let debtMinutes = 20
    let debtChange = -25

    var totalLabel: String {
        let minutes = Int(device.sleepDuration.components.seconds / 60)
        let duration = DirectionDetailFormat.text("stage_total_duration", (minutes / 60).formatted(), (minutes % 60).formatted())
        return DirectionDetailFormat.text("7h_32m_total", duration)
    }

    var efficiencyTile: DirectionDetailMetric {
        .init(title: "efficiency", icon: .gauge, value: efficiency.formatted(), unit: NumberFormatter().percentSymbol,
              delta: comparison(DirectionDetailFormat.percentChange(efficiencyChange, locale: locale)), state: .recovery)
    }

    var hrvTile: DirectionDetailMetric {
        .init(title: "hrv", icon: .pulse, value: device.hrv.formatted(), unit: UnitDuration.milliseconds.symbol,
              delta: comparison(device.signedDelta(locale: locale)), state: .recovery)
    }

    var sleepDebtTile: DirectionDetailMetric {
        .init(title: "sleep_debt", icon: .clock, value: DirectionDetailFormat.duration(minutes: debtMinutes, locale: locale, includeZeroHours: true), unit: "",
              delta: comparison("−" + DirectionDetailFormat.duration(minutes: abs(debtChange), locale: locale)), state: .recovery)
    }

    private func comparison(_ change: String) -> String {
        DirectionDetailFormat.text("delta_vs_days", change, device.comparisonDays.formatted())
    }
}

/// 133:988 and 133:1000 draw the arc ends at 55%, 33%, and the two bands below.
struct DirectionLoadFixture {
    let locale: Locale
    init(locale: Locale) { self.locale = locale }

    let trainLabel: LocalizedStringKey = "train"
    let trainingLoadLabel: LocalizedStringKey = "training_load"
    let cardioLabel: LocalizedStringKey = "cardio"
    let strengthLabel: LocalizedStringKey = "strength"
    let editLabel: LocalizedStringKey = "edit"
    let muscleFreshnessLabel: LocalizedStringKey = "muscle_freshness"
    let optimalLoadRangeFormat: String.LocalizationValue = "optimal_load_range"

    struct DirectionDial {
        let title: LocalizedStringKey
        let state: String.LocalizationValue
        let value: Int
        let optimal: ClosedRange<Int>
        let position: Double
        let band: ClosedRange<Double>
        let tint: Color
    }

    let cardio = DirectionDial(title: "cardio", state: "peaking", value: 17, optimal: 14...22, position: 0.55,
                               band: 0.45...0.71, tint: DirectionColor.strain)
    let muscular = DirectionDial(title: "muscular", state: "building", value: 18, optimal: 17...38, position: 0.33,
                                 band: 0.31...0.7, tint: DirectionColor.recovery)
    let activeTime = Duration.seconds((12 * 60 + 56) * 60)
    let activeEnergy = 4316
    let vo2 = 48
    let hrRecovery = 32
    let sets = 46
    let volume = 8420
    let timeDelta = 8
    let energyDelta = 5
    let hrDelta = 2
    let volumeDelta = 6
    let freshness: [(title: LocalizedStringKey, percent: Int, tint: Color)] = [
        ("chest", 100, DirectionColor.recovery), ("lats", 90, DirectionColor.recovery),
        ("quads", 40, DirectionColor.strain), ("glutes", 55, DirectionColor.sleep),
    ]

    var activeTimeTile: DirectionDetailMetric {
        .init(title: "active_time", icon: .clock, value: activeTime.formatted(.time(pattern: .hourMinute)),
              unit: DirectionDetailFormat.text("unit_h"), delta: DirectionDetailFormat.percentChange(timeDelta, locale: locale), state: .recovery)
    }

    var activeEnergyTile: DirectionDetailMetric {
        .init(title: "active_energy", icon: .flame, value: DirectionDeviceFixtures.integer(activeEnergy, locale: locale),
              unit: DirectionDetailFormat.text("unit_kcal"), delta: DirectionDetailFormat.percentChange(energyDelta, locale: locale), state: .recovery)
    }

    var vo2MaxTile: DirectionDetailMetric {
        .init(title: "vo2_max", icon: .wind, value: vo2.formatted(), unit: DirectionDetailFormat.text("oxygen_uptake_unit"), delta: "", state: nil)
    }

    var hrRecoveryTile: DirectionDetailMetric {
        .init(title: "hr_recovery", icon: .heart, value: hrRecovery.formatted(), unit: DirectionDetailFormat.text("unit_bpm"),
              delta: DirectionDetailFormat.signed(hrDelta, locale: locale), state: .recovery)
    }

    var totalSetsTile: DirectionDetailMetric {
        .init(title: "total_sets", icon: .dumbbell, value: sets.formatted(), unit: "",
              delta: DirectionDetailFormat.text("7_days", DirectionDeviceFixtures.device.comparisonDays), state: nil)
    }

    var volumeTile: DirectionDetailMetric {
        .init(title: "volume", icon: .chart, value: DirectionDeviceFixtures.integer(volume, locale: locale), unit: UnitMass.kilograms.symbol,
              delta: DirectionDetailFormat.percentChange(volumeDelta, locale: locale), state: .recovery)
    }
}

struct DirectionAgeFixture {
    let ryftAgeLabel: LocalizedStringKey = "ryft_age"
    let estimateNote: LocalizedStringKey = "an_estimate_from_your_data_not_a_medical_ass"
    let explanationLabel: LocalizedStringKey = "how_ryft_age_works"
    let yearsLabel: LocalizedStringKey = "years"
    let whatShapesItLabel: LocalizedStringKey = "what_shapes_it"
    let asOfFormat: String.LocalizationValue = "as_of_sat_dec_12"
    let nextUpdateFormat: String.LocalizationValue = "next_update_in_6_days"
    let youngerDescriptionFormat: String.LocalizationValue = "2_6_years_younger_than_your_calendar_age"
    let calendarAgeFormat: String.LocalizationValue = "calendar_age_31"
    var yearsNote: String { DirectionDetailFormat.text("in_years") }

    let age = 28.4
    let younger = 2.6
    let calendarAge = 31
    let range = 21...41
    let nextUpdate = 6
    let activityHours = 5.2
    let gauge: CGFloat = 122 / 329
    let calendarMark: CGFloat = 165 / 329
    let band: ClosedRange<CGFloat> = 0...(165 / 329)

    func factors(locale: Locale) -> [(title: LocalizedStringKey, icon: DirectionIcon, tint: Color, subtitle: String, delta: Double)] {
        let device = DirectionDeviceFixtures.device
        let format = DirectionDetailFormat.self
        return [
            ("resting_heart_rate_2", .heart, DirectionColor.recovery, format.text("heart_rate_bpm", device.health.restingHeartRate.formatted()), -1.4),
            ("sleep", .moon, DirectionColor.sleep, format.text("7h_32m_on_average", device.durationLabel(locale: locale)), -0.9),
            ("activity", .run, DirectionColor.strain, format.text("5_2_h_per_week", format.decimal(activityHours, locale: locale)), -0.8),
            ("vo2_max", .wind, DirectionColor.carbon, DirectionLoadFixture(locale: locale).vo2.formatted() + " " + format.text("oxygen_uptake_unit"), 0.5),
        ]
    }
}

struct DirectionNutritionFixture {
    let locale: Locale
    init(locale: Locale) { self.locale = locale }

    let nutritionLabel: LocalizedStringKey = "nutrition"
    let foodQualityLabel: LocalizedStringKey = "food_quality"
    let trendsLabel: LocalizedStringKey = "trends"
    let timelineLabel: LocalizedStringKey = "timeline"
    let weekFormat: String.LocalizationValue = "last_7_days"
    let energyKcalFormat: String.LocalizationValue = "energy_kcal"
    let myFoodsLabel: LocalizedStringKey = "my_foods"
    let dailyTargetsLabel: LocalizedStringKey = "daily_targets"
    let maintainLabel: LocalizedStringKey = "maintain"
    let nutritionScoreLabel: LocalizedStringKey = "nutrition_score"
    let glucoseImpactLabel: LocalizedStringKey = "glucose_impact"
    let targetsLabel: LocalizedStringKey = "targets"
    let netEnergyLabel: LocalizedStringKey = "net_energy"
    let todayFormat: String.LocalizationValue = "today_sat_dec_12"
    let foodCountFormat: String.LocalizationValue = "18_foods"
    var scoreState: String { DirectionDetailFormat.text("good") }
    var glucoseState: String { DirectionDetailFormat.text("low") }
    let targetEnergyFormat: String.LocalizationValue = "1_845_of_2_382_kcal"
    let macroGramsFormat: String.LocalizationValue = "macro_grams"
    let energyBalanceFormat: String.LocalizationValue = "eaten_1_845_used_2_382"

    let fuel = DirectionFuelFixture(fatTint: DirectionColor.inactive)
    let score = 78
    let quality = 74
    let glucose: CGFloat = 43 / 197
    let glucoseBand: ClosedRange<CGFloat> = 0...(79 / 197)
    let targetFill: CGFloat = 255 / 329
    let energy = -537
    let energyGauge: CGFloat = 76 / 329
    let energyBand: ClosedRange<CGFloat> = (123 / 329)...(205 / 329)
    let energyTicks = [-1000, 0, 1000]
    let foods = 18
    let contributors: [(title: LocalizedStringKey, icon: DirectionIcon, fraction: CGFloat, delta: Int)] = [
        ("vegetables", .leaf, 0.8, 3), ("whole_grains", .grain, 0.35, 1), ("healthy_oils", .drop, 0.6, 2),
        ("fruit", .fruit, 0.6, 2), ("nuts_and_legumes", .dot, 0.06, 0), ("omega_3", .fish, 0.3, 1),
    ]
    let scoreDelta = 4
    let protein = 118
    let proteinDelta = 6
    let dailyEnergy = -320
    let mealsPerDay = 3.2
    let mealTimes = [DateComponents(hour: 7, minute: 30), DateComponents(hour: 12, minute: 45), DateComponents(hour: 19, minute: 10)]

    var nutritionScoreTile: DirectionDetailMetric {
        .init(title: "nutrition_score", icon: .fork, value: score.formatted(), unit: "",
              delta: DirectionDetailFormat.signed(scoreDelta, locale: locale), state: .recovery)
    }

    var proteinTile: DirectionDetailMetric {
        .init(title: "protein", icon: .bolt, value: protein.formatted(), unit: DirectionDetailFormat.text("g_day"),
              delta: DirectionDetailFormat.percentChange(proteinDelta, locale: locale), state: .recovery)
    }

    var netEnergyTile: DirectionDetailMetric {
        .init(title: "net_energy", icon: .flame, value: DirectionDetailFormat.signed(dailyEnergy, locale: locale), unit: DirectionDetailFormat.text("kcal_day"),
              delta: DirectionDetailFormat.text("deficit"), state: .stable)
    }

    var mealsTile: DirectionDetailMetric {
        .init(title: "meals", icon: .clock, value: DirectionDetailFormat.decimal(mealsPerDay, locale: locale), unit: DirectionDetailFormat.text("per_day"),
              delta: "", state: nil)
    }
}
#endif
