// RYFT Age answers (`GET /v1/age`, D333–D336) for previews, tests and demo mode: synthetic accounts, shaped like
// API.md's examples (the headline and the weeks they store are the contract's own where one exists). Each value is
// internally consistent: the six `years` add up to `delta` in tenths, `age` is `max(18, chronologicalAge + delta)`,
// and `confidence` follows the points rule (one point for each of resting heart rate, steps, sleep duration and
// heart-zone minutes that is `estimated`, `missing` or `limited`, one for a preliminary age; 0 high, 1 medium, 2+ low).
import Foundation

enum MockRyftAge {
    /// `ok`, `high` confidence: the worked example of `docs/RYFT_AGE.md` (steps −0.6, heart-zone minutes −2.4), a
    /// 29-year-old whose VO₂ max sits at the expected value. Four stored weeks.
    static let ok = RyftAge(
        status: .ok, age: 26.0, chronologicalAge: 29, delta: -3.0,
        interval: RyftAgeInterval(low: 25.9, high: 27.6, level: 90), confidence: .high, trend: -0.4,
        window: RyftAgeWindow(from: "2026-08-31", to: "2026-11-29", days: 91, weeks: 13, validWeeks: 5, countedDays: 33),
        components: [
            measured(.restingHr, 60.0, "bpm", 0.0),
            measured(.steps, 9000, "steps_per_day", -0.6),
            measured(.sleepDuration, 420, "min", 0.0),
            measured(.heartZoneMinutes, 420, "min_per_week", -2.4),
            measured(.vo2max, 47.6, "ml_kg_min", 0.0, expected: 47.6),
            measured(.sleepRegularity, 24.0, "min", 0.0),
        ],
        options: [
            RyftAgeOption(input: .heartZoneMinutes, current: 420, target: 450, unit: "min_per_week", yearsGained: 0.1, age: 25.9),
        ],
        history: [
            week("2026-11-29", "2026-08-31", .ok, 26.0, 29, -3.0, 25.9, 27.6, .high, 5, "2026-11-30T07:04:12Z", [
                measured(.restingHr, 60.0, "bpm", 0.0), measured(.steps, 9000, "steps_per_day", -0.6),
                measured(.sleepDuration, 420, "min", 0.0), measured(.heartZoneMinutes, 420, "min_per_week", -2.4),
                measured(.vo2max, 47.6, "ml_kg_min", 0.0, expected: 47.6), measured(.sleepRegularity, 24.0, "min", 0.0),
            ]),
            week("2026-11-22", "2026-08-24", .preliminary, 26.2, 29, -2.8, 25.9, 28.3, .medium, 4, "2026-11-23T06:41:09Z", [
                measured(.restingHr, 60.8, "bpm", 0.0), measured(.steps, 8800, "steps_per_day", -0.5),
                measured(.sleepDuration, 425, "min", 0.0), measured(.heartZoneMinutes, 395, "min_per_week", -2.3),
                measured(.vo2max, 47.6, "ml_kg_min", 0.0, expected: 47.6), measured(.sleepRegularity, 27.0, "min", 0.0),
            ]),
            week("2026-11-15", "2026-08-17", .preliminary, 26.8, 29, -2.2, 26.4, 29.4, .medium, 3, "2026-11-16T07:12:30Z", [
                measured(.restingHr, 61.5, "bpm", 0.1), measured(.steps, 8300, "steps_per_day", -0.2),
                measured(.sleepDuration, 430, "min", 0.0), measured(.heartZoneMinutes, 340, "min_per_week", -2.2),
                measured(.vo2max, 47.6, "ml_kg_min", 0.0, expected: 47.6), measured(.sleepRegularity, 32.0, "min", 0.1),
            ]),
            week("2026-11-08", "2026-08-10", .preliminary, 27.2, 29, -1.8, 26.6, 30.6, .medium, 2, "2026-11-09T06:55:48Z", [
                measured(.restingHr, 62.0, "bpm", 0.1), measured(.steps, 8100, "steps_per_day", -0.1),
                measured(.sleepDuration, 410, "min", 0.0), measured(.heartZoneMinutes, 300, "min_per_week", -2.1),
                measured(.vo2max, 47.6, "ml_kg_min", 0.0, expected: 47.6), measured(.sleepRegularity, 36.0, "min", 0.3),
            ]),
        ],
        modelVersion: "2026.11.3")

