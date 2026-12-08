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
    }

    private let connectivity: ConnectivityMonitor
    private var pending: [UUID: Request] = [:]
    private var retryTask: Task<Void, Never>?

    init(connectivity: ConnectivityMonitor) {
        self.connectivity = connectivity
        connectivity.onChange { [weak self] online in
            if online { Task { await self?.retry() } }
        }
    }

    func enqueue(_ id: UUID, session: MealPhotoSession, reconcile: Bool, didFinish: @escaping (Resolution) -> Void) {
        guard session.isCurrent else { return }
        pending[id] = Request(session: session, reconcile: reconcile, didFinish: didFinish)
    }

    static func finish(_ id: UUID, session: MealPhotoSession, reconcile: Bool) async throws -> Resolution {
        func discard() async throws {
            try await session.perform { try await $0.discardMealRecognition(id: id) }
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
            draft = try await session.perform { try await $0.mealRecognitionDraft(id: id) }
        } catch let error as APIError where error.status == 404 {
            return .discarded
        }
        switch draft.state {
        case .confirmed:
            guard let mealID = draft.mealId else { return .saved(nil) }
            let meal = try? await session.perform { try await $0.nutritionMeal(mealID) }
            guard session.isCurrent, !Task.isCancelled else { throw CancellationError() }
            return .saved(meal)
        case .discarded, .expired:
            return .discarded
        default:
            return nil
        }
    }

    func retry() async {
        if let retryTask {
            await retryTask.value
            return
        }
        guard connectivity.isOnline, !pending.isEmpty else { return }
        let task = Task { [weak self] in
            guard let self else { return }
            defer { retryTask = nil }
            await retryPending()
        }
        retryTask = task
        await task.value
    }

    private func retryPending() async {
        for id in Array(pending.keys) {
            guard connectivity.isOnline, !Task.isCancelled else { return }
            guard let request = pending[id] else { continue }
            guard request.session.isCurrent else {
                pending[id] = nil
                continue
            }
            do {
                let outcome = try await Self.finish(id, session: request.session, reconcile: request.reconcile)
                guard pending[id]?.claim == request.claim else { continue }
                pending[id] = nil
                request.didFinish(outcome)
            } catch {
                if !request.session.isCurrent, pending[id]?.claim == request.claim { pending[id] = nil }
            }
        }
    }

    func forget() {
        pending.removeAll()
    }
}
