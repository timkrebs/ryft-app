import Foundation
import Testing
@testable import Ryft

/// RFT-173 metrics audit, part D: recorded activities (distance, pace, splits, elevation, duration, wire units).
///
/// Every expected value here was worked out by hand from the definitions in
/// `docs/work/2026-10-22-my-day-activities/design.md` (§3.3 steps 6–7, §3.4, §3.5, §4.2) and `platform-brief.md`, not read
/// back from the code. The pipeline vectors use the pedometer path (an indoor run): its distance is the pedometer's own
/// cumulative metres, so splits, moving time and pace can be checked to the exact number without GPS noise. The GPS path
/// (Kalman, settle window, gates) needs the fixture replays in `SplitsTests` and the device runs D1.
@Suite("Audit D: activity recording numbers")
struct ActivityRecordingAuditTests {
    private static let t0 = Date(timeIntervalSince1970: 1_781_420_400)
    private static let indoor = TrackPipeline.Configuration.indoor(Sport.indoorRunning.trackProfile, autoPause: false,
                                                                    pedometer: true)
    private static let de = Locale(identifier: "de_DE")
    private static let us = Locale(identifier: "en_US")
    private static let gb = Locale(identifier: "en_GB")

    private static func at(_ seconds: Double) -> Date { t0.addingTimeInterval(seconds) }

    /// A cumulative pedometer reading: `metres` since Start, at `seconds` after Start.
    private static func sample(_ seconds: Double, metres: Double) -> PedometerSample {
        PedometerSample(timestamp: at(seconds), steps: Int(metres * 1.25), distanceM: metres, cadence: 2.8)
    }

    private static func splitEvents(_ events: [PipelineEvent]) -> [TrackSplit] {
        events.compactMap { if case let .split(s) = $0 { s } else { nil } }
    }

    // MARK: splits (design §3.3 step 7)

    /// 2.5 m/s, a reading every 10 s, 1 300 m in 520 s. The 40th reading lands exactly on 1 000 m: split 1 ends there,
    /// 400 s. Finish adds the partial 300 m in 120 s. Durations sum to the moving time, distances to the total.
    @Test func aSplitExactlyOnTheKilometreAndThePartialLastSplit() {
        var p = TrackPipeline(configuration: Self.indoor)
        p.start(at: Self.t0)
        var events: [PipelineEvent] = []
        for k in 1 ... 52 { events += p.ingest(Self.sample(Double(10 * k), metres: 25 * Double(k))) }
        events += p.finish(at: Self.at(520))

        #expect(p.distanceM == 1_300)
        #expect(Self.splitEvents(events) == p.splits)
        #expect(p.splits.count == 2)
        let first = p.splits[0], last = p.splits[1]
        #expect(first.index == 1 && first.distanceM == 1_000 && first.durationSec == 400 && first.end == Self.at(400))
        #expect(last.index == 2 && last.distanceM == 300 && last.durationSec == 120 && last.end == Self.at(520))
        #expect(p.splits.map(\.durationSec).reduce(0, +) == p.movingTime(at: Self.at(520)))
        #expect(p.splits.map(\.distanceM).reduce(0, +) == p.distanceM)
        // Indoor: no elevation, so a split's climb is unknown, never 0.
        #expect(first.ascentM == nil && last.ascentM == nil)
        // Average pace = moving time / distance: 520 s / 1.3 km = 400 s/km.
        #expect(abs((p.averagePace(at: Self.at(520)) ?? 0) - 400) < 1e-9)
    }

    /// 3 m/s, a reading every 10 s of 30 m: 1 000 m falls a third of the way through the step from 990 m (330 s) to
    /// 1 020 m (340 s), so the crossing is interpolated to 333.33 s.
    @Test func aSplitInsideAStepIsInterpolated() {
        var p = TrackPipeline(configuration: Self.indoor)
        p.start(at: Self.t0)
        for k in 1 ... 34 { _ = p.ingest(Self.sample(Double(10 * k), metres: 30 * Double(k))) }
        #expect(p.splits.count == 1)
        let split = p.splits[0]
        #expect(abs(split.durationSec - 1_000.0 / 3) < 1e-5)
        #expect(abs(split.end.timeIntervalSince(Self.t0) - 1_000.0 / 3) < 1e-5)
    }

