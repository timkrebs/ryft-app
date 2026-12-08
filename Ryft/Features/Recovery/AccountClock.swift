import Foundation

/// The account's calendar for recovery check-in eligibility and history, coach brief days, and coaching age.
/// A check-in's times and the wake day they save to follow the phone's clock (D7, #178).
struct AccountClock {
    let timeZone: TimeZone

    init(accountTimeZone: String?, phone: TimeZone = .autoupdatingCurrent) {
        timeZone = accountTimeZone.flatMap(TimeZone.init(identifier:)) ?? phone
    }

    func day(at date: Date, shifting days: Int = 0) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let date = calendar.date(byAdding: .day, value: days, to: date) ?? date
        return SleepDialMath.pathDate(date, tzOffsetSec: timeZone.secondsFromGMT(for: date))
    }

    /// The latest picker day, expressed as a start of day on the phone's calendar.
    static func lastSelectableDay(at now: Date, accountTimeZone: String?, phoneCalendar: Calendar = .current) -> Date {
        let phoneToday = phoneCalendar.startOfDay(for: now)
        let accountClock = AccountClock(accountTimeZone: accountTimeZone, phone: phoneCalendar.timeZone)
        guard accountClock.timeZone != phoneCalendar.timeZone else { return phoneToday }
        let accountDay = accountClock.day(at: now)
        guard accountDay > DayFormat.string(from: phoneToday, calendar: phoneCalendar),
              let day = DayFormat.date(from: accountDay, calendar: phoneCalendar) else { return phoneToday }
        return phoneCalendar.startOfDay(for: day)
    }

    /// Coaching is available from the account calendar year in which the user turns 19.
    func establishesAdulthood(birthYear: Int, at date: Date) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return birthYear <= calendar.component(.year, from: date) - 19
    }
}
