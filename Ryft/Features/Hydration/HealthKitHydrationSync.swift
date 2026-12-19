import Foundation
import Observation

@MainActor
@Observable
final class HealthKitHydrationSync: HydrationHealthSink, HydrationExternalWater {
    private struct Settings: Codable {
        var writesEnabled = false
        var requestedAccess = false
        var samples: [UUID: HydrationSampleIDs] = [:]
        // A later opt-in can only dispatch saves made under that opt-in.
        var writeSession: UUID?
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
    private var stopFailed = false
    private(set) var isRequestingAccess = false
    @ObservationIgnored private weak var store: HydrationStore?
    @ObservationIgnored private var tail: Task<Void, Never>?

    init(env: AppEnvironment, health: any HydrationHealthStore, journal: HydrationHealthJournal? = nil) {
        self.env = env
        self.health = health
        self.journal = journal ?? env.auth.hydrationJournal
        restoreAccount()
    }

    func connect(to store: HydrationStore) {
        self.store = store
        if journal === env.auth.hydrationJournal {
            env.auth.finishHydrationDeletions = { [weak self] in await self?.finishPendingDeletions() }
        }
        retryPending()
    }

    nonisolated static func stateKey(_ account: String) -> String { "hydration.health.\(account)" }

    var isAvailable: Bool { env.hydrationEnabled && activeBinding != nil && health.isAvailable }
    var hasStoredWriteOptIn: Bool { owner != nil && settings.writesEnabled }
    var offersPrivacyOptOut: Bool { !env.hydrationEnabled && hasStoredWriteOptIn }
    var optOutError: String? {
        owner != nil && stopFailed ? String(localized: "RYFT couldn't save this change. Try again.") : nil
    }
    var writesEnabled: Bool { hasStoredWriteOptIn && isAvailable && !stopFailed && health.canWrite(.water) }
    var writeAccessDenied: Bool {
        owner != nil && isAvailable && (denied || (settings.writesEnabled && !health.canWrite(.water)))
    }

    func stopWriting() {
        guard let owner = prepareAccount(), let account = owner.binding.account else { return }
        cancelPending()
        var updated = settings
        updated.writesEnabled = false
        updated.writeSession = nil
        do {
            try journal.cancelSaves(account: journal.accountKey(account))
        } catch {
            stopFailed = true
            return
        }
        let key = Self.stateKey(account)
        guard let disk = env.accountDocuments, let data = WireCoding.encode(updated) else { stopFailed = true; return }
        disk.saveDocumentData(data, key: key, at: env.clock.now())
        guard disk.save(), !env.isLive || disk.isDurable, disk.document(Settings.self, key: key)?.writesEnabled == false else {
            stopFailed = true
            return
        }
        let wasEnabled = settings.writesEnabled
        settings = updated
        stopFailed = false
        denied = false
        if wasEnabled { env.analytics.track(.hydrationAction(.healthWriteOff, source: .settings)) }
        retryPending()
    }

