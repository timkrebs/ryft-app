// How long the prototype's loading and busy frames last, per scenario run. Debug only: the screens get which screens
// still load (`DirectionLoading`) and report that a screen appeared; this decides when each finishes.
#if DEBUG
import Foundation
import Observation

struct DirectionStateClock {
    typealias Instant = ContinuousClock.Instant
    let now: @MainActor () -> Instant
    let sleepUntil: @MainActor (Instant) async throws -> Void

    var animatesPlaceholders = false

    @TaskLocal static var launch = DirectionStateClock.live

    static let live = Self(now: { .now }, sleepUntil: { try await ContinuousClock().sleep(until: $0) }, animatesPlaceholders: true)
}

/// Owned by one scenario run. A tab's backdrop and its hidden navigation stack never start a deadline.
@Observable @MainActor
final class DirectionStateTiming {
    let clock: DirectionStateClock
    private var deadlines: [DirectionLoadingScreen: DirectionStateClock.Instant] = [:]
    private var finished: Set<DirectionLoadingScreen> = []

    private var busyDeadline: DirectionStateClock.Instant?
    private(set) var secondsRemaining = DirectionTimingFixtures.busySeconds

    init(clock: DirectionStateClock, loadingOnly screen: DirectionLoadingScreen? = nil) {
        self.clock = clock
        if let screen { finished = Set(DirectionLoadingScreen.allCases).subtracting([screen]) }
    }

    func countDown() async {
        let deadline = busyDeadline ?? clock.now().advanced(by: .seconds(DirectionTimingFixtures.busySeconds))
        busyDeadline = deadline
        while !Task.isCancelled {
            let duration = clock.now().duration(to: deadline).components
            secondsRemaining = max(0, Int(duration.seconds) + (duration.attoseconds > 0 ? 1 : 0))
            guard secondsRemaining > 0 else { return }
            do { try await clock.sleepUntil(deadline.advanced(by: .seconds(1 - secondsRemaining))) } catch { return }
        }
    }

    func isLoading(_ screen: DirectionLoadingScreen) -> Bool { !finished.contains(screen) }

    /// The screens still loading.
    var pending: Set<DirectionLoadingScreen> { Set(DirectionLoadingScreen.allCases).subtracting(finished) }

    func appear(_ screen: DirectionLoadingScreen) async {
        guard isLoading(screen), !Task.isCancelled else { return }
        let deadline = deadlines[screen] ?? clock.now().advanced(by: DirectionTimingFixtures.loadDuration)
        deadlines[screen] = deadline
        do {
            try await clock.sleepUntil(deadline)
            try Task.checkCancellation()
            finished.insert(screen)
        } catch { } // On reappearance the original deadline still applies.
    }
}
#endif
