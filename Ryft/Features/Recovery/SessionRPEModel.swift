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
    let workoutID: UUID
    private var unavailable = false
    private var hasWritten = false
    private(set) var rating: Double?
    private(set) var hasHeartRate: Bool
    private(set) var saving = false
    private(set) var error: RecoveryWriteError?

    init(env: AppEnvironment, workoutID: UUID, workout: Workout? = nil, repository: Repository? = nil,
         apiStatus: APIStatus? = nil) {
        self.env = env
        owner = AccountBinding(env)
        self.workoutID = workoutID
        self.repository = repository
        accountGeneration = repository?.accountGeneration
        self.apiStatus = apiStatus ?? .shared
        rating = workout?.sessionRpe
        hasHeartRate = workout?.avgHr != nil
    }

    private var ownsWorkout: Bool {
        owner.isCurrent(in: env) && repository?.accountGeneration == accountGeneration
    }

    var isVisible: Bool { !unavailable && ownsWorkout && env.recoveryCheckinEnabled }
    var showsPrompt: Bool { isVisible && !hasHeartRate && rating == nil }
    private var online: Bool { env.isDemo || env.connectivity.isOnline }

    func seed(from workout: Workout) {
        guard workout.id == workoutID, ownsWorkout else { return }
        hasHeartRate = workout.avgHr != nil
        if !hasWritten { rating = workout.sessionRpe }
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
        // A policy this phone doesn't know is asked for once first, as every outbox does (`ConsentState.revalidate`).
        if !env.isDemo, env.recoveryGate(value == nil ? .erasure : .data) == .policyUnknown {
            try? await env.consent.revalidate()
        }
        do {
            let answer: Workout? = try await SettingsWrite.answer(in: env) {
                guard self.isVisible else { throw CancellationError() }
                guard self.online else { throw SettingsWrite.NoAnswer() }
                // The shared upload gate before each attempt (ADR 0008): a rating is health data, a clear an erasure.
                if !self.env.isDemo, let gate = self.env.recoveryGate(value == nil ? .erasure : .data) { throw Held(gate: gate) }
                // And at dispatch, every attempt (a 401 refresh or App Attest retry included): the gate may close
                // while the token is fetched. Erasure keeps its own rule (a withdrawal still lets a clear go).
                let write: UploadWrite = value == nil ? .erasure : .data
                let allowed = { @MainActor @Sendable in
                    self.isVisible && (self.env.isDemo || self.env.recoveryGate(write) == nil)
                }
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
            guard ownsWorkout else { return }
            hasWritten = true
            rating = answer?.sessionRpe
            repository?.storeWorkoutRating(id: workoutID, value: rating, load: answer?.sessionRpeLoad)
            if value != nil, isVisible { env.analytics.track(.featureUsed(.sessionRpeSaved)) }
        } catch {
            guard ownsWorkout else { return }
            if error.isCancellation {
                // Stopped at dispatch by a gate that closed meanwhile: nothing was sent, and the user hears why.
                if isVisible, !env.isDemo, let gate = env.recoveryGate(value == nil ? .erasure : .data) {
                    self.error = message(for: Held(gate: gate))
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
