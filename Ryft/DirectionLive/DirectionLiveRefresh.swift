import Foundation
import Observation

/// Owns one refresh across the live shell. Once admitted, the screen read belongs to the captured account.
@MainActor
@Observable
final class DirectionLiveRefresh {
    let fuel = DirectionLiveFuelRefresh()
    // Latch the tap synchronously before the asynchronous refresh acquires ownership.
    var retryingPulse = false
    private(set) var isRunning = false
    private(set) var scoreCheck: SyncScoreCheck.State = .ready

    /// A late score has already been submitted. Recheck without invoking pull-to-refresh or discarding visible data.
    func checkScores(in state: AppState, screens: ScreenModels, owner: AccountBinding) async {
        let env = state.env
        func eligible() -> Bool {
            !Task.isCancelled && owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
                && !owner.demo && env.auth.isSignedIn && env.connectivity.isOnline && state.hasDataSource
                && !isRunning && !retryingPulse && screens.homeSync.actualState == .stale(.scoresPending)
        }
        guard scoreCheck != .checking, eligible() else { return }
        scoreCheck = .checking
        do {
            try await screens.coordinator.recheckScores(binding: owner)
            scoreCheck = eligible() ? .pending : .ready
        } catch {
            scoreCheck = eligible() ? .failed : .ready
        }
    }

    func clearScoreFeedback() {
        if scoreCheck != .checking { scoreCheck = .ready }
    }

    /// The page whose system spinner shows this run (a pull, not VoiceOver's "Refresh"); nil when none does.
    private(set) var pullTarget: DirectionRefreshTarget?

    func run(in env: AppEnvironment, owner: AccountBinding, source: DirectionRefreshSource, target: DirectionRefreshTarget,
             sync: () async -> Void, read: @escaping @MainActor () async -> Void, started: () -> Void = {}) async {
        func canContinue() -> Bool {
            owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
                && (owner.demo || (env.auth.isSignedIn && env.connectivity.isOnline))
        }
        guard !isRunning, canContinue() else { return }
        isRunning = true
        pullTarget = source == .pull ? target : nil
        defer {
            pullTarget = nil
            isRunning = false
        }
        let deadline = env.clock.uptime() + AppState.spinnerCap
        started()
        await sync()
        guard canContinue() else { return }
        let (settled, signal) = AsyncStream<Void>.makeStream()
        // The spinner may stop waiting before a shared repository read lands.
        Task {
            defer { signal.finish() }
            guard canContinue() else { return }
            await ReadScheduler.$requiredBinding.withValue(owner) { await read() }
        }
        await withTaskGroup(of: Void.self) { group in
            group.addTask { for await _ in settled {} }
            group.addTask { try? await env.clock.sleep(untilUptime: deadline) }
            await group.next()
            group.cancelAll()
        }
    }
}
