import ActivityKit
import Foundation

// Both targets share the Codable model. Only their ActivityKit adapters need this conformance.
extension OutdoorActivityAttributes: ActivityAttributes {}

/// A handle always refers to one system activity, including after the recording host goes away.
@MainActor
struct OutdoorActivityHandle {
    typealias State = OutdoorActivityAttributes.ContentState
    let id: String
    let update: @MainActor (State, Date) async -> Void
    let end: @MainActor () async -> Void
}

@MainActor
protocol OutdoorActivityClient: AnyObject {
    var enabled: Bool { get }
    var existing: [OutdoorActivityHandle] { get }
    func observeAuthorization(_ changed: @escaping @MainActor (Bool) -> Void) async
    func request(id: UUID, state: OutdoorActivityHandle.State, staleDate: Date) throws -> OutdoorActivityHandle
}

@MainActor
private final class SystemOutdoorActivityClient: OutdoorActivityClient {
    private lazy var authorization = ActivityAuthorizationInfo()
    var enabled: Bool { authorization.areActivitiesEnabled }
    var existing: [OutdoorActivityHandle] { Activity<OutdoorActivityAttributes>.activities.map(handle) }

    func observeAuthorization(_ changed: @escaping @MainActor (Bool) -> Void) async {
        changed(enabled)
        for await enabled in authorization.activityEnablementUpdates {
            guard !Task.isCancelled else { return }
            changed(enabled)
        }
    }

    func request(id: UUID, state: OutdoorActivityHandle.State, staleDate: Date) throws -> OutdoorActivityHandle {
        let activity = try Activity.request(attributes: OutdoorActivityAttributes(id: id),
                                            content: ActivityContent(state: state, staleDate: staleDate), pushType: nil)
        return handle(activity)
    }

    private func handle(_ activity: Activity<OutdoorActivityAttributes>) -> OutdoorActivityHandle {
        OutdoorActivityHandle(id: activity.id, update: { state, staleDate in
            guard activity.activityState == .active || activity.activityState == .stale else { return }
            await activity.update(ActivityContent(state: state, staleDate: staleDate))
        }, end: {
            await activity.end(nil, dismissalPolicy: .immediate)
        })
    }
}

/// Process-local ActivityKit identities only. Take the snapshot synchronously, before any
/// new recording can start. Later host openings may discover additional old activities.
@MainActor
final class OutdoorActivityRegistry {
    private static let system = OutdoorActivityRegistry(client: SystemOutdoorActivityClient())
    fileprivate let client: any OutdoorActivityClient
    private var launched = false
    private var known = Set<String>()

    init(client: any OutdoorActivityClient) {
        self.client = client
    }

    static func live(in env: AppEnvironment) -> OutdoorActivityRegistry? {
        guard env.isLive, !env.isDemo, !AppLauncher.isUnitTestHost else { return nil }
        let process = ProcessInfo.processInfo.environment
        guard process["XCTestSessionIdentifier"] == nil, process["XCTestBundlePath"] == nil,
              process["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else { return nil }
        return system
    }

    func reconcileAtLaunch() {
        guard !launched else { return }
        launched = true
        reconcile()
    }

    fileprivate func reconcile() {
        for orphan in client.existing where known.insert(orphan.id).inserted {
            Task { await orphan.end() }
        }
    }

    fileprivate func start(id: UUID, state: OutdoorActivityHandle.State, staleDate: Date) throws -> OutdoorActivityHandle {
        let handle = try client.request(id: id, state: state, staleDate: staleDate)
        known.insert(handle.id)
        return handle
    }
}

/// One host, one opportunity to request a local Live Activity. Neither a later fix nor a
/// permission re-grant can start it after the user declined, dismissed or finished it.
@MainActor
final class OutdoorActivityCoordinator {
    typealias State = OutdoorActivityAttributes.ContentState

    private let recorder: ActivityRouteRecorder
    private let clock: any AppClock
    private let registry: OutdoorActivityRegistry
    private var client: any OutdoorActivityClient { registry.client }
    private let permitted: @MainActor () -> Bool
    private var accessWatch: ObservationWatch?
    private var authorization: Task<Void, Never>?
    private var refresh: Task<Void, Never>?
    private var writer: Task<Void, Never>?
    private var activity: OutdoorActivityHandle?
    private let returnID = UUID()

    var activeReturnID: UUID? {
        guard !ended, activity != nil, client.enabled, permitted() else { return nil }
        return returnID
    }
    private var pending: (state: State, staleDate: Date)?
    private var last: State?
    private var tooFast = false
    private var lastSent: Duration = .zero
    private var ended = false

    init(recorder: ActivityRouteRecorder, clock: any AppClock, registry: OutdoorActivityRegistry,
         permitted: @escaping @MainActor () -> Bool, availability: @escaping @MainActor (Bool) -> Void) {
        self.recorder = recorder
        self.clock = clock
        self.registry = registry
        self.permitted = permitted

        registry.reconcile()
        availability(client.enabled)
        authorization = Task { [weak self, client] in
            guard !Task.isCancelled else { return }
            await client.observeAuthorization { [weak self] enabled in
                guard let self, !self.ended else { return }
                availability(enabled)
                if !enabled { self.disable() }
            }
        }
    }

    deinit {
        authorization?.cancel()
        refresh?.cancel()
        writer?.cancel()
        if let activity { Task { await activity.end() } }
    }

