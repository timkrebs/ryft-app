// Reads everything the backend needs out of HealthKit.
//
// Garmin Connect writes heart rate, resting HR, HRV, respiratory rate, SpO2,
// sleep (with stages on recent firmware), workouts, steps and active energy
// into Apple Health — enable it in Garmin Connect → More → Settings → Apple
// Health. From there this class is watch-agnostic.
//
// Incremental reads use HKAnchoredObjectQuery: HealthKit hands back only the
// samples added since the stored anchor, so a sync after the first backfill
// is small. Anchors are persisted per type after each successful upload.
import Foundation
import HealthKit
import os

struct HealthDelta {
    var samples: [Sample] = []
    var sleep: [SleepSegment] = []
    var workouts: [Workout] = []
    var isEmpty: Bool { samples.isEmpty && sleep.isEmpty && workouts.isEmpty }
    var count: Int { samples.count + sleep.count + workouts.count }
}

/// Who the per-user local state belongs to: the Supabase user id AuthService stores.
enum AccountScope {
    static let defaultsKey = "auth.lastUserID"

    static func current(_ defaults: UserDefaults = .standard) -> String? {
        defaults.string(forKey: defaultsKey)
    }

    static func matches(_ current: String?, _ captured: String?) -> Bool {
        guard let current, let captured else { return current == nil && captured == nil }
        return current.caseInsensitiveCompare(captured) == .orderedSame
    }
}

final class HealthKitManager {
    static let shared = HealthKitManager()
    let store = HKHealthStore()

    /// How far back the very first sync reaches. 90 days gives the scoring
    /// service enough history to build baselines on day one.
    var backfillDays = 90
    /// The most samples one anchored page may hold; `SyncEngine` sizes pages below it by bytes.
    var pageSize = 20_000

    struct QuantitySpec {
        let hkType: HKQuantityType
        let type: SampleType
        let unit: HKUnit
        let scale: Double // multiply the HK value (SpO2 is 0..1 in HealthKit)
        let unitLabel: String
    }

    let quantities: [QuantitySpec] = [
        .init(hkType: HKQuantityType(.heartRate), type: .heartRate, unit: .count().unitDivided(by: .minute()), scale: 1, unitLabel: "bpm"),
        .init(hkType: HKQuantityType(.heartRateVariabilitySDNN), type: .hrvSDNN, unit: .secondUnit(with: .milli), scale: 1, unitLabel: "ms"),
        .init(hkType: HKQuantityType(.restingHeartRate), type: .restingHR, unit: .count().unitDivided(by: .minute()), scale: 1, unitLabel: "bpm"),
        .init(hkType: HKQuantityType(.respiratoryRate), type: .respiratoryRate, unit: .count().unitDivided(by: .minute()), scale: 1, unitLabel: "brpm"),
        .init(hkType: HKQuantityType(.oxygenSaturation), type: .spo2, unit: .percent(), scale: 100, unitLabel: "%"),
        .init(hkType: HKQuantityType(.vo2Max), type: .vo2max, unit: HKUnit(from: "ml/kg*min"), scale: 1, unitLabel: "ml/kg/min"),
        .init(hkType: HKQuantityType(.activeEnergyBurned), type: .activeEnergy, unit: .kilocalorie(), scale: 1, unitLabel: "kcal"),
        .init(hkType: HKQuantityType(.stepCount), type: .steps, unit: .count(), scale: 1, unitLabel: "count"),
        .init(hkType: HKQuantityType(.bodyMass), type: .bodyMass, unit: .gramUnit(with: .kilo), scale: 1, unitLabel: "kg"),
    ]
    let sleepType = HKCategoryType(.sleepAnalysis)
    let workoutType = HKObjectType.workoutType()

    var readTypes: Set<HKObjectType> {
        Set(quantities.filter { $0.type != .bodyMass || sharesBodyMass }.map { $0.hkType as HKObjectType } + [sleepType, workoutType])
    }

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    // MARK: authorization

    func requestAuthorization() async throws {
        try await store.requestAuthorization(toShare: [], read: readTypes)
    }

    // Sync reads off the main actor. Bind the latest pilot allowance to the same account as its opt-in.
    let nutritionPilotAccount = OSAllocatedUnfairLock<String?>(initialState: nil)

