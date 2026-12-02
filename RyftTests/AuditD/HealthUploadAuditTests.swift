import Foundation
import HealthKit
import Testing
@testable import Ryft

/// RFT-173 metrics audit, part D: units and time on the way in from Apple Health and out to `POST /v1/sync`.
/// Pins the HealthKit → wire conversions against API.md → `POST /v1/sync` (the `type` / unit table, `Sample`,
/// `SleepSegment`, `Workout`, `invalid`). Pure mapping only: no HealthKit store is queried.
@Suite("Audit D: HealthKit upload units and time")
struct HealthUploadAuditTests {
    // MARK: helpers

    private func spec(_ type: SampleType) throws -> HealthKitManager.QuantitySpec {
        try #require(HealthKitManager.shared.quantities.first { $0.type == type })
    }

    /// What `HealthKitManager.quantityPage` puts into `Sample.value` for a quantity HealthKit holds.
    private func wireValue(_ type: SampleType, _ quantity: HKQuantity) throws -> Double {
        let s = try spec(type)
        return quantity.doubleValue(for: s.unit) * s.scale
    }

    private func close(_ a: Double, _ b: Double, _ tolerance: Double = 1e-9) -> Bool { abs(a - b) <= tolerance }

    private func berlin(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        return try #require(calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min)))
    }

    private func wire(_ date: Date) -> String? {
        SyncScreen.wire(date).map { String(decoding: $0, as: UTF8.self) }
    }

