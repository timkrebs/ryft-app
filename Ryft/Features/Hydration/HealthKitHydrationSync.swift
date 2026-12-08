import Foundation
import Observation

@MainActor
@Observable
final class HealthKitHydrationSync: HydrationHealthSink, HydrationExternalWater {
    private struct Settings: Codable {
        var writesEnabled = false
        var requestedAccess = false
        var samples: [UUID: HydrationSampleIDs] = [:]
    }

    private struct Owner: Equatable {
        let binding: AccountBinding
        let generation: Int
    }

    private let env: AppEnvironment
    private let health: any HydrationHealthStore
    private var settings = Settings()
    private var binding: AccountBinding?
    private var generation = 0
    private var externalWater: [String: Int] = [:]
    private var denied = false
    private(set) var isRequestingAccess = false
    @ObservationIgnored private weak var store: HydrationStore?
    @ObservationIgnored private var tail: Task<Void, Never>?

    init(env: AppEnvironment, health: any HydrationHealthStore) {
        self.env = env
        self.health = health
        restoreAccount()
    }

    func connect(to store: HydrationStore) { self.store = store }

    nonisolated static func stateKey(_ account: String) -> String { "hydration.health.\(account)" }

    var isAvailable: Bool { env.hydrationEnabled && activeBinding != nil && health.isAvailable }
    var writesEnabled: Bool { owner != nil && isAvailable && settings.writesEnabled && health.canWrite(.water) }
    var writeAccessDenied: Bool {
        owner != nil && isAvailable && (denied || (settings.writesEnabled && !health.canWrite(.water)))
    }

    func setWritesEnabled(_ on: Bool) async {
        guard let owner = prepareAccount(), isAvailable else { return }
        guard on else {
            settings.writesEnabled = false
            denied = false
            persist()
            return
        }
        guard !isRequestingAccess else { return }
        isRequestingAccess = true
        await enqueue(as: owner) { sync in
            defer { if sync.owner == owner { sync.isRequestingAccess = false } }
            guard sync.isAvailable else { return }
            if !sync.settings.requestedAccess {
                do {
                    try await sync.health.requestHydrationAccess()
                } catch {
                    if sync.owner == owner { sync.denied = !sync.health.canWrite(.water) }
                    return
                }
                guard sync.owner == owner else { return }
                sync.settings.requestedAccess = true
            }
            sync.settings.writesEnabled = sync.health.canWrite(.water)
            sync.denied = !sync.settings.writesEnabled
            sync.persist()
        }.value
    }

    func accountChanged() {
        cancelPending()
        denied = false
        externalWater = [:]
        restoreAccount()
    }

    func consentClosed() { cancelPending() }

    private func cancelPending() {
        // Leave the tail in place so already-started HealthKit work finishes before the next operation.
        generation += 1
        isRequestingAccess = false
    }

    func logStaged(_ log: HydrationLog) {
        guard let volume = log.volumeMl else { return }
        write(log, volumeMl: volume, caffeineMg: log.caffeineMg, replacing: false)
    }

    func logPortionChanged(_ log: HydrationLog, volumeMl: Int, caffeineMg: Double?) {
        guard prepareAccount() != nil else { return }
        guard writesEnabled, env.hydrationDataGrant != nil else {
            // RYFT can't write the new portion: the old samples would overstate the drink, so they go as on an undo.
            deleteSamples(for: log.clientLogId)
            return
        }
        write(log, volumeMl: volumeMl, caffeineMg: caffeineMg, replacing: true)
    }

