import Foundation

/// A provisional display for a single host. Peers here are simulated. No credit is issued by the app.
struct ActivityGroupProgress: Codable {
    enum Status { case ready, active, paused, finished }
    enum Change { case activate, pause, finish }

    private struct Guest: Codable {
        var segments: [Range<Date>] = []
        var activeSince: Date?
        var finished = false

        var status: Status {
            if finished { return .finished }
            if activeSince != nil { return .active }
            return segments.isEmpty ? .ready : .paused
        }

        mutating func change(_ action: Change, at now: Date) {
            guard !finished, segments.last.map({ $0.upperBound <= now }) ?? true else { return }
            switch action {
            case .activate:
                if activeSince == nil { activeSince = now }
            case .pause, .finish:
                if let start = activeSince {
                    guard now >= start else { return }
                    segments.append(start..<now)
                    activeSince = nil
                }
                if action == .finish, !segments.isEmpty { finished = true }
            }
        }
    }

    private var guests: [String: Guest] = [:]
    private(set) var offlineSince: Date?
    var online: Bool { offlineSince == nil }

    mutating func setOnline(_ connected: Bool, at now: Date) {
        guard online != connected else { return }
        offlineSince = connected ? nil : now
    }

    func status(_ id: String) -> Status { guests[id]?.status ?? .ready }

    mutating func change(_ action: Change, guest id: String, in round: ActivityInvitations, at now: Date) {
        guard online, case .live(let start) = round.phase, let deadline = round.liveDeadline, now < deadline,
              case .joined(let joined) = round.admissions[id], now >= max(start, joined), id != round.host else { return }
        guests[id, default: Guest()].change(action, at: now)
    }

    func seconds(in round: ActivityInvitations, pauses: [PauseInterval], at now: Date) -> TimeInterval {
        guard let start = round.startedAt else { return 0 }
        let end: Date
        switch round.phase {
        case .live, .waitingForEnd: end = min(now, start + 86_400)
        case .ended(let finish): end = min(now, finish)
        case .expired, .preparing: return 0
        }
        let limit = min(offlineSince ?? end, end)
        guard start < limit else { return 0 }

        var cursor = start
        var own: [Range<Date>] = []
        for pause in pauses {
            if pause.start > cursor { own.append(cursor..<min(pause.start, limit)) }
            cursor = max(cursor, pause.end ?? limit)
            if cursor >= limit { break }
        }
        if cursor < limit { own.append(cursor..<limit) }

        var others: [Range<Date>] = []
        for (id, guest) in guests {
            guard case .joined(let joined) = round.admissions[id], id != round.host, joined < limit else { continue }
            for span in guest.segments where span.upperBound > joined {
                others.append(max(joined, span.lowerBound)..<span.upperBound)
            }
            if let date = guest.activeSince, date < limit { others.append(max(joined, date)..<limit) }
        }
        return Self.sharedSeconds(own: own, others: others, until: limit)
    }

    /// Intersect two unions of half-open intervals. Three active participants still contribute one second per second.
    static func sharedSeconds(own: [Range<Date>], others: [Range<Date>], until end: Date) -> TimeInterval {
        let own = union(own)
        let peers = union(others)
        var i = 0
        var j = 0
        var total: TimeInterval = 0
        while i < own.count, j < peers.count {
            let from = max(own[i].lowerBound, peers[j].lowerBound)
            if from >= end { break }
            let to = min(own[i].upperBound, peers[j].upperBound, end)
            total += max(0, to.timeIntervalSince(from))
            if own[i].upperBound <= peers[j].upperBound { i += 1 } else { j += 1 }
        }
        return total
    }

    private static func union(_ intervals: [Range<Date>]) -> [Range<Date>] {
        var result: [Range<Date>] = []
        for span in intervals.sorted(by: { $0.lowerBound < $1.lowerBound }) where !span.isEmpty {
            if let last = result.last, last.upperBound >= span.lowerBound {
                result[result.count - 1] = last.lowerBound..<max(last.upperBound, span.upperBound)
            } else {
                result.append(span)
            }
        }
        return result
    }
}
