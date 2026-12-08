import Foundation

/// Formats the platform's values without recomputing the age or its contributions.
struct RyftAgeCopy {
    enum InputKind { case measured, estimated, missing }

    struct Counts: Equatable, Sendable {
        var measured = 0
        var estimated = 0
        var missing = 0
    }

    struct InputRow {
        let title: String
        let contribution: String
        let value: String?
        let note: String?
        let spoken: String
        let kind: InputKind
    }

    let locale: Locale

    static let methodTitle: LocalizedStringResource = "How this is calculated"
    static let profileHint: LocalizedStringResource = "Opens your profile"
    static let birthYearCaption: LocalizedStringResource =
        "RYFT Age compares your habits with what is typical, in years. It is for adults."

    func decimal(_ value: Double) -> String {
        value.formatted(.number.served(digits: 1).locale(locale))
    }

    func integer(_ value: Int) -> String { value.formatted(IntegerFormatStyle<Int>.number.locale(locale)) }

    func years(_ value: Double, spoken: Bool = false) -> String {
        if value == 0 {
            return spoken ? String(localized: "no effect on your age", locale: locale) : String(localized: "no change", locale: locale)
        }
        let number = decimal(abs(value))
        return value < 0
            ? String(localized: "\(number) years younger", locale: locale)
            : String(localized: "\(number) years older", locale: locale)
    }

    func gap(_ delta: Double) -> String {
        let number = decimal(abs(delta))
        if delta < 0 { return String(localized: "Your habits are worth \(number) years younger than your calendar age.", locale: locale) }
        if delta > 0 { return String(localized: "Your habits are worth \(number) years older than your calendar age.", locale: locale) }
        return String(localized: "Your habits are worth the same as your calendar age.", locale: locale)
    }

    func spokenReading(_ reading: RyftAgePresentation.Reading) -> String {
        let age = decimal(reading.age)
        let calendarAge = integer(reading.calendarAge)
        if reading.delta == 0 {
            return String(localized: "RYFT Age: \(age) years, the same as your calendar age of \(calendarAge).", locale: locale)
        }
        return String(localized: "RYFT Age: \(age) years, \(years(reading.delta)) than your calendar age of \(calendarAge).", locale: locale)
    }

    func trend(_ value: Double) -> String {
        let number = decimal(abs(value))
        if value < 0 {
            return String(localized: "The last 28 days are worth \(number) years younger than your 13-week figure.", locale: locale)
        }
        if value > 0 {
            return String(localized: "The last 28 days are worth \(number) years older than your 13-week figure.", locale: locale)
        }
        return String(localized: "The last 28 days match your 13-week figure.", locale: locale)
    }

    func range(_ interval: RyftAgeInterval, includesUnit: Bool) -> String {
        let low = decimal(interval.low), high = decimal(interval.high)
        return includesUnit ? String(localized: "Range \(low) to \(high) years", locale: locale)
            : String(localized: "Range \(low) to \(high)", locale: locale)
    }

    func date(_ day: String, spoken: Bool = false) -> String {
        guard let date = DateParsing.rfc3339(day + "T00:00:00Z") else { return day }
        let style = Date.FormatStyle(locale: locale, timeZone: TimeZone(secondsFromGMT: 0) ?? .current)
        return date.formatted(style.day().month(spoken ? .wide : .abbreviated))
    }

    func heldDates(_ week: RyftAgeWeek, spoken: Bool = false) -> String {
        let from = date(week.windowFrom, spoken: spoken)
        let to = date(week.weekEnd, spoken: spoken)
        return String(localized: "\(from) to \(to)", locale: locale)
    }

    func lastUpdated(_ date: Date) -> String {
        let time = date.formatted(.dateTime.hour().minute().locale(locale))
        return String(localized: "Couldn't refresh. Last updated \(time).", locale: locale)
    }

    func floor(inSentence: Bool = true) -> String {
        inSentence ? String(localized: "RYFT Age doesn't go below 18.", locale: locale)
            : String(localized: "RYFT Age doesn't go below 18", locale: locale)
    }

