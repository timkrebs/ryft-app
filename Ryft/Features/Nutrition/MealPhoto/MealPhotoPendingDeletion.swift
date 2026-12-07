import Foundation

/// Keeps failed deletions in memory across picker presentations. The session pins the account and its generation.
@MainActor
final class MealPhotoPendingDeletion {
    private struct Request {
        let session: MealPhotoSession
        let didDelete: () -> Void
    }

    private let connectivity: ConnectivityMonitor
    private var pending: [UUID: Request] = [:]
    private var retrying = false

    init(connectivity: ConnectivityMonitor) {
        self.connectivity = connectivity
        connectivity.onChange { [weak self] online in
            if online { Task { await self?.retry() } }
        }
    }

    func enqueue(_ id: UUID, session: MealPhotoSession, didDelete: @escaping () -> Void) {
        guard session.isCurrent else { return }
        pending[id] = Request(session: session, didDelete: didDelete)
    }

    func retry() async {
        guard connectivity.isOnline, !retrying, !pending.isEmpty else { return }
        retrying = true
        defer { retrying = false }
        for id in Array(pending.keys) {
            guard connectivity.isOnline, !Task.isCancelled else { return }
            guard let request = pending[id] else { continue }
            guard request.session.isCurrent else {
                pending[id] = nil
                continue
            }
            do {
                try await request.session.perform { try await $0.discardMealRecognition(id: id) }
                pending[id] = nil
                request.didDelete()
            } catch {
                if !request.session.isCurrent { pending[id] = nil }
            }
        }
    }

    func forget() {
        pending.removeAll()
    }
}
