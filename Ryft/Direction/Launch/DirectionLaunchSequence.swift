#if DEBUG
import Foundation
import Observation
import SwiftUI

enum DirectionLaunchPhase: Equatable {
    case appearance(Double), hold, handoff(Double), finished

    static let appearanceTime = Duration.milliseconds(350)
    static let holdEnd = appearanceTime + .milliseconds(600)
    static let handoffTime = Duration.milliseconds(500)
    static let end = holdEnd + handoffTime

    var duration: Duration {
        switch self {
        case .handoff: Self.handoffTime
        case .appearance, .hold, .finished: Self.appearanceTime
        }
    }

    var animation: Animation? {
        let seconds = duration / .seconds(1)
        return switch self {
        case .appearance: .easeOut(duration: seconds)
        case .handoff: .easeInOut(duration: seconds)
        case .hold, .finished: nil
        }
    }

    var appearance: Double {
        if case let .appearance(progress) = self { return progress }
        return 1
    }

    var handoff: Double {
        if case let .handoff(progress) = self { return progress }
        return self == .finished ? 1 : 0
    }

    func growth(reduceMotion: Bool) -> Double { reduceMotion ? 1 : appearance }

    func tileOpacity(travel: Double) -> Double { appearance * (1 - handoff + travel) }

    func travel(hasTarget: Bool, reduceMotion: Bool) -> Double {
        hasTarget && !reduceMotion ? handoff : 0
    }
}

/// One playback for the process. Recreating the root, changing start or foregrounding cannot restart it.
@MainActor @Observable
final class DirectionLaunchSequence {
    static let process = DirectionLaunchSequence()
    private(set) var phase: DirectionLaunchPhase
    private var started: Bool

    init(still: DirectionLaunchPhase? = nil) {
        phase = still ?? .appearance(0)
        started = still != nil
    }

    func play(clock: DirectionStateClock) async {
        guard !started else { return }
        started = true
        let start = clock.now()
        defer { phase = .finished }
        do {
            phase = .appearance(1)
            try await clock.sleepUntil(start + DirectionLaunchPhase.appearanceTime)
            try Task.checkCancellation()
            phase = .hold
            try await clock.sleepUntil(start + DirectionLaunchPhase.holdEnd)
            try Task.checkCancellation()
            phase = .handoff(1)
            try await clock.sleepUntil(start + DirectionLaunchPhase.end)
        } catch { return }
    }
}
#endif
