import SwiftUI

enum HydrationMock {
    enum Scenario {
        case normal, fallback, offline, empty, deleted
    }

    enum HealthSetting {
        case off, on, denied
    }

    static var bottle: HydrationTag { tags(at: .now).bottle }

    static var banner: HydrationScanCoordinator.Banner {
        .init(logID: id(3), tagName: bottle.name, volumeMl: 500, todayTotalMl: 1_250, goalMl: 2_950, shownAt: .now,
              serving: .init(volumeMl: 500, caffeineMg: nil), source: .nfc)
    }

    private static func id(_ value: UInt8) -> UUID {
        UUID(uuid: (0x82, 0x31, 0x11, value, 0x51, 0x35, 0x42, 0x78, 0x91, 0x13, 0, 0, 0, 0, 0, value))
    }

    private static func tags(at now: Date) -> (bottle: HydrationTag, mug: HydrationTag) {
        let bottle = HydrationTag(tagId: id(1), revision: 1, deletedAt: nil, name: String(localized: "Water bottle"),
                                 volumeMl: 500, drinkType: "water", defaultMode: .askHalf, caffeineMg: nil,
                                 createdAt: now.addingTimeInterval(-86_400), updatedAt: now.addingTimeInterval(-86_400))
        let mug = HydrationTag(tagId: id(2), revision: 1, deletedAt: nil, name: String(localized: "Travel mug"),
                              volumeMl: 750, drinkType: "tea", defaultMode: .instant, caffeineMg: 60,
                              createdAt: now, updatedAt: now)
        return (bottle, mug)
    }

    static func state(_ scenario: Scenario = .normal, at now: Date) -> HydrationStoreState {
        var state = HydrationStoreState()
        guard scenario != .empty else { return state }
        let (bottle, mug) = tags(at: now)
        state.tags = [bottle.tagId: bottle, mug.tagId: mug]
        if scenario == .deleted {
            state.tags[mug.tagId] = HydrationTag(tagId: mug.tagId, revision: 2, deletedAt: now, name: nil,
                                                volumeMl: nil, drinkType: nil, defaultMode: nil, caffeineMg: nil,
                                                createdAt: nil, updatedAt: nil)
            state.deletedTagSnapshots[mug.tagId] = mug
        }
        let first = drink(id: id(3), tag: bottle, now: now)
        let second = drink(id: id(4), tag: mug, now: now)
        state.logs[first.clientLogId] = first.localLog
        if scenario == .offline {
            state.queue = [.init(queuedAt: now, write: .createLog(second))]
        } else {
            state.logs[second.clientLogId] = second.localLog
        }
        let weight: Double? = scenario == .fallback ? nil : 70
        let guide = HydrationGuide.goal(bodyMassKg: weight, sweatMl: scenario == .fallback ? 0 : 640)
        let goal = HydrationGoal(goalMl: guide.goalMl, baseMl: guide.baseMl, sweatMl: guide.sweatMl, bodyMassKg: weight,
                                 fallback: guide.fallback, sweatSource: guide.sweatMl == 0 ? "none" : "n2r",
                                 formulaVersion: HydrationGuide.formulaVersion)
        let date = DayFormat.string(from: now)
        state.record(HydrationDay(localDate: date, totalMl: 1_250, volumeMl: 1_250, logCount: 2, caffeineMg: 60, goal: goal),
                     at: now)
        return state
    }

    private static func drink(id: UUID, tag: HydrationTag, now: Date) -> HydrationLogInput {
        HydrationLogInput(clientLogId: id, tagId: tag.tagId, volumeMl: tag.volumeMl ?? 500,
                          drinkType: tag.drinkType ?? "water", caffeineMg: tag.caffeineMg, loggedAt: now.ISO8601Format(),
                          timezone: TimeZone.current.identifier, source: .nfc)
    }

    @MainActor private static func graph(_ scenario: Scenario, health: MockHydrationHealthStore? = nil)
        -> (env: AppEnvironment, store: HydrationStore, app: AppState, healthSync: HealthKitHydrationSync?) {
        let env = AppEnvironment.preview(online: scenario != .offline, flags: [.hydrationEnabled: true], demo: false)
        let now = env.clock.now()
        if let account = env.auth.accountID {
            env.persistence.saveDocument(state(scenario, at: now), key: HydrationStore.stateKey(account), at: now)
        }
        let healthSync = health.map { HealthKitHydrationSync(env: env, health: $0) }
        let store = HydrationStore(env: env, healthSink: healthSync, externalWater: healthSync)
        healthSync?.connect(to: store)
        return (env, store, AppState(env: env), healthSync)
    }

