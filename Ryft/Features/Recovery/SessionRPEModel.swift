import Foundation
import Observation

/// The rating editor shared by workout detail and the optional Train summary row.
@MainActor
@Observable
final class SessionRPEModel {
    private let env: AppEnvironment
    private let owner: AccountBinding
    private let apiStatus: APIStatus
    private let repository: Repository?
    private let accountGeneration: Int?
    private let day: String?
    let workoutID: UUID
    private var unavailable = false
    private let box: SessionRPEOutbox
    private var baseline: Double?
    var rating: Double? {
        guard ownsWorkout else { return nil }
        if let change = box.changes[workoutID] { return change.value }
        if let receipt = box.receipts[workoutID] { return receipt.value }
        return baseline
    }
    private(set) var hasHeartRate: Bool
    private var edit: UUID?
    var saving: Bool { edit != nil }
    private(set) var error: RecoveryWriteError?

    init(env: AppEnvironment, workoutID: UUID, workout: Workout? = nil, repository: Repository? = nil,
         apiStatus: APIStatus? = nil, day: String? = nil) {
        self.env = env
        owner = AccountBinding(env)
        self.workoutID = workoutID
        self.repository = repository
        self.day = day
        accountGeneration = repository?.accountGeneration
        self.apiStatus = apiStatus ?? .shared
        box = SessionRPEOutbox.shared(in: env)
        baseline = workout?.sessionRpe
        hasHeartRate = workout?.avgHr != nil
    }

    private var ownsWorkout: Bool {
        owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
            && env.auth.owedWipe == nil && box.epoch == env.persistence.epoch.current && repository?.accountGeneration == accountGeneration
    }

    var isVisible: Bool { !unavailable && ownsWorkout && env.recoveryCheckinEnabled }
    var showsPrompt: Bool { isVisible && !hasHeartRate && rating == nil }
    private var online: Bool { env.isDemo || env.connectivity.isOnline }

    func seed(from workout: Workout, readAt: Date?) {
        guard workout.id == workoutID, ownsWorkout else { return }
        hasHeartRate = workout.avgHr != nil
        // A cache row can still be from before the acknowledged rating reached it.
        if let receipt = box.receipts[workoutID] {
            guard let readAt, readAt > receipt.at else { return }
            if receipt.value != workout.sessionRpe { box.receipts[workoutID] = .init(at: readAt, value: workout.sessionRpe) }
        }
        if baseline != workout.sessionRpe { baseline = workout.sessionRpe }
    }

    static func pendingCount(in env: AppEnvironment) -> Int {
        SessionRPEOutbox.verifiedCount(in: env) ?? 1
    }

    static func replay(in env: AppEnvironment, repository: Repository? = nil) async {
        guard !env.isDemo, env.auth.isSignedIn, env.connectivity.isOnline else { return }
        let owner = AccountBinding(env)
        let box = SessionRPEOutbox.shared(in: env)
        if box.changes.values.contains(where: { env.recoveryGate($0.kind) == .policyUnknown }) {
            try? await env.consent.revalidate()
        }
        for change in box.changes.values {
            guard owner.isCurrent(in: env), box.epoch == env.persistence.epoch.current,
                  !Task.isCancelled, !env.auth.isLeaving, !env.auth.isDeletingAccount else { return }
            guard box.changes[change.workout]?.revision == change.revision else { continue }
            let editor = SessionRPEModel(env: env, workoutID: change.workout, repository: repository, day: change.day)
            await editor.flush()
        }
    }

    func save(_ value: Int) async {
        guard (1...10).contains(value) else { return }
        await write(Double(value))
    }

    func clear() async {
        await write(nil)
    }

    private func write(_ value: Double?) async {
        guard isVisible else { return }
        let revision = UUID()
        edit = revision
        defer { if edit == revision { edit = nil } }
        error = nil
        let previous = box.changes[workoutID]?.revision
        if rating == value {
            if previous != nil { await flush() }
            return
        }
        let kind: UploadWrite = value == nil ? .erasure : .data
        let grant = value == nil ? nil : env.confirmedConsent()
        let withdrawal = env.consent.withdrawalRevision
        if !env.isDemo, online, env.recoveryGate(kind) == .policyUnknown {
            try? await env.consent.revalidate()
        }
        guard isVisible, !Task.isCancelled, edit == revision, box.changes[workoutID]?.revision == previous else { return }
        if !env.isDemo {
            if let gate = env.recoveryGate(kind), !(gate == .policyUnknown && (grant != nil || value == nil)) {
                error = message(for: Held(gate: gate))
                return
            }
            guard value == nil || (grant == env.confirmedConsent() && withdrawal == env.consent.withdrawalRevision) else {
                error = message(for: Held(gate: .gate(.consentRequired)))
                return
            }
        }
        do {
            try box.stage(.init(revision: revision, workout: workoutID, value: value, day: day, grant: grant, withdrawal: withdrawal), in: env)
        } catch {
            self.error = .notStored
            return
        }
        await flush()
    }

