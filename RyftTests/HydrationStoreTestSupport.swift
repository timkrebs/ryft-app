import Foundation
import SwiftData
@testable import Ryft

@MainActor
struct HydrationRig {
    let clock = TestClock()
    let api = HydrationAPIFake()
    let platform = MockPlatformAPI()
    let health = HydrationHealthFake()
    let env: AppEnvironment
    let repository: Repository
    let store: HydrationStore
    let healthSync: HealthKitHydrationSync?
    let healthJournal: HydrationHealthJournal

    init(online: Bool = true, persistence: Persistence? = nil, healthStore: (any HydrationHealthStore)? = nil,
         auth: AuthService? = nil, demo: Bool = false, healthJournal: HydrationHealthJournal? = nil,
         analyticsSink: FakeAnalyticsSink? = nil) {
        let env = AppEnvironment.test(api: platform, clock: clock, auth: auth,
                                      flags: [.hydrationEnabled: true, .analyticsEnabled: analyticsSink != nil],
                                      online: online, analyticsSink: analyticsSink as AnalyticsSink? ?? NoopAnalyticsSink(),
                                      persistence: persistence, demo: demo)
        if analyticsSink != nil {
            let version = "2026-12-22"
            env.consentedPolicyVersion = { version }
            let at = clock.now()
            let config = RemoteConfig(flags: [:], evaluatedAt: at, ttlSec: 60, privacyPolicyVersion: version)
            env.consent.received(config, at: at, binding: AccountBinding(env))
            (env.flags as? StaticFlags)?.analytics = AnalyticsFixture.config
            env.analytics.setOptIn(true)
        }
        self.env = env
        env.hydrationGate = { _ in nil }
        let repository = Repository(env: env)
        self.repository = repository
        let journal = healthJournal ?? HydrationHealthJournal()
        self.healthJournal = journal
        let healthSync = healthStore.map { HealthKitHydrationSync(env: env, health: $0, journal: journal) }
        self.healthSync = healthSync
        store = HydrationStore(env: env, api: api, healthSink: healthSync as (any HydrationHealthSink)? ?? health,
                               externalWater: healthSync,
                               refreshConsent: { try await repository.readUserBack(since: $0) })
        healthSync?.connect(to: store)
        if healthSync != nil {
            let grant = Consent(policyVersion: "2026-12-08", grantedAt: clock.now())
            env.confirmedConsent = { grant }
        }
        let clock = clock
        api.create = { Self.confirm($0, day: DayFormat.string(from: clock.now())) }
    }

    var today: String { DayFormat.string(from: clock.now()) }
    var disk: HydrationStoreState? {
        env.auth.accountID.flatMap {
            env.persistence.document(HydrationStoreState.self, key: HydrationStore.stateKey($0))
        }
    }
    var defaultsHaveDeletes: Bool {
        env.auth.accountID.flatMap { env.defaults.data(forKey: HydrationStore.deletesKey($0)) } != nil
    }
    let tagInput = HydrationTagInput(revision: 0, name: "Bottle", volumeMl: 500, drinkType: "water",
                                     defaultMode: .instant, caffeineMg: nil)

    func drink(tag: HydrationTag? = nil, volume: Int = 500, caffeine: Double? = nil) -> UUID {
        store.logDrink(tag: tag, volumeMl: volume, drinkType: "water", caffeineMg: caffeine, source: .manual).id
    }

    func goOnline() async {
        env.connectivityMonitor.update(true)
        await store.sync()
    }

    func seed(tags: [HydrationTag] = [], logs: [HydrationLog] = []) async {
        api.pages = [.success(page("seed", tags: tags, logs: logs))]
        await store.sync()
        api.calls = []
    }

    func page(_ cursor: String, tags: [HydrationTag] = [], logs: [HydrationLog] = [], more: Bool = false) -> HydrationChanges {
        HydrationChanges(tags: tags, logs: logs, nextCursor: cursor, hasMore: more)
    }

