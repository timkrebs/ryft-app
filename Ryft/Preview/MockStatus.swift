import Foundation

/// The demo platform's status periods (API.md → `PUT /v1/me/status`, D332): the same painting rules as the server, on whole
/// days, so Demo, previews and tests show what a real account would. Value type; `MockPlatformAPI` keeps one under its lock.
struct MockStatusPeriods: Equatable, Sendable {
    /// Newest `from` first, never overlapping, never `normal`.
    private(set) var periods: [StatusPeriod] = []

    init(_ periods: [StatusPeriod] = []) {
        self.periods = periods.sorted { $0.from > $1.from }
    }

    /// The state on `today` (the account's local day).
    func state(today: String) -> StatusState {
        let current = periods.first { $0.covers(today) }
        return StatusState(status: current?.status ?? .normal, current: current, periods: periods)
    }

    /// Whether a status other than normal covers `day`.
    func hasStatus(on day: String) -> Bool { periods.contains { $0.covers(day) } }

    mutating func removeAll() { periods = [] }

    /// Paints `[from, until]` (`until: nil` = every day from `from` on) with `status`; `.normal` paints "no status". What was
    /// stored on those days is replaced: a period that started earlier ends the day before `from`, one inside the range is
    /// removed, one that runs past `until` starts the day after it unless it has the same status (then `until` ends it), and
    /// a period of the same status that ends the day before `from` or covers it is joined with the painted one. Every
    /// period a write created or changed gets `now` as `updated_at`. `from` and `until` are valid days, `until` ≥ `from`.
    mutating func paint(_ status: AthleteStatus, from: String, until: String?, now: Date) {
        guard let paintFrom = Self.number(from) else { return }
        let paintUntil = until.flatMap(Self.number) ?? Int.max
        var kept: [StatusPeriod] = []
        var start = paintFrom
        for period in periods {
            guard let pf = Self.number(period.from) else { continue }
            let pu = period.until.flatMap(Self.number) ?? Int.max
            let same = !status.isNormal && period.status == status
            if pu < paintFrom - (same ? 1 : 0) || pf > paintUntil {
                kept.append(period)
                continue
            }
            if same {
                // Joined: it keeps its earlier start; nothing of it is left after `until`.
                start = min(start, pf)
                continue
            }
            if pf < paintFrom {
                kept.append(StatusPeriod(status: period.status, from: period.from, until: Self.string(paintFrom - 1),
                                         updatedAt: now))
            }
            if pu > paintUntil {
                kept.append(StatusPeriod(status: period.status, from: Self.string(paintUntil + 1), until: period.until,
                                         updatedAt: now))
            }
        }
        if !status.isNormal {
            kept.append(StatusPeriod(status: status, from: Self.string(start), until: until, updatedAt: now))
        }
        periods = kept.sorted { $0.from > $1.from }
    }

    // MARK: whole days

    private static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// Days since 1970-01-01 of a strict `YYYY-MM-DD`; `nil` for anything else.
    static func number(_ day: String) -> Int? {
        guard let date = DayFormat.date(from: day, calendar: utc) else { return nil }
        return Int((date.timeIntervalSince1970 / 86_400).rounded())
    }

    static func string(_ number: Int) -> String {
        DayFormat.string(from: Date(timeIntervalSince1970: TimeInterval(number) * 86_400), calendar: utc)
    }

    /// `day` moved by `days` (a valid `YYYY-MM-DD` in, one out).
    static func shift(_ day: String, by days: Int) -> String? {
        number(day).map { string($0 + days) }
    }
}
