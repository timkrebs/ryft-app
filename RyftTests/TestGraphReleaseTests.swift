import Testing
@testable import Ryft

@MainActor
struct TestGraphReleaseTests {
    @Test func releasingScreenModelsReleasesAppStateAndTrainStore() {
        weak var state: AppState?
        weak var screens: ScreenModels?
        weak var environment: AppEnvironment?
        weak var store: TrainStore?
        do {
            let persistence = TrainStore(inMemory: true)
            let env = AppEnvironment.test(persistence: persistence)
            let app = AppState(env: env)
            let sync = SyncService(env: env)
            let status = APIStatus()
            let steps = LiveSyncSteps(state: app, sync: sync, apiStatus: status)
            let coordinator = SyncCoordinator(steps: steps, clock: env.clock)
            let outbox = TrainSyncService(store: persistence, owner: { env.auth.accountID }, monitorsNetwork: false,
                                          connectivity: env.connectivityMonitor, defaults: env.defaults, clock: env.clock)
            let library = TrainLibrary(store: persistence, outbox: { outbox }, defaults: env.defaults)
            let models = ScreenModels(state: app, sync: sync, coordinator: coordinator, store: persistence,
                                      library: library, apiStatus: status, trainSync: outbox)
            app.bindAccountHooks(env.auth, apiStatus: status)
            state = app
            screens = models
            environment = env
            store = persistence
        }
        #expect(state == nil)
        #expect(screens == nil)
        #expect(environment == nil)
        #expect(store == nil)
    }
}
