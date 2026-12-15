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
    @ObservationIgnored private var ratingAcknowledgedAt: Date?
    private(set) var rating: Double?
    private(set) var hasHeartRate: Bool
    private(set) var saving = false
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
        rating = workout?.sessionRpe
        hasHeartRate = workout?.avgHr != nil
    }

    private var ownsWorkout: Bool {
        owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount && repository?.accountGeneration == accountGeneration
    }

    var isVisible: Bool { !unavailable && ownsWorkout && env.recoveryCheckinEnabled }
    var showsPrompt: Bool { isVisible && !hasHeartRate && rating == nil }
    private var online: Bool { env.isDemo || env.connectivity.isOnline }

    func seed(from workout: Workout, readAt: Date?) {
        guard workout.id == workoutID, ownsWorkout else { return }
        hasHeartRate = workout.avgHr != nil
        // A cache row can still be from before the acknowledged rating reached it.
        if let ratingAcknowledgedAt {
            guard let readAt, readAt > ratingAcknowledgedAt else { return }
        }
        if rating != workout.sessionRpe { rating = workout.sessionRpe }
    }

    func save(_ value: Int) async {
        guard (1...10).contains(value), rating != Double(value) else { return }
        await write(Double(value))
    }

    func clear() async {
        guard rating != nil else { return }
        await write(nil)
    }

    private func write(_ value: Double?) async {
        guard isVisible, !saving else { return }
        error = nil
        guard online else {
            error = Self.offlineError()
            return
        }

        let api = env.api
        saving = true
        defer { saving = false }
        let write: UploadWrite = value == nil ? .erasure : .data
        let grant = env.confirmedConsent()
        // Ask for the policy when it is unknown. A grant that changed while waiting needs another tap.
        if !env.isDemo, env.recoveryGate(write) == .policyUnknown {
            try? await env.consent.revalidate()
        }
        let allowed = { @MainActor @Sendable in
            guard !Task.isCancelled, self.isVisible else { return false }
            return self.env.isDemo || (self.env.recoveryGate(write) == nil && (write == .erasure || self.env.confirmedConsent() == grant))
        }
        do {
            if !env.isDemo, let gate = env.recoveryGate(write) { throw Held(gate: gate) }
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
            ratingAcknowledgedAt = env.clock.now()
            rating = answer?.sessionRpe
            repository?.storeWorkoutRating(id: workoutID, value: rating, load: answer?.sessionRpeLoad, day: day)
            if value != nil, isVisible { env.analytics.track(.featureUsed(.sessionRpeSaved)) }
        } catch {
            guard ownsWorkout else { return }
            if error.isCancellation {
                // The gate closed during the write. Keep the editor open with the gate’s message.
                if isVisible, !env.isDemo {
                    if let gate = env.recoveryGate(write) {
                        self.error = message(for: Held(gate: gate))
                    } else if write == .data, env.confirmedConsent() != grant {
                        self.error = RecoveryWriteError(message: String(localized: "RYFT couldn't save this change. Try again."), details: nil)
                    }
                }
                return
            }
            if (error as? APIError)?.status == 404 {
                unavailable = true
            } else if let gate = error.gate {
                if !(api is APIClient) { apiStatus.observe([gate], enforced: true) }
            } else {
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
        let underlying: Error
        if case .transport(let cause)? = error as? APIError { underlying = cause } else { underlying = error }
        if !online || (underlying as? URLError)?.code == .notConnectedToInternet
            || (underlying as? URLError)?.code == .networkConnectionLost {
            return Self.offlineError()
        }
        if error is SettingsWrite.NoAnswer {
            return RecoveryWriteError(message: String(localized: "RYFT didn't answer in time. Try again.",
                                                       comment: "The workout effort write did not receive an answer."),
                                      details: nil)
        }
        return RecoveryWriteError(message: error.localizedDescription, details: error.diagnosticDetails)
    }

    private static func offlineError() -> RecoveryWriteError {
        RecoveryWriteError(message: String(localized: "You're offline, so this wasn't saved. Try again when you're back online."),
                           details: nil)
    }
}