    func tag(id: UUID = UUID(), revision: Int = 1, name: String = "Bottle", deleted: Bool = false,
             volume: Int = 500, mode: HydrationDefaultMode = .instant, type: String = "water",
             caffeine: Double? = nil) -> HydrationTag {
        HydrationTag(tagId: id, revision: revision, deletedAt: deleted ? clock.now() : nil,
                     name: deleted ? nil : name, volumeMl: deleted ? nil : volume, drinkType: deleted ? nil : type,
                     defaultMode: deleted ? nil : mode, caffeineMg: deleted ? nil : caffeine, createdAt: deleted ? nil : clock.now(),
                     updatedAt: deleted ? nil : clock.now())
    }

    func log(id: UUID = UUID(), tag: HydrationTag? = nil, volume: Int = 500, revision: Int = 1,
             day: String? = nil, deleted: Bool = false, sampleID: UUID? = nil) -> HydrationLog {
        let date = clock.now()
        return HydrationLog(clientLogId: id, revision: revision, deletedAt: deleted ? date : nil, tagId: deleted ? nil : tag?.tagId,
                            volumeMl: deleted ? nil : volume, drinkType: deleted ? nil : "water", caffeineMg: nil,
                            effectiveHydrationMl: deleted ? nil : volume, factorVersion: nil,
                            loggedAt: deleted ? nil : ISO8601DateFormatter().string(from: date),
                            timezone: deleted ? nil : TimeZone.current.identifier, localDate: deleted ? nil : day ?? today,
                            source: deleted ? nil : .manual, healthkitSampleUuid: sampleID, createdAt: deleted ? nil : date,
                            updatedAt: deleted ? nil : date)
    }

    func confirm(_ input: HydrationLogInput) -> HydrationLog { Self.confirm(input, day: today) }

    static func confirm(_ input: HydrationLogInput, day: String) -> HydrationLog {
        HydrationLog(clientLogId: input.clientLogId, revision: 1, deletedAt: nil, tagId: input.tagId,
                     volumeMl: input.volumeMl, drinkType: input.drinkType, caffeineMg: input.caffeineMg,
                     effectiveHydrationMl: input.volumeMl, factorVersion: nil, loggedAt: input.loggedAt,
                     timezone: input.timezone, localDate: day, source: input.source, healthkitSampleUuid: nil,
                     createdAt: nil, updatedAt: nil)
    }
}

@MainActor
final class HydrationDocumentStore: Persistence {
    private let base = TrainStore(inMemory: true)
    var refusesWrites = false
    // SwiftData can stage a document successfully but reject context.save().
    var refusesCommit = false

    var container: ModelContainer { base.container }
    var context: ModelContext { base.context }
    var isDurable: Bool { base.isDurable }
    var epoch: StoreEpoch { base.epoch }

    func save() -> Bool { !refusesWrites && !refusesCommit && base.save() }
    func wipe() -> Bool { base.wipe() }
    func document<T: Decodable>(_ type: T.Type, key: String) -> T? { base.document(type, key: key) }
    func saveDocument<T: Encodable>(_ value: T, key: String, at date: Date) {
        if !refusesWrites { base.saveDocument(value, key: key, at: date) }
    }
    func saveDocumentData(_ data: Data, key: String, at date: Date) {
        guard !refusesWrites else { return }
        if refusesCommit {
            // Stage the update in the shared context, without committing it to the backing store.
            let rows = try? context.fetch(FetchDescriptor<CachedDocument>())
            if let row = rows?.first(where: { $0.key == key }) {
                row.data = data
                row.fetchedAt = date
            } else {
                context.insert(CachedDocument(key: key, data: data, fetchedAt: date))
            }
            return
        }
        base.saveDocumentData(data, key: key, at: date)
    }
    func removeDocument(key: String) { base.removeDocument(key: key) }
}

@MainActor
final class HydrationHealthFake: HydrationHealthSink {
    var confirmed: [HydrationLog] = []

    func logConfirmed(_ log: HydrationLog) { confirmed.append(log) }
}

@MainActor
final class HydrationAPIFake: HydrationAPI {
    enum Call: Equatable {
        case create(UUID), patch(UUID), deleteLog(UUID)
        case put(UUID, Int), restore(UUID, Int), deleteTag(UUID, Int)
        case getTag(UUID), changes(String?)
    }

