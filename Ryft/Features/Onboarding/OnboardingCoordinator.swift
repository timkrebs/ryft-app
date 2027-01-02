// Onboarding after sign-in: the gates (invite code, consent), "about you", then
// Apple Health. `OnboardingCoordinator` decides which step is missing; RootView shows
// the steps full screen on an account's first run and as a sheet afterwards.
import Observation
import SwiftUI

/// What stands between a signed-in account and its first sync: an invite code (while
/// the beta gate is on), consent to the privacy policy in force, and "about you".
/// Apple Health follows (RootView, `HealthPermissionView`).
///
/// - **Server truth, every time.** Decided from `GET /v1/me` (access, consent, birth
///   year, account hint), `GET /v1/config` (policy version) and `GET /v1/me/sync`
///   (`gate`, also in warn mode) on every sign-in and every app start, so another
///   account lands in its own step. A step the server already has is skipped.
/// - **Gates aren't errors.** A `403 invite_required` / `consent_required`, or
///   `X-RYFT-Gate` on a served request, reaches `APIStatus`; RyftApp re-checks, and
///   the gate shows: full screen during the account's first run on this phone, as a
///   sheet over the tabs afterwards (never a reset to Welcome).
/// - **Nothing uploads before consent to the policy in force** (`uploadGate(for:write:)`,
///   the pure `gate(_:path:write:)`, asked by `SyncService`, `ActivityUploader` and
///   `TrainSyncService`; ADR 0008). Agreeing moves the flow on at the consent's `204` (this phone's agreement,
///   `ConsentState`); the gate opens, and the first sync starts, once a `GET /v1/me` asked for after it shows the consent
///   (ADR 0025).
@MainActor
@Observable
final class OnboardingCoordinator {
    enum Step: String, CaseIterable, Identifiable, Sendable {
        case invite, consent, aboutYou
        /// "What do you wear?" (`devices.setup`), before Apple Health.
        case wear
        var id: String { rawValue }
        /// A gate the platform enforces; "about you" and "what do you wear" only belong to the first run.
        var isGate: Bool { self == .invite || self == .consent }
    }

    enum Phase: Equatable, Sendable {
        case idle
        /// Asking the platform; the first run waits on a splash, at most `checkTimeout`.
        case checking
        case ready
    }

    /// What the decision is made from: the server's answers plus what this phone knows.
    struct Facts: Equatable, Sendable {
        /// `GET /v1/me` answered (now or from the cache).
        var userKnown = false
        var betaAccess = true
        var inviteRequired = false
        var consentVersion: String?
        /// This phone's consent `204` to this version, RYFT's own word on it still out (`ConsentState.unsettledAgreement`):
        /// the flow's consent step counts it (`missing`); the upload gate holds while it's there (`gate`; ADR 0025).
        var agreedVersion: String?
        /// `GET /v1/config` → `privacy_policy_version`, the latest heard of, whatever its age (`ConsentState`);
        /// `nil` when unknown.
        var policyVersion: String?
        /// `GET /v1/me/sync` → `gate`, without a `consent_required` from a status that can't speak for consent (asked within
        /// the platform's cache time of this phone's consent `204`, `ConsentState.statusSpeaksForConsent`).
        var serverGate: APIErrorCode?
        /// Refusals and warn-mode headers since (`APIStatus.gates`), the gates `ConsentState` keeps the
        /// platform's refusal of, and this phone's withdrawal of consent (`ConsentState.withdrawnAt`).
        var reported: Set<APIErrorCode> = []
        var birthYear: Int?
        var aboutYouDone = false
        /// Direction's first-run form also reviews an account's existing birth year.
        var reviewsSavedAboutYou = false
        /// Keeps the legacy step on screen after saving its birth year.
        var aboutYouSaved = false
        /// "What do you wear?" was answered or skipped on this phone.
        var wearAsked = false
        /// `devices.setup`: the step exists at all.
        var devicesSetup = false
        /// Demo data is on.
        var demo = false
        /// A `403 invite_required` (not a warning), this session or kept from an earlier one (`ConsentState`).
        var inviteBlocked = false
        /// The policy answer is younger than its age limit (`ConsentState.isPolicyFresh`): only then can a gate open.
        var policyFresh = false
        /// The consent record could be read (`ConsentState.isRecordReadable`; false before the first unlock).
        var recordReadable = true
        /// Profile's Withdraw consent is on its way (`isWithdrawing`): data waits, whatever RYFT's word meanwhile (security
        /// review round 2, S-1). So it does after one sent with no answer, until RYFT is heard from after it
        /// (`ConsentState.withdrawalUnresolvedSince`, round 3, S-2). A local fact that only closes (ADR 0008); the flow's
        /// steps don't count it.
        var withdrawing = false
    }

    /// The missing steps, in order. Invite only when the platform says its gate applies
    /// (with the gate off, `beta_access: false` is normal); consent whenever the account
    /// hasn't agreed to the policy in force (the stored user's consent, or this phone's agreement while RYFT's word on it
    /// is out), or the platform refused at it; "about you" until answered or skipped once; "what do you wear"
    /// likewise, while `devices.setup` is on.
    nonisolated static func missing(_ f: Facts) -> [Step] {
        var out: [Step] = []
        if f.inviteBlocked || (f.inviteRequired && f.userKnown && !f.betaAccess) { out.append(.invite) }
        let given = { (version: String?) in f.policyVersion.map { version == $0 } ?? (version != nil) }
        let consented = given(f.consentVersion) || given(f.agreedVersion)
        let consentSignal = f.serverGate == .consentRequired || f.reported.contains(.consentRequired)
        if (f.userKnown && !consented) || consentSignal { out.append(.consent) }
        if f.userKnown, !f.aboutYouDone, f.birthYear == nil || f.aboutYouSaved || f.reviewsSavedAboutYou { out.append(.aboutYou) }
        if f.userKnown, f.devicesSetup, !f.wearAsked { out.append(.wear) }
        return out
    }

    /// What every upload waits for (ADR 0008; design.md §4's tables), the same rule for every path:
    /// - Demo data holds HealthKit sync, whose client is the platform's (`demo`). The other paths bind every request
    ///   to demo and send it to the in-memory platform, so they're open.
    /// - A record that can't be read (before the first unlock) holds every write as `policyUnknown`.
    /// - An enforced invite gate holds every write, erasures too (the platform refuses them behind it).
    /// - An erasure (`DELETE`) goes from here on: no account known, no consent, a refusal or an unknown policy don't
    ///   hold it (Art. 17).
    /// - Data waits for the account, then the consent step (`missing`: a known mismatch, or the platform's refusal),
    ///   then a fresh policy (`policyUnknown`). Only a fresh policy the consent matches opens it: staleness can only
    ///   hold. The consent is the stored user's, the platform's own word: never this phone's agreement, which only moves
    ///   the flow (ADR 0025).
    /// - While this phone's agreement waits for RYFT's word (`agreedVersion`), data waits too, whatever the stored user
    ///   says: a consent cached from before may be one the `204` didn't renew (a refusal it cleared, code review S3).
    ///   Only a `GET /v1/me` asked for after the `204` and stored opens it (ADR 0025, decision 3).
    /// - While a withdrawal is on its way (`withdrawing`), data waits too: an answer heard meanwhile (Check with RYFT, a
    ///   reconnect, Agree's re-read) may settle the agreement, and the withdrawal is the last word (security review round
    ///   2, S-1). So it does after one sent with no answer, until RYFT is heard from after it: RYFT may have recorded it
    ///   (round 3, S-2). Only closing: once it ends, the rest decides.
    nonisolated static func gate(_ f: Facts, path: UploadPath, write: UploadWrite) -> UploadGate? {
        if f.demo { return path == .healthKit ? .demo : nil }
        guard f.recordReadable else { return .policyUnknown }
        if f.inviteBlocked { return .gate(.inviteRequired) }
        if write == .erasure { return nil }
        if f.withdrawing { return .gate(.consentRequired) }
        guard f.userKnown, f.agreedVersion == nil else { return .gate(.consentRequired) }
        if missing(f).contains(.consent) { return .gate(.consentRequired) }
        guard f.policyFresh else { return .policyUnknown }
        return nil
    }

    /// The first run waits this long for the platform, then goes on with what it knows.
    static let checkTimeout: Duration = .seconds(10)
    /// Re-checks closer together than this are answered from the last one.
    static let recheckInterval: TimeInterval = 60

    private(set) var phase: Phase = .idle
    private(set) var syncStatus: SyncStatus?
    /// When `syncStatus`'s flight was asked for: whether its `consent_required` counts (`serverGate`, R2).
    private var syncStatusAskedAt: Date?
    /// "Not now" this session; asked again on the next app start.
    private(set) var deferred: Set<Step> = []
    private var consentOffered = false
    /// Invalidates a coach tap still resolving when the account leaves or a withdrawal begins.
    private(set) var consentOfferGeneration = 0
    /// The invite field; a `ryft://invite/<code>` link fills it in.
    var inviteCode = ""
    private(set) var isWorking = false
    /// Profile's Withdraw consent, from the confirmation until the platform answered, a wait for a step's request
    /// included (`withdrawConsent()`). Every data upload waits meanwhile (`Facts.withdrawing`).
    private(set) var isWithdrawing = false
    /// One sentence for the step on screen, and its status and request ID.
    private(set) var errorMessage: String?
    private(set) var errorDetails: String?

    private let state: AppState
    private let apiStatus: APIStatus
    /// Starts a sync (after consent).
    private let startSync: @MainActor () async -> Void
    /// The launch's `GET /v1/me/sync` answer, for the sync (an operator's re-sync request), with when its flight was asked
    /// for (nil: not known): the scoring wait and the sync's ledger count from then (code review round 2, 9).
    @ObservationIgnored var statusReceived: (@MainActor (SyncStatus, Date?) -> Void)?
    private var account: String?
    /// Bumped by every `switchAccount`: a step's request still out then is the previous account's (`Flight`).
    private var turn = 0
    /// Withdrawals waiting for the step's request in flight (`perform(waitsForTurn:)`).
    @ObservationIgnored private var waiting: [CheckedContinuation<Void, Never>] = []
    /// The Agree being timed for the agree line (`AgreeTiming`), until the next one or another account.
    @ObservationIgnored private var agreeTimer: AgreeTimer?
    private var lastCheck: Date?
    private var aboutYouDone = false
    /// The birth year is saved; "about you" shows the estimate until Continue.
    private(set) var aboutYouSaved = false
    /// The birth year may already be stored while the second patch is still out.
    private var savingAboutYou = false
    private var hintSeen = false
    /// "What do you wear?" answered or skipped, and the setup screen after Apple Health left (per account).
    private(set) var wearAsked = false
    private(set) var trackerSetupDone = false

    enum DirectionMilestone: String, Hashable {
        case setupInterlude, goal, readingData, connected, allSet, intro
    }

    @ObservationIgnored var directionAboutYouDraft: DirectionLiveAboutYou.Draft?
    private var directionGoalAnswered = false
    private var revisitsDirectionGoal = false

    /// The answers of the preview before sign-in ("Your first week"), while they are pending. In memory only: never
    /// stored, logged or sent as they are (docs/work/2026-12-23-direction-week/design.md §A). They pass from signed out
    /// into the one account that signs in next; every other account change, the tabs and Demo data end them.
    private(set) var directionPreview: DirectionPreviewChoice?
    /// Only presentation crosses the sign-in boundary. No import results or persona are persisted.
    struct TrailEntry {
        let owner: AccountBinding
        let companion: CompanionKind?
        var presented = false
    }

    private var trailCandidate: CompanionKind?
    private(set) var trailEntry: TrailEntry?

    func markTrailPresented(_ owner: AccountBinding) {
        guard owner.isCurrent(in: env) else { return }
        // An interrupted session resumes in compact mode, without guessing the original companion.
        if trailEntry == nil { trailEntry = TrailEntry(owner: owner, companion: nil) }
        guard trailEntry?.owner == owner, trailEntry?.presented == false else { return }
        trailEntry?.presented = true
    }

    func finishTrail(_ owner: AccountBinding) {
        if trailEntry?.owner == owner { trailEntry = nil }
    }

    /// The session that signed in with the choice pending (nil→B). A, B, then A again is another session.
    private var previewAccount: AccountBinding?
    @ObservationIgnored private var previewConfirmation: Int?
    /// Where the choice's goal is on its way into that account's setup (design.md §B); nil: not claimed, or done.
    private(set) var directionGoalHandoff: DirectionGoalHandoff.Phase?
    /// The handoff answered the goal while the setup interlude was up: the interlude stays until its Continue.
    private var answeredGoalInSetup = false
    /// Ends the splash hold after `checkTimeout` (`hidesDirectionGoal`).
    @ObservationIgnored private var goalHandoffDeadline: Task<Void, Never>?

    // A pending request is not an answer. Only iOS can confirm it after a relaunch.
    private enum DirectionResume: Codable, Equatable {
        case setup, awaitingHealth, reading(expires: Date), connected, notifications(reviewed: Bool), allSet, intro(String)
    }

    /// Sign-out clears the selection and install settings. Resume this account's source choice
    /// without treating it as authorization or confirmation of a provider connection.
    private struct DirectionCheckpoint: Codable {
        // Wear can be complete before there is a Health answer or a milestone to resume.
        let position: DirectionResume?
        let noDevice: Bool
        let declined: Bool
        let directProvider: String?
    }

    private var directionResume: DirectionResume?
    /// A restored completion page has already passed any local introduction.
    var hasShownDirectionAllSet: Bool { directionResume == .allSet }

    /// Just an explanation, never an authorization result or a substitute for the system prompt.
    private(set) var explainedDirectionRoute = false

    func continueToDirectionNotifications(owner: AccountBinding) {
        guard owner.isCurrent(in: env), ownsCurrentAccount, isFirstRun, firstRunScreen == .notifications,
              directionMilestone == nil else { return }
        explainedDirectionRoute = true
    }

    func finishFromDirectionSummary(owner: AccountBinding) {
        guard owner.isCurrent(in: env), directionMilestone == .allSet, hasShownDirectionAllSet,
              !env.auth.isDeletingAccount, !isWorking else { return }
        state.selectedTab = .today
        reachedTabs()
    }

    private var reconcileHealthRequest = false
    @ObservationIgnored private var receiptStatus: Task<Void, Never>?
    @ObservationIgnored var uploadReceipt: @MainActor () -> SyncUploadReceipt? = { nil }
    @ObservationIgnored private var readingWatch: ObservationWatch?
    @ObservationIgnored private var readingTimer: Task<Void, Never>?
    @ObservationIgnored private var readingStatus: Task<Void, Never>?

    var directionIntroPage: String? {
        guard ownsCurrentAccount, directionPrerequisitesAnswered, case .intro(let page) = directionResume else { return nil }
        return page
    }

