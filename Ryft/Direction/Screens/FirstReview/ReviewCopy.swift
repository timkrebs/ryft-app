import Foundation

struct ReviewCopy {
    let data: ReviewData
    let session: ReviewSession
    let locale: Locale

    func callAsFunction(_ key: String, _ args: CVarArg...) -> String {
        String(format: DirectionUnwiredNotice.localized("recap_" + key, locale: locale), locale: locale, arguments: args)
    }

    var metric: ReviewMetric { session.metric }
    var slot: Int { session.period }
    var name: String? { data.trail.companion?.name }

    func label(_ choice: ReviewMetric) -> String { self(["sleep", "workouts", "steps"][choice.rawValue]) }
    func period(_ i: Int) -> String { self("period", 1 + 30 * i, 30 + 30 * i) }

    func date(_ date: Date) -> String {
        var style = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale)
        style.timeZone = data.zone
        return date.formatted(style)
    }

    func dates(_ i: Int) -> String {
        guard data.dates.count == 90 else { return "–" }
        return date(data.dates[i * 30]) + " – " + date(data.dates[i * 30 + 29])
    }

    func number(_ value: Double) -> String { value.formatted(.number.served(digits: 0).locale(locale)) }

    func value(_ i: Int? = nil, compact: Bool = false) -> String {
        guard let value = data.sample(metric, i).value else { return "–" }
        if metric != .sleep { return number(value) }
        let minutes = Int(value.rounded())
        let minute = String(format: "%02d", minutes % 60)
        return compact ? "\(minutes / 60) h \(minute)" : self("time", minutes / 60, minute)
    }

    var introStatus: String {
        if !data.refreshing.isEmpty { return self("wait") }
        return self(data.failures.isEmpty ? "empty" : "failed")
    }

    /// A failed read cannot establish a zero-day sample. Confirmed cached observations remain usable.
    private var readStatus: String? {
        if data.refreshing.contains(metric) { return self("wait") }
        return data.failures.contains(metric) ? self("failed") : nil
    }

    var hasExplanation: Bool {
        readStatus == nil || data.sample(metric, slot).value != nil
    }

    func sample(_ i: Int) -> String {
        if data.sample(metric, i).value == nil, readStatus != nil { return "–" }
        let n = metric == .workouts ? data.trail.days.reversed().dropFirst(i * 30).prefix(30).filter { $0.status == .filled }.count
            : data.sample(metric, i).count
        let key = (n == 1 ? "single" : "count") + metric.suffix
        return self(key, n)
    }

    func change(_ choice: ReviewMetric, _ part: Int) -> String {
        guard let delta = data.difference(choice, part) else { return self("missing") }
        if delta == 0 { return self("equal") }
        let magnitude = abs(delta)
        let digits = magnitude < 0.5 ? "<1" : number(magnitude)
        let key = (digits == "1" ? "one" : "unit") + choice.suffix
        return self(key, (delta < 0 ? "−" : "+") + digits)
    }

    var explanation: String {
        guard data.sample(metric, slot).value != nil else { return readStatus ?? self("empty") }
        let title = metric == .workouts && data.sample(metric, slot).value == 1
            ? self("singleWorkout") : self("line\(metric.suffix)", value(slot), sample(slot))
        guard data.difference(metric, slot) != nil else { return title + "\n" + self("missing") }
        let sparse = [0, slot == 0 ? 2 : slot].contains { data.sample(metric, $0).count == 1 }
        let comparison = self(slot == 0 ? "base" : "diff") + " · " + change(metric, slot)
        return title + "\n" + comparison + (sparse ? "\n" + self("sparse") : "")
    }

    func question(_ i: Int) -> String { self(["q\(metric.suffix)", "calc", "idea"][i]) }

    func answer(_ i: Int) -> String {
        let key = metric.suffix
        let sample = data.sample(metric)
        let times = (0..<3).map { metric == .workouts ? value($0) : self.sample($0) }
        switch i {
        case 0: return times.joined(separator: " · ") + "\n" + self("a" + key)
        case 1:
            guard sample.value != nil else { return readStatus ?? self("empty") }
            if metric == .workouts { return self("math_training") + "\n" + times.joined(separator: " + ") + " = " + value() }
            if sample.count == 1 { return self(metric == .sleep ? "oneNight" : "oneDay", number(sample.sum)) }
            return self("math" + key, number(sample.sum), sample.count, value())
        default: return self("task" + key)
        }
    }
}