    /// `preliminary`: 2 valid weeks, a 41-year-old older than the calendar age (+3.4), no `trend`, a wide range, `medium`
    /// confidence at best, three options ranked by effort. VO₂ max and regularity are `missing`.
    static let preliminary = RyftAge(
        status: .preliminary, age: 44.4, chronologicalAge: 41, delta: 3.4,
        interval: RyftAgeInterval(low: 42.7, high: 46.1, level: 90), confidence: .medium, trend: nil,
        window: RyftAgeWindow(from: "2026-09-02", to: "2026-12-01", days: 91, weeks: 13, validWeeks: 2, countedDays: 6),
        components: [
            measured(.restingHr, 68.0, "bpm", 0.4),
            measured(.steps, 4500, "steps_per_day", 2.2),
            measured(.sleepDuration, 330, "min", 0.8),
            measured(.heartZoneMinutes, 60, "min_per_week", 0.0),
            missing(.vo2max, "ml_kg_min", [.vo2maxReading]),
            missing(.sleepRegularity, "min", [.moreNights]),
        ],
        options: [
            RyftAgeOption(input: .sleepDuration, current: 330, target: 350, unit: "min", yearsGained: 0.5, age: 43.9),
            RyftAgeOption(input: .steps, current: 4500, target: 5200, unit: "steps_per_day", yearsGained: 0.4, age: 44.0),
            RyftAgeOption(input: .heartZoneMinutes, current: 60, target: 150, unit: "min_per_week", yearsGained: 0.5, age: 43.9),
        ],
        history: [
            week("2026-11-29", "2026-08-31", .preliminary, 44.3, 41, 3.3, 42.5, 46.2, .medium, 2, "2026-11-30T06:58:44Z", [
                measured(.restingHr, 67.5, "bpm", 0.4), measured(.steps, 4400, "steps_per_day", 2.2),
                measured(.sleepDuration, 335, "min", 0.7), measured(.heartZoneMinutes, 55, "min_per_week", 0.0),
                missing(.vo2max, "ml_kg_min", [.vo2maxReading]), missing(.sleepRegularity, "min", [.moreNights]),
            ]),
        ],
        modelVersion: "2026.11.3")

    /// A morning check-in and no watch at night: resting heart rate and heart-zone minutes are `missing`, sleep and
    /// regularity `estimated` from the check-in, three points so `low` confidence; the age is still shown.
    static let checkInOnly = RyftAge(
        status: .ok, age: 33.8, chronologicalAge: 32, delta: 1.8,
        interval: RyftAgeInterval(low: 32.5, high: 35.3, level: 90), confidence: .low, trend: 0.3,
        window: RyftAgeWindow(from: "2026-08-31", to: "2026-11-29", days: 91, weeks: 13, validWeeks: 5, countedDays: 31),
        components: checkInComponents,
        options: [
            RyftAgeOption(input: .steps, current: 6800, target: 7400, unit: "steps_per_day", yearsGained: 0.4, age: 33.4),
        ],
        history: [
            week("2026-11-29", "2026-08-31", .ok, 33.8, 32, 1.8, 32.5, 35.3, .low, 5, "2026-11-30T06:31:27Z", checkInComponents),
        ],
        modelVersion: "2026.11.3")