    /// A manual pause of 60 s (200 → 260 s) is neither split time nor pace time. 500 m before it, 25 m per 10 s after it:
    /// 1 000 m at 460 s elapsed = 400 s moving. Finish at 480 s leaves exactly 50 m, 5 % of a split: the partial split
    /// is added ("only from 5 % … (50 m)"), 20 s.
    @Test func aPauseIsLeftOutOfSplitsAndPaceAndAFivePercentRemainderIsASplit() {
        var p = TrackPipeline(configuration: Self.indoor)
        p.start(at: Self.t0)
        for k in 1 ... 20 { _ = p.ingest(Self.sample(Double(10 * k), metres: 25 * Double(k))) }
        p.pause(at: Self.at(200))
        p.resume(at: Self.at(260))
        for k in 1 ... 22 { _ = p.ingest(Self.sample(260 + Double(10 * k), metres: 500 + 25 * Double(k))) }
        _ = p.finish(at: Self.at(480))

        #expect(p.distanceM == 1_050)
        #expect(p.elapsedTime(at: Self.at(480)) == 480)
        #expect(p.movingTime(at: Self.at(480)) == 420)
        #expect(p.splits.map(\.distanceM) == [1_000, 50])
        #expect(p.splits.map(\.durationSec) == [400, 20])
        #expect(p.splits[0].end == Self.at(460))
        #expect(p.splits.map(\.durationSec).reduce(0, +) == p.movingTime(at: Self.at(480)))
        // 420 s over 1.05 km.
        #expect(abs((p.averagePace(at: Self.at(480)) ?? 0) - 400) < 1e-9)
    }

    /// Zero distance: no split, no pace (never 0:00). One reading of 15 m: below the 50 m partial split and the 20 m
    /// pace minimum, so no split and no pace; the 15 m stay in the total.
    @Test func zeroDistanceAndASingleReading() {
        var empty = TrackPipeline(configuration: Self.indoor)
        empty.start(at: Self.t0)
        _ = empty.finish(at: Self.at(30))
        #expect(empty.distanceM == 0 && empty.splits.isEmpty)
        #expect(empty.movingTime(at: Self.at(30)) == 30)
        #expect(empty.averagePace(at: Self.at(30)) == nil)

        var one = TrackPipeline(configuration: Self.indoor)
        one.start(at: Self.t0)
        _ = one.ingest(Self.sample(10, metres: 15))
        _ = one.finish(at: Self.at(10))
        #expect(one.distanceM == 15)
        #expect(one.splits.isEmpty)
        #expect(one.averagePace(at: Self.at(10)) == nil)
        #expect(one.snapshot(at: Self.at(10)).currentPace == nil)
    }

    /// 25 m per 10 s to 1 025 m at 410 s, then 1 049 m at 416 s, Finish at 416 s. One split (1 000 m in 400 s); the 49 m
    /// remainder is under 50 m, so no partial split: it stays in the totals only (design §3.3 step 7, R20). Average pace
    /// 416 s / 1.049 km = 396.568 s/km, shown as 6:37.
    @Test func aRemainderUnderFiftyMetresStaysInTheTotalsOnly() {
        var p = TrackPipeline(configuration: Self.indoor)
        p.start(at: Self.t0)
        for k in 1 ... 41 { _ = p.ingest(Self.sample(Double(10 * k), metres: 25 * Double(k))) }
        _ = p.ingest(Self.sample(416, metres: 1_049))
        _ = p.finish(at: Self.at(416))

        #expect(p.splits.count == 1)
        #expect(p.splits.first?.distanceM == 1_000 && p.splits.first?.durationSec == 400)
        #expect(p.distanceM == 1_049)
        #expect(p.movingTime(at: Self.at(416)) == 416)
        let pace = p.averagePace(at: Self.at(416)) ?? 0
        #expect(abs(pace - 416_000.0 / 1_049) < 1e-9 && abs(pace - 396.568) < 1e-3)
        #expect(ActivityFormat.pace(movingSec: 416, distanceM: 1_049, locale: Self.de) == "6:37\u{00A0}/km")
    }

