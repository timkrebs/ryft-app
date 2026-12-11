import Foundation

/// Keeps failed deletions in memory across picker presentations. The session pins the account and its generation.
@MainActor
final class MealPhotoPendingDeletion {
    enum Resolution {
        case saved(NutritionMeal?)
        case discarded
    }

    private struct ResolutionPending: Error {}

    private struct Request {
        let claim = UUID()
        let session: MealPhotoSession
        let reconcile: Bool
        let didFinish: (Resolution) -> Void
        var retryAt: Duration?
        var delay: Duration = .seconds(1)
    }

    private let connectivity: ConnectivityMonitor
    private let clock: AppClock
    private var pending: [UUID: Request] = [:]
    private var retryTask: Task<Void, Never>?
    private var backoffTask: Task<Void, Never>?

    init(connectivity: ConnectivityMonitor, clock: AppClock) {
        self.connectivity = connectivity
        self.clock = clock
        connectivity.onChange { [weak self] online in
            if online {
                Task { await self?.retry() }
            } else {
                self?.backoffTask?.cancel()
            }
        }
    }

    func enqueue(_ id: UUID, session: MealPhotoSession, reconcile: Bool, after error: Error,
                 didFinish: @escaping (Resolution) -> Void) {
        guard session.isCurrent else { return }
        pending[id] = Request(session: session, reconcile: reconcile, didFinish: didFinish)
        if connectivity.isOnline { deferRetry(id, after: error) }
        scheduleBackoff()
    }

    static func finish(_ id: UUID, session: MealPhotoSession, reconcile: Bool) async throws -> Resolution {
        func discard() async throws {
            try await session.perform(forErasure: true) { try await $0.discardMealRecognition(id: id) }
        }
        guard reconcile else {
            try await discard()
            return .discarded
        }

        let first: Resolution?
        do {
            first = try await readResolution(id, session: session)
        } catch {
            // The user still asked to leave. Deletion is safe even if confirmation already committed.
            try await discard()
            throw error
        }
        if let first, case .saved = first { return first }
        // DELETE is serialized with confirmation and preserves a confirmed meal. A ready draft can still
        // change to confirmed before DELETE wins the lock, so read its terminal state after deletion too.
        try await discard()
        if let first { return first }
        guard let outcome = try await readResolution(id, session: session) else { throw ResolutionPending() }
        return outcome
    }

    private static func readResolution(_ id: UUID, session: MealPhotoSession) async throws -> Resolution? {
        let draft: NutritionRecognitionDraft
        do {
            draft = try await session.perform(forErasure: true) { try await $0.mealRecognitionDraft(id: id) }
        } catch let error as APIError where error.status == 404 {
            return .discarded
        }
        switch draft.state {
        case .confirmed:
            guard let mealID = draft.mealId else { return .saved(nil) }
            let meal = try? await session.perform(forErasure: true) { try await $0.nutritionMeal(mealID) }
            guard session.isCurrent, !Task.isCancelled else { throw CancellationError() }
            return .saved(meal)
        case .discarded, .expired:
            return .discarded
        default:
            return nil
        }
    }

    func retry() async { await retry(dueOnly: false) }

    private func retry(dueOnly: Bool) async {
        if let retryTask {
            await retryTask.value
            return
        }
        guard connectivity.isOnline, !pending.isEmpty else { return }
        backoffTask?.cancel()
        backoffTask = nil
        let task = Task { [weak self] in
            guard let self else { return }
            defer {
                retryTask = nil
                scheduleBackoff()
            }
            await retryPending(dueOnly: dueOnly)
        }
        retryTask = task
        await task.value
    }

    private func retryPending(dueOnly: Bool) async {
        for id in Array(pending.keys) {
            guard connectivity.isOnline, !Task.isCancelled else { return }
            guard let request = pending[id] else { continue }
            guard request.session.isCurrent else {
                pending[id] = nil
                continue
            }
            if dueOnly, request.retryAt.map({ $0 <= clock.uptime() }) != true { continue }
            do {
                let outcome = try await Self.finish(id, session: request.session, reconcile: request.reconcile)
                guard pending[id]?.claim == request.claim else { continue }
                pending[id] = nil
                guard request.session.isCurrent, !Task.isCancelled else { continue }
                request.didFinish(outcome)
            } catch {
                guard pending[id]?.claim == request.claim else { continue }
                if request.session.isCurrent {
                    deferRetry(id, after: error)
                } else {
                    pending[id] = nil
                }
            }
        }
    }

    private func deferRetry(_ id: UUID, after error: Error) {
        guard var request = pending[id] else { return }
        if error is ResolutionPending || FailureKind.of(error) == .transient {
            let serverDelay = Duration.seconds(RetryPolicy.retryAfter(error) ?? 0)
            request.retryAt = clock.uptime() + max(request.delay, serverDelay)
            request.delay = min(request.delay * 2, .seconds(30))
        } else {
            request.retryAt = nil
        }
        pending[id] = request
    }

    private func scheduleBackoff() {
        backoffTask?.cancel()
        backoffTask = nil
        guard retryTask == nil, connectivity.isOnline else { return }
        pending = pending.filter { $0.value.session.isCurrent }
        guard let deadline = pending.values.compactMap(\.retryAt).min() else { return }
        backoffTask = Task { [weak self, clock] in
            do {
                try await clock.sleep(untilUptime: deadline)
                try Task.checkCancellation()
                self?.backoffTask = nil
                await self?.retry(dueOnly: true)
            } catch {}
        }
    }

    func forget() {
        pending.removeAll()
        backoffTask?.cancel()
        retryTask?.cancel()
    }

    deinit { backoffTask?.cancel() }
}
