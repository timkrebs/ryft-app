import Foundation

/// The account's calendar, for the two rules API.md states in the account's time zone: which wake days RYFT takes a
/// check-in for (the last 14, today included, never the future: `RecoveryCheckinStore.isEditableDay`, whose end is the
/// store's `today`) and the history range. It never composes a check-in's times: those, and the wake day they save to,
/// follow the phone's clock (D7, as #178 went back to the phone's clock for planner and alarms); nothing swaps this
/// clock in for the phone's later.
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

    /// Coaching uses the birth year as age evidence in the account's calendar.
    func establishesAdulthood(birthYear: Int, at date: Date) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return birthYear <= calendar.component(.year, from: date) - 18
    }
}
