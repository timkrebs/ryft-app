#if DEBUG
import Foundation

/// A disposable simulation of the client and its peer in one local file.
/// No network, account identifiers, health samples or app sync credentials.
struct JourneySandbox: Codable {
    let owner: UUID
    let zone: TimeZone
    private(set) var now: Date
    private(set) var confirmed: JourneyBook?
    private var peer: JourneyBook?
    private(set) var queue: [JourneyCommand] = []
    private(set) var offline = false
    private(set) var lostReply = false
    private(set) var rejected: [JourneyCommand] = []
    private(set) var celebrationFrom: Int?

    init(owner: UUID = UUID(), now: Date, zone: TimeZone) {
        self.owner = owner
        self.now = now
        self.zone = zone
    }

    mutating func start(plan: JourneyPlan, choice: CompanionKind?, initialXP: Int = 0) throws {
        guard confirmed == nil, !offline else { throw JourneyIssue.conflict }
        confirmed = JourneyBook(owner: owner, start: now, zone: zone, plan: plan, kind: choice, initialXP: initialXP)
        peer = confirmed
    }

    mutating func advance(to date: Date) {
        guard date > now else { return }
        now = date
        confirmed?.advance(to: date)
        peer?.advance(to: date)
    }

    mutating func configure(_ edit: (inout JourneyBook) -> Void) throws {
        guard !offline, queue.isEmpty, var book = confirmed else { throw JourneyIssue.offline }
        edit(&book)
        if book.kind != confirmed?.kind || book.mode != .illustrated { celebrationFrom = nil }
        confirmed = book
        peer = book
    }

    mutating func enqueue(_ command: JourneyCommand) throws {
        guard command.owner == owner, confirmed != nil else { throw JourneyIssue.wrongOwner }
        if let prior = queue.first(where: { $0.id == command.id }) {
            guard prior == command else { throw JourneyIssue.conflict }
            return
        }
        queue.append(command)
    }

    mutating func setOffline(_ enabled: Bool) { offline = enabled }
    mutating func acknowledgeAscent() { celebrationFrom = nil }
    mutating func acknowledgeRejected() { rejected.removeAll() }

    /// The peer may commit even if the client doesn't receive a receipt.
    /// The same queued ID survives termination and is not retargeted on Monday.
    mutating func flush(loseReply: Bool = false) throws {
        guard !offline, var server = peer, let old = confirmed else { return }
        while let command = queue.first {
            do {
                try server.accept(command, now: now)
            } catch JourneyIssue.closed {
                rejected.append(command)
            } catch JourneyIssue.conflict {
                rejected.append(command)
            }
            peer = server
            if loseReply {
                lostReply = true
                return
            }
            queue.removeFirst()
        }
        lostReply = false
        confirmed = server
        if server.level > old.level, server.mode == .illustrated, celebrationFrom == nil {
            celebrationFrom = old.level
        }
    }

    func save(to file: URL) throws {
        let data = try JSONEncoder().encode(self)
        try data.write(to: file, options: [.atomic, .completeFileProtection])
    }

    static func load(from file: URL) throws -> Self {
        let state = try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
        guard state.confirmed?.owner == state.peer?.owner,
              state.confirmed.map({ $0.owner == state.owner }) ?? true,
              state.queue.allSatisfy({ $0.owner == state.owner }) else { throw JourneyIssue.wrongOwner }
        return state
    }
}
#endif
