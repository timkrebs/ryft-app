import Foundation
import HealthKit

enum HydrationHealthKind: CaseIterable {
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
}

@MainActor
protocol HydrationHealthStore: AnyObject {
    var isAvailable: Bool { get }
    func requestHydrationAccess() async throws
    func canWrite(_ kind: HydrationHealthKind) -> Bool
    func save(waterMl: Int, caffeineMg: Double?, at date: Date, logID: UUID) async throws -> HydrationSampleIDs
    func deleteOwnSamples(_ ids: [UUID]) async throws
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

    func save(waterMl: Int, caffeineMg: Double?, at date: Date, logID: UUID) async throws -> HydrationSampleIDs {
        func sample(_ kind: HydrationHealthKind, amount: Double) -> HKQuantitySample {
            HKQuantitySample(type: kind.type, quantity: HKQuantity(unit: kind.unit, doubleValue: amount),
                             start: date, end: date, metadata: [HKMetadataKeyExternalUUID: logID.uuidString])
        }
        let water = sample(.water, amount: Double(waterMl))
        let caffeine = caffeineMg.flatMap {
            $0 > 0 && canWrite(.caffeine) ? sample(.caffeine, amount: $0) : nil
        }
        try await store.save([water] + (caffeine.map { [$0] } ?? []))
        return HydrationSampleIDs(water: water.uuid, caffeine: caffeine?.uuid)
    }

    func deleteOwnSamples(_ ids: [UUID]) async throws {
        let ids = Set(ids)
        guard !ids.isEmpty else { return }
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForObjects(with: ids),
            HKQuery.predicateForObjects(from: .default()),
        ])
        var remaining = ids.count
        var deletionError: Error?
        // A water-only drink can be erased even when iOS denied caffeine sharing.
        for kind in HydrationHealthKind.allCases where remaining > 0 {
            do {
                remaining -= try await store.deleteObjects(of: kind.type, predicate: predicate)
            } catch {
                deletionError = deletionError ?? error
            }
        }
        if remaining > 0, let deletionError { throw deletionError }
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
