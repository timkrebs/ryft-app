import Foundation

/// What sends: the SDK behind a seam (`PostHogSink`), a no-op everywhere else. `Analytics` is its only
/// caller and has already checked the gate; a sink never decides on its own whether to send.
@MainActor
protocol AnalyticsSink: AnyObject {
    /// Sending to `destination` from now on, replacing any other. `newID`: forget the stored anonymous id first. True
    /// when the SDK is set up and sending; false when it refused to start (it sends nothing then, and the next call
    /// tries again).
    @discardableResult
    func start(_ destination: AnalyticsDestination, newID: Bool) -> Bool
    func capture(_ name: String, properties: [String: String])
    /// If this queue can hold policy-named events, its batches can leave only during this window.
    /// False if the running session expired before the update and its queue needs purging.
    func setBatchValidity(_ validity: Analytics.PolicyValidity?, clock: AppClock) -> Bool
    /// Stop sending and drop everything queued, in memory and on disk. Keeps the id. True when nothing queued is left
    /// on disk; false when the purge failed (the next start purges first, and refuses while it can't).
    @discardableResult
    func stop() -> Bool
    /// Delete the stored anonymous id now (and anything queued), also when nothing was started in this process: an
    /// opt-out or a sign-out. The next `start` makes a new one.
    func forgetID()
    /// False for the no-op: no prompt and no toggle are shown for a sink that can't send (design.md, decision 13).
    var canSend: Bool { get }
}

extension AnalyticsSink {
    func setBatchValidity(_ validity: Analytics.PolicyValidity?, clock: AppClock) -> Bool { true }
}

/// Sends nothing, keeps nothing: previews, tests, the simulator, Debug device builds without `-RyftAnalytics`, and
/// any build without the SDK.
final class NoopAnalyticsSink: AnalyticsSink {
    /// Nonisolated: it holds nothing, and it's a default argument of `AppEnvironment`'s initialisers.
    nonisolated init() {}

    @discardableResult
    func start(_ destination: AnalyticsDestination, newID: Bool) -> Bool { true }
    func capture(_ name: String, properties: [String: String]) {}
    @discardableResult
    func stop() -> Bool { true }
    func forgetID() {}
    var canSend: Bool { false }
}

enum AnalyticsSinks {
    /// The one switch for the live graph. The simulator never sends; a Debug device build only with
    /// `-RyftAnalytics`, so developers don't fill the dashboards; without the SDK, nothing.
    @MainActor
    static func live(arguments: [String] = ProcessInfo.processInfo.arguments) -> AnalyticsSink {
        #if targetEnvironment(simulator)
        return NoopAnalyticsSink()
        #elseif canImport(PostHog)
        #if DEBUG
        guard arguments.contains("-RyftAnalytics") else { return NoopAnalyticsSink() }
        #endif
        return PostHogSink()
        #else
        return NoopAnalyticsSink()
        #endif
    }
}