    // MARK: elevation (design §3.4)

    /// Barometric, 2 m hysteresis: 0, 1, 2, 1, 3, 0 → up 2 (at 2), the dip of 1 is noise, up 1 more (at 3), then down 3.
    @Test func barometricHysteresisCountsTheWholeClimbAndIgnoresNoise() {
        var c = HysteresisCounter(threshold: 2)
        var up = 0.0, down = 0.0
        for v: Double in [0, 1, 2, 1, 3, 0] {
            let r = c.add(v)
            up += r.ascent
            down += r.descent
        }
        #expect(up == 3 && down == 3)
    }

    /// GPS-only, 5 m hysteresis: 100, 104, 99, 103.9 never move 5 m from the reference (100); 109 does (+9, counted in
    /// full); 104 is exactly 5 m back, which flips the direction (−5).
    @Test func gpsHysteresisCountsFromTheThresholdInclusive() {
        var c = HysteresisCounter(threshold: 5)
        var up = 0.0, down = 0.0
        for v: Double in [100, 104, 99, 103.9, 109, 104] {
            let r = c.add(v)
            up += r.ascent
            down += r.descent
        }
        #expect(up == 9 && down == 5)
    }

    // MARK: display (ActivityFormat)

    /// Pace is rounded to whole seconds before minutes and seconds are split, so 5:59.6 reads 6:00, never 5:60.
    @Test func paceRoundsToWholeSecondsAndNeverShowsSixtySeconds() {
        let de = Self.de
        #expect(ActivityFormat.pace(movingSec: 359.6, distanceM: 1_000, locale: de) == "6:00\u{00A0}/km")
        #expect(ActivityFormat.pace(movingSec: 359.5, distanceM: 1_000, locale: de) == "6:00\u{00A0}/km")
        #expect(ActivityFormat.pace(movingSec: 359.4, distanceM: 1_000, locale: de) == "5:59\u{00A0}/km")
        #expect(ActivityFormat.pace(movingSec: 59.5, distanceM: 1_000, locale: de) == "1:00\u{00A0}/km")
        #expect(ActivityFormat.pace(movingSec: 3_599.4, distanceM: 1_000, locale: de) == "59:59\u{00A0}/km")
        // An hour per km or slower isn't shown.
        #expect(ActivityFormat.pace(movingSec: 3_599.5, distanceM: 1_000, locale: de) == nil)
    }

    /// A partial split's pace is over its own distance: 120 s for 300 m = 400 s/km = 6:40.
    @Test func aPartialSplitsPaceIsForItsOwnDistance() {
        #expect(ActivityFormat.pace(movingSec: 120, distanceM: 300, locale: Self.us, inKilometres: true) == "6:40\u{00A0}/km")
        let partial = ActivitySplit(index: 2, distanceM: 300, durationSec: 120, ascentM: nil)
        #expect(ActivityFormat.splitLabel(partial, locale: Self.us) == "0.30 km")
    }

    /// No distance, zero distance or zero time: no pace (shown as the placeholder), never 0:00.
    @Test func paceIsMissingWithoutDistanceOrTime() {
        #expect(ActivityFormat.pace(movingSec: 600, distanceM: nil, locale: Self.de) == nil)
        #expect(ActivityFormat.pace(movingSec: 600, distanceM: 0, locale: Self.de) == nil)
        #expect(ActivityFormat.pace(movingSec: 0, distanceM: 1_000, locale: Self.de) == nil)
        #expect(ActivityFormat.speed(movingSec: 600, distanceM: nil, locale: Self.de) == nil)
        #expect(ActivityFormat.elevation(nil, locale: Self.de) == nil)
    }

