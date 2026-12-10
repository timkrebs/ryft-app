import Foundation
import Observation

@MainActor
@Observable
final class MealPhotoConsentModel {
    enum State: Equatable {
        case idle, loading, ask, unavailable, refreshFailed
        case submitting(AIConsentChoice)
        case finished(Outcome)
    }

    enum Outcome: Equatable {
        case choice(AIConsentChoice)
        case noUsableGrant(AIConsentState?)
        case featureOff
        case notAvailableYet
    }

    private enum Read {
        case open
        case accepted
        case conflict
    }

    private let session: MealPhotoSession
    private let privacyPolicyVersion: String?
    private let appVersion: String
    @ObservationIgnored private var currentRevision: String?
    @ObservationIgnored private var pendingRead: Read?
    @ObservationIgnored private var readingWithdrawal = false
    private(set) var currentChoice: AIConsentState?
    private(set) var state: State
    private(set) var failure: LocalizedStringResource?
    private(set) var requestID: String?

    init(session: MealPhotoSession, privacyPolicyVersion: String?, appVersion: String = AppInfo.version,
         initialState: State = .idle) {
        self.session = session
        self.privacyPolicyVersion = privacyPolicyVersion.flatMap { $0.isEmpty ? nil : $0 }
        self.appVersion = appVersion
        state = initialState
    }

    convenience init?(env: AppEnvironment, privacyPolicyVersion: String?) {
        guard let session = MealPhotoSession(env: env) else { return nil }
        self.init(session: session, privacyPolicyVersion: privacyPolicyVersion)
    }

    func open() async {
        switch state {
        case .loading, .submitting: return
        default:
            if pendingRead == nil { readingWithdrawal = false }
            await read(pendingRead ?? .open)
        }
    }

    func retryRead() async {
        guard state == .refreshFailed, let pendingRead else { return }
        await read(pendingRead)
    }

    func grant() async { await submit(.granted) }
    func decline() async { await submit(.declined) }

    var canDecline: Bool {
        switch state {
        case .idle, .ask, .unavailable: return true
        case .refreshFailed:
            if case .accepted = pendingRead { return false }
            return true
        default: return false
        }
    }

    private func submit(_ choice: AIConsentChoice) async {
        let revision: String?
        if choice == .granted {
            guard state == .ask, privacyPolicyVersion != nil, let currentRevision else { return }
            revision = currentRevision
        } else {
            guard canDecline else { return }
            revision = nil
        }
        readingWithdrawal = choice == .declined
        let previousState = state
        state = .submitting(choice)
        clearFailure()
        let post = AIConsentPost(choice: choice, policyVersion: privacyPolicyVersion ?? "", appVersion: appVersion,
                                 revision: revision, purpose: .mealPhoto)
        do {
            try await session.perform(forErasure: choice == .declined) { try await $0.postAIConsent(post) }
            await read(.accepted)
        } catch {
            let response = error as? APIError
            switch (response?.status, response?.code) {
            case (404?, nil): finish(.featureOff)
            case (422?, _): finish(.notAvailableYet)
            case (409?, .consentChanged?): await read(.conflict)
            default:
                state = error.isCancellation ? .idle : previousState
                if !error.isCancellation {
                    failure = "Your choice couldn't be saved. Try again."
                    requestID = response?.requestID
                }
            }
        }
    }

    private func read(_ reason: Read) async {
        state = .loading
        clearFailure()
        currentRevision = nil
        currentChoice = nil
        pendingRead = reason
        do {
            let consent = try await session.perform(forErasure: readingWithdrawal) { try await $0.me().mealPhotoConsent }
            currentChoice = consent?.choice
            pendingRead = nil
            switch reason {
            case .accepted:
                finish(readBackOutcome(consent))
                return
            case .conflict:
                if currentChoice != nil {
                    finish(readBackOutcome(consent))
                    return
                }
            case .open: break
            }
            guard privacyPolicyVersion != nil, let revision = consent?.revision, !revision.isEmpty else {
                state = .unavailable
                return
            }
            currentRevision = revision
            state = .ask
        } catch {
            state = error.isCancellation ? .idle : .refreshFailed
            if !error.isCancellation {
                failure = "Your choice couldn't be loaded. Try again."
                requestID = (error as? APIError)?.requestID
            }
        }
    }

    private func readBackOutcome(_ consent: AIConsentPurposeState?) -> Outcome {
        switch consent?.choice {
        case .declined: .choice(.declined)
        case .granted where consent?.revision.isEmpty == false: .choice(.granted)
        default: .noUsableGrant(consent?.choice)
        }
    }

    private func finish(_ outcome: Outcome) {
        currentRevision = nil
        if outcome == .featureOff || outcome == .notAvailableYet { currentChoice = nil }
        state = .finished(outcome)
    }

    private func clearFailure() {
        failure = nil
        requestID = nil
    }
}
