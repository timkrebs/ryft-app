import Foundation
import Testing
@testable import Ryft

struct OutdoorActivityAttributesTests {
    private typealias State = OutdoorActivityAttributes.ContentState
    private let anchor = Date(timeIntervalSinceReferenceDate: 10000)
    private let metric = Locale(identifier: "de_DE")
    private let imperial = Locale(identifier: "en_US")

    private func snapshot(paused: Bool = false, weak: Bool = false, distance: Int? = 3000, speed: Double? = nil) -> State {
        State(elapsedSeconds: 900, runningSince: anchor, distanceMetres: distance,
              secondsPerKilometre: speed == nil ? 300 : nil, speedKmh: speed, paused: paused, gpsWeak: weak)
    }

    @Test func anchorIncludesOnlyPreviouslyRecordedTime() throws {
        let start = try #require(snapshot().timerStart(stale: false))
        #expect(anchor.addingTimeInterval(30).timeIntervalSince(start) == 930)
        let frozen = State(elapsedSeconds: 900, runningSince: nil, distanceMetres: nil, secondsPerKilometre: nil,
                           speedKmh: nil, paused: false, gpsWeak: false)
        #expect(frozen.timerStart(stale: false) == nil)
        #expect(OutdoorActivityClock(state: frozen, stale: false) == .overdue)
        #expect(snapshot(paused: true).timerStart(stale: false) == nil)
        #expect(snapshot().timerStart(stale: true) == nil)
        #expect(snapshot(weak: true).timerStart(stale: false) == start)
    }

    @Test func aLongPauseKeepsItsTimeWithoutAnOverdueWarning() {
        let paused = State(elapsedSeconds: 3782, runningSince: nil, distanceMetres: 10520,
                           secondsPerKilometre: nil, speedKmh: nil, paused: true, gpsWeak: false)
        #expect(OutdoorActivityClock(state: paused, stale: false) == .paused(3782))
        #expect(OutdoorActivityClock(state: paused, stale: true) == .paused(3782))
        #expect(OutdoorActivityClock(state: snapshot(paused: true), stale: true) == .paused(900))
    }

    @Test(arguments: [true, false])
    func aStaleRecordingNeverRewindsToAnOldElapsedValue(weak: Bool) {
        let state = snapshot(weak: weak)
        let active = OutdoorActivityClock(state: state, stale: false)
        #expect(active == .running(anchor.addingTimeInterval(-900)))
        #expect(OutdoorActivityClock(state: state, stale: true) == .overdue)
    }

    @Test func onlyCurrentReliableMeasurementsShowARate() {
        for state in [snapshot(weak: true), snapshot(paused: true), snapshot(distance: 19), snapshot(distance: nil),
                      snapshot(speed: .infinity), snapshot(speed: -1)] {
            #expect(state.rate(stale: false, locale: metric) == nil)
        }
        #expect(snapshot().rate(stale: true, locale: metric) == nil)
        #expect(snapshot(distance: -1).measuredDistance == nil)
        #expect(snapshot(weak: true).measuredDistance == 3000)
        #expect(snapshot().rate(stale: false, locale: metric) == .pace(seconds: 300, miles: false))
        #expect(snapshot().rate(stale: false, locale: imperial) == .pace(seconds: 483, miles: true))
        let ride = snapshot(speed: 16.09344)
        guard case let .speed(speed) = ride.rate(stale: false, locale: imperial) else {
            Issue.record("Expected a cycling speed")
            return
        }
        #expect(speed.unit == UnitSpeed.milesPerHour)
        #expect(abs(speed.value - 10) < 0.001)
    }

    @Test func payloadContainsOnlyTokenAndDisplayFields() throws {
        let encoder = JSONEncoder()
        let attributes = OutdoorActivityAttributes(id: UUID())
        let data = try encoder.encode(attributes)
        let fields = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(fields.keys) == ["id"])
        let decoded = try JSONDecoder().decode(OutdoorActivityAttributes.self, from: data)
        #expect(decoded.id == attributes.id)

        var keys: Set<String> = []
        for state in [snapshot(), snapshot(speed: 24)] {
            let encoded = try encoder.encode(state)
            let object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
            keys.formUnion(object.keys)
            let roundTrip = try JSONDecoder().decode(State.self, from: encoded)
            #expect(roundTrip == state)
        }
        #expect(keys == ["elapsedSeconds", "runningSince", "distanceMetres", "secondsPerKilometre", "speedKmh", "paused", "gpsWeak"])
    }
}
