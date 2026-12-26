#if DEBUG
import Foundation

/// Reproduces the supplied example calendar only. An unknown race duration has no training minutes.
struct RaceWeekRun: Equatable {
    enum Kind: String { case easy, walk, long, tempo, race }
    let kind: Kind
    let minutes: Int
    var repeats: Int? { kind == .tempo ? (minutes - 10) / 5 : nil }

    func name(_ locale: Locale = .current) -> String {
        DirectionDetailFormat.text("race_week_" + kind.rawValue, locale: locale)
    }

    func amount(_ draft: RaceDraft, locale: Locale = .current) -> String {
        kind == .race ? draft.eventLength(locale) : DirectionDetailFormat.text("race_week_min", locale: locale, minutes)
    }
}

extension RaceDraft {
    func run(_ week: Int, _ day: Int) -> RaceWeekRun? {
        guard valid, week >= 1, week <= weeks, (0 ... 6).contains(day) else { return nil }
        if week == weeks, day == 6 { return RaceWeekRun(kind: .race, minutes: 0) }
        guard days.contains(day) else { return nil }
        let base: RaceWeekRun.Kind = experience == 0 ? .walk : .easy
        if week == weeks { return day == long || day >= 5 ? nil : RaceWeekRun(kind: base, minutes: 15) }
        let recovery = week.isMultiple(of: 4) || week == weeks - 1
        let first = days.first { $0 != long && !isAdjacent($0, long) }
        let fast = day == first && !light && target != 0 && experience > 0 && week > 1 && !recovery
        let far = day == long
        var duration = (far ? 25 + distance * 10 : 15) + experience * 10 + ((week - 1) / 2) * 5
        if fast { duration += 10 }
        if recovery { duration -= 10 }
        if light { duration -= 5 }
        if days.count > 3 { duration -= 5 }
        return RaceWeekRun(kind: far ? .long : (fast ? .tempo : base), minutes: max(15, min(duration, far ? 100 : limit)))
    }

    func total(_ week: Int) -> Int {
        (0 ... 6).compactMap { run(week, $0)?.minutes }.reduce(0, +)
    }

    func session(_ week: Int, _ day: Int) -> String? {
        guard let item = run(week, day) else { return nil }
        return item.name() + " · " + item.amount(self)
    }

    func isAdjacent(_ a: Int, _ b: Int) -> Bool { [1, 6].contains(abs(a - b)) }

    func replacing(_ day: Int) -> RaceDraft? {
        guard days.contains(day), valid else { return nil }
        let others = days.filter { $0 != day }
        func score(_ candidate: Int) -> Int {
            10 * others.filter { isAdjacent($0, candidate) }.count + abs(candidate - day)
        }
        let free = (0 ... 6).filter { !days.contains($0) }
        guard let next = free.min(by: { score($0) < score($1) }) else { return nil }
        var copy = self
        copy.days = (others + [next]).sorted()
        if long == day { copy.long = next }
        return copy
    }

    func togglingRun(_ day: Int) -> RaceDraft? {
        guard valid, (0 ... 6).contains(day) else { return nil }
        var copy = self
        if days.contains(day) {
            copy.days.removeAll { $0 == day }
            if day == long, let last = copy.days.last { copy.long = last }
        } else {
            copy.days = (days + [day]).sorted()
        }
        return copy.valid ? copy : nil
    }

    func spread() -> RaceDraft {
        let pattern: [Int]
        switch days.count {
        case 2: pattern = [2, 6]
        case 3: pattern = [1, 3, 6]
        case 4: pattern = [0, 2, 4, 6]
        case 5: pattern = [0, 1, 3, 4, 6]
        default: return self
        }
        var copy = self
        copy.days = pattern.map { ($0 + long + 1) % 7 }.sorted()
        return copy
    }

    func stage(_ week: Int, locale: Locale = .current) -> String {
        let key: String
        switch week {
        case weeks: key = "raceweek"
        case weeks - 1: key = "fresh"
        case _ where week.isMultiple(of: 4): key = "recovery"
        case ...2: key = "start"
        default: key = week <= weeks / 2 ? "build" : "prepare"
        }
        return DirectionDetailFormat.text("race_week_" + key, locale: locale)
    }

    func eventLength(_ locale: Locale = .current) -> String {
        DirectionDetailFormat.text("race_week_distance_\(distance)", locale: locale)
    }

    func date(_ week: Int, _ day: Int) -> String { raceDate(week, day, locale: .current) }

    func raceDate(_ week: Int, _ day: Int, locale: Locale) -> String {
        let calendar = Calendar(identifier: .gregorian)
        guard (1 ... 12).contains(week), (0 ... 6).contains(day),
              let start = calendar.date(from: DateComponents(year: 2027, month: 1, day: 4, hour: 12)),
              let value = calendar.date(byAdding: .day, value: (week - 1) * 7 + day, to: start) else { return "" }
        let month = calendar.component(.month, from: value)
        return DirectionDetailFormat.text("race_week_date_\(month)", locale: locale, calendar.component(.day, from: value))
    }

    func weekdayName(_ day: Int, full: Bool = false, locale: Locale = .current) -> String {
        DirectionDetailFormat.text(full ? "race_week_full_\(day)" : "race_week_day_\(day)", locale: locale)
    }
}
#endif
