import Foundation

/// The account's calendar for recovery wake days.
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
}
