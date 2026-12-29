import Foundation
import Observation

@MainActor
protocol ActivityRouteSource: AnyObject {
    func start(_ receive: @escaping @MainActor (ActivityLocationEvent) -> Void)
    func stop()
}

enum ActivityLocationEvent {
    case requesting, searching, denied, unavailable
    case interrupted(Date)
    case fix(LocationFix, receivedAt: Date)
}

/// A single recording started in the foreground. The owner resets it on discard or account change.
/// Only the filtered route escapes the pipeline, and only for this in-memory session.
@MainActor
@Observable
final class ActivityRouteRecorder {
    enum LocationState: Equatable {
        case off, requesting, searching, active, denied, unavailable, interrupted
    }

    private(set) var sport: Sport?
    private(set) var startedAt: Date?
    private(set) var paused = false
    private(set) var goalMinutes: Int?
    private(set) var laps: [TrackLap] = []
    private(set) var locationState: LocationState = .off
    private(set) var route: [[Coordinate]] = []

    /// The host reads the settled snapshot synchronously. No fix or route enters the notification.
    @ObservationIgnored var onRecordingChange: ((Date) -> Void)?

    private let source: any ActivityRouteSource
    private var pipeline: TrackPipeline?
    private var frozen: TrackSnapshot?
    @ObservationIgnored private var subscription: UUID?
    @ObservationIgnored private var lastControl: Date?
    @ObservationIgnored private var lastPoint: Date?

    convenience init() {
        self.init(source: ActivityCoreLocationSource())
    }

    init(source: any ActivityRouteSource) {
        self.source = source
    }

    func setGoal(minutes: Int?) {
        guard sport == nil else { return }
        if let minutes, !RecordingCheckpoint.goalRange.contains(minutes) { return }
        goalMinutes = minutes
    }

    /// The pipeline owns the lap boundaries. Never include a pause or create a zero-second lap on a double tap.
    func markLap(at time: Date) {
        guard !paused, pipeline?.state == .recording, let start = laps.last?.end ?? startedAt,
              time.timeIntervalSinceReferenceDate.isFinite, let pipeline,
              pipeline.movingTime(at: time) - pipeline.movingTime(at: start) >= 1,
              let bounded = controlTime(time), let lap = self.pipeline?.lap(at: bounded) else { return }
        laps.append(lap)
        onRecordingChange?(bounded)
    }

    func start(_ sport: Sport, gps: Bool, at time: Date) {
        guard self.sport == nil, time.timeIntervalSinceReferenceDate.isFinite else { return }
        let tracks = gps && sport.hasGPS
        // This UI exposes explicit pause/resume only. A timer never enables Motion or Location.
        let configuration: TrackPipeline.Configuration = tracks
            ? .gps(sport.trackProfile, autoPause: false, barometer: false)
            : .indoor(sport.trackProfile, autoPause: false, pedometer: false)
        self.sport = sport
        startedAt = time
        lastControl = time
        pipeline = TrackPipeline(configuration: configuration)
        pipeline?.start(at: time)
        if tracks { listen(from: time) }
        onRecordingChange?(lastControl ?? time)
    }

    func checkpoint(id: UUID, grant: String, at time: Date) -> RecordingCheckpoint? {
        guard let sport, let pipeline, let saved = pipeline.checkpoint, let lastControl else { return nil }
        let bounded = max(time, lastControl, lastPoint ?? lastControl)
        return RecordingCheckpoint(id: id, sport: sport, grant: grant, time: bounded,
                                   gps: pipeline.configuration.distance == .gps, paused: paused, pipeline: saved, goalMinutes: goalMinutes)
    }

    /// Keep location off until the owner explicitly resumes. The next fix starts a new route segment.
    func restore(_ saved: RecordingCheckpoint) -> Bool {
        guard sport == nil, saved.valid else { return false }
        let configuration: TrackPipeline.Configuration = saved.gps
            ? .gps(saved.sport.trackProfile, autoPause: false, barometer: false)
            : .indoor(saved.sport.trackProfile, autoPause: false, pedometer: false)
        sport = saved.sport
        goalMinutes = saved.goalMinutes
        laps = saved.pipeline.laps
        startedAt = saved.pipeline.start
        lastControl = saved.time
        pipeline = TrackPipeline(configuration: configuration, restoring: saved.pipeline, interruptedAt: saved.time)
        paused = true
        return true
    }

