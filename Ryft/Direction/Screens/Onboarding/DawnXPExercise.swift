import Foundation

/// A replayable illustration, owned only by the XP page. No account or mission data crosses this boundary.
enum DawnXPExercise: Equatable {
    case ready, playing(Int), complete

    static let countEnd = 760
    static let animationEnd = 1_300

    var running: Bool {
        if case .playing = self { return true }
        return false
    }

    var elapsed: Int {
        switch self {
        case .ready: 0
        case let .playing(time): time
        case .complete: Self.animationEnd
        }
    }

    mutating func tap(quiet: Bool) {
        switch self {
        case .ready: self = quiet ? .complete : .playing(0)
        case .playing: break
        case .complete: self = .ready
        }
    }

    mutating func advance(to milliseconds: Int) {
        guard running, milliseconds > elapsed else { return }
        self = milliseconds >= Self.animationEnd ? .complete : .playing(milliseconds)
    }

    mutating func interrupt() {
        guard running else { return }
        self = elapsed >= Self.countEnd ? .complete : .ready
    }

    var level: Int { elapsed >= Self.countEnd ? 10 : 9 }
    var points: Int { 490 + 10 * min(elapsed, Self.countEnd) / Self.countEnd }
    // This is the interval just completed (400...500), not progress within the next level.
    var fraction: Double { 0.9 + 0.1 * min(1, Double(elapsed) / Double(Self.countEnd)) }
    var lime: Double { eased(Double(elapsed) / 650) }

    private var reveal: Double { Double(elapsed - Self.countEnd) / Double(Self.animationEnd - Self.countEnd) }

    var scale: Double {
        guard level == 10, running else { return 1 }
        return reveal < 0.55 ? 0.72 + 0.41 * eased(reveal / 0.55) : 1.13 - 0.13 * eased((reveal - 0.55) / 0.45)
    }

    var opacity: Double { level == 10 && running ? 0.2 + 0.8 * eased(reveal) : 1 }

    private func eased(_ phase: Double) -> Double {
        let remaining = 1 - min(max(phase, 0), 1)
        return 1 - remaining * remaining * remaining
    }
}

extension DawnGoal {
    var exerciseKey: String { "dawn_xp_" + rawValue }
    var suggestionKey: String { "dawn_stages_" + rawValue }
}
