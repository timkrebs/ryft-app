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
    private let journal: HydrationHealthJournal
    private var settings = Settings()
    private var binding: AccountBinding?
    private var generation = 0
    private var externalWater: [String: Int] = [:]
    private var denied = false
    private(set) var isRequestingAccess = false
    @ObservationIgnored private weak var store: HydrationStore?
    @ObservationIgnored private var tail: Task<Void, Never>?

    init(env: AppEnvironment, health: any HydrationHealthStore, journal: HydrationHealthJournal? = nil) {
        self.env = env
        self.health = health
        self.journal = journal ?? HydrationHealthJournal(live: env.isLive)
        restoreAccount()
    }

    func connect(to store: HydrationStore) {
        self.store = store
        retryPending()
    }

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
            await sync.reconcilePending(as: owner)
        }.value
    }

    func accountChanged() {
        cancelPending()
        denied = false
        externalWater = [:]
        restoreAccount()
        retryPending()
    }

    func consentClosed() {
        cancelPending()
        guard let owner, let key = try? accountKey(for: owner) else { return }
        try? journal.cancelSaves(account: key)
        retryPending()
    }

    func consentGateClosed() { cancelPending() }

    private func cancelPending() {
        // Leave the tail in place so already-started HealthKit work finishes before the next operation.
        generation += 1
        isRequestingAccess = false
    }

    func logStaged(_ log: HydrationLog) {
        guard let volume = log.volumeMl else { return }
        write(log, volumeMl: volume, caffeineMg: log.caffeineMg, replacing: false)
    }

    func logPortionChanged(_ log: HydrationLog, volumeMl: Int, caffeineMg: Double?) throws {
        guard prepareAccount() != nil else { return }
        guard writesEnabled, env.hydrationDataGrant != nil else {
            // RYFT can't write the new portion: the old samples would overstate the drink, so they go as on an undo.
            try deleteSamples(for: log.clientLogId)
            return
        }
        write(log, volumeMl: volumeMl, caffeineMg: caffeineMg, replacing: true)
    }

    private func write(_ log: HydrationLog, volumeMl: Int, caffeineMg: Double?, replacing: Bool) {
        guard let owner = prepareAccount(), writesEnabled, let grant = env.hydrationDataGrant,
              let date = log.loggedAt.flatMap(DateParsing.rfc3339) else { return }
        enqueue(as: owner) { sync in
            guard sync.canWrite(as: owner, grant: grant) else { return }
            guard sync.store?.healthLog(for: log.clientLogId) != nil else { return }
            guard let key = try? sync.accountKey(for: owner) else { return }
            let id = HydrationSampleIdentity(accountKey: key, logID: log.clientLogId)
            let drink = Drink(volumeMl: volumeMl, caffeineMg: caffeineMg, date: date)
            do {
                try sync.stageSave(id, revision: log.revision, drink: drink, grant: grant, replacing: replacing)
                await sync.reconcile(id, as: owner, drink: drink)
            } catch { return }
        }
    }

    func deleteSamples(for logID: UUID) throws {
        guard let owner = prepareAccount(), health.isAvailable else { return }
        let id = HydrationSampleIdentity(accountKey: try accountKey(for: owner), logID: logID)
        try journal.stageDeletion(for: id, legacy: settings.samples[logID])
        forgetLegacy(id)
        enqueue(as: owner) { sync in
            await sync.reconcile(id, as: owner)
        }
    }

    func retryPending() {
        guard let owner else { return }
        enqueue(as: owner) { await $0.reconcilePending(as: owner) }
    }

    func waterSampleID(for logID: UUID) -> UUID? {
        guard let owner else { return nil }
        if let key = try? accountKey(for: owner),
           let entry = try? journal.samples(for: .init(accountKey: key, logID: logID))[.water] {
            return entry.intent == .delete ? nil : (entry.sampleID ?? entry.legacyID)
        }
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
            await sync.reconcilePending(as: owner)
            guard sync.owner == owner, sync.isAvailable else { return }
            var excluded = Set(sync.settings.samples.values.flatMap(\.all))
            if let key = try? sync.accountKey(for: owner), let logs = try? sync.journal.logs(for: key) {
                excluded.formUnion(logs.values.flatMap { $0.values.flatMap { [$0.sampleID, $0.legacyID].compactMap { $0 } } })
            }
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

    private func accountKey(for owner: Owner) throws -> String {
        guard let account = owner.binding.account else { throw CancellationError() }
        return try journal.accountKey(account)
    }

    private func forgetLegacy(_ id: HydrationSampleIdentity) {
        if settings.samples.removeValue(forKey: id.logID) != nil { persist() }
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

extension HealthKitHydrationSync {
    private struct Drink {
        let volumeMl: Int
        let caffeineMg: Double?
        let date: Date

        init(volumeMl: Int, caffeineMg: Double?, date: Date) {
            self.volumeMl = volumeMl
            self.caffeineMg = caffeineMg
            self.date = date
        }

        init?(_ log: HydrationLog) {
            guard let volume = log.volumeMl, let date = log.loggedAt.flatMap(DateParsing.rfc3339) else { return nil }
            self.init(volumeMl: volume, caffeineMg: log.caffeineMg, date: date)
        }

        subscript(kind: HydrationHealthKind) -> Double? {
            kind == .water ? Double(volumeMl) : caffeineMg
        }
    }

    private typealias Entry = HydrationHealthJournal.Entry

    private func stageSave(_ id: HydrationSampleIdentity, revision: Int, drink: Drink,
                           grant: Consent, replacing: Bool) throws {
        var samples = try journal.samples(for: id)
        guard samples[.water]?.intent != .delete else { return }
        let legacy = settings.samples[id.logID]
        for kind in HydrationHealthKind.allCases {
            var entry = samples[kind] ?? Entry(intent: .prepareSave)
            entry.legacyID = entry.legacyID ?? legacy?[kind]
            if let amount = drink[kind], amount > 0, health.canWrite(kind) {
                entry.intent = .prepareSave
                entry.version = max(1, revision, entry.version + 1)
                entry.grantID = HydrationHealthJournal.grantID(grant)
            } else if replacing {
                entry = entry.deletion
            } else {
                continue
            }
            samples[kind] = entry
        }
        try journal.save(samples, for: id)
        forgetLegacy(id)
    }

    private func reconcilePending(as owner: Owner) async {
        guard self.owner == owner, health.isAvailable, let key = try? accountKey(for: owner),
              let logs = try? journal.logs(for: key) else { return }
        for (logID, samples) in logs where samples.values.contains(where: { $0.intent.isPendingSave || $0.intent == .delete }) {
            guard self.owner == owner else { return }
            await reconcile(.init(accountKey: key, logID: logID), as: owner)
        }
    }

    private func reconcile(_ id: HydrationSampleIdentity, as owner: Owner, drink: Drink? = nil) async {
        guard self.owner == owner, health.isAvailable, var samples = try? journal.samples(for: id) else { return }
        let grantID = env.confirmedConsent().map(HydrationHealthJournal.grantID)
        let withdrawn = env.consent.withdrawnAt != nil
        if withdrawn || grantID != nil {
            samples = samples.mapValues { entry in
                withdrawn || entry.grantID != grantID ? entry.afterConsentClosed : entry
            }
            do { try journal.save(samples, for: id) } catch { return }
        }
        // A denied caffeine deletion leaves its own intent pending and doesn't block water.
        for kind in HydrationHealthKind.allCases {
            guard self.owner == owner else { return }
            if let entry = samples[kind], entry.intent == .delete {
                try? await erase(kind, entry: entry, for: id, as: owner)
            }
        }
        guard self.owner == owner, isAvailable, !withdrawn, let grant = env.confirmedConsent() else { return }
        let drink = drink ?? store?.healthLog(for: id.logID).flatMap(Drink.init)
        await reconcileSaves(for: id, as: owner, grant: grant, drink: drink)
        if samples[.water]?.intent.isPendingSave == true, samples[.water]?.legacyID != nil,
           self.owner == owner, env.confirmedConsent() == grant, waterSampleID(for: id.logID) == nil {
            store?.healthSampleChanged(logID: id.logID, sampleID: nil)
        }
    }

    private func erase(_ kind: HydrationHealthKind, entry: Entry, for id: HydrationSampleIdentity, as owner: Owner) async throws {
        let found = try await health.ownSample(kind, for: id)
        guard self.owner == owner, try journal.samples(for: id)[kind] == entry else { return }
        var pending = entry
        pending.sampleID = found?.id ?? entry.sampleID
        pending.version = max(found?.version ?? 0, entry.version)
        try journal.update(pending, kind: kind, for: id)
        if let legacyID = pending.legacyID {
            try await health.deleteOwnSample(kind, for: id, legacyID: legacyID)
            guard self.owner == owner, try journal.samples(for: id)[kind] == pending else { return }
            pending.legacyID = nil
            try journal.update(pending, kind: kind, for: id)
        }
        try await health.deleteOwnSample(kind, for: id, legacyID: nil)
        guard self.owner == owner, try journal.samples(for: id)[kind] == pending else { return }
        try journal.update(Entry(intent: .removed, version: pending.version), kind: kind, for: id)
        if kind == .water, pending.sampleID != nil || entry.legacyID != nil {
            store?.healthSampleChanged(logID: id.logID, sampleID: nil)
        }
    }

    private func reconcileSaves(for id: HydrationSampleIdentity, as owner: Owner, grant: Consent, drink: Drink?) async {
        var ready: [HydrationHealthKind: (Entry, HydrationSampleWrite)] = [:]
        for kind in HydrationHealthKind.allCases {
            guard self.owner == owner, env.confirmedConsent() == grant else { return }
            guard let entry = try? journal.samples(for: id)[kind], entry.intent.isPendingSave else { continue }
            do {
                let found = try await health.ownSample(kind, for: id)
                guard self.owner == owner, env.confirmedConsent() == grant,
                      try journal.samples(for: id)[kind] == entry else { continue }
                if entry.intent == .save, let found, found.version >= entry.version {
                    try finishSave(found, kind: kind, for: id)
                } else if let amount = drink?[kind], amount > 0, canWrite(as: owner, grant: grant), health.canWrite(kind),
                          let prepared = try await prepareSave(entry, kind: kind, found: found, for: id, as: owner, grant: grant) {
                    ready[kind] = (prepared, HydrationSampleWrite(amount: amount, version: prepared.version))
                }
            } catch { return }
        }
        guard let drink, !ready.isEmpty, canWrite(as: owner, grant: grant),
              var samples = try? journal.samples(for: id) else { return }
        ready = ready.filter { kind, plan in samples[kind] == plan.0 && health.canWrite(kind) }
        guard !ready.isEmpty else { return }
        for kind in ready.keys { samples[kind]?.intent = .save }
        do { try journal.save(samples, for: id) } catch { return }
        // Resolve the stored UUID even if HealthKit accepted an equal-version save without storing it.
        try? await health.save(ready.mapValues { $0.1 }, at: drink.date, for: id)
        for kind in HydrationHealthKind.allCases where ready[kind] != nil {
            guard self.owner == owner, env.confirmedConsent() == grant else { return }
            guard let found = try? await health.ownSample(kind, for: id), self.owner == owner,
                  env.confirmedConsent() == grant, (try? journal.samples(for: id)[kind]) == samples[kind],
                  found.version >= (samples[kind]?.version ?? 0) else { continue }
            try? finishSave(found, kind: kind, for: id)
        }
    }

    private func prepareSave(_ entry: Entry, kind: HydrationHealthKind, found: HydrationStoredSample?,
                             for id: HydrationSampleIdentity, as owner: Owner, grant: Consent) async throws -> Entry? {
        var prepared = entry
        if entry.intent == .prepareSave, let found {
            prepared.version = max(entry.version, found.version + 1)
            prepared.sampleID = found.id
        }
        if let legacyID = entry.legacyID {
            try await health.deleteOwnSample(kind, for: id, legacyID: legacyID)
            guard self.owner == owner, env.confirmedConsent() == grant,
                  try journal.samples(for: id)[kind] == entry else { return nil }
            prepared.legacyID = nil
        }
        try journal.update(prepared, kind: kind, for: id)
        return prepared
    }

    private func finishSave(_ found: HydrationStoredSample, kind: HydrationHealthKind, for id: HydrationSampleIdentity) throws {
        try journal.update(.init(intent: .saved, version: found.version, sampleID: found.id), kind: kind, for: id)
        if kind == .water { store?.healthSampleChanged(logID: id.logID, sampleID: found.id) }
    }
}
