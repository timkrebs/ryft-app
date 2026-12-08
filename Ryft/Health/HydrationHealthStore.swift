import Foundation
import HealthKit

enum HydrationHealthKind: String, CaseIterable, Codable {
    case water, caffeine

    fileprivate var type: HKQuantityType {
        switch self {
        case .water: return HKQuantityType(.dietaryWater)
        case .caffeine: return HKQuantityType(.dietaryCaffeine)
        }
    }

    fileprivate var unit: HKUnit {
        switch self {
        case .water: return .literUnit(with: .milli)
        case .caffeine: return .gramUnit(with: .milli)
        }
    }
}

struct HydrationSampleIDs: Codable, Equatable, Sendable {
    let water: UUID
    let caffeine: UUID?

    var all: [UUID] { [water] + (caffeine.map { [$0] } ?? []) }

    subscript(kind: HydrationHealthKind) -> UUID? { kind == .water ? water : caffeine }
}

struct HydrationStoredSample {
    let id: UUID
    let version: Int
}

struct HydrationSampleWrite {
    let amount: Double
    let version: Int
}

@MainActor
protocol HydrationHealthStore: AnyObject {
    var isAvailable: Bool { get }
    func requestHydrationAccess() async throws
    func canWrite(_ kind: HydrationHealthKind) -> Bool
    func save(_ samples: [HydrationHealthKind: HydrationSampleWrite], at date: Date,
              for identity: HydrationSampleIdentity) async throws
    func ownSample(_ kind: HydrationHealthKind, for identity: HydrationSampleIdentity) async throws -> HydrationStoredSample?
    func deleteOwnSample(_ kind: HydrationHealthKind, for identity: HydrationSampleIdentity,
                         legacyID: UUID?, minimumVersion: Int?) async throws
    func otherAppsWaterMl(from start: Date, to end: Date, excluding ids: Set<UUID>) async throws -> Int
}

struct HydrationWaterSample {
    let id: UUID
    let bundle: String
    let start: Date
    let ml: Double

    static func total(_ samples: [Self], from start: Date, to end: Date, excluding ids: Set<UUID>,
                      ownBundle: String?) -> Int {
        let ownPrefix = ownBundle.map { $0 + "." }
        let total = samples.reduce(0.0) { total, sample in
            guard sample.start >= start, sample.start < end, !ids.contains(sample.id),
                  sample.bundle != ownBundle, ownPrefix.map({ sample.bundle.hasPrefix($0) }) != true else { return total }
            return total + sample.ml
        }
        return Int(exactly: total.rounded(Rounding.rule)) ?? 0
    }
}

extension HealthKitManager: HydrationHealthStore {
    func requestHydrationAccess() async throws {
        try await store.requestAuthorization(toShare: [HydrationHealthKind.water.type, HydrationHealthKind.caffeine.type],
                                             read: [HydrationHealthKind.water.type])
    }

    func canWrite(_ kind: HydrationHealthKind) -> Bool {
        store.authorizationStatus(for: kind.type) == .sharingAuthorized
    }

    func save(_ samples: [HydrationHealthKind: HydrationSampleWrite], at date: Date,
              for identity: HydrationSampleIdentity) async throws {
        let objects = samples.map { kind, sample in
            HKQuantitySample(type: kind.type, quantity: HKQuantity(unit: kind.unit, doubleValue: sample.amount),
                             start: date, end: date, metadata: [
                                 HKMetadataKeyExternalUUID: identity.logID.uuidString,
                                 HKMetadataKeySyncIdentifier: identity.syncIdentifier(for: kind),
                                 HKMetadataKeySyncVersion: NSNumber(value: sample.version),
                             ])
        }
        try await store.save(objects)
    }

    func ownSample(_ kind: HydrationHealthKind, for identity: HydrationSampleIdentity) async throws -> HydrationStoredSample? {
        let predicate = Self.ownHydrationPredicate(kind, identity: identity)
        let query = HKSampleQueryDescriptor(predicates: [.quantitySample(type: kind.type, predicate: predicate)],
                                            sortDescriptors: [])
        return try await query.result(for: store).map {
            HydrationStoredSample(id: $0.uuid, version: ($0.metadata?[HKMetadataKeySyncVersion] as? NSNumber)?.intValue ?? 0)
        }.max { $0.version < $1.version }
    }

    func deleteOwnSample(_ kind: HydrationHealthKind, for identity: HydrationSampleIdentity,
                         legacyID: UUID?, minimumVersion: Int?) async throws {
        let predicate: NSPredicate
        if let legacyID {
            predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
                HKQuery.predicateForObject(with: legacyID), HKQuery.predicateForObjects(from: .default()),
            ])
        } else if let minimumVersion {
            predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
                Self.ownHydrationPredicate(kind, identity: identity),
                HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncVersion,
                                            operatorType: .greaterThanOrEqualTo, value: NSNumber(value: minimumVersion)),
            ])
        } else {
            predicate = Self.ownHydrationPredicate(kind, identity: identity)
        }
        _ = try await store.deleteObjects(of: kind.type, predicate: predicate)
    }

    private static func ownHydrationPredicate(_ kind: HydrationHealthKind, identity: HydrationSampleIdentity) -> NSPredicate {
        NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier,
                                        allowedValues: [identity.syncIdentifier(for: kind)]),
            HKQuery.predicateForObjects(from: .default()),
        ])
    }

    func otherAppsWaterMl(from start: Date, to end: Date, excluding ids: Set<UUID>) async throws -> Int {
        let kind = HydrationHealthKind.water
        let date = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let query = HKSampleQueryDescriptor(predicates: [.quantitySample(type: kind.type, predicate: date)],
                                            sortDescriptors: [])
        let samples = try await query.result(for: store).map {
            HydrationWaterSample(id: $0.uuid, bundle: $0.sourceRevision.source.bundleIdentifier,
                                 start: $0.startDate, ml: $0.quantity.doubleValue(for: kind.unit))
        }
        return HydrationWaterSample.total(samples, from: start, to: end, excluding: ids,
                                          ownBundle: Bundle.main.bundleIdentifier)
    }
}