    /// The switch can be changed freely before Start. Turning it off during a workout is final.
    func disable() {
        if activity != nil { end() }
    }

    func end() {
        guard !ended else { return }
        ended = true
        accessWatch = nil
        authorization?.cancel()
        refresh?.cancel()
        writer?.cancel()
        pending = nil
        guard let activity else { return }
        self.activity = nil
        // End is terminal in ActivityKit. Don't wait behind a suspended update to remove the UI.
        Task { await activity.end() }
    }

    func recordingChanged(at date: Date) {
        guard !ended else { return }
        guard permitted(), client.enabled, !recorder.locationState.accessLost, !recorder.gpsRevoked,
              let sport = recorder.sport, let snapshot = recorder.snapshot(at: date),
              snapshot.state != .finished, snapshot.state != .ready else {
            end()
            return
        }
        let state = Self.content(snapshot, sport: sport, location: recorder.locationState)
        let now = clock.uptime()
        let gps = snapshot.gps != .off
        // Only active GPS recording needs fresh fixes. A confirmed pause and a pure
        // timer can both outlive app suspension without another update.
        let lifetime: TimeInterval = gps && !state.paused ? 90 : 8 * 60 * 60
        let staleDate = clock.now().addingTimeInterval(lifetime)
        if let last {
            // Remove an obsolete rate even when a stop arrives inside the metric throttle.
            let lostRate = (last.speedKmh != nil && state.speedKmh == nil)
                || (last.secondsPerKilometre != nil && state.secondsPerKilometre == nil)
            let transition = lostRate || state.paused != last.paused || state.gpsWeak != last.gpsWeak
                || (state.runningSince == nil) != (last.runningSince == nil)
                || tooFast != (snapshot.tooFastSince != nil)
            let metrics = state.distanceMetres != last.distanceMetres || state.secondsPerKilometre != last.secondsPerKilometre
                || state.speedKmh != last.speedKmh
            let elapsed = now - lastSent
            guard transition || (metrics && elapsed >= .seconds(10)) || (gps && !state.paused && elapsed >= .seconds(60)) else { return }
            enqueue(state, staleDate: staleDate)
        } else {
            guard let handle = try? registry.start(id: returnID, state: state, staleDate: staleDate) else {
                end()
                return
            }
            activity = handle
            // A timer may have no further events or view redraws until Finish. Observe the
            // same account, grant and workout gates independently of the recording screen.
            accessWatch = ObservationWatch(read: { [weak self] in _ = self?.permitted() }, changed: { [weak self] in
                guard let self, !self.permitted() else { return }
                self.end()
            })
        }
        if gps, last?.paused != state.paused {
            refresh?.cancel()
            if snapshot.state == .recording { scheduleGPSRefresh() }
        }
        last = state
        tooFast = snapshot.tooFastSince != nil
        lastSent = now
    }

    /// Check for silent GPS loss and renew the 90 s deadline once a minute if stationary.
    private func scheduleGPSRefresh() {
        let interval: Duration = .seconds(10)
        let first = clock.uptime() + interval
        refresh = Task { [weak self, clock] in
            var deadline = first
            while !Task.isCancelled {
                do { try await clock.sleep(untilUptime: deadline) } catch { return }
                guard let self, !Task.isCancelled else { return }
                self.recordingChanged(at: clock.now())
                deadline = clock.uptime() + interval
            }
        }
    }

    /// Serialize writes and coalesce rapid transitions. Recheck access after every suspension.
    private func enqueue(_ state: State, staleDate: Date) {
        pending = (state, staleDate)
        guard writer == nil, let activity else { return }
        writer = Task { [weak self] in
            while let self, !Task.isCancelled, let next = self.pending {
                self.pending = nil
                guard self.permitted(), self.client.enabled else {
                    self.end()
                    return
                }
                await activity.update(next.state, next.staleDate)
            }
            self?.writer = nil
        }
    }

    static func content(_ snapshot: TrackSnapshot, sport: Sport, location: ActivityRouteRecorder.LocationState) -> State {
        let elapsed = Int(exactly: snapshot.movingSec.rounded(.down)) ?? 0
        // A pending auto-pause holds the clock but remains recording until the pipeline confirms it.
        let paused = snapshot.state == .paused || snapshot.state == .autoPaused
        let running = snapshot.state == .recording ? snapshot.movingAnchor?.addingTimeInterval(Double(elapsed)) : nil
        let weak = snapshot.gps == .weak || location == .interrupted || location.accessLost || location == .unavailable
        // This compact surface cannot label a partial total. Keep the timer and signal indicator.
        let measured = snapshot.gps != .off && !snapshot.partialGPS && snapshot.distanceM >= 5
        let distance = measured ? Int(exactly: (snapshot.distanceM / 10).rounded() * 10) : nil
        var pace: Int?
        var speed: Double?
        if measured, running != nil, !weak, snapshot.tooFastSince == nil {
            switch sport.paceStyle {
            case .pace:
                if let value = snapshot.currentPace, value > 0 { pace = Int(exactly: (value / 5).rounded() * 5) }
            case .speed:
                if let value = snapshot.currentSpeed, value > 0, value.isFinite { speed = (value * 36).rounded() / 10 }
            }
        }
        return State(elapsedSeconds: elapsed, runningSince: running, distanceMetres: distance,
                     secondsPerKilometre: pace, speedKmh: speed, paused: paused, gpsWeak: weak)
    }
}
