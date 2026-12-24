import Foundation

/// A deliberate pause can outlast the stale deadline. Only a running clock needs fresh updates.
enum OutdoorActivityClock: Equatable {
    case running(Date)
    case paused(Int)
    case overdue

    init(state: OutdoorActivityAttributes.ContentState, stale: Bool) {
        if state.paused {
            self = .paused(max(0, state.elapsedSeconds))
        } else if let start = state.timerStart(stale: stale) {
            self = .running(start)
        } else {
            self = .overdue
        }
    }
}