    func setWritesEnabled(_ on: Bool) async {
        guard on else { stopWriting(); return }
        guard let owner = prepareAccount(), isAvailable, !isRequestingAccess else { return }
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
                guard sync.owner == owner, sync.isAvailable else { return }
                sync.settings.requestedAccess = true
            }
            let allowed = sync.health.canWrite(.water)
            let enabled = allowed && !sync.settings.writesEnabled
            if enabled { sync.settings.writeSession = UUID() }
            sync.settings.writesEnabled = allowed
            sync.denied = !sync.settings.writesEnabled
            sync.persist()
            if enabled { sync.env.analytics.track(.hydrationAction(.healthWriteOn, source: .settings)) }
            await sync.reconcilePending(as: owner)
        }.value
    }

    func accountChanged() {
        cancelSaves()
        denied = false
        stopFailed = false
        externalWater = [:]
        restoreAccount()
        retryPending()
    }

    func consentClosed() {
        cancelSaves()
        retryPending()
    }

    func consentGateClosed() { cancelPending() }

    private func cancelPending() {
        // Leave the tail in place so already-started HealthKit work finishes before the next operation.
        generation += 1
        isRequestingAccess = false
    }

    private func cancelSaves() {
        cancelPending()
        if let account = binding?.account { try? journal.cancelSaves(account: journal.accountKey(account)) }
    }

    func healthSaveAuthorization() -> HydrationHealthChange.Authorization? {
        guard prepareAccount() != nil, writesEnabled, let grant = env.hydrationDataGrant else { return nil }
        return .init(grantID: HydrationHealthJournal.grantID(grant), writeSession: settings.writeSession)
    }

    func retryPending() {
        guard let owner = prepareAccount(), let key = accountKey(for: owner) else { return }
        // Erasures must reach the journal before the account document can be wiped.
        journalDeletions(account: key)
        enqueue(as: owner) { await $0.reconcilePending(as: owner) }
    }

    func waterSampleID(for logID: UUID) -> UUID? {
        guard let owner else { return nil }
        if let key = accountKey(for: owner),
           let entry = try? journal.samples(for: .init(accountKey: key, logID: logID))[.water] {
            return entry.intent == .delete || entry.intent == .cancelled ? nil : (entry.sampleID ?? entry.legacyID)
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
            if let key = sync.accountKey(for: owner), let logs = try? sync.journal.logs(for: key) {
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

    private func accountKey(for owner: Owner) -> String? {
        owner.binding.account.map(journal.accountKey)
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
    private typealias Drink = HydrationHealthChange.Drink
    private typealias Entry = HydrationHealthJournal.Entry
    private typealias Samples = HydrationHealthJournal.Samples

    private func stageSave(_ id: HydrationSampleIdentity, samples: Samples, drink: Drink, requestID: UUID) throws {
        var samples = samples
        let legacy = settings.samples[id.logID]
        for kind in HydrationHealthKind.allCases {
            var entry = samples[kind] ?? Entry(intent: .prepareSave)
            entry.legacyID = entry.legacyID ?? legacy?[kind]
            entry.requestID = requestID
            if let amount = drink[kind], amount > 0, health.canWrite(kind) {
                entry.intent = .prepareSave
                entry.version = max(1, drink.revision, entry.version + 1)
                entry.grantID = drink.authorization.grantID
            } else if drink.replacing {
                entry = entry.deletion
            } else {
                continue
            }
            samples[kind] = entry
        }
        try journal.save(samples, for: id)
        forgetLegacy(id)
    }

    private func journalDeletions(account key: String) {
        for change in store?.healthChanges ?? [] where change.operation == .delete {
            let id = HydrationSampleIdentity(accountKey: key, logID: change.logID)
            do {
                try journal.stageDeletion(for: id, legacy: settings.samples[id.logID], requestID: change.id)
                forgetLegacy(id)
            } catch { continue }
        }
    }

    /// The normal queue stops as soon as the user starts leaving. Give only the already-journalled
    /// erasures one last pass, in order after any save HealthKit has already accepted.
    private func finishPendingDeletions() async {
        let leaving = AccountBinding(env)
        guard let account = leaving.account, health.isAvailable else { return }
        let key = journal.accountKey(account)
        guard let logs = try? journal.logs(for: key),
              logs.values.contains(where: { $0.values.contains { $0.intent == .delete } }) else { return }

        // HealthKit can ignore cancellation. Race the signals, without joining a stuck HealthKit task.
        let deadline = env.clock.uptime() + .seconds(2)
        let (done, signal) = AsyncStream<Void>.makeStream()
        let timeout = Task { [clock = env.clock] in
            try? await clock.sleep(untilUptime: deadline)
            signal.finish()
        }
        let drain = Task { [tail] in
            defer { signal.finish() }
            await tail?.value
            let current = {
                !Task.isCancelled && leaving.isCurrent(in: self.env) && self.env.auth.isLeaving && self.env.clock.uptime() < deadline
            }
            for (logID, samples) in logs {
                let id = HydrationSampleIdentity(accountKey: key, logID: logID)
                for kind in HydrationHealthKind.allCases {
                    guard current() else { return }
                    guard let entry = samples[kind], entry.intent == .delete,
                          (try? journal.samples(for: id)[kind]) == entry else { continue }
                    try? await erase(kind, entry: entry, for: id, current: current)
                }
            }
        }
        for await _ in done {}
        timeout.cancel()
        drain.cancel()
    }

    private func reconcilePending(as owner: Owner) async {
        guard self.owner == owner, health.isAvailable, let key = accountKey(for: owner) else { return }
        journalDeletions(account: key)
        guard let logs = try? journal.logs(for: key) else { return }
        let requested = store?.healthChanges.map(\.logID) ?? []
        let requestedIDs = Set(requested)
        let pending = logs.compactMap { logID, samples in
            !requestedIDs.contains(logID) && samples.values.contains(where: needsRecovery) ? logID : nil
        }
        for logID in requested + pending {
            guard self.owner == owner else { return }
            await reconcile(.init(accountKey: key, logID: logID), as: owner)
        }
    }

    private func needsRecovery(_ entry: Entry) -> Bool {
        entry.intent.isPendingSave || entry.intent == .cancelled || entry.intent == .delete
    }

    private func drinkIsGone(_ id: HydrationSampleIdentity) -> Bool {
        store?.hasLoadedHealthMirror == true && store?.healthLog(for: id.logID) == nil
    }

    private func reconcile(_ id: HydrationSampleIdentity, as owner: Owner) async {
        guard self.owner == owner, health.isAvailable, var samples = try? journal.samples(for: id) else { return }
        let grant = env.confirmedConsent()
        let grantID = grant.map(HydrationHealthJournal.grantID)
        let withdrawn = env.consent.withdrawnAt != nil
        do {
            if drinkIsGone(id), samples.values.contains(where: { $0.intent.isPendingSave || $0.intent == .cancelled }) {
                try journal.stageDeletion(for: id, legacy: settings.samples[id.logID])
                samples = try journal.samples(for: id)
                forgetLegacy(id)
            } else if withdrawn || grantID != nil {
                samples = samples.mapValues { withdrawn || $0.grantID != grantID ? $0.afterConsentClosed : $0 }
                try journal.save(samples, for: id)
            }
        } catch { return }
        await reconcileCleanup(samples, for: id, as: owner)

        guard self.owner == owner, var current = try? journal.samples(for: id) else { return }
        let change = store?.healthChanges.first { $0.logID == id.logID }
        var drink: Drink?
        if let change, case .save(let requested) = change.operation {
            let authorized = requested.authorization.writeSession == settings.writeSession && settings.writesEnabled
            if drinkIsGone(id) || withdrawn || (grantID != nil && grantID != requested.authorization.grantID) || !authorized {
                store?.healthChangeCompleted(change)
            } else if let grant, canWrite(as: owner, grant: grant), store?.healthLog(for: id.logID) != nil {
                drink = requested
                if !current.values.contains(where: { $0.requestID == change.id }),
                   current[.water]?.intent != .delete, !current.values.contains(where: { $0.intent == .cancelled }) {
                    do {
                        try stageSave(id, samples: current, drink: requested, requestID: change.id)
                        current = try journal.samples(for: id)
                    } catch { return }
                    await reconcileCleanup(current, for: id, as: owner)
                }
            }
        }

        if self.owner == owner, isAvailable, !withdrawn, let grant, !drinkIsGone(id) {
            await reconcileSaves(for: id, as: owner, grant: grant, drink: drink, requestID: change?.id)
            if current[.water]?.intent.isPendingSave == true, current[.water]?.legacyID != nil,
               self.owner == owner, env.confirmedConsent() == grant, waterSampleID(for: id.logID) == nil {
                store?.healthSampleChanged(logID: id.logID, sampleID: nil)
            }
        }
        guard self.owner == owner, let change, let current = try? journal.samples(for: id),
              current.values.contains(where: { $0.requestID == change.id }),
              !current.values.contains(where: needsRecovery) else { return }
        store?.healthChangeCompleted(change)
    }

    private func reconcileCleanup(_ samples: Samples, for id: HydrationSampleIdentity, as owner: Owner) async {
        // A denied caffeine deletion leaves its own intent pending and doesn't block water.
        for kind in HydrationHealthKind.allCases {
            guard self.owner == owner, let entry = samples[kind],
                  (try? journal.samples(for: id)[kind]) == entry else { continue }
            if entry.intent == .delete {
                try? await erase(kind, entry: entry, for: id) { self.owner == owner }
            } else if entry.intent == .cancelled {
                try? await recoverCancelledSave(kind, entry: entry, for: id, as: owner)
            }
        }
    }

    private func recoverCancelledSave(_ kind: HydrationHealthKind, entry: Entry,
                                      for id: HydrationSampleIdentity, as owner: Owner) async throws {
        let found = try await health.ownSample(kind, for: id)
        guard self.owner == owner, try journal.samples(for: id)[kind] == entry else { return }
        let result: Entry
        if let cancelled = entry.cancelledVersion, let found, found.version >= cancelled {
            try await health.deleteOwnSample(kind, for: id, legacyID: nil, minimumVersion: cancelled)
            result = .init(intent: .removed, version: found.version, requestID: entry.requestID)
        } else if found != nil || entry.legacyID != nil {
            // Until the feed is loaded, keep the cleanup marker so a missing drink can still be detected.
            guard store?.healthLog(for: id.logID) != nil else { return }
            result = .init(intent: .saved, version: found?.version ?? entry.version,
                           sampleID: found?.id, legacyID: entry.legacyID, requestID: entry.requestID)
        } else {
            result = .init(intent: .removed, version: entry.version, requestID: entry.requestID)
        }
        guard self.owner == owner, try journal.samples(for: id)[kind] == entry else { return }
        try journal.update(result, kind: kind, for: id)
    }

    private func erase(_ kind: HydrationHealthKind, entry: Entry, for id: HydrationSampleIdentity, current: () -> Bool) async throws {
        let found = try await health.ownSample(kind, for: id)
        guard current(), try journal.samples(for: id)[kind] == entry else { return }
        var pending = entry
        pending.sampleID = found?.id ?? entry.sampleID
        pending.version = max(found?.version ?? 0, entry.version)
        try journal.update(pending, kind: kind, for: id)
        if let legacyID = pending.legacyID {
            try await health.deleteOwnSample(kind, for: id, legacyID: legacyID, minimumVersion: nil)
            guard current(), try journal.samples(for: id)[kind] == pending else { return }
            pending.legacyID = nil
            try journal.update(pending, kind: kind, for: id)
        }
        try await health.deleteOwnSample(kind, for: id, legacyID: nil, minimumVersion: nil)
        guard current(), try journal.samples(for: id)[kind] == pending else { return }
        try journal.update(Entry(intent: .removed, version: pending.version, requestID: entry.requestID), kind: kind, for: id)
        if kind == .water, pending.sampleID != nil || entry.legacyID != nil {
            store?.healthSampleChanged(logID: id.logID, sampleID: nil)
        }
    }

    private func reconcileSaves(for id: HydrationSampleIdentity, as owner: Owner, grant: Consent, drink: Drink?,
                                requestID: UUID?) async {
        var ready: [HydrationHealthKind: (Entry, HydrationSampleWrite)] = [:]
        for kind in HydrationHealthKind.allCases {
            guard self.owner == owner, env.confirmedConsent() == grant, !drinkIsGone(id) else { return }
            guard let entry = try? journal.samples(for: id)[kind], entry.intent.isPendingSave else { continue }
            do {
                let found = try await health.ownSample(kind, for: id)
                guard self.owner == owner, env.confirmedConsent() == grant, !drinkIsGone(id),
                      try journal.samples(for: id)[kind] == entry else { continue }
                if entry.intent == .save, let found, found.version >= entry.version {
                    try finishSave(found, kind: kind, for: id)
                } else if entry.requestID == requestID, let amount = drink?[kind], amount > 0,
                          canWrite(as: owner, grant: grant), health.canWrite(kind),
                          let prepared = try await prepareSave(entry, kind: kind, found: found, for: id, as: owner, grant: grant) {
                    ready[kind] = (prepared, HydrationSampleWrite(amount: amount, version: prepared.version))
                }
            } catch { return }
        }
        guard let drink, !ready.isEmpty, canWrite(as: owner, grant: grant),
              store?.healthLog(for: id.logID) != nil, store?.healthChanges.contains(where: { $0.id == requestID }) == true,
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
                  env.confirmedConsent() == grant, !drinkIsGone(id), (try? journal.samples(for: id)[kind]) == samples[kind],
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
            try await health.deleteOwnSample(kind, for: id, legacyID: legacyID, minimumVersion: nil)
            guard self.owner == owner, env.confirmedConsent() == grant,
                  try journal.samples(for: id)[kind] == entry else { return nil }
            prepared.legacyID = nil
        }
        try journal.update(prepared, kind: kind, for: id)
        return prepared
    }

    private func finishSave(_ found: HydrationStoredSample, kind: HydrationHealthKind, for id: HydrationSampleIdentity) throws {
        let requestID = try journal.samples(for: id)[kind]?.requestID
        try journal.update(.init(intent: .saved, version: found.version, sampleID: found.id, requestID: requestID),
                           kind: kind, for: id)
        if kind == .water { store?.healthSampleChanged(logID: id.logID, sampleID: found.id) }
    }
}
