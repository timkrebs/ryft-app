import Foundation

/// A duration and a day classification are independent facts. A missing duration is never a measured zero.
struct ProfileWeekData {
    struct Day: Identifiable {
        let date: Date
        let minutes: Int?
        let active: Bool?
        var id: Date { date }

        init(date: Date, minutes: Int?, active: Bool? = nil) {
            self.date = date
            self.minutes = minutes.flatMap { $0 >= 0 ? $0 : nil }
            self.active = active
        }
    }

    let days: [Day]
    let calendar: Calendar
    let goalTitle: String?
    let retry: (() async -> Void)?

    init(days: [Day] = [], calendar: Calendar = .current, goalTitle: String? = nil, retry: (() async -> Void)? = nil) {
        self.calendar = calendar
        self.days = days.count == 7 && zip(days, days.dropFirst()).allSatisfy { first, second in
            guard let next = calendar.date(byAdding: .day, value: 1, to: first.date) else { return false }
            return calendar.isDate(next, inSameDayAs: second.date)
        } ? days : []
        self.goalTitle = goalTitle
        self.retry = retry
    }

    var activeCount: Int? {
        guard days.count == 7, days.allSatisfy({ $0.active != nil }) else { return nil }
        return days.filter { $0.active == true }.count
    }

    var measured: Int { days.compactMap(\.minutes).count }

    var total: Int? {
        guard measured > 0 else { return nil }
        var result = 0
        for minutes in days.compactMap(\.minutes) {
            let sum = result.addingReportingOverflow(minutes)
            guard !sum.overflow else { return nil }
            result = sum.partialValue
        }
        return result
    }

    func fraction(_ day: Day) -> Double? {
        guard let minutes = day.minutes, let maximum = days.compactMap(\.minutes).max() else { return nil }
        return maximum > 0 ? min(1, Double(minutes) / Double(maximum)) : 0
    }

    #if DEBUG
    static var preview: ProfileWeekData {
        let calendar = Calendar(identifier: .gregorian)
        let minutes = [8, 25, 0, 16, 19, 0, 42]
        let active = [true, true, false, true, true, false, true]
        let days = minutes.indices.compactMap { index -> Day? in
            guard let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 6 + index)) else { return nil }
            return Day(date: date, minutes: minutes[index], active: active[index])
        }
        return ProfileWeekData(days: days, calendar: calendar)
    }
    #endif
}

#if DEBUG
/// The profile card represents progress *within* the current level. No thresholds are interpolated between levels.
struct ProfileWeekProgress: Equatable {
    let level: Int
    let fraction: Double?
    let remaining: Int?
    var maximum: Bool { level == 30 }

    init(level: Int, earned: Int?, lower: Int?, upper: Int?) {
        self.level = level
        guard (1..<30).contains(level), let lower, let earned, let upper,
              lower >= 0, earned >= 0, upper > lower else {
            fraction = nil
            remaining = nil
            return
        }
        fraction = min(1, max(0, Double(earned - lower) / Double(upper - lower)))
        remaining = max(0, upper - earned)
    }

    init(sample: CompanionSample, override: Int?) {
        let level = override ?? sample.level
        let matched = level == sample.level
        let lower: Int? = switch level {
        case 9: 450
        case 10: 500
        default: nil
        }
        self.init(level: level, earned: matched ? sample.total : nil, lower: lower,
                  upper: matched ? sample.total + sample.remaining : nil)
    }
}
#endif
