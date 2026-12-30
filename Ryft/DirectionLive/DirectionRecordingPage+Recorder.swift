import SwiftUI

/// The only boundary between the recording screen and the app's in-memory recorder.
extension DirectionRecordingPage {
    init(recorder: ActivityRouteRecorder, sport: Sport, showsLiveActivity: Binding<Bool>? = nil,
         minimize: (() -> Void)? = nil, canControl: @escaping () -> Bool = { true },
         localOnly: Bool = false, durable: Bool = true, checkpointFailed: Bool = false, discard: @escaping () -> Bool = { true },
         now: @escaping () -> Date = { .now }, preview: Bool = false,
         save: @escaping (Date, TrackSnapshot, Bool, Double?) -> Bool, close: @escaping () -> Void) {
        self.init(input: DirectionRecordingInput(
            title: { locale in
                DirectionLiveTrain.activity(sport, locale: locale, changingSport: true).formattedTitle ?? sport.name
            },
            hasGPS: recorder.allowsGPS(sport),
            usesSpeed: sport.paceStyle == .speed,
            showsLiveActivity: showsLiveActivity,
            startedAt: { recorder.startedAt },
            paused: { recorder.paused },
            reading: { date in
                guard recorder.sport == sport, let snapshot = recorder.snapshot(at: date) else { return nil }
                let signal = Self.signal(recorder.locationState, snapshot: snapshot)
                let measured = Self.measured(snapshot)
                return DirectionRecordingReading(seconds: snapshot.movingSec, signal: signal,
                                                 distance: measured ? snapshot.distanceM : nil,
                                                 secondsPerKilometre: snapshot.currentPace, metresPerSecond: snapshot.currentSpeed,
                                                 goalMinutes: recorder.goalMinutes, elapsed: snapshot.elapsedSec, lapSeconds: recorder.laps.map(\.movingSec),
                                                 partialGPS: measured && snapshot.partialGPS,
                                                 averageSecondsPerKilometre: snapshot.averagePace, averageMetresPerSecond: snapshot.averageSpeed)
            },
            trace: {
                guard recorder.sport == sport else { return nil }
                return DirectionRecordingTrace(recorder.route, latitude: \.latitude, longitude: \.longitude)
            },
            start: { gps, date in
                guard canControl(), recorder.startedAt == nil else { return }
                recorder.start(sport, gps: gps && sport.hasGPS, at: date)
            },
            pause: { date in if canControl(), recorder.sport == sport { recorder.pause(at: date) } },
            resume: { date in if canControl(), recorder.sport == sport { recorder.resume(at: date) } },
            finish: { date in if canControl(), recorder.sport == sport { recorder.finish(at: date) } },
            save: { date, metres in
                guard canControl(), recorder.sport == sport, let start = recorder.startedAt,
                      let snapshot = recorder.snapshot(at: date), snapshot.state == .finished else { return false }
                // The recorder bounds control times against the most recent fix, including after clock changes.
                let end = date.timeIntervalSince(start) == snapshot.elapsedSec ? date : start.addingTimeInterval(snapshot.elapsedSec)
                return save(end, snapshot, Self.measured(snapshot), metres)
            },
            close: { if canControl() { close() } },
            minimize: minimize,
            walking: sport == .walking || sport == .hiking,
            mobility: sport == .mobility || sport == .yoga || sport == .pilates,
            localOnly: localOnly, durable: durable, checkpointFailed: checkpointFailed,
            discard: { canControl() && discard() }, now: now,
            goal: Binding(get: { recorder.goalMinutes }, set: { if canControl() { recorder.setGoal(minutes: $0) } }),
            goalRange: RecordingCheckpoint.goalRange,
            markLap: { date in if canControl(), recorder.sport == sport { recorder.markLap(at: date) } },
            treadmill: sport == .indoorRunning ? Self.treadmillReading : nil, preview: preview
        ))
    }

    private static func treadmillReading(_ text: String, _ locale: Locale, _ active: Double) -> DirectionTreadmillReading {
        let metres = ActivityFormat.treadmillMetres(text, locale: locale)
        let invalid = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && metres == nil
        let tooFast = AddActivityModel.isTooFast(sport: .indoorRunning, distanceM: metres, duration: active)
        return .init(metres: metres, unit: ActivityFormat.distanceSymbol(locale), spokenUnit: AddActivitySheet.unitName(locale),
                     invalid: invalid, tooFast: tooFast,
                     pace: ActivityFormat.pace(movingSec: active, distanceM: metres, locale: locale),
                     spokenPace: ActivityFormat.spokenPace(movingSec: active, distanceM: metres, locale: locale))
    }

    /// An opt-in with no accepted location is still a timer. A later interruption does not erase measured distance.
    private static func measured(_ snapshot: TrackSnapshot) -> Bool {
        snapshot.gps != .off && snapshot.distanceM > 0
    }

    private static func signal(_ location: ActivityRouteRecorder.LocationState, snapshot: TrackSnapshot) -> DirectionRecordingReading.Signal {
        switch location {
        case .off: return .off
        case .requesting: return .requesting
        case .searching: return .searching
        case .denied: return .denied
        case .reducedAccuracy: return .reducedAccuracy
        case .unavailable: return .unavailable
        case .interrupted: return .interrupted
        case .active:
            if snapshot.tooFastSince != nil { return .tooFast }
            return snapshot.gps == .weak ? .weak : .active
        }
    }
}

#if DEBUG
@MainActor
private func makePreviewRecorder() -> ActivityRouteRecorder {
    ActivityRouteRecorder(source: ActivityCoreLocationSource(usageDescription: { nil }))
}

#Preview("Recording · timer or unavailable GPS") {
    @Previewable @State var previewRecording: ActivityRouteRecorder? = makePreviewRecorder()
    Group {
        if let recorder = previewRecording {
            DirectionRecordingPage(recorder: recorder, sport: .running, save: { _, _, _, _ in true }) {
                recorder.reset()
                previewRecording = nil
            }
        } else {
            DirectionPrimaryButton("outdoor_run") { previewRecording = makePreviewRecorder() }
        }
    }
    .directionPresented()
}
#endif