    @MainActor static func card(_ scenario: Scenario = .normal, externalWaterMl: Int? = nil) -> some View {
        let health = externalWaterMl.map { MockHydrationHealthStore(waterMl: $0) }
        let (env, store, app, healthSync) = graph(scenario, health: health)
        let scan = HydrationScanCoordinator(state: app, store: store)
        return DarkPreview {
            ScrollView {
                HydrationDashboardCard(store: store, coordinator: scan, healthSync: healthSync)
            }
        }
        .environment(\.appEnvironment, env)
    }

    @MainActor static func list(_ scenario: Scenario, health: HealthSetting? = nil) -> some View {
        let mock = health.map { MockHydrationHealthStore(allowsWrites: $0 != .denied) }
        let (env, store, _, healthSync) = graph(scenario, health: mock)
        return DarkPreview {
            NFCTagListView(store: store, writer: StickerWriter(), healthSync: healthSync).presentedRoot()
        }
        .environment(\.appEnvironment, env)
        .task {
            if health == .on || health == .denied { await healthSync?.setWritesEnabled(true) }
        }
    }

    @MainActor static func setup(_ mode: NFCTagSetupSheet.Mode, writeError: NFCTagWriteError? = nil) -> some View {
        let (env, store, _, _) = graph(.deleted)
        let preset = mode.isSetup ? nil : (mode.revision == 2 ? tags(at: .now).mug : bottle)
        return DarkPreview {
            NFCTagSetupSheet(store: store, tagID: preset?.tagId ?? id(5), mode: mode, source: .settings, preset: preset,
                             writer: StickerWriter(error: writeError), writeError: writeError)
                .presentedRoot()
        }
        .environment(\.appEnvironment, env)
    }

    private struct StickerWriter: NFCTagWriter {
        var error: NFCTagWriteError?

        func write(tagID: UUID, confirming contents: HydrationTagContents?) async throws {
            if case .needsOverwrite(let found) = error, found == contents { return }
            if let error { throw error }
        }
    }

    @MainActor static func overlay() -> some View {
        let (env, store, app, _) = graph(.normal)
        let scan = HydrationScanCoordinator(state: app, store: store)
        return DarkPreview {
            ScrollView {
                HydrationDashboardCard(store: store, coordinator: scan)
            }
            .modifier(HydrationScanOverlay(store: store, coordinator: scan))
        }
        .environment(\.appEnvironment, env)
    }
}

@MainActor
private final class MockHydrationHealthStore: HydrationHealthStore {
    let isAvailable = true
    let allowsWrites: Bool
    let waterMl: Int
    private var samples: [String: HydrationStoredSample] = [:]

    init(allowsWrites: Bool = true, waterMl: Int = 0) {
        self.allowsWrites = allowsWrites
        self.waterMl = waterMl
    }

    func requestHydrationAccess() async throws {}
    func canWrite(_ kind: HydrationHealthKind) -> Bool { allowsWrites }

    func save(_ writes: [HydrationHealthKind: HydrationSampleWrite], at date: Date,
              for identity: HydrationSampleIdentity) async throws {
        for (kind, write) in writes {
            samples[identity.syncIdentifier(for: kind)] = HydrationStoredSample(id: UUID(), version: write.version)
        }
    }

    func ownSample(_ kind: HydrationHealthKind, for identity: HydrationSampleIdentity) async throws -> HydrationStoredSample? {
        samples[identity.syncIdentifier(for: kind)]
    }

    func deleteOwnSample(_ kind: HydrationHealthKind, for identity: HydrationSampleIdentity,
                         legacyID: UUID?, minimumVersion: Int?) async throws {
        let key = identity.syncIdentifier(for: kind)
        if (samples[key]?.version ?? 0) >= (minimumVersion ?? 0) { samples[key] = nil }
    }
    func otherAppsWaterMl(from start: Date, to end: Date, excluding ids: Set<UUID>) async throws -> Int { waterMl }
}

extension MockData {
    static func hydration(at now: Date) -> HydrationStoreState {
        HydrationMock.state(at: now)
    }
}