    private func write(_ log: HydrationLog, volumeMl: Int, caffeineMg: Double?, replacing: Bool) {
        guard let owner = prepareAccount(), writesEnabled, let grant = env.hydrationDataGrant,
              let date = log.loggedAt.flatMap(DateParsing.rfc3339) else { return }
        let id = log.clientLogId
        enqueue(as: owner) { sync in
            guard sync.canWrite(as: owner, grant: grant) else { return }
            var removed = false
            defer {
                if removed, sync.owner == owner, sync.env.confirmedConsent() == grant {
                    sync.store?.healthSampleChanged(logID: id, sampleID: nil)
                }
            }
            do {
                if replacing {
                    removed = try await sync.removeSamples(for: id, as: owner)
                    guard sync.canWrite(as: owner, grant: grant) else { return }
                }
                let caffeine = caffeineMg.flatMap { $0 > 0 && sync.health.canWrite(.caffeine) ? $0 : nil }
                let ids = try await sync.health.save(waterMl: volumeMl, caffeineMg: caffeine, at: date, logID: id)
                guard sync.owner == owner, sync.env.confirmedConsent() == grant else { return }
                removed = false
                sync.settings.samples[id] = ids
                sync.persist()
                sync.store?.healthSampleChanged(logID: id, sampleID: ids.water)
            } catch { return }
        }
    }

    func deleteSamples(for logID: UUID) {
        guard let owner = prepareAccount(), health.isAvailable else { return }
        enqueue(as: owner) { sync in
            guard sync.health.isAvailable else { return }
            _ = try? await sync.removeSamples(for: logID, as: owner)
        }
    }

    private func removeSamples(for logID: UUID, as owner: Owner) async throws -> Bool {
        guard let ids = settings.samples[logID] else { return false }
        try await health.deleteOwnSamples(ids.all)
        guard self.owner == owner else { return false }
        settings.samples[logID] = nil
        persist()
        return true
    }

    func waterSampleID(for logID: UUID) -> UUID? {
        guard owner != nil else { return nil }
        return settings.samples[logID]?.water
    }

    func waterMl(on day: String) -> Int {
        guard owner != nil, isAvailable else { return 0 }
        return externalWater[day, default: 0]
    }

    func refreshExternalWater(for day: String) async {
        let calendar = Calendar.current
        guard let owner = prepareAccount(), isAvailable,
              let date = DayFormat.date(from: day, calendar: calendar),
              let bounds = calendar.dateInterval(of: .day, for: date) else { return }
        await enqueue(as: owner) { sync in
            guard sync.isAvailable else { return }
            var excluded = Set(sync.settings.samples.values.flatMap(\.all))
            excluded.formUnion(sync.store?.mirroredHealthSampleIDs ?? [])
            let total = try? await sync.health.otherAppsWaterMl(from: bounds.start, to: bounds.end, excluding: excluded)
            guard sync.owner == owner, sync.isAvailable else { return }
            sync.externalWater[day] = total ?? 0
        }.value
    }

    private var activeBinding: AccountBinding? {
        let binding = AccountBinding(env)
        guard !binding.demo, binding.account != nil, env.auth.isSignedIn, !env.auth.isLeaving else { return nil }
        return binding
    }

    private var owner: Owner? {
        guard let binding, binding == activeBinding else { return nil }
        return Owner(binding: binding, generation: generation)
    }

    private func prepareAccount() -> Owner? {
        if binding != activeBinding { accountChanged() }
        return owner
    }

    private func restoreAccount() {
        binding = activeBinding
        settings = binding?.account.flatMap {
            env.accountDocuments?.document(Settings.self, key: Self.stateKey($0))
        } ?? Settings()
    }

    private func persist() {
        guard let account = binding?.account else { return }
        env.accountDocuments?.saveDocument(settings, key: Self.stateKey(account), at: env.clock.now())
    }

    private func canWrite(as owner: Owner, grant: Consent) -> Bool {
        self.owner == owner && writesEnabled && env.hydrationDataGrant == grant
    }

    @discardableResult
    private func enqueue(as owner: Owner, _ run: @escaping @MainActor (HealthKitHydrationSync) async -> Void) -> Task<Void, Never> {
        let previous = tail
        let task = Task { @MainActor [weak self] in
            await previous?.value
            guard let self, self.owner == owner else { return }
            await run(self)
        }
        tail = task
        return task
    }
}