    /// No `sex` (or `unspecified`) and no weight: `vo2max` is `missing` with `needs` `sex`, `weight`; nothing else changes
    /// and `confidence` stays `high` (VO₂ max never lowers it).
    static let noSexOrWeight = RyftAge(
        status: .ok, age: 33.6, chronologicalAge: 36, delta: -2.4,
        interval: RyftAgeInterval(low: 32.7, high: 35.0, level: 90), confidence: .high, trend: -0.1,
        window: RyftAgeWindow(from: "2026-09-03", to: "2026-12-02", days: 91, weeks: 13, validWeeks: 5, countedDays: 33),
        components: [
            measured(.restingHr, 54.8, "bpm", 0.0),
            measured(.steps, 11200, "steps_per_day", -0.6),
            measured(.sleepDuration, 455, "min", 0.0),
            measured(.heartZoneMinutes, 340, "min_per_week", -2.2),
            missing(.vo2max, "ml_kg_min", [.sex, .weight]),
            measured(.sleepRegularity, 38.0, "min", 0.4),
        ],
        options: [
            RyftAgeOption(input: .heartZoneMinutes, current: 340, target: 380, unit: "min_per_week", yearsGained: 0.1, age: 33.5),
        ],
        history: [
            week("2026-11-29", "2026-08-31", .ok, 33.7, 36, -2.3, 32.8, 35.2, .high, 5, "2026-11-30T06:12:09Z", [
                measured(.restingHr, 54.6, "bpm", 0.0), measured(.steps, 11000, "steps_per_day", -0.6),
                measured(.sleepDuration, 452, "min", 0.0), measured(.heartZoneMinutes, 320, "min_per_week", -2.1),
                missing(.vo2max, "ml_kg_min", [.sex, .weight]), measured(.sleepRegularity, 39.0, "min", 0.4),
            ]),
        ],
        modelVersion: "2026.11.3")

    /// Heart-zone minutes `limited` (a watch worn mostly at night): the value counts, `needs` `daytime_heart_rate`, and
    /// `confidence` is `medium`. VO₂ max 38.0 against 35.8 expected.
    static let limitedHeartZones = RyftAge(
        status: .ok, age: 32.7, chronologicalAge: 35, delta: -2.3,
        interval: RyftAgeInterval(low: 31.6, high: 34.3, level: 90), confidence: .medium, trend: -0.2,
        window: RyftAgeWindow(from: "2026-09-04", to: "2026-12-03", days: 91, weeks: 13, validWeeks: 5, countedDays: 32),
        components: [
            measured(.restingHr, 57.0, "bpm", 0.0),
            measured(.steps, 7500, "steps_per_day", 0.3),
            measured(.sleepDuration, 480, "min", 0.0),
            RyftAgeComponent(input: .heartZoneMinutes, value: 250, unit: "min_per_week", years: -1.9, state: .limited,
                             quality: .measured, source: .appleHealth, needs: [.daytimeHeartRate]),
            measured(.vo2max, 38.0, "ml_kg_min", -0.8, expected: 35.8),
            measured(.sleepRegularity, 33.0, "min", 0.1),
        ],
        options: [
            RyftAgeOption(input: .steps, current: 7500, target: 8200, unit: "steps_per_day", yearsGained: 0.4, age: 32.3),
            RyftAgeOption(input: .heartZoneMinutes, current: 250, target: 290, unit: "min_per_week", yearsGained: 0.1, age: 32.6),
        ],
        history: [
            week("2026-11-29", "2026-08-31", .ok, 32.9, 35, -2.1, 31.8, 34.6, .medium, 5, "2026-11-30T06:20:41Z", [
                measured(.restingHr, 57.2, "bpm", 0.0), measured(.steps, 7400, "steps_per_day", 0.4),
                measured(.sleepDuration, 478, "min", 0.0),
                RyftAgeComponent(input: .heartZoneMinutes, value: 245, unit: "min_per_week", years: -1.9, state: .limited,
                                 quality: .measured, source: .appleHealth, needs: [.daytimeHeartRate]),
                measured(.vo2max, 38.0, "ml_kg_min", -0.8, expected: 35.8), measured(.sleepRegularity, 34.0, "min", 0.2),
            ]),
        ],
        modelVersion: "2026.11.3")

    static let floor: RyftAge = {
        let interval = RyftAgeInterval(low: 18.0, high: 19.0, level: 90)
        let components = [
            measured(.restingHr, 56.0, "bpm", 0.0),
            measured(.steps, 9500, "steps_per_day", -0.6),
            measured(.sleepDuration, 480, "min", 0.0),
            measured(.heartZoneMinutes, 520, "min_per_week", -2.7),
            missing(.vo2max, "ml_kg_min", [.vo2maxReading]),
            missing(.sleepRegularity, "min", [.moreNights]),
        ]
        let week = RyftAgeWeek(weekEnd: "2026-11-29", windowFrom: "2026-08-31", status: .preliminary,
                               age: 18.0, chronologicalAge: 19, delta: -3.3, interval: interval, confidence: .medium,
                               validWeeks: 2, floorApplied: true, components: components, modelVersion: "2026.11.3",
                               computedAt: DateParsing.rfc3339("2026-11-30T07:15:22Z") ?? .distantPast)
        return RyftAge(status: .preliminary, age: 18.0, chronologicalAge: 19, delta: -3.3, interval: interval, confidence: .medium,
                       window: RyftAgeWindow(from: "2026-08-31", to: "2026-11-29", days: 91, weeks: 13, validWeeks: 2, countedDays: 6),
                       floorApplied: true, components: components, history: [week], modelVersion: "2026.11.3")
    }()

