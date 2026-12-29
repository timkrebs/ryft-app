import Foundation

/// Shared by the app and widget. A fresh, random ID belongs to one recording only.
struct OutdoorActivityAttributes: Codable {
    let id: UUID

    /// A one-recording navigation hint only. Never encode a user, position or stored activity ID.
    var returnURL: URL? { URL(string: "ryft://recording/\(id.uuidString)") }

    static func returnID(for url: URL) -> UUID? {
        guard let id = UUID(uuidString: url.lastPathComponent),
              OutdoorActivityAttributes(id: id).returnURL == url else { return nil }
        return id
    }

    struct ContentState: Codable, Hashable {
        let elapsedSeconds: Int
        let runningSince: Date?
        let distanceMetres: Int?
        let secondsPerKilometre: Int?
        let speedKmh: Double?
        let paused: Bool
        let gpsWeak: Bool
    }
}

extension OutdoorActivityAttributes.ContentState {
    /// ActivityKit owns the ticking clock. Stale content keeps the last reported elapsed time.
    func timerStart(stale: Bool) -> Date? {
        guard !stale, !paused, let runningSince else { return nil }
        return runningSince.addingTimeInterval(-Double(max(0, elapsedSeconds)))
    }

    var measuredDistance: Int? {
        guard let distanceMetres, distanceMetres >= 0 else { return nil }
        return distanceMetres
    }

    enum Rate: Equatable {
        case speed(Measurement<UnitSpeed>)
        case pace(seconds: Int, miles: Bool)
    }

    func rate(stale: Bool, locale: Locale) -> Rate? {
        guard timerStart(stale: stale) != nil, !gpsWeak, let measuredDistance, measuredDistance >= 20 else { return nil }
        let miles = locale.measurementSystem != .metric
        if let speedKmh {
            guard speedKmh.isFinite, speedKmh > 0 else { return nil }
            let speed = Measurement(value: speedKmh, unit: UnitSpeed.kilometersPerHour)
            return .speed(miles ? speed.converted(to: .milesPerHour) : speed)
        }
        guard let secondsPerKilometre else { return nil }
        let seconds = (Double(secondsPerKilometre) * (miles ? 1.609344 : 1)).rounded()
        guard seconds >= 1, seconds < 3600 else { return nil }
        return .pace(seconds: Int(seconds), miles: miles)
    }
}