    /// Serialize sends per workout, including edits made from another editor during a replay.
    private func flush() async {
        guard box.sending.insert(workoutID).inserted else { return }
        defer { box.sending.remove(workoutID) }
        while ownsWorkout, online, !Task.isCancelled, let change = box.changes[workoutID] {
            guard change.value == nil || isVisible else { return }
            if !env.isDemo {
                if let gate = env.recoveryGate(change.kind) {
                    if gate == .gate(.consentRequired) {
                        if saving || env.confirmedConsent() != nil { box.consentClosed(in: env) }
                        error = message(for: Held(gate: gate))
                    }
                    return
                }
                if change.value != nil, change.grant != env.confirmedConsent() || change.withdrawal != env.consent.withdrawalRevision {
                    try? box.finish(change, in: env)
                    error = message(for: Held(gate: .gate(.consentRequired)))
                    return
                }
            }
            if env.isDemo {
                await send(change)
            } else {
                try? await env.auth.withBoundAccount(owner) { await self.send(change) }
            }
            guard let latest = box.changes[workoutID], latest.revision != change.revision else { return }
        }
    }

    private func send(_ change: SessionRPEOutbox.Change) async {
        let api = env.api
        let value = change.value
        let allowed = { @MainActor @Sendable in
            guard !Task.isCancelled, self.ownsWorkout, value == nil || self.isVisible,
                  self.box.changes[self.workoutID]?.revision == change.revision else { return false }
            if self.env.isDemo { return true }
            guard self.env.recoveryGate(change.kind) == nil else { return false }
            return value == nil || (self.env.confirmedConsent() == change.grant && self.env.consent.withdrawalRevision == change.withdrawal)
        }
        do {
            let answer: Workout? = try await SettingsWrite.answer(in: env, whileAllowed: allowed) {
                guard self.online else { throw SettingsWrite.NoAnswer() }
                // Recheck at dispatch too, including a 401 refresh or App Attest retry.
                return try await APIClient.$recoveryRequestAllowed.withValue(allowed) { () async throws -> Workout? in
                    if let value { return try await api.putWorkoutRPE(id: self.workoutID, WorkoutRPEPut(sessionRpe: value)) }
                    do {
                        try await api.deleteWorkoutRPE(id: self.workoutID)
                    } catch let error as APIError where error.status == 404 {
                        // A workout that no longer exists has no rating to clear.
                    }
                    return nil
                }
            }
            guard allowed() else { throw CancellationError() }
            guard answer?.sessionRpe == value, answer == nil || answer?.id == workoutID else { throw SettingsWrite.NoAnswer() }
            do { try box.finish(change, in: env) } catch {
                self.error = .notStored
                return
            }
            box.receipts[workoutID] = .init(at: env.clock.now(), value: value)
            repository?.storeWorkoutRating(id: workoutID, value: value, load: answer?.sessionRpeLoad, day: change.day)
            if value != nil, isVisible { env.analytics.track(.featureUsed(.sessionRpeSaved)) }
        } catch {
            guard ownsWorkout else { return }
            if let current = box.changes[workoutID], current.revision != change.revision { return }
            if let gate = env.recoveryGate(change.kind), gate == .gate(.consentRequired) {
                box.consentClosed(in: env)
                self.error = message(for: Held(gate: gate))
            } else if let gate = error.gate {
                if gate == .consentRequired { box.consentClosed(in: env) }
                if !(api is APIClient) { apiStatus.observe([gate], enforced: true) }
            } else if (error as? APIError)?.status == 404 {
                unavailable = true
            } else if (error as? APIError)?.isFieldError == true {
                try? box.finish(change, in: env)
                self.error = message(for: error)
            } else if !error.isCancellation, online, !(error is SettingsWrite.NoAnswer), (error as? APIError)?.status != nil {
                self.error = message(for: error)
            }
        }
    }

    /// The upload gate held the write: nothing was sent.
    private struct Held: Error { let gate: UploadGate }

    private func message(for error: Error) -> RecoveryWriteError {
        if let held = error as? Held {
            switch held.gate {
            case .gate(.inviteRequired):
                return RecoveryWriteError(message: String(localized: "Action needed: enter your invite code"), details: nil)
            case .gate:
                return RecoveryWriteError(message: String(localized: "RYFT needs your consent first.",
                                                          comment: "Morning check-in saved locally while consent is required."),
                                          details: nil)
            case .policyUnknown, .demo:
                return RecoveryWriteError(message: String(localized: "RYFT couldn't load its privacy policy, so this wasn't saved. Try again.",
                                                          comment: "Workout effort: held because the privacy policy in force isn't known yet; nothing was sent."),
                                          details: nil)
            }
        }
        if (error as? APIError)?.isFieldError == true {
            return .field(error, fallback: String(localized: "Choose a rating from 1 to 10 and try again.",
                                                  comment: "Workout effort: the server rejected a rating."))
        }
        return RecoveryWriteError(message: error.localizedDescription, details: error.diagnosticDetails)
    }
}
