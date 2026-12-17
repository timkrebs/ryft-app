import SwiftUI

enum DirectionSoreness: String, CaseIterable {
    case none, little = "a_little", lot = "a_lot"
}

enum DirectionSleepQuality: String, CaseIterable {
    case poor, ok = "sleep_quality_ok", good, great
}

/// What a person enters without a device: the morning check-in and a night's sleep. The entry forms edit it.
struct DirectionNoDeviceEntry: Equatable {
    var sleep: Int
    var rested: Int
    var soreness: DirectionSoreness
    var quality: DirectionSleepQuality
    /// Minutes after midnight.
    var bedtime: Int
    var wake: Int

    // Explicit, since other files build it (ci-quality trap 12).
    // swiftlint:disable:next unneeded_synthesized_initializer
    init(sleep: Int, rested: Int, soreness: DirectionSoreness, quality: DirectionSleepQuality, bedtime: Int, wake: Int) {
        self.sleep = sleep
        self.rested = rested
        self.soreness = soreness
        self.quality = quality
        self.bedtime = bedtime
        self.wake = wake
    }
}

/// What the no-device frames show: the readiness estimate from check-ins, the entered night and the week of entries.
struct DirectionNoDeviceData {
    let day: Date
    /// How long the check-in takes, in seconds.
    let checkInSeconds: Int
    let ratings: ClosedRange<Int>
    let readiness: Int
    let readinessEstimate: String
    let range: ClosedRange<Int>
    /// The bands and the needle on the 329 pt readiness track (0…1).
    let morningBand: ClosedRange<CGFloat>
    let checkedBand: ClosedRange<CGFloat>
    let needle: CGFloat
    let consistencyFill: CGFloat
    /// The entered night: minutes after midnight, minutes asleep and its quality.
    let bedtime: Int
    let wake: Int
    let asleep: Int
    let quality: DirectionSleepQuality
    let need: Int
    let debt: Int
    let windowMinutes: Int
    let consistentNights: Int
    let nights: Int
    let days: [LocalizedStringKey]
    let sleepBars: [CGFloat]
    let healthBars: [CGFloat]
    /// Ordinates measured upwards from the baseline.
    let trend: [Double]
    /// Yesterday's logged workout.
    let workoutType: String
    let workoutMinutes: Int
    let exertion: Int

    init(day: Date, checkInSeconds: Int, ratings: ClosedRange<Int>, readiness: Int, readinessEstimate: String, range: ClosedRange<Int>,
         morningBand: ClosedRange<CGFloat>, checkedBand: ClosedRange<CGFloat>, needle: CGFloat, consistencyFill: CGFloat, bedtime: Int, wake: Int, asleep: Int,
         quality: DirectionSleepQuality, need: Int, debt: Int, windowMinutes: Int, consistentNights: Int, nights: Int,
         days: [LocalizedStringKey], sleepBars: [CGFloat], healthBars: [CGFloat], trend: [Double], workoutType: String, workoutMinutes: Int, exertion: Int) {
        self.day = day
        self.checkInSeconds = checkInSeconds
        self.ratings = ratings
        self.readiness = readiness
        self.readinessEstimate = readinessEstimate
        self.range = range
        self.morningBand = morningBand
        self.checkedBand = checkedBand
        self.needle = needle
        self.consistencyFill = consistencyFill
        self.bedtime = bedtime
        self.wake = wake
        self.asleep = asleep
        self.quality = quality
        self.need = need
        self.debt = debt
        self.windowMinutes = windowMinutes
        self.consistentNights = consistentNights
        self.nights = nights
        self.days = days
        self.sleepBars = sleepBars
        self.healthBars = healthBars
        self.trend = trend
        self.workoutType = workoutType
        self.workoutMinutes = workoutMinutes
        self.exertion = exertion
    }

    func rangeLabel(locale: Locale) -> String {
        DirectionDetailFormat.text("estimate_range", locale: locale, range.lowerBound, range.upperBound)
    }

    var times: String {
        DirectionDetailFormat.text("sleep_time_range", DirectionDetailFormat.clock(minutes: bedtime), DirectionDetailFormat.clock(minutes: wake))
    }

    func sleepSummary(locale: Locale) -> String {
        DirectionDetailFormat.text("sleep_interval_and_quality", locale: locale,
                                   DirectionDetailFormat.clock(minutes: bedtime), DirectionDetailFormat.clock(minutes: wake),
                                   DirectionDetailFormat.text(String.LocalizationValue(quality.rawValue), locale: locale))
    }

    var consistency: String {
        DirectionDetailFormat.text("bedtime_consistency", windowMinutes.formatted(), consistentNights, nights)
    }
}

/// The no-device frames' live values. Missing readings stay optional all the way to the view.
struct DirectionNoDeviceReadings {
    struct Night {
        let minutes: Int
        let bedtime: Date
        let wake: Date
        let quality: String?

        // swiftlint:disable:next unneeded_synthesized_initializer
        init(minutes: Int, bedtime: Date, wake: Date, quality: String?) {
            self.minutes = minutes
            self.bedtime = bedtime
            self.wake = wake
            self.quality = quality
        }
    }

    let day: Date
    let calendar: Calendar
    let checkIn: CheckIn
    let readiness: Int?
    let confidence: String?
    let night: Night?
    let week: [Night?]
    let readinessWeek: [Double?]
    let need: Int?
    let debt: Int?
    let consistency: Int?
    let loggedWorkout: String?
    let canAddSleep: Bool

    enum CheckIn: Equatable { case unavailable, due, skipped, waiting, saved }

    // swiftlint:disable:next unneeded_synthesized_initializer
    init(day: Date, calendar: Calendar, checkIn: CheckIn, readiness: Int?, confidence: String?, night: Night?,
         week: [Night?], readinessWeek: [Double?], need: Int?, debt: Int?, consistency: Int?, loggedWorkout: String?, canAddSleep: Bool) {
        self.day = day
        self.calendar = calendar
        self.checkIn = checkIn
        self.readiness = readiness
        self.confidence = confidence
        self.night = night
        self.week = week
        self.readinessWeek = readinessWeek
        self.need = need
        self.debt = debt
        self.consistency = consistency
        self.loggedWorkout = loggedWorkout
        self.canAddSleep = canAddSleep
    }
}