    var sharesBodyMass: Bool {
        guard let account = AccountScope.current(defaults) else { return false }
        return allowsBodyMassUpload(for: account)
    }

    func allowsBodyMassUpload(for account: String) -> Bool {
        pilotAllows(account) && optedIntoBodyMass(account)
    }

    func optedIntoBodyMass(_ account: String) -> Bool {
        guard let current = AccountScope.current(defaults), current.caseInsensitiveCompare(account) == .orderedSame else { return false }
        return defaults.bool(forKey: bodyMassKey(current))
    }

    func pilotAllows(_ account: String) -> Bool {
        nutritionPilotAccount.withLock { $0?.caseInsensitiveCompare(account) == .orderedSame }
    }

    func requestBodyMass(for account: String) async throws {
        guard pilotAllows(account) else { throw CancellationError() }
        try await store.requestAuthorization(toShare: [], read: [HKQuantityType(.bodyMass)])
        guard pilotAllows(account), AccountScope.current(defaults)?.caseInsensitiveCompare(account) == .orderedSame,
              let current = AccountScope.current(defaults) else { throw CancellationError() }
        defaults.set(true, forKey: bodyMassKey(current))
    }

    func stopBodyMass() {
        if let account = AccountScope.current(defaults) { stopBodyMass(for: account) }
    }

    func stopBodyMass(for account: String) {
        guard let current = AccountScope.current(defaults), current.caseInsensitiveCompare(account) == .orderedSame else { return }
        defaults.removeObject(forKey: bodyMassKey(current))
    }

    private func bodyMassKey(_ account: String) -> String { "nutrition.healthkit.bodyMass.\(account)" }

    // MARK: anchors

    private let defaults = UserDefaults.standard

    /// Anchors belong to the signed-in user, so another account on this phone
    /// starts its own 90-day backfill.
    var anchorScope: String? { AccountScope.current(defaults) }

    private func anchorKey(_ id: String) -> String { anchorKey(id, scope: anchorScope) }

    private func anchorKey(_ id: String, scope: String?) -> String {
        "hk.anchor.\(scope ?? "signed-out").\(id)"
    }

    func setAnchor(_ data: Data?, for stream: HealthStream, scope: String?) {
        let current = anchorScope
        guard AccountScope.matches(current, scope) else { return }
        // Use exactly the scope we checked, including nil in developer key mode.
        let key = anchorKey(stream.anchorID, scope: current)
        if let data { defaults.set(data, forKey: key) } else { defaults.removeObject(forKey: key) }
    }

    private var anchorIDs: [String] { quantities.map(\.type.rawValue) + ["sleep", "workouts"] }

    /// Anchors from before they were per user move to the current user once.
    func migrateLegacyAnchors() {
        guard AccountScope.current(defaults) != nil else { return }
        for id in anchorIDs {
            let legacy = "hk.anchor.\(id)"
            guard let data = defaults.data(forKey: legacy) else { continue }
            if defaults.data(forKey: anchorKey(id)) == nil { defaults.set(data, forKey: anchorKey(id)) }
            defaults.removeObject(forKey: legacy)
        }
    }

    func anchor(for id: String) -> HKQueryAnchor? {
        guard let data = defaults.data(forKey: anchorKey(id)) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
    }