    private func object(_ value: some Encodable) throws -> [String: Any] {
        let data = try APIClient.jsonEncoder.encode(value)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    // MARK: the quantity table (HealthKitManager.quantities)

    /// API.md `type` table: wire names, labels and scales as the platform documents them.
    @Test func everyQuantitySpecMatchesTheDocumentedTypeAndUnit() throws {
        let expected: [SampleType: (hk: HKQuantityTypeIdentifier, label: String, scale: Double)] = [
            .heartRate: (.heartRate, "bpm", 1),
            .hrvSDNN: (.heartRateVariabilitySDNN, "ms", 1),
            .restingHR: (.restingHeartRate, "bpm", 1),
            .respiratoryRate: (.respiratoryRate, "brpm", 1),
            .spo2: (.oxygenSaturation, "%", 100),
            .vo2max: (.vo2Max, "ml/kg/min", 1),
            .activeEnergy: (.activeEnergyBurned, "kcal", 1),
            .steps: (.stepCount, "count", 1),
            .bodyMass: (.bodyMass, "kg", 1),
        ]
        let specs = HealthKitManager.shared.quantities
        #expect(specs.count == expected.count)
        #expect(Set(specs.map(\.type)) == Set(SampleType.allCases))
        for s in specs {
            let e = try #require(expected[s.type], "\(s.type)")
            #expect(s.hkType.identifier == e.hk.rawValue, "\(s.type)")
            #expect(s.unitLabel == e.label, "\(s.type)")
            #expect(s.scale == e.scale, "\(s.type)")
            // A unit HealthKit can't convert to raises at `doubleValue(for:)`: every one must fit its type.
            #expect(s.hkType.is(compatibleWith: s.unit), "\(s.type)")
        }
    }

    @Test func sampleTypeWireNamesAreTheDocumentedOnes() {
        let documented: Set = ["heart_rate", "hrv_sdnn", "hrv_rmssd", "resting_hr", "respiratory_rate", "spo2", "vo2max",
                               "active_energy", "steps", "basal_energy", "heart_rate_recovery", "body_mass"]
        #expect(Set(SampleType.allCases.map(\.rawValue)).isSubset(of: documented))
        #expect(SampleType.heartRate.rawValue == "heart_rate")
        #expect(SampleType.hrvSDNN.rawValue == "hrv_sdnn")
        #expect(SampleType.restingHR.rawValue == "resting_hr")
        #expect(SampleType.respiratoryRate.rawValue == "respiratory_rate")
        #expect(SampleType.spo2.rawValue == "spo2")
        #expect(SampleType.vo2max.rawValue == "vo2max")
        #expect(SampleType.activeEnergy.rawValue == "active_energy")
        #expect(SampleType.steps.rawValue == "steps")
        #expect(SampleType.bodyMass.rawValue == "body_mass")
    }

    /// API.md: "never convert or relabel an SDNN as RMSSD". Apple Health's HRV is SDNN, and the app has no RMSSD type.
    @Test func hrvIsSDNNAndNeverRMSSD() throws {
        #expect(SampleType(rawValue: "hrv_rmssd") == nil)
        let hrv = try spec(.hrvSDNN)
        #expect(hrv.hkType.identifier == HKQuantityTypeIdentifier.heartRateVariabilitySDNN.rawValue)
        // Typical 45 ms (HealthKit may hold it in seconds), edge 0.5 ms, boundary 0.
        #expect(try close(wireValue(.hrvSDNN, HKQuantity(unit: .second(), doubleValue: 0.045)), 45))
        #expect(try close(wireValue(.hrvSDNN, HKQuantity(unit: .secondUnit(with: .milli), doubleValue: 0.5)), 0.5))
        #expect(try wireValue(.hrvSDNN, HKQuantity(unit: .secondUnit(with: .milli), doubleValue: 0)) == 0)
    }

    /// HealthKit keeps SpO2 as a fraction (0.97); API.md wants percent 0–100.
    @Test func spo2GoesUpAsPercentNotFraction() throws {
        #expect(try close(wireValue(.spo2, HKQuantity(unit: .percent(), doubleValue: 0.97)), 97))
        #expect(try close(wireValue(.spo2, HKQuantity(unit: .percent(), doubleValue: 1)), 100))
        #expect(try wireValue(.spo2, HKQuantity(unit: .percent(), doubleValue: 0)) == 0)
    }

    @Test func heartRatesGoUpInBeatsPerMinute() throws {
        let perMinute = HKUnit.count().unitDivided(by: .minute())
        let perSecond = HKUnit.count().unitDivided(by: .second())
        #expect(try close(wireValue(.heartRate, HKQuantity(unit: perMinute, doubleValue: 62)), 62))
        // A source that wrote beats per second: 1 Hz is 60 bpm.
        #expect(try close(wireValue(.heartRate, HKQuantity(unit: perSecond, doubleValue: 1)), 60))
        #expect(try close(wireValue(.restingHR, HKQuantity(unit: perMinute, doubleValue: 48)), 48))
        #expect(try close(wireValue(.respiratoryRate, HKQuantity(unit: perMinute, doubleValue: 14.5)), 14.5))
        #expect(try close(wireValue(.respiratoryRate, HKQuantity(unit: perSecond, doubleValue: 0.25)), 15))
    }

    @Test func energyGoesUpInKilocaloriesEvenWhenWrittenInKilojoules() throws {
        #expect(try close(wireValue(.activeEnergy, HKQuantity(unit: .kilocalorie(), doubleValue: 71.4)), 71.4))
        // 418.4 kJ is 100 kcal (thermochemical calorie); never the kJ number itself.
        #expect(try close(wireValue(.activeEnergy, HKQuantity(unit: .jouleUnit(with: .kilo), doubleValue: 418.4)), 100, 0.1))
        #expect(try wireValue(.activeEnergy, HKQuantity(unit: .kilocalorie(), doubleValue: 0)) == 0)
    }

    @Test func stepsVO2MaxAndBodyMassKeepTheirDocumentedUnits() throws {
        #expect(try wireValue(.steps, HKQuantity(unit: .count(), doubleValue: 1_234)) == 1_234)
        let vo2 = HKUnit(from: "ml/kg*min")
        #expect(try close(wireValue(.vo2max, HKQuantity(unit: vo2, doubleValue: 42.5)), 42.5))
        // API.md D311: a vo2max `unit` over 32 bytes drops the sample.
        #expect(try spec(.vo2max).unitLabel.utf8.count <= 32)
        #expect(try close(wireValue(.bodyMass, HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: 78.2)), 78.2))
        // A weigh-in in pounds: 100 lb = 45.359237 kg.
        #expect(try close(wireValue(.bodyMass, HKQuantity(unit: .pound(), doubleValue: 100)), 45.359237, 1e-6))
    }

    // MARK: sleep

    /// HKCategoryValueSleepAnalysis → API.md `inbed | asleep | core | deep | rem | awake`.
    @Test func sleepStagesMapToTheDocumentedVocabulary() throws {
        let cases: [(HKCategoryValueSleepAnalysis, String)] = [
            (.inBed, "inbed"), (.asleepUnspecified, "asleep"), (.asleepCore, "core"),
            (.asleepDeep, "deep"), (.asleepREM, "rem"), (.awake, "awake"),
        ]
        for (value, wire) in cases {
            let stage = try #require(HealthKitManager.sleepStage(value.rawValue), "\(value.rawValue)")
            #expect(stage.rawValue == wire)
        }
        // A value a later iOS adds is left out, never guessed into a stage.
        #expect(HealthKitManager.sleepStage(99) == nil)
        #expect(HealthKitManager.sleepStage(-1) == nil)
    }

    // MARK: time on the wire

    /// Timestamps go up as UTC instants (`Z`), whole seconds; the local day is the platform's (`users.tz`).
    @Test func berlinLocalTimesGoUpAsUTCInstants() throws {
        // Typical: 23:30 CET on 2026-03-28 is 22:30Z, the same calendar date.
        #expect(try wire(berlin(2026, 3, 28, 23, 30)) == #""2026-03-28T22:30:00Z""#)
        // Midnight: 00:00 CET on 2026-03-29 is still 2026-03-28 in UTC.
        #expect(try wire(berlin(2026, 3, 29, 0, 0)) == #""2026-03-28T23:00:00Z""#)
        // DST (2026-03-29, 02:00 CET → 03:00 CEST): the last minute before is 00:59Z, the first after 01:00Z.
        #expect(try wire(berlin(2026, 3, 29, 1, 59)) == #""2026-03-29T00:59:00Z""#)
        #expect(try wire(berlin(2026, 3, 29, 3, 0)) == #""2026-03-29T01:00:00Z""#)
        #expect(try wire(berlin(2026, 3, 29, 3, 30)) == #""2026-03-29T01:30:00Z""#)
    }

    /// The wire has whole seconds only (`SyncScreen`): two instants within one second are one on the platform.
    @Test func subSecondInstantsShareOneWireSecond() throws {
        let base = try berlin(2026, 3, 28, 23, 30)
        #expect(wire(base.addingTimeInterval(0.2)) == #""2026-03-28T22:30:00Z""#)
        #expect(wire(base.addingTimeInterval(0.4)) == #""2026-03-28T22:30:00Z""#)
    }

    @Test func aSampleCarriesOnlyDocumentedFields() throws {
        let at = try berlin(2026, 3, 28, 23, 30)
        let sample = Sample(type: .spo2, start: at, end: at.addingTimeInterval(60), value: 97, unit: "%",
                            source: "Alex's Apple Watch", sourceBundleId: "com.apple.health.81E2")
        let json = try object(sample)
        let documented: Set = ["id", "type", "start", "end", "value", "unit", "source", "source_bundle_id"]
        #expect(Set(json.keys).isSubset(of: documented))
        #expect(json["type"] as? String == "spo2")
        #expect(json["start"] as? String == "2026-03-28T22:30:00Z")
        #expect(json["end"] as? String == "2026-03-28T22:31:00Z")
        #expect((json["value"] as? NSNumber)?.doubleValue == 97)
        #expect(json["source_bundle_id"] as? String == "com.apple.health.81E2")
        // Without a bundle id the key is left out (not "").
        let bare = try object(Sample(type: .steps, start: at, end: at, value: 10, unit: "count", source: "iPhone"))
        #expect(!bare.keys.contains("source_bundle_id"))
    }

    @Test func aSleepSegmentGoesUpWithItsStageName() throws {
        let start = try berlin(2026, 3, 29, 1, 30)
        let json = try object(SleepSegment(start: start, end: start.addingTimeInterval(3_600), stage: .inBed, source: "Watch"))
        #expect(json["stage"] as? String == "inbed")
        // 01:30 CET → 03:30 CEST across the switch: one real hour, 00:30Z–01:30Z.
        #expect(json["start"] as? String == "2026-03-29T00:30:00Z")
        #expect(json["end"] as? String == "2026-03-29T01:30:00Z")
    }

    /// No zero stands in for a missing value: absent heart rate, energy, distance and offset are left out.
    @Test func aWorkoutLeavesMissingValuesOutAndKeepsItsOffset() throws {
        let start = try berlin(2026, 3, 29, 1, 30)
        let documented: Set = ["id", "activity", "start", "end", "avg_hr", "max_hr", "energy_kcal", "distance_m", "source",
                               "strain", "source_bundle_id", "was_user_entered", "tz_offset_sec"]
        let bare = Workout(id: UUID(), activity: "running", start: start, end: start.addingTimeInterval(3_600), avgHr: nil,
                           maxHr: nil, energyKcal: nil, distanceM: nil, source: "Connect", strain: nil)
        let json = try object(bare)
        #expect(Set(json.keys).isSubset(of: documented))
        for key in ["avg_hr", "max_hr", "energy_kcal", "distance_m", "tz_offset_sec", "strain", "was_user_entered"] {
            #expect(!json.keys.contains(key), "\(key)")
        }
        let full = Workout(id: UUID(), activity: "running", start: start, end: start.addingTimeInterval(3_600), avgHr: 151.5,
                           maxHr: 178, energyKcal: 702, distanceM: 10_240, source: "Connect", strain: nil,
                           wasUserEntered: false, tzOffsetSec: 3_600)
        let sent = try object(full)
        #expect(Set(sent.keys).isSubset(of: documented))
        #expect((sent["tz_offset_sec"] as? NSNumber)?.intValue == 3_600)
        #expect((sent["avg_hr"] as? NSNumber)?.doubleValue == 151.5)
        #expect((sent["energy_kcal"] as? NSNumber)?.doubleValue == 702)
        #expect((sent["distance_m"] as? NSNumber)?.doubleValue == 10_240)
    }

    @Test func workoutActivityNames() {
        #expect(HealthKitManager.activityName(.running) == "running")
        #expect(HealthKitManager.activityName(.traditionalStrengthTraining) == "strength")
        #expect(HealthKitManager.activityName(.highIntensityIntervalTraining) == "hiit")
        #expect(HealthKitManager.activityName(.golf) == "other")
    }

    // MARK: what the platform would refuse

    /// API.md `invalid`: a `body_mass` with a unit other than `kg` or a value outside 25–350 inclusive.
    @Test func bodyMassOutsideTheDocumentedRangeStaysOnThePhone() throws {
        let at = try berlin(2026, 3, 28, 7, 0)
        func passes(_ value: Double, _ unit: String = "kg") -> Bool {
            Sample(type: .bodyMass, start: at, end: at, value: value, unit: unit, source: "Health").passesValidation
        }
        #expect(passes(78.2))
        #expect(passes(25) && passes(350))
        #expect(!passes(24.99) && !passes(350.01))
        #expect(!passes(78.2, "lb"))
    }

    // MARK: last night as Apple Health has it (display, not uploaded)

    @Test func rawNightSumsOnlyAsleepStagesAndRoundsToWholeMinutes() throws {
        let bed = try berlin(2026, 3, 28, 23, 0)
        func seg(_ from: Double, _ to: Double, _ stage: SleepStage, _ source: String = "Watch") -> SleepSegment {
            SleepSegment(start: bed.addingTimeInterval(from * 60), end: bed.addingTimeInterval(to * 60), stage: stage,
                         source: source)
        }
        // In bed from 23:00; core 60, deep 30, awake 5, REM 30.5 → 120.5 min asleep → 121.
        let night = try #require(RawNight.from([
            seg(0, 480, .inBed), seg(10, 70, .core), seg(70, 100, .deep), seg(100, 105, .awake), seg(105, 135.5, .rem),
        ]))
        #expect(night.asleepMin == 121)
        #expect(night.bedtime == bed)
        #expect(night.wake == bed.addingTimeInterval(480 * 60))
        // Under a minute asleep is no night.
        #expect(RawNight.from([seg(0, 0.5, .core)]) == nil)
    }

    /// RFT-173 F-07: SCORING.md:666's night window opens at 20:00 the evening before (it was 18:00).
    @Test func rawNightWindowStartsAt20OnTheEveningBefore() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        // Typical: 08:00 on 2026-03-28 → 20:00 CET on 03-27 = 19:00Z.
        let morning = try berlin(2026, 3, 28, 8, 0)
        let evening = try berlin(2026, 3, 27, 20, 0)
        #expect(RawNight.window(before: morning, calendar: calendar) == evening)
        #expect(wire(evening) == #""2026-03-27T19:00:00Z""#)
        // The DST morning: 08:00 CEST on 03-29 → 20:00 CET on 03-28 (19:00Z).
        let dstMorning = try berlin(2026, 3, 29, 8, 0)
        #expect(wire(RawNight.window(before: dstMorning, calendar: calendar)) == #""2026-03-28T19:00:00Z""#)
        // The night after it: 01:00 CEST on 03-30 → 20:00 CEST on 03-29 (18:00Z).
        let afterDST = try berlin(2026, 3, 30, 1, 0)
        #expect(wire(RawNight.window(before: afterDST, calendar: calendar)) == #""2026-03-29T18:00:00Z""#)
    }
}