    func preliminary(_ valid: Int) -> String {
        String(localized: "Preliminary: \(valid) of \(RyftAgePresentation.weeksForFull) weeks", locale: locale)
    }

    func weeksToFull(_ valid: Int, explainsRange: Bool) -> String {
        let remaining = max(0, RyftAgePresentation.weeksForFull - valid)
        if explainsRange {
            if remaining == 1 {
                return String(localized: "1 more week of data for a full age. Until then the range is wider.", locale: locale)
            }
            return String(localized: "\(remaining) more weeks of data for a full age. Until then the range is wider.", locale: locale)
        }
        if remaining == 1 { return String(localized: "1 more week of data for a full age.", locale: locale) }
        return String(localized: "\(remaining) more weeks of data for a full age.", locale: locale)
    }

    func confidence(_ level: RyftAgeConfidence) -> String {
        switch level {
        case .high: String(localized: "High confidence", locale: locale)
        case .medium: String(localized: "Medium confidence", locale: locale)
        case .low: String(localized: "Low confidence", locale: locale)
        }
    }

    func qualifiers(preliminary: Bool, confidence level: RyftAgeConfidence) -> [String] {
        var parts: [String] = []
        if preliminary { parts.append(String(localized: "Preliminary", locale: locale)) }
        if level != .high { parts.append(confidence(level)) }
        return parts
    }

    static func inputKind(_ component: RyftAgeComponent) -> InputKind {
        if component.state == .missing || component.quality == .missing { return .missing }
        if component.state == .limited || component.quality == .estimated { return .estimated }
        return .measured
    }

    private static let confidenceInputs: [RyftAgeInput] = [.restingHr, .steps, .sleepDuration, .heartZoneMinutes]

    static func confidenceCounts(_ components: [RyftAgeComponent]) -> Counts {
        var counts = Counts()
        for input in confidenceInputs {
            switch components.first(where: { $0.input == input }).map(inputKind) ?? .missing {
            case .measured: counts.measured += 1
            case .estimated: counts.estimated += 1
            case .missing: counts.missing += 1
            }
        }
        return counts
    }

    func confidenceReasons(_ age: RyftAge, level: RyftAgeConfidence) -> String {
        if level == .high {
            return String(localized: "Resting heart rate, steps, sleep and heart-zone minutes are all measured.", locale: locale)
        }
        var reasons: [String] = []
        for input in Self.confidenceInputs {
            let component = age.components.first { $0.input == input }
            switch (input, component.map(Self.inputKind) ?? .missing) {
            case (.restingHr, .missing):
                reasons.append(String(localized: "Resting heart rate is not counted.", locale: locale))
            case (.sleepDuration, .estimated):
                reasons.append(String(localized: "Sleep is estimated from your morning check-in.", locale: locale))
            case (.heartZoneMinutes, .missing):
                reasons.append(String(localized: "Heart-zone minutes are not counted.", locale: locale))
            case (.heartZoneMinutes, .estimated):
                reasons.append(String(localized: "Heart-zone minutes are limited: heart-rate data was thin.", locale: locale))
            default: break
            }
        }
        if age.status == .preliminary {
            reasons.append(String(localized: "This is a preliminary age, from fewer than 5 weeks of data.", locale: locale))
        }
        return reasons.joined(separator: " ")
    }

    func title(_ input: RyftAgeInput) -> String? {
        switch input {
        case .restingHr: String(localized: "Resting heart rate", locale: locale)
        case .steps: String(localized: "Steps", locale: locale)
        case .sleepDuration: String(localized: "Sleep", locale: locale)
        case .heartZoneMinutes: String(localized: "Heart-zone minutes", locale: locale)
        case .vo2max: String(localized: "Cardio fitness (VO₂ max)", locale: locale)
        case .sleepRegularity: String(localized: "Sleep regularity", locale: locale)
        default: nil
        }
    }

