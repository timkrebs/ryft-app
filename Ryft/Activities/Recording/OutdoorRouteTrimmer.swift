import Foundation

/// The effective circle supplied by the zone owner, after any private offset (§8.2).
struct OutdoorPrivacyZone: Sendable, LocationRedacting {
    let center: Coordinate
    let radiusMetres: Double

    var description: String { "privacyZone" }
}

enum OutdoorRouteTrimmer {
    enum Failure: Error, Equatable {
        case zonesUnavailable
        case invalidZones
    }

    /// Call only after route opt-in. Preserve every break, including single-point runs.
    /// A caller that simplifies a route must trim the simplified segments again.
    static func trimmed(_ segments: [[Coordinate]], zones: [OutdoorPrivacyZone]?) throws -> [[Coordinate]] {
        guard let zones else { throw Failure.zonesUnavailable }
        guard zones.count <= 5, zones.allSatisfy({ zone in
            valid(zone.center) && [200.0, 300, 400, 500].contains(zone.radiusMetres)
        }) else { throw Failure.invalidZones }

        var result: [[Coordinate]] = []
        var clearance = Array(repeating: 0.0, count: zones.count)
        for segment in segments {
            var run: [Coordinate] = []
            for point in segment {
                guard valid(point) else {
                    if !run.isEmpty { result.append(run) }
                    run = []
                    continue
                }
                let bound = run.last.map { lengthBound(from: $0, to: point) } ?? 0
                var split = bound > maximumStepMetres
                var outside = true
                for (index, zone) in zones.enumerated() {
                    // Include the boundary and allow a millimetre for inverse-solution rounding.
                    let margin = Geodesy.distance(point, zone.center) - zone.radiusMetres - 0.001
                    guard margin.isFinite, margin > 0 else {
                        outside = false
                        break
                    }
                    // Any path touching the closed circle must spend at least the sum of
                    // both endpoint clearances reaching and leaving it (triangle inequality).
                    if !run.isEmpty, clearance[index] + margin <= bound { split = true }
                    clearance[index] = margin
                }
                if !outside || split {
                    if !run.isEmpty { result.append(run) }
                    run = []
                }
                if outside { run.append(point) }
            }
            if !run.isEmpty { result.append(run) }
        }
        return result
    }

    private static func valid(_ point: Coordinate) -> Bool {
        point.latitude.isFinite && point.longitude.isFinite && abs(point.latitude) <= 90 && abs(point.longitude) <= 180
    }

    // The recorder already breaks timed gaps. Without timestamps, never bridge a kilometre-scale jump.
    private static let maximumStepMetres = 1_000.0

    /// Upper bound for the shortest geodesic and any map line monotone in latitude and longitude.
    /// Both WGS84 curvature radii are below 6,400 km. Longitude scale is greatest nearest the equator.
    private static func lengthBound(from a: Coordinate, to b: Coordinate) -> Double {
        let longitude = abs(b.longitude - a.longitude)
        // A renderer could take the long way around a seam or assign any longitude at a pole.
        guard longitude < 180, abs(a.latitude) < 90, abs(b.latitude) < 90 else { return .infinity }
        let nearest = a.latitude * b.latitude <= 0 ? 0 : min(abs(a.latitude), abs(b.latitude))
        let radians = Double.pi / 180
        return 6_400_000 * radians * (abs(b.latitude - a.latitude) + longitude * cos(nearest * radians))
    }
}
