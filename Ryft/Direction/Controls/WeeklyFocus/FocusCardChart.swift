#if DEBUG
import Foundation

/// focus-v1 fixtures. Neither a wire model nor an entitlement check for a signed-in account.
enum FocusCardChart {
    private static let starts = [
        0, 50, 100, 150, 200, 250, 300, 350, 400, 500, 600, 700, 800, 900, 1000,
        1100, 1200, 1300, 1400, 1500, 1650, 1800, 1950, 2100, 2250, 2400, 2550, 2700, 2850, 3000,
    ]

    static func threshold(_ level: Int) -> Int? {
        (1...starts.count).contains(level) ? starts[level - 1] : nil
    }

    static func level(_ total: Int) -> Int? {
        guard (0...3000).contains(total) else { return nil }
        return starts.lastIndex { $0 <= total }.map { $0 + 1 }
    }

    struct FocusMotif: Identifiable, Hashable {
        let level: Int
        let threshold: Int
        var id: String { String(format: "card_%02d", level) }
        var asset: String { "focus_" + id }
    }

    static let cards: [FocusMotif] = starts.enumerated().compactMap { offset, total in
        let level = offset + 1
        return CrewFrame.stages.contains(level) ? nil : FocusMotif(level: level, threshold: total)
    }
}

/// Isolated, disposable gallery state. Previewing a card cannot equip it.
/// A pending request belongs to exactly one context and is discarded on reset.
struct FocusGallery {
    typealias FocusMotif = FocusCardChart.FocusMotif
    enum Outcome { case saved, failed, conflict(String?) }
    enum Status { case ready, saving, failed, conflict }
    struct Request: Equatable {
        let token = UUID()
        let cardID: String?
    }

    private(set) var total: Int
    private(set) var selected: String?
    private(set) var pending: Request?
    private(set) var status = Status.ready
    private(set) var newCards: Set<String> = []
    var kind: CompanionKind

    init(kind: CompanionKind, total: Int, selected: String?) {
        self.kind = kind
        self.total = total
        self.selected = selected
    }

    var level: Int { FocusCardChart.level(total) ?? 1 }
    var available: [FocusMotif] { FocusCardChart.cards.filter { $0.level <= level } }
    var background: FocusMotif? { available.first { $0.id == selected } }

    mutating func receive(_ value: Int, restore: Bool = false) {
        guard FocusCardChart.level(value) != nil else { return }
        let previous = level
        total = value
        if restore || level < previous {
            newCards = []
        } else {
            newCards.formUnion(available.filter { $0.level > previous }.map(\.id))
        }
        pending = nil
        status = .ready
    }

    mutating func seen(_ card: FocusMotif) { newCards.remove(card.id) }

    mutating func request(_ id: String?) -> Request? {
        guard pending == nil, id != selected, id == nil || available.contains(where: { $0.id == id }) else { return nil }
        let request = Request(cardID: id)
        pending = request
        status = .saving
        return request
    }

    mutating func finish(_ request: Request, _ outcome: Outcome) {
        guard request == pending else { return }
        pending = nil
        switch outcome {
        case .saved:
            selected = request.cardID
            status = .ready
        case .failed:
            status = .failed
        case let .conflict(latest):
            selected = latest
            status = .conflict
        }
    }
}
#endif
