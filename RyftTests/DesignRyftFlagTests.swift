import Foundation
import Testing
@testable import Ryft

@MainActor
struct DesignRyftFlagTests {
    private let store = TrainStore(inMemory: true)
    private let defaults: UserDefaults
    private let date = Date(timeIntervalSince1970: 1_792_400_000)
    private let flag = FeatureFlag.designRyft

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "ryft.test.design.\(UUID().uuidString)"))
    }

    private func launch(acceptsRemote: Bool = false) -> FlagStore {
        FlagStore(store: store, defaults: defaults, account: "a", acceptsDesignRemote: acceptsRemote)
    }

    private func apply(_ value: Bool?, to flags: FlagStore) {
        let values = value.map { [flag.rawValue: $0] } ?? [:]
        flags.apply(RemoteConfig(flags: values, evaluatedAt: date, ttlSec: 3600), fetchedAt: date)
    }

    @Test func missingKeyUsesTheCompiledDefault() {
        #expect(flag.rawValue == "app.design_ryft")
        #expect(!flag.compiledDefault)
        let flags = launch(acceptsRemote: true)
        #expect(!flags.designRyftLatched && flags.known(flag) == nil)
        apply(nil, to: flags)
        let next = launch(acceptsRemote: true)
        #expect(!next.designRyftLatched && !next.isOn(flag))
        #expect(next.known(flag) == false && next.source(of: flag) == .compiled)
        #expect(StaticFlags([.designRyft: true]).designRyftLatched)
    }

    @Test func midProgramBuildIgnoresCachedAndPendingRemote() {
        apply(true, to: launch())
        let flags = launch()
        #expect(!flags.designRyftLatched && !flags.isOn(flag))
        #expect(flags.source(of: flag) == .compiled && flags.remoteValue(flag) == true)
        apply(true, to: flags)
        #expect(flags.remoteValue(flag) == true && flags.known(flag) == false && !flags.newest(flag))
        flags.applyPending()
        #expect(!flags.isOn(flag) && !flags.designRyftLatched)
    }

    @Test func lateAnswersWaitForLaunchOrScopeChange() {
        let flags = launch(acceptsRemote: true)
        apply(true, to: flags)
        #expect(!flags.designRyftLatched && flags.isOn(flag))
        let next = launch(acceptsRemote: true)
        #expect(next.designRyftLatched && next.source(of: flag) == .remote)
        next.switchAccount("b")
        #expect(!next.designRyftLatched)
        next.switchAccount("a")
        #expect(next.designRyftLatched)
        next.setDemo(true)
        #expect(!next.designRyftLatched)
        next.setDemo(false)
        #expect(next.designRyftLatched)
        apply(false, to: next)
        #expect(next.designRyftLatched && !next.newest(flag))
        next.applyPending()
        #expect(next.designRyftLatched && !next.isOn(flag))
        #expect(!launch(acceptsRemote: true).designRyftLatched)
    }

    #if DEBUG
    @Test func overridesTakeEffectOnLaunchAndPersistAcrossAccounts() {
        let flags = launch()
        flags.setOverride(flag, true)
        #expect(!flags.designRyftLatched && flags.isOn(flag))
        let next = launch()
        #expect(next.designRyftLatched)
        next.switchAccount("b")
        #expect(next.designRyftLatched)
        next.clearOverrides()
        #expect(next.designRyftLatched && !next.isOn(flag))
        #expect(!launch().designRyftLatched)
    }

    /// Review of PR 2: toggling Demo data (or another account) while Profile is open re-latched the override set since
    /// launch and switched the window's design under the open sheet. The local part is the launch's.
    @Test func anOverrideSetAfterLaunchWaitsThroughScopeSwitches() {
        let flags = launch(acceptsRemote: true)
        flags.setOverride(flag, true)
        flags.setDemo(true)
        #expect(!flags.designRyftLatched)
        flags.switchAccount("b")
        #expect(!flags.designRyftLatched)
        let next = launch(acceptsRemote: true)
        #expect(next.designRyftLatched)
        next.setOverride(flag, false)
        next.setDemo(true)
        next.switchAccount("b")
        #expect(next.designRyftLatched, "the override at launch holds until the next launch")
    }

    @Test func launchOffWinsOverLaunchOnSavedOverrideAndRemote() {
        apply(true, to: launch())
        defaults.set([flag.rawValue: true], forKey: FlagStore.overridesKey)
        defaults.set(flag.rawValue, forKey: FlagStore.launchFlagsKey)
        defaults.set("train.enabled, \(flag.rawValue)", forKey: FlagStore.launchFlagsOffKey)
        let flags = launch(acceptsRemote: true)
        #expect(!flags.designRyftLatched && !flags.isOn(flag) && !flags.newest(flag))
        #expect(flags.known(flag) == false && flags.source(of: flag) == .override)
        #expect(flags.remoteValue(flag) == true && !flags.isOn(.trainEnabled))
        flags.setOverride(.syncGzip, true)
        defaults.removeObject(forKey: FlagStore.launchFlagsOffKey)
        #expect(launch().designRyftLatched && launch().isOn(.trainEnabled))
    }
    #endif
}
