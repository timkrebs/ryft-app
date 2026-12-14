#if DEBUG
import Foundation

/// Device content shared by 116:494 and the presenting screen of 125:483.
struct DirectionDeviceFixtures {
    static let device = DirectionDeviceFixtures()
    let train = DirectionTrainFixture()
    let fuel = DirectionFuelFixture()
    let health = DirectionHealthFixture()
    // 2026-12-12 00:00 UTC. Keep the fixture's day and clock independent of the host time zone.
    let day = Date(timeIntervalSince1970: 1_797_033_600)
    let recovery = 82
    let strain = 12
    let optimalRange = 64...91
    let hrv = 68
    let delta = 9
    var comparisonDays = 7
    let sleepScore = 91
    let sleepDuration = Duration.seconds(7 * 3600 + 32 * 60)
    let bedBy = DateComponents(hour: 22, minute: 50)
    let sleepTicks = [DateComponents(hour: 23, minute: 38), DateComponents(hour: 3, minute: 0), DateComponents(hour: 7, minute: 10)]
    let workoutMinutes = 55
    let exertion = 7
    let breakfastEnergy = 420

    // 131:483–497, heights in the 50 pt HRV plot.
    let barHeights: [CGFloat] = [7.5, 12.4, 7.5, 17.3, 12.4, 22.2, 17.3, 12.4, 22.2, 27.1, 22.2, 32, 27.1, 41.8, 46.7]

    // Start of each stage in the 284 pt-wide 116:722 vector.
    let stages: [(start: CGFloat, stage: DirectionSleepStage)] = [
        (0, .light), (19.6, .deep), (46.4, .light), (66.1, .rem), (85.7, .light), (105.4, .deep),
        (130.4, .light), (148.3, .rem), (169.7, .awake), (175, .light), (198.3, .deep), (219.7, .light),
        (234, .rem), (253.6, .awake), (259, .light), (271.5, .rem),
    ]

    static func content(for scenario: DirectionScenario) -> Self {
        switch scenario {
        case .device: .device
        default: .device // The other scenarios acquire their frame fixtures in later slices.
        }
    }

    static func dateLocale(_ locale: Locale) -> Locale {
        Locale(identifier: locale.language.languageCode == .german ? "de_DE" : "en_US")
    }

    func dateLabel(locale: Locale, on date: Date? = nil) -> String {
        let formatter = DateFormatter()
        formatter.locale = Self.dateLocale(locale)
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .gmt
        formatter.dateFormat = locale.language.languageCode == .german ? "EEE, d. MMM" : "EEE, MMM d"
        return formatter.string(from: date ?? day)
    }

    func clock(_ components: DateComponents) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let date = calendar.date(byAdding: components, to: day) ?? day
        let format: Date.FormatString = "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)"
        return date.formatted(.verbatim(format, locale: .current, timeZone: .gmt, calendar: calendar))
    }

    func durationLabel(locale: Locale) -> String {
        DirectionDetailFormat.duration(minutes: Int(sleepDuration.components.seconds / 60), locale: locale)
    }

    func performanceCaption(locale: Locale) -> String {
        let format = Bundle.main.localizedString(forKey: "12_vs_prior_7d", value: nil, table: "Direction", localizations: [locale.language])
        return String(format: format, locale: locale, DirectionDetailFormat.percentChange(train.performanceDelta, locale: locale),
                      Self.integer(comparisonDays, locale: locale))
    }

    func signedDelta(locale: Locale) -> String { DirectionDetailFormat.percentChange(delta, locale: locale) }

    static func integer(_ value: Int, locale: Locale) -> String {
        value.formatted(IntegerFormatStyle<Int>(locale: locale))
    }

    static func percent(_ value: Int, locale: Locale) -> String { value.formatted(.percent.scale(1).locale(locale)) }
}

enum DirectionSleepStage: Int, CaseIterable {
    case awake, rem, light, deep
}
#endif