    func save(anchor: HKQueryAnchor, for id: String) {
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true) {
            defaults.set(data, forKey: anchorKey(id))
        }
    }

    /// The current user's anchors (called on log out and account switch, before the new id is stored).
    func resetAnchors() {
        for id in anchorIDs { defaults.removeObject(forKey: anchorKey(id)) }
    }

    /// Only applied on the first query for a type (no anchor yet).
    var backfillPredicate: NSPredicate {
        let start = Calendar.current.date(byAdding: .day, value: -backfillDays, to: .now)!
        return HKQuery.predicateForSamples(withStart: start, end: nil, options: [])
    }

    // MARK: incremental reads
    //
    // Each function returns one page plus the anchor that marks its end. The
    // caller uploads the page, then persists the anchor, then asks for the next
    // page until `more` is false. That ordering is what makes sync crash-safe.

    struct Page<T> {
        let items: [T]
        let anchor: HKQueryAnchor?
        let more: Bool
        /// Records deleted in Apple Health since the anchor (`deletedObjects`).
        var deleted: [UUID] = []
    }

    func quantityPage(_ spec: QuantitySpec, anchor: HKQueryAnchor?, predicate: NSPredicate?,
                      limit: Int) async throws -> Page<Sample> {
        let desc = HKAnchoredObjectQueryDescriptor(
            predicates: [.quantitySample(type: spec.hkType, predicate: predicate)], anchor: anchor, limit: limit)
        let result = try await desc.result(for: store)
        MainThread.assertOff("Mapping \(spec.type.rawValue)")
        let mapping = Signposts.sync.beginInterval("map", id: Signposts.sync.makeSignpostID())
        defer { Signposts.sync.endInterval("map", mapping) }
        let items = result.addedSamples.map { s in
            Sample(type: spec.type, start: s.startDate, end: s.endDate,
                   value: s.quantity.doubleValue(for: spec.unit) * spec.scale,
                   unit: spec.unitLabel, source: Self.sourceName(s), sourceBundleId: Self.sourceBundleID(s))
        }
        return Page(items: items, anchor: result.newAnchor, more: result.addedSamples.count >= limit,
                    deleted: result.deletedObjects.map(\.uuid))
    }

    func sleepPage(anchor: HKQueryAnchor?, predicate: NSPredicate?, limit: Int) async throws -> Page<SleepSegment> {
        let desc = HKAnchoredObjectQueryDescriptor(
            predicates: [.categorySample(type: sleepType, predicate: predicate)], anchor: anchor, limit: limit)
        let result = try await desc.result(for: store)
        MainThread.assertOff("Mapping sleep")
        let mapping = Signposts.sync.beginInterval("map", id: Signposts.sync.makeSignpostID())
        defer { Signposts.sync.endInterval("map", mapping) }
        let items = result.addedSamples.compactMap { s -> SleepSegment? in
            guard let stage = Self.sleepStage(s.value) else { return nil }
            return SleepSegment(start: s.startDate, end: s.endDate, stage: stage, source: Self.sourceName(s),
                                sourceBundleId: Self.sourceBundleID(s))
        }
        return Page(items: items, anchor: result.newAnchor, more: result.addedSamples.count >= limit,
                    deleted: result.deletedObjects.map(\.uuid))
    }

    func workoutPage(anchor: HKQueryAnchor?, predicate: NSPredicate?, limit: Int) async throws -> Page<Workout> {
        let desc = HKAnchoredObjectQueryDescriptor(predicates: [.workout(predicate)], anchor: anchor, limit: limit)
        let result = try await desc.result(for: store)
        MainThread.assertOff("Mapping workouts")
        let mapping = Signposts.sync.beginInterval("map", id: Signposts.sync.makeSignpostID())
        defer { Signposts.sync.endInterval("map", mapping) }
        let items = result.addedSamples.map { Self.map(workout: $0) }
        return Page(items: items, anchor: result.newAnchor, more: result.addedSamples.count >= limit,
                    deleted: result.deletedObjects.map(\.uuid))
    }

    // MARK: background delivery
    //
    // HealthKit wakes the app (briefly) when new samples of an observed type arrive;
    // we use that to run an incremental sync. The observers must be registered during
    // launch (RyftApp.init): in a background launch nothing else runs before HealthKit
    // delivers. Needs the HealthKit "Background Delivery" entitlement.

    /// Sleep, workouts, HRV, resting heart rate and respiratory rate can all change a score.
    /// Continuous heart rate rides along with these syncs.
    var observedTypes: [HKSampleType] {
        [sleepType, workoutType, HKQuantityType(.heartRateVariabilitySDNN),
         HKQuantityType(.restingHeartRate), HKQuantityType(.respiratoryRate)]
    }

    /// `.immediate` for the observed types only. Idempotent: called on every launch.
    /// Registrations outlive launches: earlier versions asked `.hourly` for every read
    /// type, so the unobserved ones are turned off again.
    func enableBackgroundDelivery() async {
        let observed = Set(observedTypes.map(\.identifier))
        for t in readTypes.compactMap({ $0 as? HKSampleType }) where !observed.contains(t.identifier) {
            try? await store.disableBackgroundDelivery(for: t)
        }
        for t in observedTypes {
            try? await store.enableBackgroundDelivery(for: t, frequency: .immediate)
        }
    }

    private var observers: [HKObserverQuery] = []

    /// `onChange` gets the delivery's completion and must call it, right after the upload
    /// (not after scoring and refreshes): a late completion makes HealthKit back off.
    func startObserving(onChange: @escaping @Sendable (_ done: @escaping @Sendable () -> Void) -> Void) {
        guard observers.isEmpty else { return }
        for t in observedTypes {
            let q = HKObserverQuery(sampleType: t, predicate: nil) { _, completion, error in
                guard error == nil else { return completion() }
                onChange { completion() }
            }
            store.execute(q)
            observers.append(q)
        }
    }

    // MARK: mapping

    static func sourceName(_ s: HKSample) -> String {
        s.sourceRevision.source.name
    }

    /// e.g. `com.ouraring.oura`; Profile → Data sources shows which app sent what.
    static func sourceBundleID(_ s: HKSample) -> String? {
        let id = s.sourceRevision.source.bundleIdentifier
        return id.isEmpty ? nil : id
    }

    static func sleepStage(_ raw: Int) -> SleepStage? {
        switch HKCategoryValueSleepAnalysis(rawValue: raw) {
        case .inBed: return .inBed
        case .asleepUnspecified: return .asleep
        case .asleepCore: return .core
        case .asleepDeep: return .deep
        case .asleepREM: return .rem
        case .awake: return .awake
        default: return nil
        }
    }

    static func map(workout w: HKWorkout) -> Workout {
        func avg(_ id: HKQuantityTypeIdentifier, _ unit: HKUnit) -> Double? {
            w.statistics(for: HKQuantityType(id))?.averageQuantity()?.doubleValue(for: unit)
        }
        func max(_ id: HKQuantityTypeIdentifier, _ unit: HKUnit) -> Double? {
            w.statistics(for: HKQuantityType(id))?.maximumQuantity()?.doubleValue(for: unit)
        }
        func sum(_ id: HKQuantityTypeIdentifier, _ unit: HKUnit) -> Double? {
            w.statistics(for: HKQuantityType(id))?.sumQuantity()?.doubleValue(for: unit)
        }
        let bpm = HKUnit.count().unitDivided(by: .minute())
        let distance = sum(.distanceWalkingRunning, .meter()) ?? sum(.distanceCycling, .meter())
            ?? sum(.distanceSwimming, .meter()) ?? sum(.distanceWheelchair, .meter())
        let zone = (w.metadata?[HKMetadataKeyTimeZone] as? String).flatMap(TimeZone.init(identifier:))
        let userEntered = (w.metadata?[HKMetadataKeyWasUserEntered] as? NSNumber)?.boolValue
        return Workout(id: w.uuid, activity: activityName(w.workoutActivityType),
                       start: w.startDate, end: w.endDate,
                       avgHr: avg(.heartRate, bpm), maxHr: max(.heartRate, bpm),
                       energyKcal: sum(.activeEnergyBurned, .kilocalorie()), distanceM: distance,
                       source: sourceName(w), strain: nil, sourceBundleId: sourceBundleID(w),
                       wasUserEntered: userEntered, tzOffsetSec: zone?.secondsFromGMT(for: w.startDate))
    }

    static func activityName(_ t: HKWorkoutActivityType) -> String {
        switch t {
        case .running: return "running"
        case .walking: return "walking"
        case .hiking: return "hiking"
        case .cycling: return "cycling"
        case .swimming: return "swimming"
        case .rowing: return "rowing"
        case .elliptical: return "elliptical"
        case .stairClimbing: return "stairs"
        case .traditionalStrengthTraining: return "strength"
        case .functionalStrengthTraining: return "functional_strength"
        case .crossTraining: return "crossfit"
        case .highIntensityIntervalTraining: return "hiit"
        case .yoga: return "yoga"
        case .pilates: return "pilates"
        case .coreTraining: return "core"
        case .soccer: return "soccer"
        case .tennis: return "tennis"
        case .crossCountrySkiing: return "xc_skiing"
        case .downhillSkiing: return "skiing"
        case .snowboarding: return "snowboarding"
        case .cooldown: return "cooldown"
        default: return "other"
        }
    }
}
