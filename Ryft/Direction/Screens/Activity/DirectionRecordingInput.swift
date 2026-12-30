import SwiftUI

/// The host owns the recording and its identity. Read on demand so the clock never copies the route.
@MainActor
struct DirectionRecordingInput {
    let title: (Locale) -> String
    let hasGPS: Bool
    let usesSpeed: Bool
    var showsLiveActivity: Binding<Bool>?
    let startedAt: () -> Date?
    let paused: () -> Bool
    let reading: (Date) -> DirectionRecordingReading?
    let trace: () -> DirectionRecordingTrace?
    let start: (Bool, Date) -> Void
    let pause: (Date) -> Void
    let resume: (Date) -> Void
    let finish: (Date) -> Void
    let save: (Date, Double?) -> Bool
    let close: () -> Void
    var minimize: (() -> Void)?
    var walking = false
    var mobility = false
    var localOnly = false
    var durable = true
    var checkpointFailed = false
    var discard: () -> Bool = { true }
    var now: () -> Date = { .now }
    var goal: Binding<Int?>?
    var goalRange = 1...1440
    var markLap: ((Date) -> Void)?
    var treadmill: ((String, Locale, Double) -> DirectionTreadmillReading)?
    var preview = false
}

struct DirectionRecordingReading {
    enum Signal: Equatable {
        case off, requesting, searching, active, weak, denied, reducedAccuracy, unavailable, interrupted, tooFast

        var message: String? {
            switch self {
            case .off: nil
            case .requesting: "recording_requesting"
            case .searching: "recording_searching"
            case .active: "recording_active"
            case .weak: "recording_weak"
            case .denied: "recording_denied"
            case .reducedAccuracy: "recording_reduced_accuracy"
            case .unavailable: "recording_unavailable"
            case .interrupted: "recording_interrupted"
            case .tooFast: "recording_too_fast"
            }
        }
    }

    let seconds: Double
    let signal: Signal
    let distance: Double?
    let secondsPerKilometre: Double?
    let metresPerSecond: Double?
    var goalMinutes: Int?
    var elapsed: Double?
    var lapSeconds: [Double] = []
    var partialGPS = false
    var averageSecondsPerKilometre: Double?
    var averageMetresPerSecond: Double?

    var pauseSeconds: Double { max(0, (elapsed ?? seconds) - seconds) }
    var openLap: Double { max(0, seconds - lapSeconds.reduce(0, +)) }
    var finalLaps: [Double] {
        guard !lapSeconds.isEmpty, openLap >= 1 else { return lapSeconds }
        return lapSeconds + [openLap]
    }

    struct Metric {
        let value: String
        let unit: String
        let spoken: String
    }

    func length(_ locale: Locale) -> Metric? {
        guard let distance, distance.isFinite, distance >= 0 else { return nil }
        let miles = locale.measurementSystem != .metric
        let length = Measurement(value: distance, unit: UnitLength.meters).converted(to: miles ? .miles : .kilometers)
        let style = FloatingPointFormatStyle<Double>.number.served(digits: 2)
        return Metric(value: length.value.formatted(style.locale(locale)), unit: miles ? "mi" : "km",
                      spoken: length.formatted(.measurement(width: .wide, usage: .asProvided, numberFormatStyle: style).locale(locale)))
    }

    func rate(speed: Bool, locale: Locale) -> Metric? {
        guard signal == .active else { return nil }
        return formattedRate(speed: speed, metresPerSecond: metresPerSecond, secondsPerKilometre: secondsPerKilometre, locale: locale)
    }

    func averageRate(speed: Bool, locale: Locale) -> Metric? {
        guard !partialGPS else { return nil }
        return formattedRate(speed: speed, metresPerSecond: averageMetresPerSecond,
                             secondsPerKilometre: averageSecondsPerKilometre, locale: locale)
    }

    private func formattedRate(speed: Bool, metresPerSecond: Double?, secondsPerKilometre: Double?, locale: Locale) -> Metric? {
        guard let distance, distance >= 20, distance.isFinite else { return nil }
        let miles = locale.measurementSystem != .metric
        if speed {
            guard let metresPerSecond, metresPerSecond.isFinite, metresPerSecond > 0 else { return nil }
            let rate = Measurement(value: metresPerSecond, unit: UnitSpeed.metersPerSecond)
                .converted(to: miles ? .milesPerHour : .kilometersPerHour)
            let style = FloatingPointFormatStyle<Double>.number.served(digits: 1)
            return Metric(value: rate.value.formatted(style.locale(locale)), unit: miles ? "mph" : "km/h",
                          spoken: rate.formatted(.measurement(width: .wide, usage: .asProvided, numberFormatStyle: style).locale(locale)))
        }
        guard let secondsPerKilometre else { return nil }
        let seconds = (secondsPerKilometre * (miles ? 1.609344 : 1)).rounded(.toNearestOrAwayFromZero)
        guard seconds >= 1, seconds < 3600 else { return nil }
        let duration = Duration.seconds(Int(seconds)).formatted(.units(allowed: [.minutes, .seconds], width: .wide).locale(locale))
        let spoken = DirectionDetailFormat.text(miles ? "recording_per_mile" : "recording_per_km", locale: locale, duration)
        return Metric(value: DirectionWorkoutFormat.clock(seconds), unit: miles ? "/mi" : "/km", spoken: spoken)
    }
}

/// A finish request is reversible until confirmation. After confirmation retry can only save the frozen result.
@MainActor
struct DirectionRecordingReview {
    private(set) var endedAt: Date?
    private(set) var closed = false
    private(set) var saved = false

    private(set) var treadmill: DirectionTreadmillReading?

    mutating func confirm(_ input: DirectionRecordingInput, at date: Date, distance: DirectionTreadmillReading? = nil) {
        guard !closed, !saved, let start = input.startedAt() else { return }
        if endedAt == nil {
            guard distance?.invalid != true, distance == nil || input.treadmill != nil else { return }
            treadmill = distance
            let end = max(start, date)
            input.finish(end)
            endedAt = end
        }
        if let endedAt { saved = input.save(endedAt, treadmill?.metres) }
    }

    mutating func close(_ input: DirectionRecordingInput) {
        guard !closed else { return }
        closed = true
        input.close()
    }
}