    private func resumeDirection(at position: DirectionResume?, keepingWear: Bool = false) {
        guard ownsCurrentAccount, let account else { return }
        let key = Self.key("directionResume", account)
        if let position, position != .setup, !directionPrerequisitesAnswered { return }
        let provider = wearAsked && (position != nil || keepingWear)
            ? DirectionWearable.directProviders.first { devices.directionTrackerIDs.contains($0.rawValue) } : nil
        if position != nil || provider != nil || (keepingWear && choseNoDirectionWearable) {
            let checkpoint = DirectionCheckpoint(position: position, noDevice: choseNoDirectionWearable,
                                                 declined: env.settings.healthIntroDeclined, directProvider: provider?.rawValue)
            defaults.set(try? JSONEncoder().encode(checkpoint), forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
        directionResume = position
        if position != .setup { answeredGoalInSetup = false }
    }

    private var hasDirectionGoalAnswer: Bool {
        directionGoalAnswered || user?.goal != nil || user?.goalDetail != nil
    }

    private var directionPrerequisitesAnswered: Bool {
        guard let user, aboutYouDone, wearAsked || !env.flags.isOn(.devicesSetup) else { return false }
        // Goal isn't offered while a gate is deferred. Once eligible, it takes precedence over a later position.
        return hasDirectionGoalAnswer || !(user.servesBodyFields || user.servesGoalDetail) || pendingGate.map(deferred.contains) == true
    }

    private func restoreDirectionCheckpoint() {
        guard ownsCurrentAccount, isFirstRun, env.flags.designDirectionLatched, !env.isDemo,
              let data = defaults.data(forKey: key("directionResume")) else { return }
        let decoder = JSONDecoder()
        let checkpoint = try? decoder.decode(DirectionCheckpoint.self, from: data)
        directionResume = checkpoint?.position ?? (try? decoder.decode(DirectionResume.self, from: data))
        reconcileHealthRequest = directionResume == .awaitingHealth
        if let checkpoint, wearAsked, devices.selection == nil {
            if checkpoint.noDevice {
                devices.setDirectionWear(TrackerSelectionStore.iPhone)
            } else if let id = checkpoint.directProvider, DirectionWearable.directProviders.contains(where: { $0.rawValue == id }) {
                devices.setDirectionWear(id)
            }
        }
        if checkpoint?.declined == true, !env.settings.healthIntroDone {
            env.settings.healthIntroDeclined = true
            env.settings.healthIntroDone = true
        }
    }

    func continueDirectionSetup(owner: AccountBinding) {
        guard owner.isCurrent(in: env), directionMilestone == .setupInterlude else { return }
        // A choice from the preview still undecided (its consent's re-read failed, the gate was closed) is decided now,
        // before the goal page is due (design.md §B, trigger 3).
        adoptDirectionPreviewIfEligible(owner: owner, final: true)
        resumeDirection(at: nil)
    }

    func showDirectionAllSet(owner: AccountBinding) {
        guard owner.isCurrent(in: env), directionMilestone == .allSet, directionResume != .allSet else { return }
        resumeDirection(at: .allSet)
    }

    func openDirectionIntro(owner: AccountBinding) {
        guard owner.isCurrent(in: env), directionMilestone == .allSet else { return }
        resumeDirection(at: .intro("welcome"))
    }

    func selectDirectionIntroPage(_ page: String, owner: AccountBinding) {
        guard owner.isCurrent(in: env), directionMilestone == .intro else { return }
        resumeDirection(at: .intro(page))
    }

    private var revisitsDirectionConnection = false
    private var returnsToDirectionMilestone = false
    @ObservationIgnored private(set) lazy var directionWearConnections = DirectConnectionsModel(directionWear: true)

    var ownsCurrentAccount: Bool {
        guard let account else { return false }
        return env.auth.accountID == account && !env.auth.isLeaving
    }

    var directionMilestone: DirectionMilestone? {
        guard env.flags.designDirectionLatched, phase == .ready, isFirstRun, !env.isDemo, ownsCurrentAccount else { return nil }
        guard flowStep?.isGate != true else { return nil }
        if firstRunReturnScreen == nil, !revisitsDirectionGoal, directionResume == .setup,
           !aboutYouDone, !wearAsked, !hasDirectionGoalAnswer || answeredGoalInSetup { return .setupInterlude }
        if firstRunReturnScreen == nil, !revisitsDirectionGoal, directionPrerequisitesAnswered {
            switch directionResume {
            case .reading: return .readingData
            case .intro: return .intro
            case .allSet: return .allSet
            case .connected where !choseNoDirectionWearable: return .connected
            case .notifications where revisitsDirectionConnection && !choseNoDirectionWearable: return .connected
            case .notifications: return isDue(.notifications) ? nil : .allSet
            default: break
            }
        }
        if directionGoalDue {
            // The preview's goal is on its way: the first-run splash holds (`holdsFirstRun`), and this page never shows.
            return hidesDirectionGoal ? nil : .goal
        }
        guard directionPrerequisitesAnswered, firstRunReturnScreen == nil, flowStep == nil,
              !showsAnalyticsStep, !showsCrashReportsStep, !isDue(.health) else { return nil }
        if !env.settings.healthIntroDeclined, !choseNoDirectionWearable, syncStatus?.latest.isEmpty == false,
           devices.directionTrackerIDs != [TrackerSelectionStore.iPhone] {
            return .connected
        }
        if !isDue(.notifications), firstRunScreen == nil { return .allSet }
        return nil
    }

    /// The goal page's own turn: no gate waiting, a server that takes a goal, and no answer yet (or Back from About you).
    /// Reads nothing of `firstRunScreen`, which reads it (`holdsForDirectionGoal`).
    private var directionGoalDue: Bool {
        pendingGate == nil && (user?.servesBodyFields == true || user?.servesGoalDetail == true)
            && (revisitsDirectionGoal || (!hasDirectionGoalAnswer && activeFirstRunScreen == nil))
    }

    func answerDirectionGoal(_ patch: UserPatch?, owner: AccountBinding) async {
        guard owner.isCurrent(in: env), directionMilestone == .goal, !isWorking else { return }
        let unchanged = if let detail = patch?.goalDetail { detail == user?.goalDetail }
            else if let goal = patch?.goal { goal == user?.goal }
            else { true }
        if revisitsDirectionGoal, unchanged {
            revisitsDirectionGoal = false
            clearError()
            return
        }
        guard let patch else {
            deferDirectionGoal()
            // The page was answered: a choice proposed from the preview goes with it.
            discardDirectionPreview()
            return
        }
        if await saveDirectionGoal(patch, owner: owner) { discardDirectionPreview() }
    }

    /// "Decide later" holds through a relaunch: Goal doesn't ask this account again (Profile still sets one).
    private func deferDirectionGoal() {
        directionGoalAnswered = true
        if let account { defaults.set(true, forKey: Self.key("goalDeferred", account)) }
    }

    /// One `PATCH /v1/me` for the goal, from the goal page's Continue or for the preview's choice on a new setup
    /// (`fromPreview`: sent without a tap, so it fails at once offline and never replaces a goal the account has).
    private func saveDirectionGoal(_ patch: UserPatch, owner: AccountBinding, fromPreview: Bool = false) async -> Bool {
        guard uploadGate(for: .healthKit) == nil else {
            errorMessage = String(localized: "Nothing is synced until you agree.")
            return false
        }
        let saved = await perform { sent in
            try self.answered(sent)
            if fromPreview, !self.env.connectivity.isOnline { throw APIError.transport(URLError(.notConnectedToInternet)) }
            let change = self.state.repository.userChange()
            try await self.env.auth.withBoundAccount(owner) {
                guard self.uploadGate(for: .healthKit) == nil else { throw CancellationError() }
                if fromPreview, self.user?.goal != nil || self.user?.goalDetail != nil { throw CancellationError() }
                // Not stored (nothing sent on a server without the fields, or an answer overtaken): not answered yet.
                guard try await self.state.patchUser(patch, begun: change, via: self.api) else { throw CancellationError() }
            }
            try self.answered(sent)
        } message: { _ in nil }
        guard saved, owner.isCurrent(in: env) else { return false }
        directionGoalAnswered = true
        revisitsDirectionGoal = false
        return true
    }

    func reviewDirectionConnection(owner: AccountBinding) {
        guard owner.isCurrent(in: env), directionMilestone == .connected else { return }
        resumeDirection(at: .notifications(reviewed: true))
        revisitsDirectionConnection = false
    }

    func followDirectionImport(owner: AccountBinding) async {
        while !Task.isCancelled, owner.isCurrent(in: env), directionMilestone == .connected,
              let status = syncStatus, status.importCoverage?.complete == false {
            let interval = max(status.expectedWithinSec, 10)
            do { try await env.clock.sleep(for: .seconds(interval)) } catch { return }
            guard !Task.isCancelled, owner.isCurrent(in: env), directionMilestone == .connected,
                  syncStatus?.importCoverage?.complete == false else { return }
            // Leaving Connected cancels the view's task. Keep this one waiter alive for a gate in the body.
            let started = flight
            let withdrawal = consent.withdrawalRevision
            let agreedAt = consent.agreement?.at
            let read = Task { @MainActor () -> (value: SyncStatus, asked: Date)? in
                guard started == flight, directionMilestone == .connected, consent.withdrawalRevision == withdrawal else { return nil }
                return await ReadScheduler.$automaticRetries.withValue(false) {
                    try? await Self.readSyncStatus(via: env.reads, api: api, mode: .latest, userInitiated: false)
                }
            }
            let answer = await read.value
            guard started == flight, ownsCurrentAccount, consent.withdrawalRevision == withdrawal, consent.agreement?.at == agreedAt else { return }
            if let answer { acceptDirectionStatus(answer) }
        }
    }

    private func acceptDirectionStatus(_ answer: (value: SyncStatus, asked: Date)) {
        guard syncStatusAskedAt.map({ answer.asked >= $0 }) ?? true else { return }
        if let asked = state.syncStatusAskedAt, asked > answer.asked, let current = state.syncStatus {
            syncStatus = current
            syncStatusAskedAt = asked
        } else {
            acceptStatus(answer.value, askedAt: answer.asked, resolvesInvite: false)
        }
    }

    private func acceptStatus(_ status: SyncStatus, askedAt: Date?, resolvesInvite: Bool) {
        guard state.setSyncStatus(status, askedAt: askedAt) else { return }
        syncStatus = status
        syncStatusAskedAt = askedAt
        statusReceived?(status, askedAt)
        // R2: asked within the platform's cache time of this phone's consent `204`, it may be from before it, so it
        // says nothing about consent either way. Its other fields count, the invite's gate too.
        let speaks = askedAt.map(consent.statusSpeaksForConsent(askedAt:)) ?? true
        // Status can't distinguish a warning from an enforced invite. Only the onboarding check may
        // resolve it here. Direction's extra reads still record a consent gate from the body alone.
        switch status.gate {
        case nil:
            if resolvesInvite { apiStatus.resolved(.inviteRequired) }
            if speaks, consent.canResolveConsent(askedAt: askedAt, fromStatus: true) { apiStatus.resolved(.consentRequired) }
        case .consentRequired?:
            if resolvesInvite { apiStatus.resolved(.inviteRequired) }
            if speaks {
                consent.refused(.consentRequired, at: env.clock.now())
            }
        // The App Attest codes are never a `gate` (API.md → Errors → App Attest).
        case .inviteRequired?, .importInProgress?, .importNotEnabled?, .appAttestRequired?,
             .appAttestChallengeInvalid?, .appAttestInvalid?, .appAttestKeyUnknown?,
             .unknownProvider?, .connectionLimit?, .connectTicketInvalid?, .connectExpired?,
             .plusRequired?, .plusOtherAccount?, .plusUnlinked?, .plusPurchaseNotFound?, .preconditionFailed?,
             .consentChanged?, .aiConsentRequired?, .recognitionQuota?, .imageUnsupported?, .recognitionNotOpen?,
             .hydrationTagLimit?, .hydrationTagDeleted?, .hydrationSyncReset?, .hydrationConflict?, .revisionConflict?:
            break
        }
    }

    /// The import has its own lifecycle. This wait only observes acknowledgements and reads status.
    func observeDirectionReading(owner: AccountBinding) {
        guard owner.isCurrent(in: env), directionMilestone == .readingData, readingTimer == nil,
              case .reading(let expires) = directionResume else { return }
        let started = flight
        let clock = env.clock
        let remaining = min(20, expires.timeIntervalSince(clock.now()))
        guard remaining > 0 else {
            finishReading(started)
            return
        }
        let deadline = clock.uptime() + .seconds(remaining)
        let receipt = uploadReceipt
        let previous = receipt()
        readingWatch = ObservationWatch(read: { _ = receipt() }, changed: { [weak self] in
            guard let next = receipt(), next.uptime != previous?.uptime || next.at != previous?.at else { return }
            self?.finishReading(started, receipt: next)
        })
        readingTimer = Task { [weak self] in
            do { try await clock.sleep(untilUptime: deadline) } catch { return }
            if !Task.isCancelled { self?.finishReading(started) }
        }
        guard env.connectivity.isOnline else { return }
        let withdrawal = consent.withdrawalRevision
        readingStatus = Task { [weak self, reads = env.reads, api] in
            guard !Task.isCancelled, self?.flight == started, self?.directionMilestone == .readingData else { return }
            let answer = await ReadScheduler.$automaticRetries.withValue(false) {
                try? await Self.readSyncStatus(via: reads, api: api, mode: .latest, userInitiated: false)
            }
            guard !Task.isCancelled, let answer, self?.flight == started, self?.ownsCurrentAccount == true,
                  self?.consent.withdrawalRevision == withdrawal else { return }
            self?.acceptDirectionStatus(answer)
        }
    }

    private func finishReading(_ started: Flight, receipt: SyncUploadReceipt? = nil) {
        guard started == flight, ownsCurrentAccount, case .reading = directionResume else { return }
        stopReadingWait()
        guard directionPrerequisitesAnswered else { return }
        resumeDirection(at: .connected)
        guard let receipt, env.connectivity.isOnline else { return }
        // The immediate read can still hit the platform's pre-upload cache, even without import coverage.
        // Ask once more outside that window. Neither read holds up Connected.
        let withdrawal = consent.withdrawalRevision
        receiptStatus = Task { [weak self, clock = env.clock, reads = env.reads, api] in
            for delay in [0, ScoringWord.statusCacheTime] {
                if delay > 0 {
                    do { try await clock.sleep(untilUptime: receipt.uptime + .seconds(delay)) } catch { return }
                }
                guard !Task.isCancelled, self?.flight == started, self?.ownsCurrentAccount == true,
                      self?.consent.withdrawalRevision == withdrawal, self?.choseNoDirectionWearable == false else { return }
                let mode = ReadMode.changed(since: receipt.at.addingTimeInterval(delay))
                let answer = await ReadScheduler.$automaticRetries.withValue(false) {
                    try? await Self.readSyncStatus(via: reads, api: api, mode: mode, userInitiated: false)
                }
                guard !Task.isCancelled, self?.flight == started, self?.ownsCurrentAccount == true,
                      self?.consent.withdrawalRevision == withdrawal else { return }
                if let answer { self?.acceptDirectionStatus(answer) }
            }
        }
    }

    private func cancelReading() {
        stopReadingWait()
        receiptStatus?.cancel()
        receiptStatus = nil
        readingStatus?.cancel()
        readingStatus = nil
    }

    private func stopReadingWait() {
        readingWatch = nil
        readingTimer?.cancel()
        readingTimer = nil
    }

    func directionBackAction(from milestone: DirectionMilestone) -> (() -> Void)? {
        guard milestone == .connected, directionMilestone == milestone, pendingGate == nil,
              let destination = lastEditableDirectionStep else { return nil }
        return guardedFirstRunBack { coordinator in
            guard coordinator.directionMilestone == milestone, coordinator.pendingGate == nil else { return }
            coordinator.returnsToDirectionMilestone = true
            coordinator.firstRunReturnPath = [destination]
        }
    }

    /// The Intro's last page, or its Close on any page (D12 C): both end the first run the same way.
    func finishDirectionRun(owner: AccountBinding, closing: Bool = false) {
        guard owner.isCurrent(in: env), directionMilestone == .intro, closing || directionIntroPage == "strain" else { return }
        state.selectedTab = .today
        reachedTabs()
    }

    /// This account reached the tabs on this phone once (`reachedTabs()`); per account, so
    /// another account on a phone that already allowed Apple Health still gets its steps.
    private var firstRunDone = false
    /// The first run's screens shown or answered so far, in that order: their slots in the count (`firstRunPlan`). In
    /// memory: a relaunch counts again from what is still due.
    private(set) var firstRunShown: [FirstRunStep] = []
    /// The screen Back left first, then each revisit in reverse order of forward navigation.
    private(set) var firstRunReturnPath: [FirstRunStep] = []
    private var wearDraft: (owner: AccountBinding, trackers: [String])?
    private let push: PushRegistrar?
    /// This account's first run read iOS's notification status (`runCheck`); a switch reads it again.
    @ObservationIgnored private var pushStatusRead = false
    private var bodyDetailsPromptDone = false
    private var showsBodyDetailsNotice = false
    @ObservationIgnored private var bodyDetailsWatch: ObservationWatch?
    var isPresentingBodyDetails = false

    init(state: AppState, apiStatus: APIStatus, devices: TrackerSelectionStore? = nil, push: PushRegistrar? = nil,
         startSync: @escaping @MainActor () async -> Void) {
        self.state = state
        self.apiStatus = apiStatus
        self.startSync = startSync
        self.push = push
        bodySettings = BodySettingsEditor(state: state)
        self.devices = devices ?? TrackerSelectionStore(env: state.env)
        bodySettings.offerBodyDetailsConsent = { [weak self] in self?.show(.consent) }
        bodySettings.didSetSex = { [weak self] in self?.dismissBodyDetailsPrompt() }
        bodyDetailsWatch = ObservationWatch(read: { [weak self] in
            _ = self?.user?.sex
            _ = self?.account
        }, changed: { [weak self] in self?.recordBodyDetailsAnswer() })
        state.forgetsAccountState { [weak self] in
            self?.resetConsentOffer()
            self?.showsBodyDetailsNotice = false
            self?.isPresentingBodyDetails = false
            // Demo data on: nothing of the preview before sign-in carries into it. An account change is `switchAccount`'s
            // (this also runs at a sign-in, which keeps the choice).
            if self?.state.env.isDemo == true { self?.discardDirectionPreview() }
        }
        // The platform's consent gate, wherever it's reported (a 403, X-RYFT-Gate, GET /v1/me/sync), is kept for the
        // account; its end too (ADR 0008).
        state.env.consent.listen(to: apiStatus)
        // RYFT's word on this phone's agreement was heard: the agree line's `confirmed`.
        state.env.consent.agreementSettled = { [weak self] in self?.agreeTimer?.heard() }
    }

    /// What the user wears: "What do you wear?" saves it, the setup screen after Apple Health reads it.
    let devices: TrackerSelectionStore

    /// About you: maximum heart rate and baseline sleep need, editable right there.
    let bodySettings: BodySettingsEditor

    private var env: AppEnvironment { state.env }
    private var api: PlatformAPI { env.api }
    private var defaults: UserDefaults { env.defaults }
    var user: User? { state.user }

    private var consent: ConsentState { env.consent }

    var facts: Facts {
        facts(reviewsSavedAboutYou: env.flags.designDirectionLatched)
    }

    private func facts(reviewsSavedAboutYou: Bool) -> Facts {
        let u = user
        // The refusals kept from before show their steps as a 403 does (an enforced invite is kept, never a warning).
        let refusals = consent.refusals
        var reported = apiStatus.gates.union(refusals)
        // A withdrawal on this phone, whatever the store kept of it (a refused save, a background launch).
        if consent.withdrawnAt != nil { reported.insert(.consentRequired) }
        return Facts(userKnown: u != nil, betaAccess: u?.betaAccess ?? true,
                     inviteRequired: apiStatus.controls.inviteRequired == true, consentVersion: u?.consent?.policyVersion,
                     agreedVersion: consent.unsettledAgreement, policyVersion: consent.latestPolicyVersion,
                     serverGate: serverGate,
                     reported: reported, birthYear: u?.birthYear, aboutYouDone: aboutYouDone,
                     reviewsSavedAboutYou: reviewsSavedAboutYou, aboutYouSaved: aboutYouSaved || savingAboutYou,
                     wearAsked: wearAsked, devicesSetup: env.flags.isOn(.devicesSetup),
                     demo: env.isDemo, inviteBlocked: apiStatus.inviteBlocked || refusals.contains(.inviteRequired),
                     policyFresh: consent.isPolicyFresh(at: env.clock.now()), recordReadable: consent.isRecordReadable,
                     withdrawing: withdrawalHolds)
    }

    /// A withdrawal is on its way (`isWithdrawing`), or went without an answer and RYFT hasn't been heard from since
    /// (`ConsentState.withdrawalUnresolvedSince`): every data upload waits for it (`Facts.withdrawing`).
    var withdrawalHolds: Bool { isWithdrawing || consent.withdrawalUnresolvedSince != nil }

    /// A pause waits for RYFT's confirmation of this phone's agreement, not for a withdrawal on its way or without an
    /// answer (security review round 3, N-a): Sync details' and the import's words (`SyncIdleState.PauseCause`).
    var awaitsConfirmation: Bool { consent.awaitsConfirmation && !isWithdrawing }

    /// `GET /v1/me/sync` → `gate`; a `consent_required` only from a status that speaks for consent (R2: not one asked
    /// within the platform's cache time of this phone's consent `204`).
    private var serverGate: APIErrorCode? {
        guard let gate = syncStatus?.gate else { return nil }
        if gate == .consentRequired, let asked = syncStatusAskedAt, !consent.statusSpeaksForConsent(askedAt: asked) {
            return nil
        }
        return gate
    }

    var missing: [Step] {
        guard !env.isDemo, env.auth.isSignedIn else { return [] }
        var steps = Self.missing(facts)
        let needsOffer = consentOffered && !consent.consentIsCurrent(env.confirmedConsent())
        if needsOffer || bodySettings.needsBodyDetailsConsent, !steps.contains(.consent) {
            steps.insert(.consent, at: steps.first == .invite ? 1 : 0)
        }
        return steps
    }

    /// The account's first run on this phone: it hasn't reached the tabs yet.
    var isFirstRun: Bool { !firstRunDone }

    /// RootView showed the tabs: from now on a gate is a sheet over them.
    func reachedTabs() {
        // The tabs are up: nothing of the preview before sign-in is asked about or written from here on.
        discardDirectionPreview()
        directionAboutYouDraft = nil
        guard !env.isDemo, !firstRunDone, let account = env.auth.accountID else { return }
        // An offline or failed first /me can fall through to the tabs. Keep the run open for its next answer.
        if env.flags.designDirectionLatched, phase == .ready, user == nil { return }
        if !env.settings.healthIntroDone || env.settings.healthIntroDeclined || choseNoDirectionWearable {
            trailEntry = nil
        }
        firstRunDone = true
        firstRunReturnPath = []
        wearDraft = nil
        defaults.set(true, forKey: Self.key("firstRunDone", account))
        // Ending the presentation must not discard a same-account status gate still on its way.
        stopReadingWait()
        resumeDirection(at: nil)
        env.analytics.track(.onboardingStep(.done))
    }

    var showsBodyDetailsPrompt: Bool {
        guard let account = env.auth.accountID, account == self.account else { return false }
        return !env.isDemo && !isFirstRun && user?.servesBodyFields == true && user?.sex == nil && !bodyDetailsPromptDone
    }

    var aboutYouBodyDetailsMessage: String? {
        aboutYouSaved && showsBodyDetailsNotice ? bodySettings.bodyDetailsMessage : nil
    }

    var todayBodyDetailsMessage: String? {
        !aboutYouSaved && showsBodyDetailsNotice ? bodySettings.bodyDetailsMessage : nil
    }

    func bodyDetailsPrefillWeight() async -> Double? {
        guard user?.servesBodyFields == true else { return nil }
        if let weight = bodySettings.weightKg { return weight }
        // About You can precede this account's Apple Health choice on a shared installation.
        guard !env.isDemo, HealthBootstrap.isEligible(in: env), !Task.isCancelled else { return nil }
        let sent = flight
        let weight = await env.health.latestBodyMassKg()
        guard sent == flight, HealthBootstrap.isEligible(in: env), !Task.isCancelled else { return nil }
        return bodySettings.weightKg ?? weight
    }

    func dismissBodyDetailsPrompt() {
        guard !env.isDemo, let account = env.auth.accountID, account == self.account else { return }
        bodyDetailsPromptDone = true
        defaults.set(true, forKey: Self.key("bodyDetailsPromptDone", account))
    }

    private func recordBodyDetailsAnswer() {
        if user?.sex != nil { dismissBodyDetailsPrompt() }
    }

    func saveBodyDetailsPrompt(sex: Sex?, weightKg: Double?) async -> Bool {
        let sent = flight
        guard showsBodyDetailsPrompt else { return false }
        let saved = await bodySettings.saveBodyDetails(UserPatch(sex: sex.map { .some($0) },
                                                                 weightKg: weightKg.map { .some($0) }))
        guard sent == flight, saved else { return false }
        if bodySettings.holdsBodyDetails {
            // Held for a consent or kept in memory: not an answer the account holds. The card goes for this session only
            // and is back next launch, as `keepBodyDetails` promises; a replay that saves the sex ends it for good.
            bodyDetailsPromptDone = true
        } else {
            dismissBodyDetailsPrompt()
        }
        showsBodyDetailsNotice = true
        return true
    }

    /// The first run waits for the platform's answer before showing anything (no flash of tabs). So it does while the
    /// preview's goal is being saved past the setup interlude (`holdsForDirectionGoal`): no flash of the goal page.
    var holdsFirstRun: Bool { isFirstRun && (phase != .ready || holdsForDirectionGoal) && !env.isDemo && env.auth.isSignedIn }

    /// The sync gate still waiting, deferred or not: Today's "Action needed" line.
    var pendingGate: Step? {
        guard !env.isDemo, env.auth.isSignedIn else { return nil }
        return Self.missing(facts(reviewsSavedAboutYou: false)).first { $0.isGate }
    }

    /// Full screen, before the tabs (first run only).
    var flowStep: Step? {
        guard phase == .ready, isFirstRun, !env.isDemo, env.auth.isSignedIn else { return nil }
        let next = missing.first { !deferred.contains($0) && mayRoute(FirstRunStep($0)) }
        // A newly due gate can interrupt a revisit. The gate Back left still has its turn on return.
        if let next, next.isGate, FirstRunStep(next) != firstRunReturnPath.first { return next }
        if let returningTo = firstRunReturnScreen { return returningTo.flowStep }
        if pastDirectionHealth { return nil }
        return next
    }

    private var pastDirectionHealth: Bool {
        guard env.flags.designDirectionLatched, ownsCurrentAccount, isFirstRun, directionPrerequisitesAnswered else { return false }
        switch directionResume {
        case .reading, .connected, .notifications, .allSet, .intro: return true
        default: return false
        }
    }

    private var firstRunReturnScreen: FirstRunStep? {
        guard let step = firstRunReturnPath.last else { return nil }
        if firstRunReturnPath.count > 1 || returnsToDirectionMilestone { return step }
        if let flow = step.flowStep, deferred.contains(flow) { return nil }
        return isDue(step) ? step : nil
    }

    var aboutYouBaseline: AboutYouBaseline? {
        guard firstRunReturnScreen == .aboutYou else { return nil }
        return AboutYouBaseline(birthYear: user?.birthYear, sex: bodySettings.sex, weightSource: bodySettings.weightSource)
    }

    var directionAboutYouBaseline: AboutYouBaseline {
        AboutYouBaseline(birthYear: user?.birthYear, sex: bodySettings.sex, weightKg: bodySettings.weightKg,
                         weightSource: bodySettings.weightSource)
    }

    func aboutYouMaxHeartRate(for year: Int) -> Int {
        if let user, user.maxHrSource == .manual || (user.birthYear == year && user.maxHrSource == .estimated) {
            return user.maxHr
        }
        // The platform's Tanaka estimate for a draft year (GET and PATCH /v1/me).
        let age = Calendar(identifier: .gregorian).component(.year, from: env.clock.now()) - year
        return Int((208 - 0.7 * Double(age)).rounded())
    }

    private var lastEditableDirectionStep: FirstRunStep? {
        if firstRunShown.contains(.wear), env.flags.isOn(.devicesSetup) { return .wear }
        return firstRunShown.contains(.aboutYou) ? .aboutYou : nil
    }

    private func firstRunBackTarget(from step: FirstRunStep) -> FirstRunStep? {
        guard firstRunScreen == step, firstRunPlan != nil else { return nil }
        let shown = firstRunShown.contains(step) ? firstRunShown : firstRunShown + [step]
        if env.flags.designDirectionLatched, step == .health || step == .notifications {
            return lastEditableDirectionStep
        }
        return FirstRunPlan.backTarget(shown: shown, from: step)
    }

    func firstRunBackAction(from step: FirstRunStep) -> (() -> Void)? {
        if env.flags.designDirectionLatched, firstRunScreen == step, directionMilestone == nil, pendingGate == nil {
            if step == .aboutYou, user?.servesBodyFields == true {
                return guardedFirstRunBack { coordinator in
                    guard coordinator.firstRunScreen == .aboutYou, coordinator.pendingGate == nil else { return }
                    coordinator.revisitsDirectionGoal = true
                }
            }
            if step == .notifications, directionResume == .notifications(reviewed: true) {
                return guardedFirstRunBack { coordinator in
                    guard coordinator.firstRunScreen == .notifications, coordinator.pendingGate == nil else { return }
                    coordinator.revisitsDirectionConnection = true
                }
            }
        }
        guard firstRunBackTarget(from: step) != nil else { return nil }
        return guardedFirstRunBack { $0.goBackInFirstRun(from: step) }
    }

    private func guardedFirstRunBack(_ action: @escaping (OnboardingCoordinator) -> Void) -> () -> Void {
        let started = flight
        return { [weak self] in
            guard let self, self.flight == started, self.ownsCurrentAccount, !self.isWorking else { return }
            action(self)
        }
    }

    private func goBackInFirstRun(from step: FirstRunStep) {
        guard !isWorking, let previous = firstRunBackTarget(from: step) else { return }
        recordFirstRunStep(step)
        clearError()
        if firstRunReturnPath.last != step { firstRunReturnPath = [step] }
        firstRunReturnPath.append(previous)
    }

    /// The counted screen on show and not answered yet: the last one shown, while it is still pending (due, and not put
    /// off). A step that becomes due after it waits behind it (`mayRoute`).
    private var activeFirstRunScreen: FirstRunStep? {
        guard isFirstRun else { return nil }
        if let returningTo = firstRunReturnScreen { return returningTo }
        guard let last = firstRunShown.last else { return nil }
        if let step = last.flowStep { return missing.contains(step) && !deferred.contains(step) ? last : nil }
        if env.flags.designDirectionLatched, !directionPrerequisitesAnswered, last == .health || last == .notifications { return nil }
        return isDue(last) ? last : nil
    }

    /// Whether `step` may take the screen now: no other counted screen is on show unanswered, or `step` is a gate the
    /// platform enforces. A step that becomes due late (a `devices.setup` turned on while Apple Health's intro shows) is
    /// queued behind the active screen, in the plan's order: routing and the count agree, and no number goes back (Codex
    /// r3 on #182).
    private func mayRoute(_ step: FirstRunStep) -> Bool {
        guard let active = activeFirstRunScreen, active != step else { return true }
        return step.flowStep?.isGate == true
    }

    func progress(for step: FirstRunStep) -> FirstRunProgress? {
        firstRunPlan?.progress(at: step)
    }

    /// The run's count, from the screens already shown and the routing's own `isDue`: nil outside a first run, in demo
    /// data, and without /me (a cached or timed-out check cannot tell whether About you and Wear are due).
    var firstRunPlan: FirstRunPlan? {
        guard phase == .ready, isFirstRun, !env.isDemo, env.auth.isSignedIn, facts.userKnown else { return nil }
        return FirstRunPlan.make(shown: firstRunShown, due: isDue)
    }

    /// One predicate per counted step: whether this account still gets the screen, not whether it's its turn.
    /// A new step is one case here and one line in `firstRunScreen`.
    func isDue(_ step: FirstRunStep) -> Bool {
        switch step {
        case .invite, .consent, .aboutYou, .wear: return step.flowStep.map(missing.contains) ?? false
        case .analytics:
            // A failed first read can reach the tabs before we know whether consent owns this decision.
            return (!env.flags.designDirectionLatched || user != nil) && env.analytics.showsPrompt
        case .crashReports: return env.crashReporting.showsPrompt
        case .health:
            if pastDirectionHealth || (env.flags.designDirectionLatched && choseNoDirectionWearable) { return false }
            return HealthBootstrap.needsIntro(in: env)
        // The routing's own predicate (`showsNotificationsStep`): the primer is still to be shown on this phone.
        case .notifications: return push?.showsPrimer == true && (!env.flags.designDirectionLatched || env.flags.newest(.pushEnabled))
        case .trackerSetup: return trackerSetupDue
        }
    }

    private var choseNoDirectionWearable: Bool {
        ownsCurrentAccount && wearAsked && devices.directionTrackerIDs == [TrackerSelectionStore.iPhone]
    }

    /// The counted screen RootView shows now, in its order; nil on the splash, the tabs, a sheet and outside a first run.
    var firstRunScreen: FirstRunStep? {
        guard phase == .ready, isFirstRun, !env.isDemo, env.auth.isSignedIn, !holdsForDirectionGoal else { return nil }
        if let flowStep { return FirstRunStep(flowStep) }
        if let returningTo = firstRunReturnScreen { return returningTo }
        if showsAnalyticsStep { return .analytics }
        if showsCrashReportsStep { return .crashReports }
        if isDue(.health) { return .health }
        if showsNotificationsStep { return .notifications }
        if showsTrackerSetup { return .trackerSetup }
        return nil
    }

    /// RootView changed screens. Keep each step's slot and count every gate presentation.
    func firstRunScreenShown(_ step: FirstRunStep?) {
        if firstRunReturnPath.count == 1, firstRunReturnScreen == nil { firstRunReturnPath = [] }
        guard let step, isFirstRun, !env.isDemo else { return }
        // This can be the first screen after Wear, even when iOS already answered Health on this phone.
        if step == .notifications, env.flags.designDirectionLatched, ownsCurrentAccount, directionMilestone == nil,
           firstRunScreen == .notifications, directionResume == nil {
            resumeDirection(at: .notifications(reviewed: false))
        }
        let isFirstPresentation = recordFirstRunStep(step)
        guard isFirstPresentation || step.flowStep?.isGate == true,
              let name = OnboardingStepName(firstRunStep: step) else { return }
        env.analytics.track(.onboardingStep(name))
    }

    @discardableResult
    private func recordFirstRunStep(_ step: FirstRunStep) -> Bool {
        guard isFirstRun, !env.isDemo, !firstRunShown.contains(step) else { return false }
        firstRunShown.append(step)
        return true
    }

    /// The usage analytics question, full screen, on the first run only (decision B, analytics-sdk plan.md): after the
    /// steps above (`flowStep` nil), while `Analytics.showsPrompt` (not answered, a sink that can send, the flag on, a
    /// valid destination). RootView puts it before Apple Health. Not tied to `Settings.healthIntroDone`: that is per
    /// install and turns true by itself when iOS already asked (another account's first run on this phone), which would
    /// skip the question for an account that never saw it. Its own step, never part of the consent; an answer either way
    /// ends it. An account past its first run is asked once over the tabs instead (`showsAnalyticsAsk`). Observable
    /// through what it reads.
    var showsAnalyticsStep: Bool {
        !pastDirectionHealth && phase == .ready && isFirstRun && flowStep == nil && !env.isDemo && env.auth.isSignedIn && isDue(.analytics)
            && mayRoute(.analytics)
    }

    var showsCrashReportsStep: Bool {
        !pastDirectionHealth && phase == .ready && isFirstRun && flowStep == nil && !showsAnalyticsStep && isDue(.crashReports)
            && mayRoute(.crashReports)
    }

    var showsNotificationsStep: Bool {
        phase == .ready && isFirstRun && flowStep == nil && !showsAnalyticsStep && !showsCrashReportsStep
            && !isDue(.health) && isDue(.notifications) && mayRoute(.notifications)
    }

    /// Over the tabs: a gate that appeared after the first run.
    var sheetStep: Step? {
        get {
            guard phase == .ready, !isFirstRun, accountHint == nil else { return nil }
            return missing.first { $0.isGate && !deferred.contains($0) }
        }
        set {
            // Swiped away: "not now" for this session (the invite gate can't be, see `canDefer`).
            if newValue == nil, let shown = sheetStep, canDefer(shown) { deferred.insert(shown) }
        }
    }

    /// The usage analytics question for an account past its first run that never answered it (accounts onboarded before
    /// `analytics.enabled` went on; owner decision 2026-12-02): once, as a sheet over the tabs, after the account hint and
    /// any gate sheet (`sheetStep`) have had their turn. RootView also holds it while another sheet or cover is up.
    var showsAnalyticsAsk: Bool {
        phase == .ready && !isFirstRun && !env.isDemo && env.auth.isSignedIn && !env.auth.isLeaving
            && accountHint == nil && sheetStep == nil && isDue(.analytics)
    }

    func answerAnalytics(_ share: Bool, for account: AccountBinding, replacingAnswer: Bool = false) {
        guard account.isCurrent(in: env), !account.demo, !env.auth.isLeaving else { return }
        if let existing = env.analytics.optIn {
            let choice: Analytics.OptIn = share ? .optedIn : .optedOut
            guard replacingAnswer, existing != choice else { return }
        }
        env.analytics.setOptIn(share)
    }

    func answerCrashReports(_ answer: CrashReporting.OptIn, for account: AccountBinding) {
        guard account.isCurrent(in: env), !account.demo, !env.auth.isLeaving else { return }
        env.crashReporting.setAnswer(answer)
    }

    /// What `path`'s next `write` waits for: `gate(facts, path, write)` (ADR 0008). Observable: a new answer, a
    /// refusal or its end re-renders whoever read it.
    func uploadGate(for path: UploadPath, write: UploadWrite = .data) -> UploadGate? {
        // A background upload can check consent before the launch design has resolved.
        Self.gate(facts(reviewsSavedAboutYou: false), path: path, write: write)
    }

    // MARK: the policy

    /// The latest policy heard of (`ConsentState`), whatever its age: what the consent step shows and agrees to. Where
    /// the record keeps nothing (demo data, a store not readable before the first unlock), the version consent's own
    /// read brought.
    var policyVersion: String? { consent.latestPolicyVersion ?? readPolicyVersion }

    /// The version `loadPolicyIfMissing()` read, for when the record couldn't keep it.
    private var readPolicyVersion: String?

    /// Consent's read of the policy version when none is known yet (`loadPolicyIfMissing()`).
    enum PolicyRead: Equatable { case idle, loading, failed }

    private(set) var policyRead: PolicyRead = .idle

    /// Agree has a version to record: the one on screen (while it runs, the pill shows busy).
    var canAgree: Bool { policyVersion != nil }

    func canAgree(healthConsent: Bool, showsCrashReportsPrompt: Bool) -> Bool {
        canAgree && healthConsent && (!showsCrashReportsPrompt || env.crashReporting.answer != nil)
    }

    /// The consent step opened with no policy version: one `GET /v1/config` (joined with any read in flight), so the
    /// version agreed to is always one the screen showed. A failure leaves Agree off and the step offers Try again.
    func loadPolicyIfMissing() async {
        guard policyVersion == nil, policyRead != .loading else { return }
        policyRead = .loading
        do {
            remember(try await consent.fetchConfig(userInitiated: true))
            policyRead = policyVersion == nil ? .failed : .idle
        } catch where error.isCancellation {
            policyRead = .idle
        } catch {
            policyRead = .failed
        }
    }

    /// Where the policy is published; the in-app Safari sheet opens it.
    var policyPage: LegalPage {
        consent.policyURL.flatMap(URL.init(string:)).flatMap(LegalPage.init(url:)) ?? .privacy
    }

    /// A consent to an older policy: the consent step says what changed.
    var earlierConsent: Consent? {
        guard let consent = user?.consent, let policyVersion, consent.policyVersion != policyVersion else { return nil }
        return consent
    }

    var showsCrashReportsOnReconsent: Bool {
        guard earlierConsent != nil, let policyVersion,
              CrashReportingPolicy.namingPolicyVersions.contains(policyVersion) else { return false }
        return env.crashReporting.showsPrompt
    }

    /// The gate is only a warning (the platform serves the account), or it's consent,
    /// which the user may decline for now (nothing syncs meanwhile).
    func canDefer(_ step: Step) -> Bool {
        switch step {
        case .invite: return !apiStatus.inviteBlocked
        case .consent, .aboutYou, .wear: return true
        }
    }

    func later(_ step: Step) {
        guard canDefer(step) else { return }
        clearError()
        switch step {
        case .aboutYou:
            finishAboutYou(result: .skipped)
        // Skip saves nothing: the step is answered for this account, and Profile can choose later.
        case .wear:
            finishWear(result: .skipped)
        case .invite, .consent:
            recordFirstRunStep(FirstRunStep(step))
            deferred.insert(step)
            trackFirstRunResult(OnboardingStepName(step), .skipped)
        }
    }

    private var canBackFromConsent: Bool { ownsCurrentAccount && flowStep == .consent && !isWorking }

    func backFromConsent(for owner: AccountBinding, returnToAccount: @escaping @MainActor () -> Void) async {
        guard owner.isCurrent(in: env), canBackFromConsent else { return }
        await requestAccountSwitch(.consent, returnToAccount: returnToAccount)
    }

    /// "About you" is answered (or skipped) for good on this phone; Profile can change it later.
    func finishAboutYou(result: OnboardingStepResult = .continued) {
        if !env.flags.designDirectionLatched || directionResume == .setup { resumeDirection(at: nil) }
        let answersNow = !aboutYouDone
        directionAboutYouDraft = nil
        recordFirstRunStep(.aboutYou)
        clearError()
        if aboutYouSaved { showsBodyDetailsNotice = false }
        aboutYouSaved = false
        if answersNow {
            aboutYouDone = true
            defaults.set(true, forKey: key("aboutYouDone"))
            trackFirstRunResult(.aboutYou, result)
        }
        finishFirstRunRevisit(.aboutYou)
    }

    func beginDirectionHealth(owner: AccountBinding) {
        guard owner.isCurrent(in: env), ownsCurrentAccount, env.flags.designDirectionLatched, isFirstRun,
              !env.isDemo, !choseNoDirectionWearable, directionResume == nil, firstRunScreen == .health else { return }
        resumeDirection(at: .awaitingHealth)
    }

    func abandonDirectionHealth(owner: AccountBinding) {
        guard owner.isCurrent(in: env), directionResume == .awaitingHealth else { return }
        resumeDirection(at: nil, keepingWear: true)
    }

    /// Apple Health's intro answered (Continue or Not now), from its view model: on a first run the screen keeps its
    /// slot and the answer is a step result. An account past its first run sees the intro again after a sign-out (the
    /// install's flags go, iOS never asked): its answer is neither (Codex r1, finding 4).
    func healthIntroAnswered(_ result: OnboardingStepResult) {
        recordFirstRunStep(.health)
        trackFirstRunResult(.health, result)
        guard env.flags.designDirectionLatched, isFirstRun, ownsCurrentAccount, !env.isDemo,
              directionResume == nil || directionResume == .awaitingHealth, !choseNoDirectionWearable else { return }
        finishFirstRunRevisit(.health)
        if result == .continued {
            resumeDirection(at: .reading(expires: env.clock.now().addingTimeInterval(20)))
            observeDirectionReading(owner: AccountBinding(env))
        } else {
            resumeDirection(at: .notifications(reviewed: false))
        }
    }

    /// `onboarding_step_result` counts the first run only: a gate shown again later as a sheet (a new policy, a warning
    /// invite) isn't part of the new-account funnel (review round 1).
    private func trackFirstRunResult(_ step: OnboardingStepName, _ result: OnboardingStepResult) {
        guard isFirstRun, !env.isDemo, env.analytics.optIn == .optedIn else { return }
        env.analytics.track(.onboardingStepResult(step, result))
    }

    /// Shows a gate again that was put off ("Action needed" on Today, Profile → Privacy).
    func show(_ step: Step) {
        deferred.remove(step)
    }

    /// Presents consent for the coach without changing the facts used by upload gates.
    func offerConsent() {
        guard env.auth.isSignedIn, !env.auth.isLeaving, !env.isDemo, !withdrawalHolds, !consent.withdrawalInFlight else { return }
        consentOffered = true
        show(.consent)
    }

    private func resetConsentOffer() {
        consentOffered = false
        consentOfferGeneration += 1
    }

    // MARK: account hint

    /// "This is a new RYFT account": once per account, before anything else.
    var accountHint: AccountHint? {
        guard phase == .ready, !hintSeen else { return nil }
        return user?.accountHint
    }

    func keepThisAccount() {
        hintSeen = true
        defaults.set(true, forKey: key("hintSeen"))
    }

    /// "Use the other account": signs out, so the person can sign in the way they did before (after the warning, when
    /// this account couldn't sign in again).
    func useOtherAccount() async {
        await requestAccountSwitch(.hint)
    }

    // MARK: another account (RFT-195)

    /// Onboarding's own sign-outs from the invite gate, account hint and Direction consent screen.
    enum AccountSwitch: Hashable { case invite, hint, consent }

    /// The sign-out waits for an answer: this account has no sign-in this build offers (`AuthService.signInMethodMissing`).
    /// The view it came from shows the warning (add Apple or Google, or use another account anyway); nil once answered.
    var switchWarning: AccountSwitch?
    /// From the tap until the account's sign-in methods are known: that button is busy.
    var checkingSwitch: AccountSwitch? { switchCheck?.origin }
    private var switchCheck: (id: UUID, origin: AccountSwitch)?

    /// Onboarding's sign-out tap. In a build without email sign-in, an account that couldn't sign in again gets the warning
    /// first and keeps its session; every other account signs out at once, as before. Profile's Log out asks the same.
    func requestAccountSwitch(_ origin: AccountSwitch, returnToAccount: (@MainActor () -> Void)? = nil) async {
        guard checkingSwitch == nil else { return }
        let owner = AccountBinding(env)
        let id = UUID()
        switchCheck = (id, origin)
        let needsMethod = await env.auth.signOutNeedsSignInMethod(directionEntry: env.flags.designDirectionLatched)
        guard switchCheck?.id == id else { return }
        switchCheck = nil
        guard owner.isCurrent(in: env) else { return }
        guard env.auth.isSignedIn, !env.auth.isLeaving else { return }
        guard origin != .consent || canBackFromConsent else { return }
        if needsMethod {
            switchWarning = origin
        } else {
            await confirmAccountSwitch(origin, returnToAccount: returnToAccount)
        }
    }

    /// Signs out: at once, or after the warning's "Use another account anyway". The hint is answered then, not before, so
    /// a cancelled warning leaves it up.
    func confirmAccountSwitch(_ origin: AccountSwitch, returnToAccount: (@MainActor () -> Void)? = nil) async {
        guard origin != .consent || canBackFromConsent else { return }
        switchWarning = nil
        if origin == .hint { keepThisAccount() }
        await env.auth.signOut()
        if !env.auth.isSignedIn { returnToAccount?() }
    }

    // MARK: checking

    /// Asks the platform what's missing: at launch (restored session) and after every
    /// sign-in, when a gate is reported, and after each step. `changedSince`: the account's answer must have been
    /// asked for after then (a withdrawal's re-check), never one already in flight. While this phone's agreement waits
    /// for RYFT's word (its re-read failed), or a withdrawal had no answer (S-2), every check asks: never answered from
    /// the last one, and `/v1/me` asked for after the agreement or the withdrawal. `userInitiated` (Profile's Check with
    /// RYFT): its reads don't wait out a `Retry-After`.
    func check(force: Bool = false, changedSince: Date? = nil, userInitiated: Bool = false) async {
        _ = await runCheck(force: force, changedSince: changedSince, userInitiated: userInitiated)
    }

    /// `check`, with the `/v1/me` read's failure when one came back (Check with RYFT's words and Details, code review round
    /// 3, S). Nil: it answered, nothing was asked, or no answer came within `checkTimeout`.
    private func runCheck(force: Bool = false, changedSince: Date? = nil, userInitiated: Bool = false) async -> (any Error)? {
        _ = await env.flags.designDirectionAtLaunch()
        guard !Task.isCancelled else { return nil }
        guard !env.isDemo, env.auth.isSignedIn else {
            phase = .ready
            return nil
        }
        let account = env.auth.accountID
        if account != self.account { switchAccount(account) }
        let binding = AccountBinding(env)
        if phase == .idle, directionResume == nil { restoreDirectionCheckpoint() }
        defer {
            if !Task.isCancelled, binding.isCurrent(in: env), reconcileHealthRequest, directionResume == .awaitingHealth,
               env.settings.healthIntroDone, !env.settings.healthIntroDeclined, directionPrerequisitesAnswered {
                reconcileHealthRequest = false
                healthIntroAnswered(.continued)
            }
            observeDirectionReading(owner: binding)
        }
        // A choice from the preview that no consent step can claim is proposed or dropped once /me is known (design.md §B).
        defer { if binding.isCurrent(in: env) { settleUnclaimedDirectionPreview() } }
        let unsettled = consent.pendingAgreement
        // A withdrawal without an answer the same way: every check asks, `/v1/me` asked for after it (security review
        // round 3, S-2).
        let unresolved = [consent.withdrawalUnresolvedSince, consent.analyticsWithdrawalHoldSince].compactMap { $0 }.max()
        if !force, phase == .ready, let lastCheck, unsettled == nil, unresolved == nil, !reconcileHealthRequest,
           env.clock.now().timeIntervalSince(lastCheck) < Self.recheckInterval { return nil }
        // An active sheet belongs to its callback. Only a restored request is reconciled here.
        let interrupted = reconcileHealthRequest && directionResume == .awaitingHealth
        // iOS remembers a request for the entire installation. A new account must
        // still decide whether to connect, even when iOS won't show a sheet again.
        let mayRestore = !env.flags.designDirectionLatched || (pastDirectionHealth && !choseNoDirectionWearable)
        let needsProbe = mayRestore && HealthBootstrap.needsIntro(in: env) && directionResume != .awaitingHealth
        if interrupted || needsProbe {
            let access = await env.health.accessStatus()
            guard binding.isCurrent(in: env), !Task.isCancelled else { return nil }
            if access == .asked, !env.settings.healthIntroDeclined {
                env.settings.healthIntroDone = true
            } else if interrupted, reconcileHealthRequest {
                reconcileHealthRequest = false
                abandonDirectionHealth(owner: binding)
            }
        }
        // iOS's notification status, once per account's first run and before the run is ready: the notification step's
        // `isDue` needs it, the count with it. Not on every check (`firstRunPlan` is computed now, so "no plan yet" would
        // read again whenever /me isn't known).
        if isFirstRun, !pushStatusRead, let push {
            await push.readAuthorizationStatus()
            guard binding.isCurrent(in: env), !Task.isCancelled else { return nil }
            pushStatusRead = true
        }
        // Offline: the cached account decides; the next start (or a gate) asks again.
        guard env.connectivity.isOnline else {
            phase = .ready
            return nil
        }
        if phase != .ready { phase = .checking }
        let since = changedSince ?? [unsettled?.at, unresolved].compactMap { $0 }.max()
        let answer = await fetchWithTimeout(changedSince: since, userInitiated: userInitiated)
        // Signed out or another account meanwhile: that answer isn't theirs.
        guard binding.isCurrent(in: env) else { return nil }
        // Written through inside its read (and the time zone's PATCH): the gates below decide from it in this step
        // (ADR 0008, 0018). The Repository's, not the answer: one asked for before this phone changed the user (a
        // withdrawal) was dropped there, and its consent mustn't clear a gate here either.
        let user = answer.user == nil ? nil : state.repository.user()
        // The config was recorded inside its read (`ConsentState.fetchConfig`).
        if let status = answer.status { acceptStatus(status, askedAt: answer.statusAskedAt, resolvesInvite: true) }
        // A newer sync poll may have stored a refusal while this check waited for its other answers.
        let refusesConsent = state.syncStatus?.gate == .consentRequired
            && (state.syncStatusAskedAt.map(consent.statusSpeaksForConsent(askedAt:)) ?? true)
        if let user, !refusesConsent,
           let version = answer.config?.privacyPolicyVersion, user.consent?.policyVersion == version {
            if !env.flags.designDirectionLatched {
                consent.cleared(.consentRequired)
            } else if let grant = state.repository.confirmedConsentRecord(), grant.consent?.policyVersion == version,
                      consent.canResolveConsent(askedAt: grant.askedAt) {
                // A confirmed grant clears both the live gate and its stored refusal even while status is cached.
                apiStatus.resolved(.consentRequired)
            }
        }
        if let user, user.betaAccess, state.syncStatus?.gate != .inviteRequired {
            consent.cleared(.inviteRequired)
        }
        lastCheck = env.clock.now()
        phase = .ready
        return answer.meFailure
    }

    private struct Answer: Sendable {
        var user: User?
        var config: RemoteConfig?
        var status: SyncStatus?
        /// When the status's flight was asked for (a joined flight's start).
        var statusAskedAt: Date?
        /// The `/v1/me` read's failure, when one came back (a `429`, a `503`, a `500`): Check with RYFT's words and
        /// Details (code review round 3, S). Nil when it answered, or nothing came back within `checkTimeout`.
        var meFailure: (any Error)?
    }

    /// A read's value, or the failure that came back instead (a cancellation is neither).
    private nonisolated static func outcome<Value: Sendable>(
        _ read: () async throws -> Value?) async -> (value: Value?, failure: (any Error)?) {
        do {
            return (try await read(), nil)
        } catch {
            return (nil, error.isCancellation ? nil : error)
        }
    }

    /// The three reads at once, through the read pipeline (joined with the launch's own reads of
    /// the same resources). Failures leave a part unknown (the cache decides); the first run gives
    /// up waiting after `checkTimeout`.
    private func fetchWithTimeout(changedSince: Date?, userInitiated: Bool) async -> Answer {
        let api = api, clock = env.clock, reads = env.reads, state = state, consent = consent
        let tz = TimeZone.current.identifier
        let meMode: ReadMode = changedSince.map { .changed(since: $0) } ?? .latest
        return await withTaskGroup(of: Answer?.self) { group in
            group.addTask {
                // The user is stored inside the read, so it lands even when the timeout wins.
                async let me = Self.outcome {
                    try await reads.run(ReadKey(.me), mode: meMode, userInitiated: userInitiated,
                                        storeAsked: { (user: User, asked: Date) in
                        await state.repository.acceptFetchedUser(user, askedAt: asked)
                    }) {
                        try await api.me()
                    }
                }
                // The one door for the config: recorded inside the read, so it lands even when the timeout wins.
                async let config = try? consent.fetchConfig(userInitiated: userInitiated)
                // The same mode: after a withdrawal, a status asked for before it would say no gate. With when its flight
                // was asked for, without taking over its store (the sync's poll may have started it): R2 decides by it.
                async let status = try? Self.readSyncStatus(via: reads, api: api, mode: meMode, userInitiated: userInitiated)
                let read = await me
                var user = read.value
                // New users start in Europe/Berlin, which defines every day boundary.
                if let u = user, u.tz != tz {
                    let change = await state.repository.userChange()
                    if let patched = try? await api.patchMe(UserPatch(tz: tz)) {
                        await state.repository.store(user: patched, asOf: change).committed()
                        user = patched
                    }
                }
                let answered = await status
                return Answer(user: user, config: await config, status: answered?.value, statusAskedAt: answered?.asked,
                              meFailure: read.failure)
            }
            group.addTask {
                try? await clock.sleep(for: Self.checkTimeout)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first ?? Answer()
        }
    }

    private static func readSyncStatus(via reads: ReadScheduler, api: PlatformAPI, mode: ReadMode,
                                       userInitiated: Bool) async throws -> (value: SyncStatus, asked: Date)? {
        try await reads.runAsked(ReadKey(.syncStatus), mode: mode, userInitiated: userInitiated) {
            try await api.syncStatus()
        }
    }

    /// Another account (or signed out): its steps are its own. Gates reported before
    /// the first check belong to the account the app launched with, so they stay.
    /// A step's request still out then is the previous account's: this one's steps aren't busy with it, and its answer
    /// touches nothing here (`perform`). One sent before the first check is the launch account's too. A withdrawal
    /// waiting for it ends unsent: never with this account's session. The invite field is the previous account's too
    /// (security review N-1): a code it typed or a link filled in, sent or not, is never the next account's to redeem.
    /// From no account (the launch's first check, a sign-in) it stays: a link opened at launch is the launch account's,
    /// and one that arrived signed out waits in `DeepLinkRouter.pending` until after this switch.
    func switchAccount(_ account: String?) {
        trailEntry = nil
        directionAboutYouDraft = nil
        // The preview's choice crosses one boundary only: from signed out into the account that signs in next (nil→B).
        let keepsPreview = self.account == nil && account != nil && previewAccount == nil && directionPreview != nil
            && previewConfirmation == env.auth.signInCancellations && !env.isDemo && env.auth.accountID == account
        // The previous account's upload hold ends when it leaves. The launch's first check keeps its account's hold.
        if let old = self.account, old != account { consent.endUploadWithdrawal(of: old) }
        if self.account != nil {
            if self.account != account { bodySettings.forgetAccount() }
            apiStatus.resetGates()
            turn += 1
            isWorking = false
            isWithdrawing = false
            inviteCode = ""
            resumeWaiting()
        }
        self.account = account
        // Bound to this session, or gone with its handoff: a sign-out, another account and a later sign-in get none of it.
        if keepsPreview {
            previewAccount = AccountBinding(env)
        } else {
            discardDirectionPreview()
        }
        answeredGoalInSetup = false
        directionGoalAnswered = account.map { defaults.bool(forKey: Self.key("goalDeferred", $0)) } ?? false
        revisitsDirectionGoal = false
        cancelReading()
        directionResume = nil
        explainedDirectionRoute = false
        reconcileHealthRequest = false
        revisitsDirectionConnection = false
        returnsToDirectionMilestone = false
        directionWearConnections.setAccount(nil)
        switchCheck = nil
        switchWarning = nil
        firstRunShown = []
        firstRunReturnPath = []
        wearDraft = nil
        pushStatusRead = false
        syncStatus = nil
        syncStatusAskedAt = nil
        agreeTimer = nil
        resetConsentOffer()
        deferred = []
        lastCheck = nil
        clearError()
        phase = .idle
        aboutYouSaved = false
        savingAboutYou = false
        readPolicyVersion = nil
        policyRead = .idle
        firstRunDone = account.map { defaults.bool(forKey: Self.key("firstRunDone", $0)) } ?? false
        bodyDetailsPromptDone = account.map { defaults.bool(forKey: Self.key("bodyDetailsPromptDone", $0)) } ?? false
        showsBodyDetailsNotice = false
        isPresentingBodyDetails = false
        aboutYouDone = account.map { defaults.bool(forKey: Self.key("aboutYouDone", $0)) } ?? false
        hintSeen = account.map { defaults.bool(forKey: Self.key("hintSeen", $0)) } ?? false
        wearAsked = account.map { defaults.bool(forKey: Self.key("wearAsked", $0)) } ?? false
        trackerSetupDone = account.map { defaults.bool(forKey: Self.key("trackerSetupDone", $0)) } ?? false
    }

    // MARK: steps

    /// `POST /v1/me/invite`. One message for every bad code, as the platform answers.
    @discardableResult
    func redeemInvite() async -> Bool {
        let code = inviteCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return false }
        return await perform { sent in
            try await self.api.redeemInvite(code: code)
            try self.answered(sent)
            self.apiStatus.resolved(.inviteRequired)
            self.inviteCode = ""
            self.trackFirstRunResult(.invite, .continued)
            await self.check(force: true)
        } message: { error in
            switch (error as? APIError)?.status {
            case 422: return String(localized: "This code doesn't work. Ask the person who invited you for a new one.")
            case 429: return String(localized: "Too many tries. Wait an hour, then try the code again.")
            default: return nil
            }
        }
    }

    /// The version a config read brought, for when the record can't keep it (demo data).
    private func remember(_ config: RemoteConfig?) {
        if let version = config?.privacyPolicyVersion { readPolicyVersion = version }
    }

    /// The policy changed between drawing the step and agreeing: the new one is on screen now.
    private struct PolicyChangedOnScreen: Error {}

    /// `POST /v1/me/consent` for the policy version on screen (`shown`: the one the step drew; nil takes the current
    /// one), then the first sync. Nothing without a version, or when `shown` isn't the current one any more; a stale
    /// version is checked first, and a newer policy is shown, not agreed to.
    ///
    /// The `204` is this phone's agreement (`ConsentState.consented`): the next step shows in that step, and `isWorking`
    /// ends with it. RYFT's own word follows outside `perform`: one `GET /v1/me` asked for at or after the `204`
    /// (`Repository.readUserBack`), stored through, settles it, and its consent opens the upload gate (ADR 0025). Only
    /// then, still for this account (`Flight`), does the first sync start. A re-read that fails leaves the next step on
    /// screen, without a word, and the gate closed; every later `check()` asks again, and so does coming back online
    /// (`reconnected()`). True once that's done, for this account.
    ///
    /// The POST fails fast, as the withdrawal does (`failingFast`): offline nothing is sent and it says so at once; a
    /// `503` or `429` is said in `APIError`'s words. Sent with no answer (`Unanswered`), RYFT is asked what it holds
    /// (`/v1/me` only): consent to this version there is the `204` that didn't come, recorded settled; otherwise
    /// `consentUnansweredMessage` (trying again is safe: a repeat keeps the first `granted_at`).
    @discardableResult
    func agree(shown: String? = nil, bodyDetailsNamed: Bool? = nil, directionFullScreen: Bool = false, maySend: @escaping @MainActor () -> Bool = { true },
               onRecorded: @MainActor () -> Void = {}) async -> Bool {
        guard let version = policyVersion, shown == nil || shown == version else { return false }
        // A step's request is out, or this version's agreement is being confirmed with the step gone (the re-read below
        // doesn't hold `isWorking`): this tap sends nothing, and the agree line counts it.
        if isWorking || (consent.unsettledAgreement == version && !missing.contains(.consent)) {
            agreeTimer?.busyTap()
            return false
        }
        let timer = startAgreeTimer(session: .failFast)
        let going = flight
        let namesBodyDetails = bodyDetailsNamed ?? (!env.flags.designDirectionLatched || bodySettings.needsBodyDetailsConsent)
        // For the failure's sentence: the step it belongs to, at the tap (`tieErrorToConsentStep(wasMissing:)`).
        let consentWasMissing = missing.contains(.consent)
        let freshDirectionGrant = directionFullScreen && env.flags.designDirectionLatched && ownsCurrentAccount
            && flowStep == .consent && directionResume == nil && user != nil && user?.consent == nil
            && consent.agreement == nil && consent.withdrawnAt == nil && !withdrawalHolds
            && !bodySettings.needsBodyDetailsConsent && !aboutYouDone && !wearAsked && !hasDirectionGoalAnswer
        var agreedAt: Date?
        // RYFT's word was heard inside `perform`: the POST had no answer, and the re-read showed the consent.
        var heardInside = false
        let ok = await perform { sent in
            if !self.consent.isPolicyFresh(at: self.env.clock.now()) {
                timer?.readsPolicy()
                // Nil: nothing was sent (offline, a Retry-After window).
                guard let fresh = try await self.consent.fetchConfig(userInitiated: true) else {
                    throw URLError(.notConnectedToInternet)
                }
                try self.answered(sent)
                guard fresh.privacyPolicyVersion == version else {
                    self.remember(fresh)
                    throw PolicyChangedOnScreen()
                }
            }
            timer?.sent()
            let sentAt = self.env.clock.now()
            do {
                try await self.failingFast {
                    try await self.env.auth.withBoundAccount(going.binding) {
                        guard self.policyVersion == version else { throw PolicyChangedOnScreen() }
                        guard maySend() else { throw CancellationError() }
                        try await self.api.consent(policyVersion: version, appVersion: AppInfo.version)
                    }
                }
                timer?.answered(204, requests: self.apiStatus.requests)
            } catch is Unanswered {
                timer?.answered(0, requests: self.apiStatus.requests)
                // A cancelled or unanswered request isn't an unsent one: RYFT may have recorded it. Asked what it holds,
                // `/v1/me` only, still inside `perform` (the failure path only): the step stays busy meanwhile.
                try self.answered(sent)
                timer?.confirming()
                let read = await self.askAgain(since: sentAt)
                try self.answered(sent)
                guard read, self.state.repository.user()?.consent?.policyVersion == version else {
                    timer?.committed(read ? "no_consent" : "none")
                    throw Unanswered()
                }
                // It arrived: the 204 that didn't come, with RYFT's word already heard.
                timer?.heard()
                heardInside = true
            } catch {
                timer?.answered(AgreeTiming.status(of: error), requests: self.apiStatus.requests)
                throw error
            }
            try self.answered(sent)
            // In force now (the platform answers 422 otherwise): an answer, good for the usual ttl, and this phone's
            // agreement. The flow moves on here; nothing is awaited after it, so `isWorking` ends in the same step.
            let at = self.env.clock.now()
            // Given on `ConsentView`, whose list names sex, weight and the Apple Health body mass (#170).
            // Heard inside: the grant that re-read showed is the one the list counts for (#170, Codex round 2).
            let grant = heardInside ? self.state.repository.user()?.consent?.grantedAt : nil
            self.consent.consented(to: version, at: at, settled: heardInside, list: namesBodyDetails ? ConsentState.bodyDetailsList : nil,
                                   grant: grant)
            self.apiStatus.resolved(.consentRequired)
            self.resetConsentOffer()
            self.deferred.remove(.consent)
            if freshDirectionGrant {
                self.resumeDirection(at: .setup)
                // A new setup: the preview's choice, if this session signed in with one, is its own (design.md §B, trigger 1).
                self.claimDirectionPreview(for: going.binding)
            } else if bodyDetailsNamed != true {
                // No fresh grant, and the goal page may be next: a choice is proposed there at most, never written.
                self.settleUnclaimedDirectionPreview()
            }
            timer?.stepRecorded()
            // Direction also records its optional analytics choice here, before the next step can appear.
            onRecorded()
            if bodyDetailsNamed != true { self.trackFirstRunResult(.consent, .continued) }
            agreedAt = at
        } message: { error in
            if error is Unanswered { return Self.consentUnansweredMessage }
            let updated = String(localized: "The privacy policy was just updated. Read the new version, then agree again.")
            if error is PolicyChangedOnScreen { return updated }
            guard (error as? APIError)?.status == 422 else { return nil }
            // The platform refused an older policy than the one in force: read and show the new one.
            Task { [weak self] in
                guard let self else { return }
                remember(try? await consent.fetchConfig(userInitiated: true))
            }
            return updated
        }
        guard ok, let agreedAt, going == flight else {
            // The path ended for this account: its line, and its sentence stays with the consent step.
            if going == flight {
                timer?.save(in: env)
                tieErrorToConsentStep(wasMissing: consentWasMissing)
            }
            return false
        }
        // RYFT's own word: `/v1/me` only, neither the config nor the status. Not again when the no-answer path heard it.
        let word: String, read: Bool
        if heardInside {
            read = true
            word = confirmation(of: version, read: true)
        } else {
            timer?.confirming()
            do {
                read = try await state.repository.readUserBack(since: agreedAt)
                word = confirmation(of: version, read: read)
            } catch {
                read = false
                word = error.isCancellation ? "dropped" : "failed \(AgreeTiming.status(of: error))"
            }
        }
        // Signed out, another account or Demo data meanwhile: nothing of this one goes on, no line and no sync.
        guard going == flight else { return false }
        timer?.committed(word)
        // The path ended for this account: its line, before the sync it starts.
        timer?.save(in: env)
        // The preview's goal for a new setup (design.md §B, trigger 2): with RYFT's word on the consent and the gate open,
        // while the setup interlude is on screen. Started before the first sync, whose run it doesn't wait for.
        if bodyDetailsNamed != true, read, !isWithdrawing, uploadGate(for: .healthKit) == nil {
            adoptDirectionPreviewIfEligible(owner: going.binding)
        }
        // Not while a withdrawal is on its way (security review N-1): RYFT's word may have come before the DELETE's
        // answer, and the withdrawal is the last word.
        if bodyDetailsNamed != true, read, !isWithdrawing, uploadGate(for: .healthKit) == nil { await startSync() }
        return true
    }

    /// The agree line's `confirmed` after the re-read: RYFT's word as stored (`ok`, `no_consent`), nothing sent (`none`), or
    /// a re-read that settled nothing (`dropped`: the store didn't take it after a withdrawal or a profile write meanwhile,
    /// the agreement went with a withdrawal, or the clock was set back since the agreement).
    private func confirmation(of version: String, read: Bool) -> String {
        guard read else { return "none" }
        guard let agreement = consent.agreement, agreement.version == version, agreement.settled else { return "dropped" }
        return state.repository.user()?.consent?.policyVersion == version ? "ok" : "no_consent"
    }

    /// Back online: an agreement RYFT hasn't confirmed yet (its re-read failed), or a withdrawal without an answer
    /// (security review round 3, S-2), is asked about again (RyftApp). Nothing else: the launch, a foreground return and a
    /// gate ask on their own.
    func reconnected() async {
        guard consent.unsettledAgreement != nil || consent.withdrawalUnresolvedSince != nil else { return }
        await check()
    }

    /// What Check with RYFT brought (`confirmAgreement()`).
    enum AgreementCheck {
        /// RYFT's word on the agreement is in, or nothing waits for it.
        case confirmed
        /// It didn't come. `failure`: the `/v1/me` read's, when one came back (a `429`, a `503`, a `500`; code review round
        /// 3, S); nil when nothing did within `checkTimeout`.
        case unconfirmed(failure: (any Error)?)
    }

    /// Profile's Check with RYFT: as coming back online asks (`reconnected()`), asked for by the person, so a `Retry-After`
    /// window doesn't hold it (code review round 2, 3).
    @discardableResult
    func confirmAgreement() async -> AgreementCheck {
        guard consent.unsettledAgreement != nil else { return .confirmed }
        let failure = await runCheck(userInitiated: true)
        return consent.unsettledAgreement == nil ? .confirmed : .unconfirmed(failure: failure)
    }

    /// A new Agree is timed from here (nothing signed out or in demo mode).
    private func startAgreeTimer(session: AgreeTiming.Session) -> AgreeTimer? {
        guard !env.isDemo, let account = env.auth.accountID else { return nil }
        let timer = AgreeTimer(env: env, account: account, session: session)
        agreeTimer = timer
        return timer
    }

    /// RootView: the onboarding step on screen changed (`flowStep ?? sheetStep`). After an Agree, the next one (or none:
    /// the sheet went) is the agree line's `shown` (`Signposts.onboarding` `step-shown`).
    func stepShown(_ step: Step?) {
        guard step != .consent, let timer = agreeTimer, timer.shown() else { return }
        // The path ended before the step showed: its line again, now with `shown`.
        if timer.isSaved { timer.save(in: env) }
    }

    struct AboutYouBaseline {
        let birthYear: Int?
        let sex: Sex?
        var weightKg: Double?
        var weightSource: WeightSource?
    }

    var directionBodyDetailsGrantVersion: String? {
        guard ownsCurrentAccount, user?.servesBodyFields == true, !withdrawalHolds, consent.coversBodyDetails(of: user) else { return nil }
        return policyVersion
    }

    var directionBodyDetailsEditingVersion: String? {
        guard ownsCurrentAccount, user?.servesBodyFields == true, !withdrawalHolds else { return nil }
        if consent.consentCurrentWithoutBodyDetails(of: user) { return policyVersion }
        return directionBodyDetailsGrantVersion
    }

    func prepareDirectionBodyDetails(shown version: String, isCurrent: @escaping @MainActor () -> Bool) async -> Bool {
        guard isCurrent(), ownsCurrentAccount, flowStep == .aboutYou, user?.servesBodyFields == true,
              version == policyVersion, !withdrawalHolds else { return false }
        // The body editor can keep values in memory if this version predates named consent.
        if directionBodyDetailsEditingVersion == version { return true }
        guard ConsentState.namesProfileBody(version) else { return false }
        if let pending = consent.pendingAgreement, pending.version == version {
            // Confirm the recorded consent before deciding whether a separate named agreement is still needed.
            _ = try? await state.repository.readUserBack(since: pending.at)
            guard isCurrent(), ownsCurrentAccount, flowStep == .aboutYou, version == policyVersion, !withdrawalHolds else { return false }
            if directionBodyDetailsGrantVersion == version { return true }
        }
        guard await agree(shown: version, bodyDetailsNamed: true, maySend: isCurrent), isCurrent() else { return false }
        return directionBodyDetailsGrantVersion == version
    }

    /// The birth year keeps its own write. Direction finishes on save and requires the policy version shown for body edits.
    @discardableResult
    func saveAboutYou(birthYear: Int?, sex: Sex? = nil, weightKg: Double? = nil, baseline: AboutYouBaseline? = nil,
                      bodyDetailsVersion: String? = nil, finishesOnSave: Bool = false) async -> Bool {
        let current = finishesOnSave ? directionAboutYouBaseline : nil
        let changedYear = birthYear == baseline?.birthYear || birthYear == current?.birthYear ? nil : birthYear
        let changedSex = sex == baseline?.sex || sex == current?.sex ? nil : sex
        let validWeight = weightKg.flatMap { BodyWeight.isValid($0) ? $0 : nil }
        let changedWeight = validWeight == baseline?.weightKg || validWeight == current?.weightKg ? nil : validWeight
        let patch = UserPatch(sex: changedSex.map { .some($0) }, weightKg: changedWeight.map { .some($0) })
        let clearsSex = sex == nil && baseline?.sex != nil && (current ?? baseline)?.sex != nil
        let clearsWeight = weightKg == nil && baseline?.weightSource == .manual && baseline?.weightKg != nil
            && (current ?? baseline)?.weightSource == .manual
        let clears = UserPatch(sex: clearsSex ? .some(nil) : nil, weightKg: clearsWeight ? .some(nil) : nil)
        let savesBodyDetails = (!finishesOnSave || bodyDetailsVersion != nil) && user?.servesBodyFields == true
        let hasClears = savesBodyDetails && clears.carriesBodyDetails
        let hasBodyDetails = savesBodyDetails && patch.carriesBodyDetails
        guard changedYear != nil || hasBodyDetails || hasClears else {
            guard baseline != nil, flowStep == .aboutYou, !isWorking else { return false }
            finishAboutYou()
            return true
        }
        var bodyDetailsSaved = true
        let saved = await perform { sent in
            self.savingAboutYou = true
            defer { if sent == self.flight { self.savingAboutYou = false } }
            if hasClears, let bodyDetailsVersion, self.policyVersion != bodyDetailsVersion {
                throw PolicyChangedOnScreen()
            }
            // Nulls can be sent while a new value would still need consent.
            if hasClears {
                bodyDetailsSaved = await self.bodySettings.saveBodyDetails(clears)
                try self.answered(sent)
                guard bodyDetailsSaved else {
                    self.errorMessage = self.bodySettings.bodyDetailsMessage ?? SettingsWriteFailure.noAnswer.saveMessage
                    self.errorDetails = self.bodySettings.bodyDetailsDetails
                    return
                }
            }
            if let changedYear {
                let change = self.state.repository.userChange()
                let patched = try await self.env.auth.withBoundAccount(sent.binding) {
                    try await self.api.patchMe(UserPatch(birthYear: changedYear))
                }
                try self.answered(sent)
                await self.state.repository.store(user: patched, asOf: change).committed()
                try self.answered(sent)
            }
            if hasBodyDetails {
                if let bodyDetailsVersion, self.policyVersion != bodyDetailsVersion {
                    throw PolicyChangedOnScreen()
                }
                bodyDetailsSaved = await self.bodySettings.saveBodyDetails(patch)
                try self.answered(sent)
                self.showsBodyDetailsNotice = true
                if finishesOnSave, !bodyDetailsSaved {
                    self.errorMessage = self.bodySettings.bodyDetailsMessage ?? SettingsWriteFailure.noAnswer.saveMessage
                    self.errorDetails = self.bodySettings.bodyDetailsDetails
                    return
                }
            }
            if changedYear != nil, !finishesOnSave {
                self.aboutYouSaved = true
            } else {
                self.finishAboutYou()
            }
        } message: { error in
            if error is PolicyChangedOnScreen {
                return String(localized: "The privacy policy was just updated. Read the new version, then agree again.")
            }
            return (error as? APIError)?.isFieldError == true
                ? String(localized: "Choose a year between 1920 and \(Self.latestBirthYear(now: self.env.clock.now())).")
                : nil
        }
        return saved && (bodyDetailsSaved || (!finishesOnSave && !hasClears))
    }

    /// Profile → Privacy: `DELETE /v1/me/consent`. Syncing stops; nothing is deleted. Never dropped for a step's request
    /// still out (an Agree's POST, an invite, About you): it waits for that one's answer and then goes, so it's the
    /// last word on the platform and on this phone, and Profile shows its failure (security review N-B). A sign-out or
    /// another account meanwhile ends it unsent: A's withdrawal never goes out with B's session. A second one while
    /// this one is on its way sends nothing (Profile's row is busy). An Agree's re-read holds no turn: the withdrawal goes at
    /// once, removes the agreement (`ConsentState.withdrew`), and the re-read's late answer is dropped (the Repository
    /// takes no `/v1/me` asked before this phone's change of the user). It fails fast (`failingFast`): Profile holds
    /// Demo data and Log out meanwhile, for seconds, not for a request's 5 minutes. `onRecorded` runs once the platform's
    /// answer is recorded on this phone, before the re-check (Profile's hold ends then, and VoiceOver hears it, security
    /// review N-3); true is returned only after the re-check. Sent with no answer (`Unanswered`), RYFT is asked what it
    /// holds: without the consent, the withdrawal arrived and is recorded as an answered one; with it, Profile says it may
    /// still have arrived (`withdrawalUnansweredMessage`), or, when that answer came in time and ended the hold, that it
    /// didn't reach RYFT and syncing continues (`withdrawalNotReachedMessage`, round 4). Without an answer, data waits until RYFT
    /// is heard from after the attempt ended (`ConsentState.withdrawalUnresolvedSince`, security review round 3, S-2); the
    /// hold is written before the `DELETE` leaves, so a kill meanwhile holds too (round 4). A `502` or `504` is no answer.
    @discardableResult
    func withdrawConsent(onRecorded: @MainActor () -> Void = {}) async -> Bool {
        guard !isWithdrawing else { return false }
        resetConsentOffer()
        isWithdrawing = true
        let started = turn
        defer { if started == turn { isWithdrawing = false } }
        return await perform(waitsForTurn: true) { sent in
            let change = self.state.repository.userChange()
            var reread = false
            // Written before the DELETE leaves, so an app killed while it's out holds every upload after a relaunch and in a
            // background launch (security review round 4). A 204 records the withdrawal and removes it (`withdrew`), a refusal
            // that left the consent as it was removes it below, and no answer moves it to when the attempt ended.
            let earlier = self.consent.withdrawalUnresolvedSince
            let earlierAnalytics = self.consent.analyticsWithdrawalHoldSince
            self.consent.withdrawalUnresolved(since: self.env.clock.now())
            // Usage analytics counts the attempt as a withdrawal until its outcome is recorded on this phone, whatever a
            // `GET /v1/me` stored meanwhile shows. Ended at each outcome below, once recorded,
            // and on every other way out (a cancellation, another account) by the `defer`.
            var requestOut = true
            self.consent.withdrawalRequestStarted()
            defer { if requestOut { self.consent.withdrawalRequestEnded() } }
            do {
                try await self.failingFast(gatewayIsNoAnswer: true) { try await self.api.revokeConsent() }
            } catch is Unanswered {
                // A cancelled or unanswered request isn't an unsent one: RYFT may have recorded it. Asked what it holds
                // (`/v1/me` only, as Agree asks), so Privacy shows that (security review round 3, A). The consent sheet
                // waits meanwhile: a withdrawal that arrived is never asked about again on its own, as below.
                try self.answered(sent)
                // RYFT may have recorded it: every data upload waits until RYFT is heard from after the attempt ended,
                // here, after a relaunch and in a background launch (security review round 3, S-2). Set before
                // `isWithdrawing` ends, so the hold never lapses in between.
                let cancelledAt = self.env.clock.now()
                self.consent.withdrawalUnresolved(since: cancelledAt)
                // Recorded: the hold above keeps analytics closed until RYFT is heard from after it.
                requestOut = false
                self.consent.withdrawalRequestEnded()
                // The consent sheet waits, and stays deferred however the re-read ends (code review round 3, 3).
                self.deferred.insert(.consent)
                // Asked for after the attempt ended: one asked earlier may be from before RYFT recorded the DELETE. Its
                // answer settles no agreement (security review round 2, S-1): RYFT may record the DELETE after it.
                let read = await self.askAgain(since: cancelledAt, settles: false)
                try self.answered(sent)
                let user = read ? self.state.repository.user() : nil
                // The consent still there, or not read: it may still arrive, and trying again makes sure (a withdrawal
                // is idempotent).
                // Either way the sheet doesn't ask on its own: not read in time, the late answer may show the withdrawal
                // arrived (code review round 2, 1); read with the consent, RYFT may record the DELETE after it (round 3,
                // 3). Today's action and Privacy's Review and agree still offer the step.
                guard let user, user.consent == nil else {
                    // RYFT answered, with the consent: that answer ended the hold, and the withdrawal isn't sent again. Said
                    // plainly (round 4, option B), but only when it stopped nothing: an agreement still unsettled, or a
                    // withdrawal the answer itself recorded (a consent to an older policy than the latest, `heard`) closes the
                    // gate, so "syncing continues" would be wrong (round 5, finding 2). A read that didn't answer, or didn't
                    // end the hold, may still be recorded.
                    if user != nil, self.consent.withdrawalUnresolvedSince == nil, self.consent.unsettledAgreement == nil,
                       self.consent.withdrawnAt == nil { throw NotReached() }
                    throw Unanswered()
                }
                // Gone: it arrived. Recorded as an answered one, with the re-read already done.
                reread = true
            } catch where !error.isCancellation {
                // RYFT answered no, or nothing left this iPhone: the consent is as it was, and this attempt's hold goes. An
                // earlier withdrawal's, still without an answer, stays. A late refusal leaves the hold for a fresh read.
                try self.answered(sent)
                self.consent.setWithdrawalHolds(upload: earlier, analytics: earlierAnalytics)
                requestOut = false
                self.consent.withdrawalRequestEnded()
                throw error
            }
            // A's withdrawal answered after a sign-out: never recorded as B's.
            try self.answered(sent)
            let revokedAt = self.env.clock.now()
            // Withdrawn now, whatever the re-check below manages: sync stops at once. Kept outside the store too, so a
            // save the store refuses, or a launch that never checks, can't open the gate again (`ConsentState`).
            self.consent.withdrew(at: revokedAt)
            self.cancelReading()
            if self.directionResume != nil || self.env.flags.designDirectionLatched && self.isFirstRun {
                self.resumeDirection(at: nil)
            }
            // Recorded (a re-read that showed the consent gone ended the flight already, at the hold).
            if requestOut {
                requestOut = false
                self.consent.withdrawalRequestEnded()
            }
            // Written through: every upload gate is closed from this step on, before the commit (ADR 0008, 0018), and a
            // `/v1/me` or `PATCH /v1/me` begun before now can't bring the consent back.
            self.state.repository.storeConsentWithdrawn(asOf: change)
            // Asked again only when the user wants to (Profile → Privacy, Today's action). Not a read already in
            // flight: it may have been answered before the withdrawal.
            self.deferred.insert(.consent)
            onRecorded()
            if !reread { await self.check(force: true, changedSince: revokedAt) }
        } message: {
            if $0 is NotReached { return Self.withdrawalNotReachedMessage }
            return $0 is Unanswered ? Self.withdrawalUnansweredMessage : nil
        }
    }

    /// A consent or a withdrawal sent, with no answer in time (`failingFast`), and RYFT, asked again, not showing it
    /// arrived (or not reached).
    private struct Unanswered: Error {}

    /// A withdrawal sent with no answer, and RYFT, asked again in time, still showing the consent: it didn't reach RYFT
    /// (`withdrawalNotReachedMessage`).
    private struct NotReached: Error {}

    /// RYFT asked what it holds after a consent or a withdrawal went out with no answer (`Unanswered`): one `GET /v1/me`
    /// asked for at or after `since` (`Repository.readUserBack`), waited for at most `checkTimeout`, as the first run
    /// waits (code review S1: on its own, the read's three attempts could keep the step busy for over a minute). True
    /// when that read answered in time. Only the wait ends: the read goes on in the read pipeline, which stores its
    /// answer inside the flight, so a late one still lands and the next check sees it. `settles`: whether that answer
    /// may settle this phone's agreement (a withdrawal's doesn't).
    private func askAgain(since: Date, settles: Bool = true) async -> Bool {
        let repository = state.repository, clock = env.clock
        return await withTaskGroup(of: Bool?.self) { group in
            group.addTask { (try? await repository.readUserBack(since: since, settles: settles)) ?? false }
            group.addTask {
                try? await clock.sleep(for: Self.checkTimeout)
                return nil
            }
            let first = await group.next()
            group.cancelAll()
            return first.flatMap { $0 } ?? false
        }
    }

    /// Under Agree and continue when `POST /v1/me/consent` went out but no answer came in time: RYFT may have it.
    nonisolated static var consentUnansweredMessage: String {
        String(localized: "RYFT didn't answer in time. Your consent may still have arrived; try again to be sure.",
               comment: "Onboarding → Consent, under Agree and continue: sent, no answer in time, and RYFT, asked again, didn't show the consent.")
    }

    /// Under Withdraw consent when `DELETE /v1/me/consent` went out, no answer came, and RYFT, asked again, still showed the
    /// consent: the withdrawal didn't reach RYFT, syncing goes on, and trying again is what stops it (security review round 4,
    /// option B; resending it on its own is the follow-up).
    nonisolated static var withdrawalNotReachedMessage: String {
        String(localized: "Your withdrawal didn't reach RYFT, so syncing continues. Try again to stop it.",
               comment: "Profile → Privacy, under Withdraw consent: the request went out with no answer, and RYFT, asked again in time, still showed the consent. The withdrawal isn't recorded, uploads go on, and the person can try again.")
    }

    /// Under Withdraw consent when `DELETE /v1/me/consent` went out but no answer came in time: RYFT may have it.
    nonisolated static var withdrawalUnansweredMessage: String {
        String(localized: "RYFT didn't answer in time. Your withdrawal may still have arrived; try again to be sure.",
               comment: "Profile → Privacy, under Withdraw consent: the request went out but no answer came in time (a timeout, the connection lost meanwhile), and RYFT still showed the consent when asked again.")
    }

    /// `send` (`POST` or `DELETE /v1/me/consent`) as a settings write sends it (`SettingsWrite`, security review S-2).
    /// Offline, nothing is sent and it fails at once ("No connection…"). Online, it is one attempt on the fail-fast
    /// session (no waiting for a network, no `429` or `503` loop; the `401` refresh and the App Attest retry stay), with
    /// an answer within `SettingsWrite.deadline` or none. Whatever may have reached RYFT without an answer
    /// (`SettingsWriteFailure.noAnswer`: no answer in time, the session's own timeout, the network gone while it was out)
    /// is `Unanswered`, never "No connection": the caller asks RYFT again. Before, both went on the default session,
    /// which waits up to 5 minutes for a network.
    ///
    /// `gatewayIsNoAnswer` (the withdrawal): a `502` or `504` is no answer either. A gateway may give up on a request
    /// the platform went on to record, so it isn't "back as it was" (security review round 4, nit 3).
    private func failingFast(gatewayIsNoAnswer: Bool = false,
                             _ send: @escaping @MainActor () async throws -> Void) async throws {
        guard env.connectivity.isOnline else { throw APIError.transport(URLError(.notConnectedToInternet)) }
        do {
            try await SettingsWrite.answer(in: env, send)
        } catch where !error.isCancellation && (SettingsWriteFailure(error) == .noAnswer
                                                || (gatewayIsNoAnswer && Self.isGatewayFailure(error))) {
            throw Unanswered()
        }
    }

    /// RYFT's gateway answered `502` or `504`: the platform behind it may have gone on with the request.
    private nonisolated static func isGatewayFailure(_ error: Error) -> Bool {
        if case .http(let status, _, _, _, _)? = error as? APIError { return status == 502 || status == 504 }
        return false
    }

    /// RYFT's minimum age (Art. 8 GDPR, Germany). The platform checks `birth_year ≤ this year − 16`.
    nonisolated static let minimumAge = 16

    /// The oldest birth year offered (the platform's lower bound).
    nonisolated static let earliestBirthYear = 1920

    /// The youngest birth year offered (`this year − minimumAge`).
    nonisolated static func latestBirthYear(now: Date) -> Int {
        Calendar(identifier: .gregorian).component(.year, from: now) - minimumAge
    }

    /// Every birth year offered in onboarding and Profile, newest first.
    nonisolated static func birthYears(now: Date) -> [Int] {
        Array(stride(from: latestBirthYear(now: now), through: earliestBirthYear, by: -1))
    }

    func clearError() {
        errorMessage = nil
        errorDetails = nil
        consentErrorWatch = nil
    }

    /// Watches the consent step while Agree's failure is on screen (`tieErrorToConsentStep(wasMissing:)`).
    @ObservationIgnored private var consentErrorWatch: ObservationWatch?

    /// Agree's failure belongs to the consent step: once `.consent` leaves `missing` (RYFT's late answer showed the
    /// consent, or it was given elsewhere), its sentence goes too, and doesn't stay on About you or Privacy (code review
    /// round 2, 2). `wasMissing`: the step was missing at the tap. Gone by the failure, it left during the flight: the
    /// sentence goes at once. A step `missing` never counted (no account known yet) keeps it: nothing left.
    private func tieErrorToConsentStep(wasMissing: Bool) {
        guard errorMessage != nil, wasMissing else { return }
        guard missing.contains(.consent) else { return clearError() }
        consentErrorWatch = ObservationWatch(read: { [weak self] in _ = self?.missing }, changed: { [weak self] in
            guard let self, !missing.contains(.consent) else { return }
            clearError()
        })
    }

    /// The banner's words for a failure the step has none of its own for (PR 6 A §A-7): not reaching the platform says
    /// so (the sentence `AuthMessage` uses); `APIError`'s own sentences stay (429, 503, …); a server's text, an answer
    /// that didn't decode and anything unknown say only that it didn't work. The details (request ID) stay behind Details.
    nonisolated static func fallbackMessage(for error: Error) -> String {
        let offline = String(localized: "No connection. Check your internet and try again.")
        let other = String(localized: "Something went wrong. Please try again.")
        if let api = error as? APIError {
            if case .transport = api { return offline }
            return hasOwnWords(api) ? api.localizedDescription : other
        }
        return error is URLError || (error as NSError).domain == NSURLErrorDomain ? offline : other
    }

    /// `APIError`'s own, vetted sentences (`APIError.errorDescription`): the rest there is the server's text, or a bare
    /// status. `app_attest_required` too: the invite and the consent aren't exempt from App Attest (API.md → App Attest →
    /// Exempt), and on an iPhone that can't verify the app trying again won't help (ADR 0023).
    private nonisolated static func hasOwnWords(_ error: APIError) -> Bool {
        switch error {
        case .notConfigured, .signedOut: return true
        case .http(401, _, _, _, _), .http(429, _, _, _, _), .http(500, _, _, _, _), .http(503, _, _, _, _): return true
        case .http(403, _, _, .inviteRequired?, _), .http(403, _, _, .consentRequired?, _), .http(403, _, _, nil, _): return true
        case .http(403, _, _, .appAttestRequired?, _): return true
        case .http, .transport: return false
        }
    }

    // MARK: private

    /// The account a step's request went out for: its binding then, and the switches since. What the step does with the
    /// answer (gates, consent, the field, its error) it does only while that's still the account here (`answered(_:)`).
    private struct Flight: Equatable {
        let binding: AccountBinding
        let turn: Int
    }

    private var flight: Flight { Flight(binding: AccountBinding(env), turn: turn) }

    /// `sent`'s answer came after a sign-out, another account or Demo data: it ends as a cancellation does, and touches
    /// nothing of the account here now.
    private func answered(_ sent: Flight) throws {
        guard sent == flight else { throw CancellationError() }
    }

    /// One step's request at a time: a second Continue or Agree while one is out sends nothing and changes nothing (the busy
    /// pill takes no tap either, but the coordinator doesn't count on its view). `waitsForTurn` (a withdrawal) waits for
    /// the one out instead, unless the account changes meanwhile. The body checks its flight after each answer; a flight
    /// that isn't this account's any more says nothing, and frees nothing `switchAccount` freed already: A's late answer
    /// never shows on B's step, nor ends B's request (review code N6).
    private func perform(waitsForTurn: Bool = false, _ body: @MainActor (Flight) async throws -> Void,
                         message: (Error) -> String?) async -> Bool {
        let sent = flight
        while waitsForTurn, isWorking, sent == flight {
            await withCheckedContinuation { waiting.append($0) }
        }
        guard !isWorking, sent == flight else { return false }
        isWorking = true
        clearError()
        defer {
            if sent.turn == turn {
                isWorking = false
                resumeWaiting()
            }
        }
        do {
            try await body(sent)
            return sent == flight
        } catch where error.isCancellation {
            return false
        } catch {
            guard sent == flight else { return false }
            errorMessage = message(error) ?? Self.fallbackMessage(for: error)
            errorDetails = error.diagnosticDetails
            env.analytics.track(.errorShown(for: error))
            return false
        }
    }

    /// The step's request ended, or the account went: each withdrawal waiting looks again (`perform`).
    private func resumeWaiting() {
        let resumed = waiting
        waiting = []
        resumed.forEach { $0.resume() }
    }

    private func key(_ name: String) -> String { Self.key(name, account ?? "signed-out") }

    private static func key(_ name: String, _ account: String) -> String { "onboarding.\(name).\(account)" }
}

extension AccountHint: Identifiable {
    var id: Date { otherLastSync }
}

// MARK: - what do you wear (devices.setup)

extension OnboardingCoordinator {
    /// The in-progress picker selection for this first run, seeded from the saved trackers.
    var wearSelection: [String] {
        get {
            if let wearDraft, wearDraft.owner.isCurrent(in: env) { return wearDraft.trackers }
            return devices.trackers
        }
        set {
            guard !env.isDemo, let account, account == env.auth.accountID else { return }
            wearDraft = (AccountBinding(env), newValue)
        }
    }

    /// Continue on "What do you wear?": the choice, saved for this account (Skip is `later(.wear)`).
    func answerWear(_ ids: [String]) {
        devices.set(ids, preservingHiddenTrackers: true)
        finishWear()
    }

    func saveDirectionWear(_ id: String, owner: AccountBinding) -> Bool {
        guard env.flags.designDirectionLatched, ownsCurrentAccount, owner.isCurrent(in: env), flowStep == .wear,
              TrackerCatalog.bundled.tracker(id) != nil else { return false }
        devices.setDirectionWear(id)
        return true
    }

    /// "Apple Health" on Wear: no device is claimed. The selection is saved empty on this phone, so nothing is filtered
    /// by a tracker (`TrackerSelectionStore.worn`), and nothing is sent. `finishDirectionWear` follows, as after a device.
    func saveDirectionWearAppleHealth(owner: AccountBinding) -> Bool {
        guard env.flags.designDirectionLatched, ownsCurrentAccount, owner.isCurrent(in: env), flowStep == .wear else { return false }
        devices.set([])
        return true
    }

    func finishDirectionWear(owner: AccountBinding) {
        guard env.flags.designDirectionLatched, ownsCurrentAccount, owner.isCurrent(in: env), flowStep == .wear else { return }
        finishWear()
        if choseNoDirectionWearable {
            stopReadingWait()
            reconcileHealthRequest = false
            revisitsDirectionConnection = false
            // Rewrite even an unchanged Notifications position: sign-out wipes the tracker store.
            switch directionResume {
            case .awaitingHealth, .reading, .connected, .notifications:
                resumeDirection(at: .notifications(reviewed: false))
            case .intro, .allSet:
                resumeDirection(at: directionResume)
            case .setup, nil:
                // Save the choice before Notifications appears, without bypassing earlier questions.
                if showsAnalyticsStep || showsCrashReportsStep {
                    resumeDirection(at: nil, keepingWear: true)
                } else {
                    resumeDirection(at: .notifications(reviewed: false))
                }
            }
        } else if directionResume == .notifications(reviewed: false), HealthBootstrap.needsIntro(in: env) {
            // Back from the no-device path, this time choosing a wearable. Health has not been answered.
            resumeDirection(at: nil, keepingWear: true)
            finishFirstRunRevisit(.notifications)
        } else {
            resumeDirection(at: directionResume, keepingWear: true)
        }
    }

    /// "What do you wear?" is answered or skipped for good on this phone; Profile → Devices & sync changes it.
    private func finishWear(result: OnboardingStepResult = .continued) {
        wearDraft = nil
        if !env.flags.designDirectionLatched || directionResume == .setup { resumeDirection(at: nil) }
        let answersNow = !wearAsked
        recordFirstRunStep(.wear)
        if answersNow {
            wearAsked = true
            defaults.set(true, forKey: key("wearAsked"))
            trackFirstRunResult(.wear, result)
        }
        finishFirstRunRevisit(.wear)
    }

    private func finishFirstRunRevisit(_ step: FirstRunStep) {
        guard firstRunReturnPath.last == step else { return }
        firstRunReturnPath.removeLast()
        if firstRunReturnPath.isEmpty { returnsToDirectionMilestone = false }
    }

    /// The chosen trackers that need setting up in an app of their own (not the Apple Watch, not the iPhone).
    var setupTrackers: [Tracker] {
        let catalog = env.trackerCatalog
        return devices.trackers.compactMap(catalog.tracker).filter(TrackerSelectionStore.needsSetup)
    }

    /// After Apple Health access, once per account (design.md §8): the cards of the trackers to set up.
    var showsTrackerSetup: Bool {
        phase == .ready && isFirstRun && !env.isDemo && env.auth.isSignedIn && isDue(.trackerSetup)
    }

    private var trackerSetupDue: Bool {
        !env.flags.designDirectionLatched && env.flags.isOn(.devicesSetup) && !trackerSetupDone && !setupTrackers.isEmpty
    }

    var canStartFirstSync: Bool {
        isFirstRun && env.auth.isSignedIn && env.connectivity.isOnline && HealthBootstrap.isEligible(in: env)
            && uploadGate(for: .healthKit) == nil
    }

    /// The setup screen's Check sync, on the chosen trackers: made once, on its tap. After "Not now" on Apple Health it
    /// reads and asks nothing and points to Today's Connect Apple Health (Codex r1, finding 2): Profile's Check sync is
    /// where an explicit Allow access lives.
    func setupCheck() -> TrackerCheckModel {
        .make(env: env, trackers: devices.trackers, keepsHealthDecline: true)
    }

    /// A deleted account's answers to "What do you wear?" and the setup screen leave this phone too.
    func forgetTrackerSteps(of account: String) {
        defaults.removeObject(forKey: Self.key("wearAsked", account))
        defaults.removeObject(forKey: Self.key("trackerSetupDone", account))
        defaults.removeObject(forKey: Self.key("goalDeferred", account))
        defaults.removeObject(forKey: Self.key("directionResume", account))
    }

    /// Done (the guides count as set up, but those put off) or "Show me again later" (all of them, for
    /// Profile → Devices & sync); then the tabs.
    func finishTrackerSetup(later: Bool) {
        recordFirstRunStep(.trackerSetup)
        for tracker in setupTrackers {
            if later {
                devices.markLater(tracker.id)
            } else if !devices.isLater(tracker.id) {
                devices.markSetUp(tracker.id)
            }
        }
        if !trackerSetupDone { trackFirstRunResult(.trackerSetup, later ? .skipped : .continued) }
        trackerSetupDone = true
        defaults.set(true, forKey: key("trackerSetupDone"))
    }
}

// MARK: - the preview before sign-in (docs/work/2026-12-23-direction-week/design.md §A, §B)

extension OnboardingCoordinator {
    /// The sign-in view's answers and stage. Only a signed-out person has a pending choice: refused once there is an
    /// account here, while one is leaving, and in Demo data.
    func updateDirectionPreview(_ choice: DirectionPreviewChoice, companion: CompanionKind? = nil) {
        guard account == nil, previewAccount == nil, !env.auth.isSignedIn, !env.auth.isLeaving, !env.isDemo else { return }
        if directionPreview == nil { confirmDirectionPreview() }
        trailCandidate = companion
        if directionPreview != choice { directionPreview = choice }
    }

    /// After cancellation Back still shows the draft. Only explicitly continuing from it arms a new handoff.
    func confirmDirectionPreview() {
        guard account == nil, !env.auth.isSignedIn, !env.auth.isLeaving, !env.isDemo else { return }
        previewConfirmation = env.auth.signInCancellations
    }

    /// "I have an account", and every way the choice ends: it goes with its account and its handoff.
    func discardDirectionPreview() {
        trailCandidate = nil
        goalHandoffDeadline?.cancel()
        goalHandoffDeadline = nil
        previewConfirmation = nil
        if directionPreview != nil { directionPreview = nil }
        if previewAccount != nil { previewAccount = nil }
        if directionGoalHandoff != nil { directionGoalHandoff = nil }
    }

    /// The goal page preselects this, with a note, and writes nothing until Continue: the preview's goal for an account
    /// whose setup isn't clearly new, or whose save failed or is taking longer than the first run waits.
    var directionGoalProposal: DirectionProfileGoal? {
        switch directionGoalHandoff {
        case .proposed(let owner)?, .writing(let owner, timedOut: true)?:
            return owner.isCurrent(in: env) && ownsCurrentAccount ? directionPreview?.goal : nil
        case .claimed?, .writing?, nil:
            return nil
        }
    }

    /// The preview's goal is being saved and the setup interlude was left: the goal page gives way to the first-run
    /// splash (`holdsFirstRun`), for `checkTimeout` at most.
    var hidesDirectionGoal: Bool {
        guard case .writing(let owner, timedOut: false)? = directionGoalHandoff else { return false }
        return owner.isCurrent(in: env) && directionResume != .setup
    }

    /// The goal page would show now but for `hidesDirectionGoal`: the splash holds, and no step after it counts as shown.
    private var holdsForDirectionGoal: Bool {
        hidesDirectionGoal && ownsCurrentAccount && flowStep?.isGate != true && directionGoalDue
    }

    private var ownsDirectionPreview: Bool {
        guard let previewAccount else { return false }
        return ownsCurrentAccount && previewAccount.account == account && previewAccount.isCurrent(in: env)
    }

    private func goalHandoffFacts(_ choice: DirectionPreviewChoice, claimed: Bool) -> DirectionGoalHandoff.Facts {
        let user = user
        let traces = user.map {
            $0.birthYear != nil || $0.sex != nil || $0.weightKg != nil || !$0.sources.isEmpty
                || $0.maxHrSource != .default || $0.sleepBaseSource != .default
        } ?? false
        let patch = choice.goal.flatMap { DirectionLiveProfile.goalPatch(for: $0, user: user) }
        return DirectionGoalHandoff.Facts(
            firstRun: isFirstRun, owns: ownsDirectionPreview, demo: env.isDemo, userKnown: user != nil,
            goalSet: user?.goal != nil || user?.goalDetail != nil, deferredLocally: directionGoalAnswered,
            hasGoal: choice.goal != nil, skipped: choice.skippedGoal, claimed: claimed,
            accountHint: user?.accountHint != nil, profileTraces: traces, patchAvailable: patch != nil,
            uploadOpen: uploadGate(for: .healthKit) == nil)
    }

    /// Trigger 1, inside Agree's fresh grant: the choice this session signed in with belongs to the new setup.
    private func claimDirectionPreview(for owner: AccountBinding) {
        guard directionPreview != nil, directionGoalHandoff == nil else { return }
        guard previewAccount == owner, ownsDirectionPreview else { return discardDirectionPreview() }
        directionGoalHandoff = .claimed(owner)
    }

    /// Triggers 2 and 3: a claimed choice is decided, once (`DirectionGoalHandoff.decide`). `final`, the interlude's
    /// Continue: the goal page is due next, so what cannot be saved now is proposed there.
    private func adoptDirectionPreviewIfEligible(owner: AccountBinding, final: Bool = false) {
        guard case .claimed(let claimed)? = directionGoalHandoff else { return }
        guard let choice = directionPreview, claimed == owner else { return discardDirectionPreview() }
        let facts = goalHandoffFacts(choice, claimed: true)
        let decision = DirectionGoalHandoff.decide(facts)
        // The illustration belongs to this new setup only. It never writes a profile or imports XP.
        if facts.claimed && facts.owns && facts.firstRun && !facts.demo && facts.userKnown &&
            !facts.accountHint && !facts.profileTraces && !facts.goalSet && !facts.deferredLocally {
            trailEntry = TrailEntry(owner: owner, companion: trailCandidate)
        }
        switch decision {
        case .wait:
            guard final else { return }
            if choice.goal != nil { directionGoalHandoff = .proposed(owner) } else { discardDirectionPreview() }
        case .discard:
            discardDirectionPreview()
        case .deferGoal:
            deferDirectionGoal()
            finishGoalHandoff()
        case .propose:
            directionGoalHandoff = .proposed(owner)
        case .adopt:
            guard let goal = choice.goal, let patch = DirectionLiveProfile.goalPatch(for: goal, user: user) else {
                return discardDirectionPreview()
            }
            beginGoalHandoffWrite(patch, owner: owner)
        }
    }

    /// A choice no fresh grant claimed (the consent was given before, or is being renewed): once the consent step is
    /// behind this account it is proposed on the goal page, or dropped. Never written without a tap.
    private func settleUnclaimedDirectionPreview() {
        guard let choice = directionPreview, phase == .ready else { return }
        switch directionGoalHandoff {
        case .claimed?, .writing?:
            return
        case .proposed?:
            // A goal that arrived another way: nothing is proposed over it.
            if hasDirectionGoalAnswer, !revisitsDirectionGoal { discardDirectionPreview() }
            return
        case nil:
            break
        }
        var facts = goalHandoffFacts(choice, claimed: false)
        if missing.contains(.consent) {
            // Its Agree may still claim the choice. Dropped already when even a claim could not use it.
            facts.claimed = true
            if DirectionGoalHandoff.decide(facts) == .discard { discardDirectionPreview() }
            return
        }
        switch DirectionGoalHandoff.decide(facts) {
        case .wait:
            return
        case .propose:
            guard let owner = previewAccount else { return discardDirectionPreview() }
            directionGoalHandoff = .proposed(owner)
        // Without a claim nothing is saved or put off for the account.
        case .discard, .deferGoal, .adopt:
            discardDirectionPreview()
        }
    }

    /// The write starts in this step, so the goal page is hidden before it could show. `saveDirectionGoal` sends it.
    private func beginGoalHandoffWrite(_ patch: UserPatch, owner: AccountBinding) {
        directionGoalHandoff = .writing(owner, timedOut: false)
        let clock = env.clock
        goalHandoffDeadline?.cancel()
        goalHandoffDeadline = Task { [weak self] in
            do { try await clock.sleep(for: Self.checkTimeout) } catch { return }
            guard !Task.isCancelled, let self, self.directionGoalHandoff == .writing(owner, timedOut: false) else { return }
            // The goal page shows now, the choice preselected and Continue busy. A late answer still ends it.
            self.directionGoalHandoff = .writing(owner, timedOut: true)
        }
        Task { [weak self] in await self?.writeGoalHandoff(patch, owner: owner) }
    }

    private func writeGoalHandoff(_ patch: UserPatch, owner: AccountBinding) async {
        // Another account, a sign-out or Demo data since the decision: `switchAccount` ended the handoff. Nothing is sent.
        guard case .writing(let writer, _)? = directionGoalHandoff, writer == owner, owner.isCurrent(in: env) else { return }
        let saved = await saveDirectionGoal(patch, owner: owner, fromPreview: true)
        // The same after the answer: it is the previous account's, and touches nothing here.
        guard case .writing(let current, _)? = directionGoalHandoff, current == owner, owner.isCurrent(in: env) else { return }
        if saved || hasDirectionGoalAnswer {
            finishGoalHandoff()
        } else {
            // Not saved (offline, a refusal, an answer not kept): the goal page shows the choice with `perform`'s sentence.
            // No retry from here, and never adopted again: Continue sends it.
            goalHandoffDeadline?.cancel()
            goalHandoffDeadline = nil
            directionGoalHandoff = .proposed(owner)
        }
    }

    /// The handoff answered the goal. Answered under the setup interlude, the interlude stays until its Continue.
    private func finishGoalHandoff() {
        if directionResume == .setup { answeredGoalInSetup = true }
        discardDirectionPreview()
    }
}