    func value(_ value: Double, for input: RyftAgeInput, expected: Double? = nil, spoken: Bool = false) -> String? {
        let whole = value.formatted(.number.served(digits: 0).locale(locale))
        let exact = decimal(value)
        switch input {
        case .restingHr:
            return spoken ? String(localized: "\(spokenNumber(value)) beats per minute", locale: locale)
                : String(localized: "\(exact) bpm", locale: locale)
        case .steps:
            return String(localized: "\(whole) a day", locale: locale)
        case .sleepDuration:
            if spoken { return duration(value, spoken: true).map { String(localized: "\($0) a night", locale: locale) } }
            guard let total = Self.wholeMinutes(value) else { return nil }
            let hours = total / 60, minutes = total % 60
            return minutes == 0 ? String(localized: "\(hours) h a night", locale: locale)
                : String(localized: "\(hours) h \(minutes) min a night", locale: locale)
        case .heartZoneMinutes:
            return spoken ? String(localized: "\(whole) minutes a week", locale: locale)
                : String(localized: "\(whole) min a week", locale: locale)
        case .vo2max:
            if let expected {
                return spoken
                    ? String(localized: "\(exact) millilitres per kilogram per minute, against \(decimal(expected)) expected", locale: locale)
                    : String(localized: "\(exact) ml/kg/min, against \(decimal(expected)) expected", locale: locale)
            }
            return spoken ? String(localized: "\(exact) millilitres per kilogram per minute", locale: locale)
                : String(localized: "\(exact) ml/kg/min", locale: locale)
        case .sleepRegularity:
            return spoken ? String(localized: "Varies by \(spokenNumber(value)) minutes", locale: locale)
                : String(localized: "Varies by \(exact) min", locale: locale)
        default: return nil
        }
    }

    private func spokenNumber(_ value: Double) -> String {
        value.formatted(.number.servedPrecision(.fractionLength(0...1)).locale(locale))
    }

    /// Whole minutes, or nil when `minutes` isn't a duration a day can hold (NaN, infinite, negative, more than a week):
    /// a checked conversion, never a trapping `Int(_:)`. `RyftAgePresentation` already refuses such answers.
    static func wholeMinutes(_ minutes: Double) -> Int? {
        guard minutes.isFinite, (0...10_080).contains(minutes) else { return nil }
        return Int(exactly: minutes.rounded(.towardZero))
    }

    private func duration(_ minutes: Double, spoken: Bool = false) -> String? {
        guard let total = Self.wholeMinutes(minutes) else { return nil }
        let hours = total / 60, remainder = total % 60
        if spoken {
            let hoursText = hours == 1 ? String(localized: "1 hour", locale: locale)
                : String(localized: "\(hours) hours", locale: locale)
            if remainder == 0 { return hoursText }
            return remainder == 1 ? String(localized: "\(hoursText) 1 minute", locale: locale)
                : String(localized: "\(hoursText) \(remainder) minutes", locale: locale)
        }
        return remainder == 0 ? String(localized: "\(hours) h", locale: locale)
            : String(localized: "\(hours) h \(remainder) min", locale: locale)
    }

    private func needLines(_ needs: [RyftAgeNeed]) -> [String] {
        let both = needs.contains(.sex) && needs.contains(.weight)
        var addedProfileLine = false
        return needs.compactMap { need in
            if both, need == .sex || need == .weight {
                guard !addedProfileLine else { return nil }
                addedProfileLine = true
                return String(localized: "Add your sex and weight in your profile to count this.", locale: locale)
            }
            switch need {
            case .sex: return String(localized: "Add your sex in your profile to count this.", locale: locale)
            case .weight: return String(localized: "Add your weight in your profile to count this.", locale: locale)
            case .vo2maxReading: return String(localized: "No VO₂ max reading yet. A watch that estimates it will add one.", locale: locale)
            case .consent: return String(localized: "Needs your consent to use your profile and fitness data.", locale: locale)
            case .watchRestingHr: return String(localized: "No resting heart rate yet. Wear your watch by day to add it.", locale: locale)
            case .watchSleep: return String(localized: "Wear your watch at night to measure it.", locale: locale)
            case .moreNights: return String(localized: "Needs at least 7 nights of sleep to count.", locale: locale)
            case .moreDays: return String(localized: "Needs at least 4 days of heart-zone minutes. New days fill it in.", locale: locale)
            case .daytimeHeartRate:
                return String(localized: "Little or no heart rate during the day. Wear your watch by day to add it.", locale: locale)
            default: return nil
            }
        }
    }

