import Foundation

/// A snapshot depends only on active time, not the number of frames the device managed to draw.
struct HealthBreathFrame: Equatable {
    enum Phase: Equatable { case inhale, exhale, complete }

    let phase: Phase
    let round: Int
    let remaining: Int
    let scale: Double

    init(seconds: Double) {
        let elapsed = seconds.isNaN ? 0 : min(30, max(0, seconds))
        remaining = Int(ceil(30 - elapsed))
        round = min(3, 1 + Int(elapsed / 10))
        let position = elapsed.truncatingRemainder(dividingBy: 10)
        phase = elapsed >= 30 ? .complete : position < 4 ? .inhale : .exhale
        let progress = position < 4 ? position / 4 : (10 - position) / 6
        scale = 1 + 0.18 * (1 - cos(.pi * progress))
    }
}

/// Each presentation owns one session. Instants are supplied by the sheet or by tests.
/// Pause stores the exact interval up to the action, even between two rendered frames.
struct HealthBreathSession {
    typealias Instant = ContinuousClock.Instant
    enum Status: Equatable { case waiting, running, paused, complete, closed }
    enum Cue: Equatable { case inhale(Int), exhale(Int), paused, complete }

    private(set) var status = Status.waiting
    private(set) var frame = HealthBreathFrame(seconds: 0)
    private(set) var segment: Instant?
    private var accumulated = Duration.zero

    var cue: Cue? {
        switch status {
        case .waiting, .closed: nil
        case .paused: .paused
        case .complete: .complete
        case .running: frame.phase == .inhale ? .inhale(frame.round) : .exhale(frame.round)
        }
    }

    mutating func start(at now: Instant) {
        guard status == .waiting else { return }
        segment = now
        status = .running
    }

    mutating func resume(at now: Instant) {
        guard status == .paused else { return }
        segment = now
        status = .running
    }

    mutating func pause(at now: Instant) {
        guard let segment, !tick(at: now) else { return }
        accumulated += max(.zero, segment.duration(to: now))
        self.segment = nil
        status = .paused
    }

    /// Returns true only on the single transition to the final view.
    @discardableResult
    mutating func tick(at now: Instant) -> Bool {
        guard status == .running, let segment else { return false }
        let elapsed = accumulated + max(.zero, segment.duration(to: now))
        frame = HealthBreathFrame(seconds: elapsed / .seconds(1))
        guard frame.phase == .complete else { return false }
        self.segment = nil
        status = .complete
        return true
    }

    /// A reduced-motion display only needs a wake-up when the visible second changes.
    func nextUpdate(after now: Instant, still: Bool) -> Instant? {
        guard let segment, status == .running else { return nil }
        let boundary = segment.advanced(by: .seconds(31 - frame.remaining) - accumulated)
        return still ? boundary : min(boundary, now.advanced(by: .milliseconds(33)))
    }

    mutating func close() {
        segment = nil
        status = .closed
    }
}