    /// Road units (plan D2-2): miles where roads are in miles (US and UK), per km elsewhere; 1 mi = 1 609.344 m.
    @Test func paceAndSpeedFollowTheLocalesRoadUnit() {
        #expect(ActivityFormat.usesMiles(Self.us) && ActivityFormat.usesMiles(Self.gb) && !ActivityFormat.usesMiles(Self.de))
        #expect(ActivityFormat.pace(movingSec: 600, distanceM: 1_609.344, locale: Self.us) == "10:00\u{00A0}/mi")
        // The same run per km: 600 / 1.609344 = 372.8 s → 6:13.
        #expect(ActivityFormat.pace(movingSec: 600, distanceM: 1_609.344, locale: Self.us, inKilometres: true)
            == "6:13\u{00A0}/km")
        let kmh = ActivityFormat.speed(movingSec: 3_600, distanceM: 24_300, locale: Self.de) ?? ""
        #expect(kmh.contains("24,3") && kmh.contains("km/h"))
        let mph = ActivityFormat.speed(movingSec: 3_600, distanceM: 16_093.44, locale: Self.us) ?? ""
        #expect(mph.contains("10.0") && mph.contains("mph"))
        // 84.4 m = 276.9 ft.
        #expect(ActivityFormat.elevation(84.4, locale: Self.us)?.contains("277") == true)
    }

    /// A typed distance is converted to metres in the locale's unit.
    @Test func aTypedDistanceIsMetres() throws {
        let km = try #require(ActivityFormat.meters(fromInput: "5,2", locale: Self.de))
        #expect(abs(km - 5_200) < 1e-6)
        let miles = try #require(ActivityFormat.meters(fromInput: "3.1", locale: Self.us))
        #expect(abs(miles - 3.1 * 1_609.344) < 1e-6)
        #expect(ActivityFormat.meters(fromInput: "  ", locale: Self.de) == nil)
    }

    /// The detail's tile splits a value from its unit at the no-break space.
    @Test func theTileSplitsPaceFromItsUnit() {
        let parts = ActivityDetailViewModel.splitUnit("5:34\u{00A0}/km")
        #expect(parts.0 == "5:34" && parts.1 == "/km")
    }

    // MARK: manual entry (design §7.4, platform-brief: end > start, ≤ 24 h)

    /// 23:30 → 00:30 (UTC) is a valid hour across midnight; exactly 24 h is allowed, a second more is not.
    @Test func manualTimesAcrossMidnightAndTheDayCap() throws {
        let iso = ISO8601DateFormatter()
        let start = try #require(iso.date(from: "2026-11-20T23:30:00Z"))
        let end = try #require(iso.date(from: "2026-11-21T00:30:00Z"))
        let now = start.addingTimeInterval(2 * 86_400)
        let earliest = start.addingTimeInterval(-86_400)
        #expect(AddActivityModel.issues(start: start, end: end, now: now, earliest: earliest, distanceText: "", notes: "")
            .isEmpty)
        #expect(AddActivityModel.issues(start: start, end: start.addingTimeInterval(86_400), now: now, earliest: earliest,
                                        distanceText: "", notes: "").isEmpty)
        #expect(AddActivityModel.issues(start: start, end: start.addingTimeInterval(86_401), now: now, earliest: earliest,
                                        distanceText: "", notes: "").contains(.longerThanADay))
        #expect(AddActivityModel.issues(start: start, end: start, now: now, earliest: earliest, distanceText: "", notes: "")
            .contains(.endBeforeStart))
    }

    // MARK: wire (platform-brief `Activity`; API.md → Activities isn't published yet)

    /// Seconds and metres on the wire, timestamps RFC 3339 in UTC, an unknown value as `null` (never 0), splits as
    /// `{index, distance_m, duration_sec, ascent_m}` with an unknown climb absent or `null`.
    @Test func thePutBodyCarriesSecondsMetresAndUTC() throws {
        let iso = ISO8601DateFormatter()
        let start = try #require(iso.date(from: "2026-11-20T23:30:00Z"))
        let end = try #require(iso.date(from: "2026-11-21T00:30:00Z"))
        let id = try #require(UUID(uuidString: "6F1C2A9E-0000-4000-8000-0000000000D1"))
        let a = SportActivity(id: id, sport: .running, origin: .recorded, start: start, end: end, movingSec: 3_000,
                              distanceM: 10_000, ascentM: nil, descentM: nil,
                              splits: [ActivitySplit(index: 1, distanceM: 1_000, durationSec: 300, ascentM: nil),
                                       ActivitySplit(index: 2, distanceM: 420, durationSec: 126, ascentM: 4)],
                              clientUpdatedAt: end)
        let data = try APIClient.jsonEncoder.encode(SportActivityPut(a))
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["start"] as? String == "2026-11-20T23:30:00Z")
        #expect(object["end"] as? String == "2026-11-21T00:30:00Z")
        #expect((object["moving_sec"] as? NSNumber)?.doubleValue == 3_000)
        #expect((object["distance_m"] as? NSNumber)?.doubleValue == 10_000)
        #expect(object["ascent_m"] is NSNull)
        #expect(object["descent_m"] is NSNull)
        let splits = try #require(object["splits"] as? [[String: Any]])
        #expect(splits.count == 2)
        #expect((splits[0]["index"] as? NSNumber)?.intValue == 1)
        #expect((splits[0]["distance_m"] as? NSNumber)?.doubleValue == 1_000)
        #expect((splits[0]["duration_sec"] as? NSNumber)?.doubleValue == 300)
        #expect(splits[0]["ascent_m"] == nil || splits[0]["ascent_m"] is NSNull)
        #expect((splits[1]["ascent_m"] as? NSNumber)?.doubleValue == 4)
    }

    /// A row without an end goes out as start + moving time; empty splits and notes go as absent or null, not as 0 or "".
    @Test func theRowsWireDocumentNeverInventsZeros() throws {
        let start = Self.t0
        let row = LocalActivitySnapshot(id: UUID(), account: "audit", sport: .running, origin: .manual,
                                        phase: LocalActivity.savedPhase, start: start, end: nil, movingSec: 1_800,
                                        distanceM: nil, ascentM: nil, descentM: nil, perceivedEffort: nil, notes: "",
                                        recordRoute: false, routeWithheld: false, routeDroppedAt: nil, splits: [],
                                        localRevision: 1, confirmedRevision: 0, deletedAt: nil, lastAttempt: nil,
                                        createdAt: start, updatedAt: start)
        let a = row.activity
        #expect(a.end == start.addingTimeInterval(1_800))
        #expect(a.movingSec == 1_800)
        #expect(a.distanceM == nil && a.ascentM == nil && a.splits == nil && a.notes == nil)
    }

    // MARK: geodesy (ADR 0003)

    /// WGS84 (a = 6 378 137 m, f = 1/298.257223563). On the equator the geodesic is the arc a·Δλ, so 0.0001° is
    /// 11.131949 m.
    @Test func wgs84ConstantsAndAnEquatorialStep() {
        #expect(Geodesy.semiMajorAxis == 6_378_137)
        #expect(Geodesy.flattening == 1 / 298.257_223_563)
        let d = Geodesy.distance(Coordinate(latitude: 0, longitude: 0), Coordinate(latitude: 0, longitude: 0.0001))
        #expect(abs(d - 6_378_137 * 0.0001 * .pi / 180) < 1e-6)
    }
}