    private func source(_ component: RyftAgeComponent) -> String? {
        if component.quality == .estimated {
            switch component.source {
            case .checkIn?: return String(localized: "Estimated from your morning check-in.", locale: locale)
            case .both?: return String(localized: "Estimated: some nights are from your morning check-in.", locale: locale)
            default: break
            }
        }
        switch component.source {
        case .appleHealth?: return String(localized: "From Apple Health", locale: locale)
        case .checkIn?: return String(localized: "From your morning check-in", locale: locale)
        case .both?: return String(localized: "From Apple Health and your morning check-in", locale: locale)
        default: return nil
        }
    }

    func inputRow(_ component: RyftAgeComponent) -> InputRow? {
        guard let title = title(component.input) else { return nil }
        let kind = Self.inputKind(component)
        if kind == .missing {
            let needs = needLines(component.needs)
            let detail = needs.isEmpty ? String(localized: "Not enough data yet.", locale: locale) : needs.joined(separator: " ")
            return InputRow(title: title, contribution: String(localized: "Not counted", locale: locale), value: detail, note: nil,
                            spoken: String(localized: "\(title): not counted. \(detail)", locale: locale),
                            kind: kind)
        }

        let notes: [String]
        if component.state == .limited {
            let limited = String(localized: "Heart-rate data was thin, so the real value may be better. Wear your watch by day to fill it in.",
                                 locale: locale)
            notes = [limited] + needLines(component.needs.filter { $0 != .daytimeHeartRate })
        } else {
            notes = [source(component)].compactMap { $0 } + needLines(component.needs)
        }
        let visibleValue = component.value.flatMap { value($0, for: component.input, expected: component.expected) }
        let spokenValue = component.value.flatMap { value($0, for: component.input, expected: component.expected, spoken: true) }
        let phrase = years(component.years, spoken: true)
        let sentence = spokenValue.map { String(localized: "\(title): \($0), \(phrase)", locale: locale) }
            ?? String(localized: "\(title): \(phrase)", locale: locale)
        let spoken = notes.isEmpty ? sentence : ([sentence + "."] + notes).joined(separator: " ")
        return InputRow(title: title, contribution: years(component.years), value: visibleValue,
                        note: notes.isEmpty ? nil : notes.joined(separator: " "), spoken: spoken,
                        kind: kind)
    }

    func target(_ option: RyftAgeOption, spoken: Bool = false) -> String? {
        let number = option.target.formatted(.number.served(digits: 0).locale(locale))
        switch option.input {
        case .steps: return String(localized: "\(number) steps a day", locale: locale)
        case .sleepDuration:
            return duration(option.target, spoken: spoken).map { String(localized: "\($0) of sleep a night", locale: locale) }
        case .heartZoneMinutes: return String(localized: "\(number) heart-zone minutes a week", locale: locale)
        default: return nil
        }
    }

    func weeks(_ progress: RyftAgeProgress, spoken: Bool = false) -> String {
        let current = progress.validWeeks, target = progress.weeksForPreliminary
        return spoken ? String(localized: "\(current) of \(target) weeks of data", locale: locale)
            : String(localized: "\(current) of \(target) weeks", locale: locale)
    }

    func collecting(_ progress: RyftAgeProgress, explainsRange: Bool) -> String {
        let first = progress.weeksForPreliminary, full = progress.weeksForFull
        if explainsRange {
            return String(localized: "Your first RYFT Age appears after \(first) weeks of data. A full one takes \(full), with a narrower range.",
                          locale: locale)
        }
        return String(localized: "Your first RYFT Age appears after \(first) weeks of data. A full one takes \(full).", locale: locale)
    }

    static func progress(_ weeks: Int, toward target: Int) -> Double {
        target > 0 ? Double(weeks) / Double(target) : 0
    }
}