    func pause(at time: Date) {
        if let change = pause(at: time, location: .off) { onRecordingChange?(change) }
    }

    private func pause(at time: Date, location: LocationState) -> Date? {
        guard pipeline != nil, !paused, let time = controlTime(time) else { return nil }
        stopListening()
        pipeline?.pause(at: time)
        paused = true
        locationState = location
        return time
    }

    func resume(at time: Date) {
        guard paused, let configuration = pipeline?.configuration,
              let saved = pipeline?.checkpoint, let time = controlTime(time) else { return }
        // A paused phone can move arbitrarily far. Drop even the filter's old position and
        // speed, retaining the pipeline's totals, splits and open pause.
        pipeline = TrackPipeline(configuration: configuration, restoring: saved, interruptedAt: time)
        pipeline?.resume(at: time)
        paused = false
        if configuration.distance == .gps { listen(from: time) }
        onRecordingChange?(lastControl ?? time)
    }

    func snapshot(at time: Date) -> TrackSnapshot? {
        frozen ?? pipeline?.snapshot(at: max(time, lastControl ?? time))
    }

    func finish(at time: Date) {
        guard pipeline != nil, let time = controlTime(time) else { return }
        stopListening()
        _ = pipeline?.finish(at: time)
        frozen = pipeline?.snapshot(at: time)
        pipeline = nil
        paused = false
        locationState = .off
        onRecordingChange?(time)
    }

    func reset() {
        guard sport != nil else { return }
        // A live discard has no finish time. Never use a location sample as the end of the session.
        let endedAt = frozen == nil ? Date.now : (lastControl ?? .now)
        stopListening()
        pipeline = nil
        frozen = nil
        route = []
        laps = []
        goalMinutes = nil
        lastControl = nil
        startedAt = nil
        sport = nil
        paused = false
        locationState = .off
        onRecordingChange?(endedAt)
    }

    private func controlTime(_ time: Date) -> Date? {
        guard let lastControl, time.timeIntervalSinceReferenceDate.isFinite else { return nil }
        let bounded = max(lastControl, lastPoint ?? lastControl, time)
        self.lastControl = bounded
        return bounded
    }

    private func listen(from start: Date) {
        let id = UUID()
        subscription = id
        locationState = .requesting
        // The source may synchronously request permission, deny access or interrupt.
        // Start/resume publishes the resulting state once when source.start returns.
        var starting = true
        source.start { [weak self] event in
            guard let self, self.subscription == id else { return }
            if let change = self.receive(event, since: start), !starting {
                self.onRecordingChange?(change)
            }
        }
        starting = false
    }

    private func stopListening() {
        lastPoint = nil
        guard subscription != nil else { return }
        subscription = nil
        source.stop()
    }

    private func receive(_ event: ActivityLocationEvent, since start: Date) -> Date? {
        let previous = locationState
        switch event {
        case .requesting: locationState = .requesting
        case .searching: locationState = .searching
        case .denied, .unavailable:
            // Time continues without location. Stop the stream even if a fix is queued.
            if let lastPoint { lastControl = max(lastControl ?? lastPoint, lastPoint) }
            stopListening()
            if case .denied = event { locationState = .denied } else { locationState = .unavailable }
        case .interrupted(let time):
            return pause(at: time, location: .interrupted)
        case .fix(let fix, let received):
            guard fix.timestamp >= start, fix.timestamp <= received,
                  received.timeIntervalSince(fix.timestamp) <= TrackPipeline.Tuning.standard.staleAfter,
                  abs(fix.longitude) <= 180,
                  let events = pipeline?.ingest(fix, receivedAt: received), !events.isEmpty else { return nil }
            for event in events {
                switch event {
                case .rejected:
                    return nil
                case .gap, .reinitialised, .tooFast, .tooFastEnded, .autoPaused, .autoResumed:
                    lastPoint = nil
                case .route(let point):
                    if lastPoint.map({ point.time.timeIntervalSince($0) > TrackPipeline.Tuning.standard.gapAfter }) ?? true {
                        route.append([point.coordinate])
                    } else {
                        route[route.count - 1].append(point.coordinate)
                    }
                    lastPoint = point.time
                    locationState = .active
                default: break
                }
            }
            // One update per accepted input, including phase changes without a route point.
            return received
        }
        return previous == locationState ? nil : .now
    }
}
