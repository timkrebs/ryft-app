import Foundation
import Observation

/// The editable account settings that use PATCH /me outside the body settings forms.
@MainActor
@Observable
final class ProfileAccountSettings {
    private let state: AppState
    private var goalDraft: GoalDraft?
    private var writingFor: AccountBinding?

    private struct GoalDraft {
        let owner: AccountBinding
        let patch: UserPatch
        var failure: SettingsWriteFailure?
    }

    init(state: AppState) {
        self.state = state
        ProfileOutbox.install(in: state)
    }

    private var outbox: ProfileOutbox { ProfileOutbox.box(in: state) }
    private var shownGoal: UserPatch? { currentDraft?.patch ?? outbox.value(.goal)?.patch }
    var zone: String? { env.isDemo ? nil : outbox.value(.zone)?.patch?.tz ?? state.user?.tz }

    private var env: AppEnvironment { state.env }
    private var currentDraft: GoalDraft? { goalDraft.flatMap { $0.owner.isCurrent(in: env) ? $0 : nil } }
    var goal: UserGoal? { shownGoal?.goal ?? state.user?.goal }
    var goalDetail: String? { shownGoal?.goalDetail ?? state.user?.goalDetail }
    var isClearingGoalDetail: Bool { shownGoal?.goalDetail == .some(nil) }
    var goalFailure: SettingsWriteFailure? { currentDraft?.failure }
    var isSaving: Bool { writingFor?.isCurrent(in: env) == true }

    func forget() {
        goalDraft = nil
        writingFor = nil
    }

    func setGoal(_ patch: UserPatch, for owner: AccountBinding) {
        guard owner.isCurrent(in: env), !isSaving else { return }
        if patch.goalDetail != nil {
            guard state.user?.servesGoalDetail == true else { return }
        } else {
            guard patch.goal != nil, state.user?.servesBodyFields == true, state.user?.servesGoalDetail != true else { return }
        }
        guard outbox.shouldQueue(.goal) || !matches(patch) else {
            goalDraft = nil
            return
        }
        if let edit = ProfileChange(patch), outbox.shouldQueue(.goal) {
            goalDraft = outbox.enqueue(edit) ? nil : GoalDraft(owner: owner, patch: patch, failure: .refused)
            return
        }
        goalDraft = GoalDraft(owner: owner, patch: patch)
        writingFor = owner
        Task {
            let failure = await save(patch, for: owner)
            guard owner.isCurrent(in: env) else { return }
            if let failure { goalDraft?.failure = failure } else { goalDraft = nil }
        }
    }

    func retryGoal(for owner: AccountBinding) {
        guard let draft = currentDraft, draft.failure != nil else { return }
        setGoal(draft.patch, for: owner)
    }

    func setTimeZone(_ zone: String, for owner: AccountBinding) async -> SettingsWriteFailure? {
        guard outbox.shouldQueue(.zone) || zone != state.user?.tz else { return nil }
        guard !isSaving else { return .refused }
        writingFor = owner
        return await save(UserPatch(tz: zone), for: owner)
    }

    private func save(_ patch: UserPatch, for owner: AccountBinding) async -> SettingsWriteFailure? {
        defer { if writingFor == owner { writingFor = nil } }
        guard owner.isCurrent(in: env), !env.auth.isLeaving, !env.auth.isDeletingAccount else { return .refused }
        guard let edit = ProfileChange(patch) else { return .refused }
        if outbox.shouldQueue(edit.field) { return outbox.enqueue(edit) ? nil : .refused }
        let userAtTap = state.user
        let withdrawal = env.consent.withdrawalRevision
        let start = env.clock.now()
        let change = state.repository.userChange()
        let source = state.source
        do {
            let stored = try await SettingsWrite.answer(in: env) {
                guard owner.isCurrent(in: self.env), !self.env.auth.isLeaving, !self.env.auth.isDeletingAccount else {
                    throw CancellationError()
                }
                if owner.demo { return try await self.state.patchUser(patch, begun: change, via: source) }
                return try await self.env.auth.withBoundAccount(owner) {
                    try await self.state.patchUser(patch, begun: change, via: source)
                }
            }
            guard owner.isCurrent(in: env) else { return nil }
            if stored && matches(patch) { return nil }
            return await reconcile(patch, since: start, owner: owner) ? nil : .noAnswer
        } catch where error.isCancellation {
            return owner.isCurrent(in: env) ? .noAnswer : nil
        } catch {
            guard owner.isCurrent(in: env) else { return nil }
            let failure = SettingsWriteFailure(error)
            if !owner.demo, failure == .offline || failure == .noAnswer,
               let userAtTap, withdrawal == env.consent.withdrawalRevision,
               outbox.enqueue(edit, begun: userAtTap) { return nil }
            if failure.rereads, await reconcile(patch, since: start, owner: owner) { return nil }
            return failure
        }
    }

    private func reconcile(_ patch: UserPatch, since start: Date, owner: AccountBinding) async -> Bool {
        state.repository.userMayDiffer()
        guard env.isDemo || env.connectivity.isOnline else { return false }
        let read = (try? await state.repository.readUserBack(since: start)) == true
        return read && owner.isCurrent(in: env) && matches(patch)
    }

    private func matches(_ patch: UserPatch) -> Bool {
        if let detail = patch.goalDetail {
            return state.user?.goalDetail == detail && (detail != nil || state.user?.goal == nil)
        }
        if let goal = patch.goal { return state.user?.goal == goal }
        return state.user?.tz == patch.tz
    }
}