    var calls: [Call] = []
    var creates: [HydrationLogInput] = []
    var patches: [HydrationLogPatch] = []
    var getTag: ((UUID) async throws -> HydrationTag)?
    var create: ((HydrationLogInput) async throws -> HydrationLog)?
    var patch: ((UUID, HydrationLogPatch) throws -> HydrationLog)?
    var beforePatch: (() async -> Void)?
    var put: ((UUID, HydrationTagInput) throws -> HydrationTag)?
    var restore: ((UUID, HydrationTagInput) throws -> HydrationTag)?
    var delete: ((UUID) throws -> Void)?
    var beforeChanges: ((String?) async -> Void)?
    var pages: [Result<HydrationChanges, Error>] = []
    var daily: HydrationDay?
    private var createdLogs: [UUID: HydrationLog] = [:]

    func hydrationTag(id: UUID) async throws -> HydrationTag {
        calls.append(.getTag(id))
        guard let getTag else { throw APIError.http(404, "") }
        return try await getTag(id)
    }
    func hydrationTags() async throws -> HydrationTagList { HydrationTagList(tags: []) }

    func putHydrationTag(id: UUID, input: HydrationTagInput) async throws -> HydrationTag {
        calls.append(.put(id, input.revision))
        if let put { return try put(id, input) }
        return savedTag(id, input)
    }

    func restoreHydrationTag(id: UUID, input: HydrationTagInput) async throws -> HydrationTag {
        calls.append(.restore(id, input.revision))
        if let restore { return try restore(id, input) }
        return savedTag(id, input)
    }

    func deleteHydrationTag(id: UUID, revision: Int) async throws {
        calls.append(.deleteTag(id, revision))
        try delete?(id)
    }

    func createHydrationLog(_ input: HydrationLogInput) async throws -> HydrationLog {
        calls.append(.create(input.clientLogId))
        creates.append(input)
        guard let create else { throw APIError.http(500, "") }
        let log = try await create(input)
        createdLogs[log.clientLogId] = log
        return log
    }

    func patchHydrationLog(id: UUID, patch input: HydrationLogPatch) async throws -> HydrationLog {
        calls.append(.patch(id))
        patches.append(input)
        await beforePatch?()
        if let patch { return try patch(id, input) }
        if let prior = createdLogs[id] {
            let volume = input.volumeMl ?? prior.volumeMl
            let log = HydrationLog(clientLogId: id, revision: input.revision + 1, deletedAt: nil, tagId: prior.tagId,
                                   volumeMl: volume, drinkType: prior.drinkType, caffeineMg: input.caffeineMg ?? prior.caffeineMg,
                                   effectiveHydrationMl: volume, factorVersion: prior.factorVersion, loggedAt: prior.loggedAt,
                                   timezone: prior.timezone, localDate: prior.localDate, source: prior.source,
                                   healthkitSampleUuid: input.healthkitSampleUuid ?? prior.healthkitSampleUuid,
                                   createdAt: prior.createdAt, updatedAt: prior.updatedAt)
            createdLogs[id] = log
            return log
        }
        return HydrationLog(clientLogId: id, revision: input.revision + 1, deletedAt: nil, tagId: nil,
                            volumeMl: input.volumeMl, drinkType: "water", caffeineMg: nil,
                            effectiveHydrationMl: input.volumeMl, factorVersion: nil, loggedAt: nil, timezone: nil,
                            localDate: nil, source: .manual, healthkitSampleUuid: nil, createdAt: nil, updatedAt: nil)
    }

    func deleteHydrationLog(id: UUID) async throws {
        calls.append(.deleteLog(id))
        try delete?(id)
    }

    func hydrationChanges(since: String?, limit: Int) async throws -> HydrationChanges {
        calls.append(.changes(since))
        await beforeChanges?(since)
        return try pages.isEmpty
            ? HydrationChanges(tags: [], logs: [], nextCursor: since ?? "first", hasMore: false)
            : pages.removeFirst().get()
    }

    func hydrationDaily(date: String) async throws -> HydrationDay {
        guard let daily else { throw APIError.http(404, "") }
        return daily
    }

    private func savedTag(_ id: UUID, _ input: HydrationTagInput) -> HydrationTag {
        HydrationTag(tagId: id, revision: input.revision + 1, deletedAt: nil, name: input.name, volumeMl: input.volumeMl,
                     drinkType: input.drinkType, defaultMode: input.defaultMode, caffeineMg: input.caffeineMg,
                     createdAt: nil, updatedAt: nil)
    }
}
