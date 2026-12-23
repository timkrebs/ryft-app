import Testing
@testable import Ryft

struct OutdoorRouteTrimmerTests {
    private let origin = Coordinate(latitude: 0, longitude: 0)
    private let west = Coordinate(latitude: 0, longitude: -0.003)
    private let east = Coordinate(latitude: 0, longitude: 0.003)
    private var zone: OutdoorPrivacyZone { OutdoorPrivacyZone(center: origin, radiusMetres: 200) }

    @Test func unavailableOrInvalidZonesFailEvenBeforeTheFirstPoint() {
        #expect(throws: OutdoorRouteTrimmer.Failure.zonesUnavailable) {
            try OutdoorRouteTrimmer.trimmed([], zones: nil)
        }
        let invalid = [
            Coordinate(latitude: .nan, longitude: 0), Coordinate(latitude: 0, longitude: .infinity),
            Coordinate(latitude: -91, longitude: 0), Coordinate(latitude: 0, longitude: 181),
        ]
        for center in invalid {
            let bad = OutdoorPrivacyZone(center: center, radiusMetres: 200)
            #expect(throws: OutdoorRouteTrimmer.Failure.invalidZones) {
                try OutdoorRouteTrimmer.trimmed([], zones: [zone, bad])
            }
        }
        for radius in [Double.nan, .infinity, -.infinity, -200, 0, 100, 250, 501] {
            let bad = OutdoorPrivacyZone(center: origin, radiusMetres: radius)
            #expect(throws: OutdoorRouteTrimmer.Failure.invalidZones) {
                try OutdoorRouteTrimmer.trimmed([[west]], zones: [bad])
            }
        }
        #expect(throws: OutdoorRouteTrimmer.Failure.invalidZones) {
            try OutdoorRouteTrimmer.trimmed([], zones: Array(repeating: zone, count: 6))
        }
    }

    @Test func explicitEmptyZonesPreserveOrderAndExistingBreaks() throws {
        let segments = [[west, origin], [origin, east], [east]]
        let result = try OutdoorRouteTrimmer.trimmed(segments, zones: [])
        #expect(result == segments)
    }

    @Test func invalidFixesBreakRunsEvenWithoutZones() throws {
        for invalid in [Coordinate(latitude: .infinity, longitude: 0), Coordinate(latitude: 0, longitude: .nan),
                        Coordinate(latitude: 90.01, longitude: 0), Coordinate(latitude: 0, longitude: -180.01)] {
            let result = try OutdoorRouteTrimmer.trimmed([[west, invalid, east]], zones: [])
            #expect(result == [[west], [east]])
        }
    }

    @Test func dropsBoundaryAndInteriorAtBothEndsAndMidRoute() throws {
        // WGS84 equator, 200 m east of the origin.
        let boundary = Coordinate(latitude: 0, longitude: 0.001796630568239043)
        let farther = Coordinate(latitude: 0, longitude: 0.0031)
        let input = [[origin, west, origin, east, farther, boundary, east, origin], [], [origin]]
        let result = try OutdoorRouteTrimmer.trimmed(input, zones: [zone])
        #expect(result == [[west], [east, farther], [east]])
        let repeated = try OutdoorRouteTrimmer.trimmed(result, zones: [zone])
        #expect(repeated == result)
    }

    @Test func outsideEndpointsCannotBridgeAnyZone() throws {
        let remote = Coordinate(latitude: 1, longitude: 1)
        let others = [200.0, 300, 400, 500].map { OutdoorPrivacyZone(center: remote, radiusMetres: $0) }
        let result = try OutdoorRouteTrimmer.trimmed([[west, east], [remote]], zones: others + [zone])
        #expect(result == [[west], [east]])
        let clear = try OutdoorRouteTrimmer.trimmed([[west, east]], zones: others)
        #expect(clear == [[west, east]])
    }

    @Test func grazingEdgeWithNoInteriorFixStillBreaks() throws {
        let a = Coordinate(latitude: 0.0018, longitude: -0.001)
        let b = Coordinate(latitude: 0.0018, longitude: 0.001)
        let result = try OutdoorRouteTrimmer.trimmed([[a, b]], zones: [zone])
        #expect(result == [[a], [b]])
    }

    @Test func datelineWrapsForDistanceButNeverForDrawing() throws {
        let seam = OutdoorPrivacyZone(center: Coordinate(latitude: 0, longitude: 179.9999), radiusMetres: 200)
        let inside = Coordinate(latitude: 0, longitude: -179.9999)
        let a = Coordinate(latitude: 0, longitude: 179.997)
        let b = Coordinate(latitude: 0, longitude: -179.997)
        let result = try OutdoorRouteTrimmer.trimmed([[inside], [a, b]], zones: [seam])
        #expect(result == [[a], [b]])
        let withoutZones = try OutdoorRouteTrimmer.trimmed([[a, b]], zones: [])
        #expect(withoutZones == [[a], [b]])
    }

    @Test func longitudeShrinksNearPolesAndCrossingsStillBreak() throws {
        let polar = OutdoorPrivacyZone(center: Coordinate(latitude: 89.99, longitude: 0), radiusMetres: 200)
        let inside = Coordinate(latitude: 89.99, longitude: 8)
        let a = Coordinate(latitude: 89.99, longitude: -15)
        let b = Coordinate(latitude: 89.99, longitude: 15)
        let c = Coordinate(latitude: 89.99, longitude: 16)
        let result = try OutdoorRouteTrimmer.trimmed([[inside], [a, b, c]], zones: [polar])
        #expect(result == [[a], [b, c]])
    }

    @Test func ambiguousPolarEdgesAndLargeGapsAreBreaks() throws {
        let pole = Coordinate(latitude: 90, longitude: 0)
        let nearby = Coordinate(latitude: 89.999, longitude: 10)
        let distant = Coordinate(latitude: 0, longitude: 1)
        let result = try OutdoorRouteTrimmer.trimmed([[pole, nearby], [east, distant]], zones: [zone])
        #expect(result == [[pole], [nearby], [east], [distant]])
    }

    @Test func zoneDescriptionsAndReflectionExposeNoFields() {
        let value = zone
        #expect(value.description == "privacyZone")
        #expect(value.debugDescription == "privacyZone")
        #expect(Mirror(reflecting: value).children.isEmpty)
    }
}