    /// Locked, `not_enough_data`: 1 valid week of the 2 a preliminary age needs (5 for a full one).
    static let lockedNotEnoughData = RyftAge(
        status: .locked,
        window: RyftAgeWindow(from: "2026-08-31", to: "2026-11-29", days: 91, weeks: 13, validWeeks: 1, countedDays: 3),
        locked: RyftAgeLocked(reason: .notEnoughData,
                              progress: RyftAgeProgress(validWeeks: 1, weeksForPreliminary: 2, weeksForFull: 5)))

    /// Locked, `birth_year_missing`: no health data was read, no window, no progress, `history` is `[]`.
    static let lockedBirthYearMissing = RyftAge(
        status: .locked, locked: RyftAgeLocked(reason: .birthYearMissing, progress: nil))

    /// `{"status":"unavailable"}`: the account is not yet in its 19th calendar year. Shows nothing at all.
    static let unavailable = RyftAge(status: .unavailable)

    /// The original eight cases pinned by the wire contract tests.
    static let all: [(name: String, age: RyftAge)] = [
        ("ok", ok), ("preliminary", preliminary), ("checkInOnly", checkInOnly), ("noSexOrWeight", noSexOrWeight),
        ("limitedHeartZones", limitedHeartZones), ("lockedNotEnoughData", lockedNotEnoughData),
        ("lockedBirthYearMissing", lockedBirthYearMissing), ("unavailable", unavailable),
    ]

    // MARK: building blocks

    private static let checkInComponents: [RyftAgeComponent] = [
        missing(.restingHr, "bpm", [.watchRestingHr]),
        measured(.steps, 6800, "steps_per_day", 0.7),
        RyftAgeComponent(input: .sleepDuration, value: 450, unit: "min", years: 0.0, state: .ok, quality: .estimated,
                         source: .checkIn, needs: [.watchSleep]),
        missing(.heartZoneMinutes, "min_per_week", [.daytimeHeartRate]),
        missing(.vo2max, "ml_kg_min", [.vo2maxReading]),
        RyftAgeComponent(input: .sleepRegularity, value: 52.0, unit: "min", years: 1.1, state: .ok, quality: .estimated,
                         source: .checkIn, needs: [.watchSleep]),
    ]

    /// An input counted from Apple Health, nothing to do.
    private static func measured(_ input: RyftAgeInput, _ value: Double, _ unit: String, _ years: Double,
                                 expected: Double? = nil) -> RyftAgeComponent {
        RyftAgeComponent(input: input, value: value, unit: unit, years: years, state: .ok, quality: .measured,
                         source: .appleHealth, needs: [], expected: expected)
    }

    /// An input that is not counted: no value, no source, 0 years, and what would make it present.
    private static func missing(_ input: RyftAgeInput, _ unit: String, _ needs: [RyftAgeNeed]) -> RyftAgeComponent {
        RyftAgeComponent(input: input, value: nil, unit: unit, years: 0.0, state: .missing, quality: .missing,
                         source: nil, needs: needs)
    }

    private static func week(_ end: String, _ from: String, _ status: RyftAgeStatus, _ age: Double, _ chronological: Int,
                             _ delta: Double, _ low: Double, _ high: Double, _ confidence: RyftAgeConfidence,
                             _ validWeeks: Int, _ computedAt: String, _ components: [RyftAgeComponent]) -> RyftAgeWeek {
        RyftAgeWeek(weekEnd: end, windowFrom: from, status: status, age: age, chronologicalAge: chronological, delta: delta,
                    interval: RyftAgeInterval(low: low, high: high, level: 90), confidence: confidence,
                    validWeeks: validWeeks, floorApplied: false, components: components, modelVersion: "2026.11.3",
                    computedAt: DateParsing.rfc3339(computedAt) ?? .distantPast)
    }
}
