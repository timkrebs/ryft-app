import Foundation

/// Local projection of confirmed invitation events. Neither an outgoing request nor
/// an opened link is evidence of membership. The service will own these transitions.
struct ActivityInvitations: Codable {
    enum Phase: Equatable, Codable {
        case preparing, live(Date), waitingForEnd(Date), ended(Date), expired
    }

    enum Admission: Equatable, Codable {
        case invited
        case requested
        case joined(Date)
    }

    enum Event {
        case acceptFriend(String)
        case declineFriend(String)
        case invite(String)
        case acceptDirect(String)
        case requestFromLink(String)
        case approve(String)
        case decline(String)
        case start
        case end
    }

    let host: String
    private(set) var friends: Set<String>
    private(set) var friendRequests: Set<String>
    private(set) var admissions: [String: Admission] = [:]
    private(set) var startedAt: Date?
    private(set) var phase: Phase = .preparing

    init(host: String, friends: Set<String>, friendRequests: Set<String>) {
        self.host = host
        self.friends = friends.subtracting([host])
        self.friendRequests = friendRequests.subtracting(friends).subtracting([host])
    }

    private static let liveLimit: TimeInterval = 86_400
    private static let grace: TimeInterval = 7 * liveLimit

    var liveDeadline: Date? {
        guard case .live(let start) = phase else { return nil }
        return start.addingTimeInterval(Self.liveLimit)
    }

    var accepting: Bool {
        switch phase {
        case .preparing, .live: true
        case .waitingForEnd, .ended, .expired: false
        }
    }

    mutating func refresh(at now: Date) {
        if case .live(let start) = phase, now.timeIntervalSince(start) >= Self.liveLimit {
            phase = .waitingForEnd(start)
        }
        if case .waitingForEnd(let start) = phase, now.timeIntervalSince(start) > Self.liveLimit + Self.grace {
            phase = .expired
        }
    }

    /// The automatic cutoff is not a substitute for the actual host end.
    mutating func confirmEnd(_ end: Date, by actor: String, receivedAt now: Date) -> Bool {
        refresh(at: now)
        guard actor == host, end <= now else { return false }
        switch phase {
        case .live(let start), .waitingForEnd(let start):
            guard end >= start, end.timeIntervalSince(start) <= Self.liveLimit else { return false }
            phase = .ended(end)
            return true
        case .ended(let existing): return end == existing
        case .preparing, .expired: return false
        }
    }

    func acceptsContribution(receivedAt date: Date) -> Bool {
        guard case .ended(let end) = phase else { return false }
        return date.timeIntervalSince(end) <= Self.grace
    }

    /// The caller resolves the actor from the current session, never from link contents.
    @discardableResult
    mutating func apply(_ event: Event, by actor: String, online: Bool, at now: Date) -> Bool {
        // At the live deadline new admissions are closed, but the host may still report that exact end.
        if case .end = event { return confirmEnd(now, by: actor, receivedAt: now) }
        refresh(at: now)
        guard accepting else { return false }
        if case .start = event {
            guard actor == host, phase == .preparing else { return false }
            startedAt = now
            phase = .live(now)
            return true
        }
        guard online else { return false }
        return applyOnline(event, by: actor, at: now)
    }

    private mutating func applyOnline(_ event: Event, by actor: String, at now: Date) -> Bool {
        let ownsRound = actor == host
        switch event {
        case .acceptFriend(let id):
            guard ownsRound, friendRequests.remove(id) != nil else { return false }
            friends.insert(id)
        case .declineFriend(let id):
            guard ownsRound, friendRequests.remove(id) != nil else { return false }
        case .invite(let id):
            guard ownsRound, friends.contains(id), admissions[id] == nil else { return false }
            admissions[id] = .invited
        case .acceptDirect(let id):
            guard actor == id, friends.contains(id), admissions[id] == .invited else { return false }
            admissions[id] = .joined(now)
        case .requestFromLink(let id):
            guard actor == id, !ownsRound, admissions[id] == nil else { return false }
            admissions[id] = .requested
        case .approve(let id):
            guard ownsRound, admissions[id] == .requested else { return false }
            admissions[id] = .joined(now)
        case .decline(let id):
            guard ownsRound, admissions[id] == .requested else { return false }
            admissions.removeValue(forKey: id)
        case .start, .end:
            return false
        }
        return true
    }
}
