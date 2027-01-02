import Accessibility
import Foundation
import Observation
import UIKit
import UniformTypeIdentifiers

/// Account, body settings, data and sync, export. The view keeps only which
/// dialog or sheet is open.
@MainActor
@Observable
final class ProfileViewModel {
    private let state: AppState
    private let sync: SyncService
    private let homeSync: HomeSyncModel?
    private let apiStatus: APIStatus
    private let onboarding: OnboardingCoordinator?
    /// The live workout's coordinator: what ending the demo would discard, and the discard (ADR 0019). Nil in previews
    /// and tests that don't need it.
    private let train: TrainCoordinator?
    /// Data → Sync details.
    let syncDetails: SyncDetailsModel
    /// About → Report a problem, and "Send to RYFT" from an error's Details.
    let report: ReportProblemModel
    /// Data → Devices & sync (`devices.setup`).
    let devices: DevicesViewModel

    init(state: AppState, sync: SyncService, coordinator: SyncCoordinator, onboarding: OnboardingCoordinator? = nil,
         apiStatus: APIStatus? = nil, devices selection: TrackerSelectionStore? = nil, train: TrainCoordinator? = nil,
         homeSync: HomeSyncModel? = nil) {
        self.state = state
        self.sync = sync
        self.homeSync = homeSync
        self.onboarding = onboarding
        self.train = train
        self.apiStatus = apiStatus ?? .shared
        bodySettings = onboarding?.bodySettings ?? BodySettingsEditor(state: state)
        let devices = DevicesViewModel(state: state, selection: selection ?? TrackerSelectionStore(env: state.env))
        self.devices = devices
        let details = SyncDetailsModel(state: state, sync: sync, coordinator: coordinator, apiStatus: apiStatus,
                                       onboarding: onboarding)
        syncDetails = details
        // The read pipeline's record and Sync details' state through the report's allow-list (never its
        // support text); the trackers' ids while `devices.setup` is on.
        let report = ReportProblemModel(env: state.env, apiStatus: apiStatus ?? .shared,
                                        resources: { state.resourceStates },
                                        trackers: { devices.isEnabled ? devices.selection.trackers : nil }) {
            FeedbackSync(engine: sync.engineState, backlogBytes: sync.backlogBytes, running: details.isRunning,
                         queued: details.hasQueuedRun, streams: details.streams)
        }
        self.report = report
        // Sync details' "Waiting to send": Train's outbox and the reports kept for later, read as they are.
        details.trainOutbox = train?.sync
        details.reportsWaiting = { [weak report] in report?.waiting ?? 0 }
        // A Check with RYFT that brought no word is the side's: Demo data switched either way, a sign-out or another account
        // forgets it with the other account-state forgetters (security review round 4).
        state.forgetsAccountState { [weak self] in self?.forgetConsentCheck() }
        // Include local meals even if diary access has closed. ScreenModels adds the remaining sources.
        logOutGuard.add(.activities(state.env))
        logOutGuard.add(.meals(state.env))
        if let train { logOutGuard.add(contentsOf: LogOutSource.workouts(train.sync)) }
    }

    private var env: AppEnvironment { state.env }
    private var auth: AuthService { env.auth }
    private var settings: Settings { env.settings }

    // MARK: account

    var isSignedIn: Bool { auth.isSignedIn }

    /// The platform's `User` while it is the account's. In demo mode the store holds the demo's (`MockData.user`), which
    /// never stands in for a signed-in account: its name, email, provider and zone come from the session then.
    private var accountUser: User? { env.isDemo ? nil : state.user }

    /// The account's cached RYFT Plus (nil in Demo data: the demo's person isn't the account).
    var accountPlus: Plus? { accountUser?.plus }

    /// `User.name` → email → "Apple ID".
    var accountTitle: String {
        if let name = accountUser?.name, !name.isEmpty { return name }
        return accountEmail ?? auth.identityDescription
    }

    var accountEmail: String? {
        let email = accountUser?.email ?? auth.user?.email
        return email?.isEmpty == false ? email : nil
    }

    /// Shown under the title when it isn't the title already.
    var accountSubtitle: String? {
        guard let email = accountEmail, email != accountTitle else { return nil }
        return email
    }

    // MARK: identity row (Nocturne, design.md §P5-6.1)

    /// Today's strain for the avatar's ring; nil until today is scored (the ring's track only).
    var strainToday: Double? {
        state.today?.score.strain ?? state.score(for: env.clock.now())?.strain
    }

    /// The identity row: signed in, the account's (`accountTitle`'s fallbacks: name → email → the account's description,
    /// never the demo's person); signed out, the demo's person ("Alex Doe"), else "Demo data". The initials and today's
    /// strain follow.
    var identity: ProfileIdentity {
        guard isSignedIn else {
            return ProfileIdentity.resolve(name: state.user?.name, email: state.user?.email,
                                           fallback: String(localized: "Demo data"), strain: strainToday)
        }
        return ProfileIdentity.resolve(name: accountUser?.name, email: accountEmail, fallback: auth.identityDescription,
                                       strain: strainToday)
    }

    /// The status row under the name for Today's line (`TodayViewModel.syncLine`): the word, the dot, the tap. Its ages
    /// are the data's last load (`lastUpdated`) and Apple Health's last good upload (`Settings.lastSync`).
    func status(line: SyncLine) -> ProfileStatus {
        ProfileStatus.decide(line, isDemo: demoMode, lastUpdated: state.lastUpdated, lastSync: settings.lastSync)
    }

    /// The status row's tap, as Today's line does it: true asks the page to push Sync details (the page owns its
    /// navigation); the gate's screen, the retry and signing in again start here (`statusWork`).
    func tapStatus(_ tap: ProfileStatus.Tap) -> Bool {
        switch tap {
        case .syncDetails: return true
        case .gate(let step): onboarding?.show(step)
        case .retry: statusWork = Task { await syncNow() }
        case .signIn: statusWork = Task { await state.signInAgain() }
        case .none: break
        }
        return false
    }

    /// The status tap's work in flight (tests await it).
    @ObservationIgnored private(set) var statusWork: Task<Void, Never>?

    /// The Account page shows the email whenever the signed-in account has one.
    var showsEmailRow: Bool { isSignedIn && accountEmail != nil }

    /// The platform's `User.provider`, else the session's `app_metadata.provider` (always the session's in demo mode).
    var provider: String? { accountUser?.provider ?? auth.provider }
    var canChangePassword: Bool { auth.authEntry.emailEnabled && provider == "email" }

    struct Badge: Equatable {
        let title: String
        let systemImage: String
    }

    var providerBadge: Badge? {
        switch provider {
        case "apple": return Badge(title: String(localized: "Apple"), systemImage: "apple.logo")
        case "google": return Badge(title: String(localized: "Google"), systemImage: "person.crop.circle")
        case "email": return Badge(title: String(localized: "Email"), systemImage: "envelope.fill")
        default: return nil
        }
    }

    /// The account's zone; none in demo mode (the demo's person has its own).
    var timezone: String? { accountUser?.tz }

    /// "Phone: Europe/Lisbon" when the phone is elsewhere than the account's zone.
    var timezoneDetail: String? {
        guard let tz = timezone, tz != TimeZone.current.identifier else { return nil }
        return String(localized: "Phone: \(TimeZone.current.identifier)")
    }

    var isWorking: Bool { auth.isWorking }
    var accountError: String? { auth.errorMessage }
    var accountErrorDetails: String? { auth.errorDetails }

    /// Logs out, unless a consent withdrawal is on its way (D6, security review S-1): a sign-out would end it unsent. The
    /// pill is held then too; the model doesn't count on its view ("Log out anyway" in a dialog shown before the hold).
    func logOut() async {
        guard !withdrawingConsent, !loggingOut else { return }
        let shown = logOutLoss
        guard shown.unreadable.isEmpty else { return }
        _ = await finishLogOut(discarding: shown, owner: logOutOwner)
    }

    @ObservationIgnored weak var logOutPush: PushRegistrar?

    /// Send first permits an empty snapshot only. Explicit discard permits exactly the warning
    /// the user accepted, or less. Check again after push unregister while the session is intact.
    private func finishLogOut(discarding shown: LogOutLoss, owner: AccountBinding) async
        -> (outcome: SendFirstOutcome, more: LogOutLoss?) {
        guard owner.account != nil, owner.isCurrent(in: env) else { return (.accountChanged, nil) }
        guard !withdrawingConsent, !loggingOut, !auth.isLeaving, !auth.isDeletingAccount else { return (.held, nil) }
        loggingOut = true
        defer { loggingOut = false }
        var more: LogOutLoss?
        let left = await auth.signOut(reason: .user) {
            guard owner.isCurrent(in: self.env), !self.withdrawingConsent, !self.auth.isDeletingAccount else { return false }
            let latest = self.logOutLoss
            guard !latest.exceeds(shown) else {
                more = latest
                return false
            }
            return true
        }
        if left { return (.loggedOut, nil) }
        guard owner.isCurrent(in: env) else { return (.accountChanged, nil) }
        // Unregister already ran. Restore through the normal permission and account gates.
        Task { [weak self] in
            guard let self, owner.isCurrent(in: env), !auth.isLeaving, !auth.isDeletingAccount else { return }
            await logOutPush?.refresh()
        }
        if let more { return (.unsent(more.total), more) }
        return (.held, nil)
    }

    /// From Log out until the session is gone. The sign-out first deletes the push registration while the session still
    /// works (`AuthService.beforeSignOut`, on the default session), which can take a while: meanwhile the pill is busy and
    /// a consent withdrawal can't start, because the sign-out would end it unsent (security review round 3, C).
    private(set) var loggingOut = false

    // MARK: a sign-in method before log out (RFT-195)

    /// Whether Log out has to ask about the account's sign-in methods first: only a build that offers Apple and Google and
    /// no email sign-in (`AuthEntry.social`). Every other build logs out as it always did.
    var logOutMayNeedSignInMethod: Bool { isSignedIn && auth.authEntry == .social }

    /// This build can't sign the account in again (`AuthService.signInMethodMissing`). Sign-in methods shows "before you
    /// log out" while this holds.
    var signInMethodMissing: Bool { auth.signInMethodMissing(directionEntry: state.env.flags.designDirectionLatched) }

    /// Log out's decision: Sign-in methods first (true) or the usual confirmation (`AuthService.signOutNeedsSignInMethod`).
    func logOutNeedsSignInMethod() async -> Bool { await auth.signOutNeedsSignInMethod(directionEntry: state.env.flags.designDirectionLatched) }

    /// Activities and nights on this iPhone the platform hasn't confirmed, recordings not saved: one kind of what
    /// logging out would delete (`logOutLoss` has them all). Above 0, the confirmation lists them and offers "Send first"
    /// (design.md §8.4).
    var unconfirmedActivities: Int { env.activities.unconfirmedCount(ofAccount: auth.accountID) }

    /// Every queue a log-out would empty, with "Send first" only where supported (D1).
    /// This model adds activities, meals and workouts. The app adds the rest.
    let logOutGuard = LogOutGuard()

    /// What logging the signed-in account out now would delete from this iPhone: counted fresh at every ask, for that
    /// account only, never another's and never demo data's.
    var logOutLoss: LogOutLoss { logOutGuard.loss(of: auth.accountID) }

    /// Whose log-out a confirmation asks about, taken when it opens (`logOut(discarding:confirmedFor:)`).
    var logOutOwner: AccountBinding { AccountBinding(env) }

    /// Whether "Send first" can do anything now.
    enum SendFirst: Equatable {
        case available
        /// Offline: the confirmation says so instead of offering it.
        case offline
        /// Nothing can go up now: demo data's client is in use, uploads aren't available yet, the upload gate holds
        /// (consent, the invite, or the policy in force not known yet), or nothing listed is something a queue can send
        /// (a workout in progress). The confirmation doesn't offer it.
        case unavailable
    }

    var sendFirst: SendFirst { sendFirst(for: logOutLoss) }

    /// Use the confirmation's counts, rechecking which pending operations can still be sent.
    func sendFirst(for loss: LogOutLoss) -> SendFirst {
        if env.isDemo { return .unavailable }
        // Offline is said first: it's true whatever else holds the queues.
        if !env.connectivity.isOnline { return .offline }
        return logOutGuard.canSend(anyOf: loss) ? .available : .unavailable
    }

    /// What "Send first" came to.
    enum SendFirstOutcome: Equatable {
        case loggedOut
        /// Still unconfirmed after the wait: the confirmation asks again with this many.
        case unsent(Int)
        /// Another session by the time the queue was sent (the tapping account's ended, maybe someone else's
        /// began): nobody is logged out.
        case accountChanged
        /// A consent withdrawal or a rejected send holds logout. Keep the session open.
        case held
    }

    /// "Send first", then log out once nothing is left (design.md §8.4, D1): every queue with something goes up at
    /// once, waited for 10 s at most (they go on after that). Only the account that tapped it is logged out: if its
    /// session ended meanwhile, or another account signed in, nothing more happens. Nor while a consent withdrawal is on
    /// its way, begun before or during the wait (`held`): the log-out would end it unsent.
    ///
    /// Nothing is logged out over data still here. After the wait every kind is counted again, so what the limit cut
    /// short, what a gate held, what nothing can send (a workout in progress) and what was saved during the wait all
    /// come back as `unsent`, and the confirmation asks again with them.
    func sendFirstThenLogOut() async -> SendFirstOutcome {
        // The session that tapped it: the account, no change of it in between, and Demo data as it was. The Demo data
        // switch during the wait changes what the queues count and where they send, so it ends this too.
        let owner = AccountBinding(env)
        guard !withdrawingConsent else { return .held }
        guard let account = owner.account, sendFirst == .available else { return .unsent(logOutLoss.total) }
        let failure = await logOutGuard.send(of: account, upTo: ActivityUploader.sendFirstLimit) { [env] in owner.isCurrent(in: env) }
        guard owner.isCurrent(in: env) else { return .accountChanged }
        guard !withdrawingConsent else { return .held }
        let left = logOutLoss.total
        guard left == 0 else { return .unsent(left) }
        if let failure {
            auth.errorMessage = failure
            return .held
        }
        return await finishLogOut(discarding: LogOutLoss(), owner: owner).outcome
    }

    /// "Log out" and "Log out anyway" (D1): the confirmation is a word on what it listed, for the account it listed it
    /// for, and on nothing else.
    /// - Another session by now (the asking account's ended, maybe someone else's began; the Demo data switch): nothing
    ///   happens. That account's data was never listed.
    /// - More on this iPhone than it listed (saved or queued since it opened): nobody is logged out, and what's here now
    ///   comes back for the confirmation to ask again.
    ///
    /// Nil once the log-out ran, and when it didn't and there is nothing new to ask (another session, a withdrawal on
    /// its way, a log-out already running).
    func logOut(discarding shown: LogOutLoss, confirmedFor confirmation: AccountBinding?) async -> LogOutLoss? {
        guard let confirmation, confirmation.isCurrent(in: env), !withdrawingConsent, !loggingOut else { return nil }
        let now = logOutLoss
        guard !now.exceeds(shown) else { return now }
        return await finishLogOut(discarding: shown, owner: confirmation).more
    }
    /// The confirmation belongs to the account that opened it, even if its action starts after an account switch.
    func deleteAccount(confirmedFor confirmation: AccountBinding) async {
        guard confirmation.isCurrent(in: env) else { return }
        let account = confirmation.account, changes = confirmation.changes
        let deleted = await auth.deleteAccount()
        // Deleted: this phone forgets the account's tracker steps too (what it wore went with the store).
        if let account, auth.accountID != account { onboarding?.forgetTrackerSteps(of: account) }
        if deleted, let account { PushRegistrar.forgetAnswers(for: account, in: env.defaults) }
        // Not deleted, and still that account: what the deletion held goes up again (the queue stopped for it).
        if !deleted, account != nil, auth.accountID == account, auth.accountChanges == changes {
            await env.uploader.flush()
        }
    }

    // MARK: body

    /// Baseline sleep need, maximum heart rate and birth year: one editor, shared with
    /// onboarding and the Sleep tab.
    let bodySettings: BodySettingsEditor

    // MARK: privacy (consent to health-data processing)

    /// The consent rows describe the signed-in account, and only outside Demo data. With it on, `state.user` is the demo's
    /// person, `ConsentState` reads nothing and every consent call goes to the demo's platform (`AppEnvironment.api`):
    /// the account's standing isn't known there, and Review or Withdraw would never reach it.
    var showsAccountConsent: Bool { isSignedIn && !env.isDemo }

    /// Consent to the policy in force (`GET /v1/config`), from the account's `User.consent`.
    var consentIsCurrent: Bool {
        showsAccountConsent && (state.user?.hasConsented(to: onboarding?.policyVersion) ?? false)
    }

    /// This phone agreed to the policy in force and RYFT's own word on it is still out (`ConsentState.unsettledAgreement`,
    /// ADR 0025): the consent is given (RYFT recorded it at the `204`; only this iPhone's uploads wait), whatever the
    /// account cached says (code review S2; security review round 2, N2). Not "Not given", and nothing to agree to
    /// again: Privacy asks RYFT again instead, and Withdraw is offered.
    var consentAwaitsConfirmation: Bool {
        guard showsAccountConsent, let version = onboarding?.policyVersion else { return false }
        return env.consent.unsettledAgreement == version
    }

    /// The consent row's value in `warning`: not given, or to an older policy. Given and not confirmed yet is neutral.
    var consentNeedsAttention: Bool { showsAccountConsent && !consentIsCurrent && !consentAwaitsConfirmation }

    var consentText: String {
        guard showsAccountConsent else {
            return String(localized: "Not shown",
                          comment: "Profile → Privacy → Health-data consent with Demo data on: the account's consent isn't shown.")
        }
        // Given: RYFT recorded it at the 204; the footer says what this iPhone still waits for.
        if consentAwaitsConfirmation { return String(localized: "Given") }
        guard state.user?.consent != nil else { return String(localized: "Not given") }
        return consentIsCurrent ? String(localized: "Given") : String(localized: "Policy updated")
    }

    /// "Agreed on 20 Oct 2026 · policy 2026-10-20"; with Demo data on, why the account's isn't shown and where it is; while a
    /// withdrawal is on its way, that it is and that nothing syncs meanwhile (D6; security review round 2, S-1); given here
    /// and not confirmed yet, that RYFT recorded it and this iPhone starts syncing once it hears back, offline that it
    /// asks again once back online (security review round 2, N2; code review round 2, 3).
    var consentDetail: String? {
        guard isSignedIn else { return nil }
        guard !env.isDemo else {
            return String(localized: "Demo data is on, so your account's consent isn't shown here. Turn Demo data off to see or withdraw it.",
                          comment: "Footer under Profile → Privacy with Demo data on while signed in.")
        }
        guard !withdrawingConsent else {
            return String(localized: "Withdrawing your consent. Nothing syncs while it's on its way.",
                          comment: "Profile → Privacy footer while the consent withdrawal request is on its way: every upload waits meanwhile.")
        }
        if consentAwaitsConfirmation {
            guard env.connectivity.isOnline else {
                return String(localized: "RYFT has recorded your consent. This iPhone asks RYFT again once it's back online, then starts syncing.",
                              comment: "Profile → Privacy footer, offline: consent given here, RYFT's answer to this iPhone still out.")
            }
            return String(localized: "RYFT has recorded your consent. This iPhone starts syncing once it hears back.",
                          comment: "Profile → Privacy footer: consent given here and recorded by RYFT; this iPhone waits for its answer.")
        }
        guard let c = state.user?.consent else {
            return String(localized: "RYFT doesn't sync or score your health data until you agree.")
        }
        return String(localized: "Agreed on \(Fmt.date(c.grantedAt)) · policy \(c.policyVersion)")
    }

    /// From the confirmation until the platform's answer is recorded, a wait for a step's request included. Meanwhile the
    /// Demo data switch and Log out are held (D6, security review N-2): either ends the withdrawal unsent (another platform,
    /// or no session), so they are dimmed and say why (`withdrawalHoldReason`). It ends with the answer, as soon as it is
    /// recorded (the consent gone from the account: `storeConsentWithdrawn`), not after the re-check that follows (security
    /// review N-3); or with a failure, or an account change that ended it unsent. A withdrawal starts only from a current
    /// consent, or one given here and not confirmed yet (`ProfileRows`), so either is there until it is recorded (the
    /// withdrawal removes the agreement as it records it).
    var withdrawingConsent: Bool {
        (onboarding?.isWithdrawing ?? false) && (state.user?.consent != nil || consentAwaitsConfirmation)
    }
    var consentError: String? { onboarding?.errorMessage }
    /// Status and request ID of `consentError`, behind its Details.
    var consentErrorDetails: String? { onboarding?.errorDetails }

    /// Why Demo data and Log out are dimmed while a withdrawal is on its way: the Demo data row's detail, the line under the
    /// buttons row and Log out's VoiceOver hint, the same sentence in each place.
    static var withdrawalHoldReason: String {
        String(localized: "Waiting for your consent withdrawal to finish.",
               comment: "Profile, a consent withdrawal on its way: why Demo data and Log out are dimmed (either would end it). Their detail, line, hint.")
    }

    /// The withdrawal confirmation's message. A withdrawal deletes the weekly RYFT Age rows and the heart-zone minutes of
    /// the days (D336), so it says so; Export my data first carries the RYFT Age history (`DataExport.RyftAgeHistory`).
    static var withdrawalConsequences: String {
        String(localized: "RYFT stops syncing and scoring your health data, and deletes your RYFT Age history and heart-zone minutes. Your other scores stay readable, and you can export your data first or delete your account at any time.")
    }

    /// What VoiceOver hears when the platform confirmed the withdrawal (a failure announces itself through its message).
    static var consentWithdrawnAnnouncement: String {
        String(localized: "Consent withdrawn. Syncing has stopped.",
               comment: "VoiceOver announcement when the consent withdrawal was confirmed; Profile's consent row changes at the same time.")
    }

    /// How an announcement reaches VoiceOver; tests record it instead.
    @ObservationIgnored var announce: @MainActor (String) -> Void = { AccessibilityNotification.Announcement($0).post() }

    /// `DELETE /v1/me/consent`: syncing and scoring stop; nothing is deleted. Never dropped: it waits for a step's request
    /// still out, and a failure shows under Privacy (`consentError`). Confirmed, VoiceOver is told, as the hold ends (the
    /// answer recorded, before the re-check: security review N-3); a failure or an account change that ended it unsent
    /// says nothing here.
    func withdrawConsent() async {
        // Not while Log out runs (`loggingOut`): its sign-out would end the withdrawal unsent. Nor while Check with RYFT
        // asks (code review round 2, 7): its answer, handled after the DELETE, could end the hold early. The row is
        // disabled then too.
        guard !loggingOut, !checkingConsent else { return }
        // Nor while an export runs ("Export my data first"): the DELETE would erase the RYFT Age weeks (D336) before the
        // export has fetched them or said that it couldn't (Codex review of the RFT-142 follow-up). The row is disabled.
        guard !exporting else { return }
        await onboarding?.withdrawConsent(onRecorded: { [self] in announce(Self.consentWithdrawnAnnouncement) })
    }

    /// The consent screen, again.
    func reviewConsent() { onboarding?.show(.consent) }

    /// "Check with RYFT" is on its way (its row is busy, Withdraw consent is dimmed).
    private(set) var checkingConsent = false

    /// A Check with RYFT that brought no word: the failure that came back instead, nil when nothing did.
    private struct ConsentCheckFailure {
        var error: (any Error)?
    }

    /// The last Check with RYFT brought no word (`consentCheckMessage`, `consentCheckDetails`).
    private var consentCheckFailure: ConsentCheckFailure?

    /// An account change (`accountChanged(from:)`) or the Demo data switch (an account-state forgetter, `init`): the previous side's Check
    /// with RYFT failure, its words and its request ID, never shows under the next one's agreement (security review round 4).
    func forgetConsentCheck() {
        consentCheckFailure = nil
    }

    /// Check with RYFT can ask: online, and no withdrawal on its way. Offline the row is dimmed and the footer says this
    /// iPhone asks again once it's back online (code review round 2, 3).
    var canCheckConsent: Bool { consentAwaitsConfirmation && env.connectivity.isOnline && !withdrawingConsent }

    /// Check with RYFT's VoiceOver hint while it's dimmed offline: why (UI validation round 3).
    var checkConsentHint: String? {
        guard consentAwaitsConfirmation, !env.connectivity.isOnline else { return nil }
        return String(localized: "Available when this iPhone is online.",
                      comment: "VoiceOver hint on Profile → Privacy → Check with RYFT, dimmed while offline.")
    }

    /// "Check with RYFT", for a consent given here and not confirmed yet: RYFT is asked again, as the person's own read
    /// (`OnboardingCoordinator.confirmAgreement`: `/v1/me` asked for after the agreement, not held by a `Retry-After`).
    /// Its answer decides the row: confirmed, "Given" without the line; without the consent, "Not given" and Review and
    /// agree. No word (no answer within the check's 10 s, a failure): one line says so (`consentCheckMessage`), with the
    /// failure's status and request ID behind Details (`consentCheckDetails`).
    func checkConsent() async {
        guard canCheckConsent, !checkingConsent else { return }
        checkingConsent = true
        consentCheckFailure = nil
        defer { checkingConsent = false }
        guard case .unconfirmed(let failure)? = await onboarding?.confirmAgreement() else { return }
        consentCheckFailure = ConsentCheckFailure(error: failure)
    }

    /// Under Privacy after a Check with RYFT that brought no word, while the consent still waits for it, online only (code
    /// review round 3, 4: offline the footer says when RYFT is asked again). An answer RYFT sent back is said in its words
    /// (`APIError`'s own for a `429` or a `503`, code review round 3, S); "RYFT didn't answer" only when nothing came back
    /// (no answer within the check's wait, a timeout, the connection lost).
    var consentCheckMessage: String? {
        guard let consentCheckFailure, consentAwaitsConfirmation, !checkingConsent, env.connectivity.isOnline else {
            return nil
        }
        guard let failure = consentCheckFailure.error, !Self.noResponse(failure) else {
            return String(localized: "RYFT didn't answer. Try again in a moment.",
                          comment: "Profile → Privacy, after Check with RYFT: nothing came back from RYFT (no answer in time, the connection lost).")
        }
        return OnboardingCoordinator.fallbackMessage(for: failure)
    }

    /// No response came back at all: a transport failure.
    private static func noResponse(_ error: any Error) -> Bool {
        if case .transport? = error as? APIError { return true }
        return error is URLError
    }

    /// Status and request ID of the failure behind `consentCheckMessage`, behind its Details (hard rule 6).
    var consentCheckDetails: String? {
        guard consentCheckMessage != nil else { return nil }
        return consentCheckFailure?.error?.diagnosticDetails
    }

    var policyPage: LegalPage { onboarding?.policyPage ?? .privacy }

    // MARK: Apple Health

    private(set) var healthStatus: HealthAccess = .unknown

    var healthStatusText: String {
        switch healthStatus {
        case .unavailable: return String(localized: "Not available")
        case .notAsked: return String(localized: "Not requested")
        case .asked: return String(localized: "Requested")
        case .unknown: return Fmt.placeholder
        }
    }

    var healthNeedsAttention: Bool { healthStatus.needsAttention }
    var canAskForHealth: Bool { healthStatus == .notAsked }

    func refreshHealthStatus() async { healthStatus = await env.health.accessStatus() }

    func requestHealthAccess() async {
        await HealthBootstrap.requestAccess(in: env, using: env.health)
        await refreshHealthStatus()
    }

    // MARK: sync

    var lastSyncText: String { SyncDetailsModel.lastSyncWords(state.appleHealthLastSync, now: homeSync?.now ?? env.clock.now()) }
    var deviceIDText: String { String(settings.deviceId.uuidString.prefix(8)) + "…" }
    var isSyncing: Bool { env.isDemo ? state.demoSyncInFlight : sync.isSyncing }
    var syncProgress: String { sync.progress.isEmpty ? String(localized: "Syncing…") : sync.progress }

    enum SyncNotice: Equatable {
        case retrying(String)
        case failed(message: String, details: String?)
    }

    var syncNotice: SyncNotice? {
        if let notice = apiStatus.retryNotice { return .retrying(notice) }
        if let e = sync.lastError, !env.isDemo { return .failed(message: e, details: sync.lastErrorDetails) }
        return nil
    }

    var canSync: Bool { homeSync?.canSync ?? (settings.isConfigured && auth.isSignedIn && !env.isDemo) }

    /// The status row's retry and the connection test: the shared sync, untracked, back when the spinner ends.
    func syncNow() async {
        await homeSync?.syncUntracked()
    }

    /// Profile's Sync now row: the shared sync as `profile_button` (`sync_triggered`, `sync_completed`).
    func syncNowFromProfile() async {
        await homeSync?.sync(trigger: .profileButton)
    }

    // MARK: notifications

    /// Demo data can open Notifications for its local reminder. The account's server preferences require a session.
    var showsNotifications: Bool {
        env.isDemo ? env.flags.isOn(.notificationsReminders) : auth.isSignedIn
    }
    /// Profile → Training (Advance to the next exercise) only where Train is on, like the other Train surfaces.
    var showsTraining: Bool { env.flags.isOn(.trainEnabled) }
    /// Profile → Training's import rows (`ImportCoordinator.isEnabled`'s flag), with or without Train.
    var showsImport: Bool { env.flags.newest(.trainImport) }
    /// Profile → Training → Session layout. With the flag off a session is always List, so there is nothing to choose (L5).
    var showsSessionLayout: Bool { env.flags.isOn(.focusedSession) }

    // MARK: demo data

    /// Through the environment, so tests (which pin demo off) never see the simulator's setting.
    var demoMode: Bool { env.isDemo }

    /// The switch. Off is `endDemo()`: whoever turns it off has confirmed already, or has nothing to confirm.
    func setDemoMode(_ on: Bool) async {
        // Held while a consent withdrawal is on its way (D6, security review S-1): another platform would end it unsent.
        guard !withdrawingConsent else { return }
        guard on else {
            await endDemo()
            return
        }
        demoExitError = nil
        settings.demoMode = true
        demoModeChanged(true)
        state.reset()
        await state.refresh()
    }

    /// Why the switch is still on after it was turned off (review R11): the store couldn't say which workouts the demo
    /// logged, so nothing was discarded and Demo data stayed on. Shown under the switch; the next toggle that works
    /// clears it.
    private(set) var demoExitError: String?

    static var demoExitFailed: String {
        String(localized: "Demo data couldn't be turned off. Try again.",
               comment: "Profile → Demo data, under the switch: shown when the workouts logged with Demo data couldn't be read. Demo data stays on.")
    }

    /// What turning the switch off does first (`ProfileView`'s setter).
    enum DemoOff: Equatable {
        /// Ask: these demo workouts would be discarded.
        case confirm(DemoWorkouts)
        /// Nothing to discard: the exit runs at once.
        case exit
        /// The list names workouts but the store couldn't be read: no dialog, no exit, and `demoExitError` says so
        /// (review R12).
        case refused
    }

    /// Worked out from the list and the store each time, never stored; asking changes nothing unless it's refused.
    func switchingDemoOff() -> DemoOff {
        guard let train else { return .exit }
        do {
            return try train.demoWorkouts().map(DemoOff.confirm) ?? .exit
        } catch {
            demoExitError = Self.demoExitFailed
            return .refused
        }
    }

    /// The switch's VoiceOver hint ("Turning it off discards …"): in the demo, while its list names a workout. It
    /// follows the list as workouts start and go, Profile open or not, with no fetch per render.
    var showsDemoExitHint: Bool { demoMode && train?.hasDemoWorkouts == true }

    /// The demo ends (design.md §6.1, ADR 0019). Everything up to the refresh is one main-actor step with no `await`:
    /// 1. the demo's workouts go, worked out again now (one a quick action started meanwhile goes too), and Train reads
    ///    its open workout again: the account's, if one was in progress before the demo, or none. If the store can't be
    ///    read, nothing changes, Demo data stays on and `demoExitError` says so: no half exit;
    /// 2. the switch goes off;
    /// 3. what the demo showed goes (`reset()`), with the demo's sync status and tonight's bedtime, as a wipe drops them;
    /// 4. the flags, the scoring words and the import's demo leftovers, then the widget, from the account's store with
    ///    none of the demo's scoring state (review R7, R16);
    /// 5. the account's first read after the demo, the refresh.
    func endDemo() async {
        // Held as `setDemoMode` is (D6).
        guard !withdrawingConsent else { return }
        if let train, !train.discardDemoWorkouts() {
            demoExitError = Self.demoExitFailed
            return
        }
        demoExitError = nil
        settings.demoMode = false
        state.reset()
        // What the widget takes from the demo besides the store (`AppState.forgetActivityState`): bedtime first, so
        // every publish in between carries less, not more.
        state.repository.tonightBedtime = nil
        state.syncStatus = nil
        demoModeChanged(false)
        // After the scoring words went: the widget reads them too.
        state.repository.publishWidget()
        await state.refresh()
    }

    /// What turning demo data on or off changes besides the setting (which belongs to the app, so tests call this).
    func demoModeChanged(_ on: Bool) {
        // Demo data's flags are its own: off again, the account's cached flags, never demo's.
        (env.flags as? FlagStore)?.setDemo(on)
        // So is which day is being scored (`ScoringWord`).
        sync.forgetScoringWords()
        // What was matched in demo's training import was never this account's, and neither is its upload.
        if !on {
            ImportMappingStore.forgetDemo(in: env.persistence)
            TrainImportUploader.forgetDemo(in: env.persistence)
        }
    }

    // MARK: export

    var canExport: Bool { auth.isSignedIn || env.isDemo }
    private(set) var exporting = false
    var exported: ExportedFile?
    private(set) var exportError: String?
    /// Where the export file is written (tests use their own folder).
    var exportFolder = FileManager.default.temporaryDirectory

    func export() async {
        guard !exporting else { return }
        exporting = true
        exportError = nil
        defer { exporting = false }
        // The archive takes a while: an account change meanwhile (even A, B, then A again) or the Demo data switch
        // makes it someone else's.
        let owner = AccountBinding(env)
        let api = env.api
        @MainActor func fetchMealPage(_ cursor: UUID?) async throws -> NutritionMealExportPage {
            try Task.checkCancellation()
            guard owner.isCurrent(in: self.env) else { throw CancellationError() }
            let page = try await self.auth.withBoundAccount(owner) { try await api.nutritionMealExport(after: cursor) }
            guard owner.isCurrent(in: self.env) else { throw CancellationError() }
            return page
        }
        let mealExport: (@MainActor (UUID?) async throws -> NutritionMealExportPage)?
        if owner.demo {
            mealExport = nil
        } else {
            mealExport = fetchMealPage
        }
        // RYFT Age's stored weeks (D336): a withdrawal deletes them, so the export offered before one carries them.
        @MainActor func fetchAge() async throws -> RyftAge {
            try Task.checkCancellation()
            guard owner.isCurrent(in: self.env) else { throw CancellationError() }
            let answer = try await self.auth.withBoundAccount(owner) { try await api.age() }
            guard owner.isCurrent(in: self.env) else { throw CancellationError() }
            return answer
        }
        // Asked whatever this iPhone's flag says: the platform keeps the weeks while `age.enabled` is off, and a 404 or
        // a failure is said in the file and before sharing (`DataExport.RyftAgeHistory`), never left out silently.
        let ageExport: (@MainActor () async throws -> RyftAge)? = owner.demo ? nil : fetchAge
        // The status periods (D332), on the export's own binding-guarded read, never through the status sheet's store.
        @MainActor func fetchStatus() async throws -> StatusState {
            try Task.checkCancellation()
            guard owner.isCurrent(in: self.env) else { throw CancellationError() }
            let answer = try await self.auth.withBoundAccount(owner) {
                try await APIClient.$accountExport.withValue(true) { try await api.status() }
            }
            guard owner.isCurrent(in: self.env) else { throw CancellationError() }
            return answer
        }
        let statusExport: (@MainActor () async throws -> StatusState)? = owner.demo ? nil : fetchStatus
        do {
            // The import job of the binding the export started for (read now; decoded off the main actor).
            let pendingImport = await PendingImportExport.make(persistence: env.persistence,
                                                               account: ImportMappingStore(env: env).account)
            guard owner.isCurrent(in: env) else { return }
            let archive = try await DataExport.archive(source: state.source, train: api,
                                                       rememberedMatches: ImportMappingStore(env: env).records(),
                                                       activities: api, onPhone: env.activities,
                                                       pendingImport: pendingImport, meals: mealExport, age: ageExport,
                                                       status: statusExport)
            try Task.checkCancellation()
            guard owner.isCurrent(in: env) else { return }
            exported = ExportedFile(url: try DataExport.write(archive, to: exportFolder),
                                    nutritionDiaryStatus: archive.nutritionDiary?.status,
                                    ryftAgeStatus: archive.ryftAge?.status)
            env.analytics.track(.featureUsed(.dataExported))
        } catch where error.isCancellation {
            return
        } catch {
            guard owner.isCurrent(in: env) else { return }
            exportError = String(localized: "The export couldn't be created: \(error.localizedDescription)")
        }
    }

    /// An account change or the Demo data switch, inside the wipe (`AppState.forgetActivityState`): the previous
    /// account's export, shown or failed, goes, and its file with it.
    func forgetExport() {
        exported = nil
        exportError = nil
        removeExportFiles()
    }

    /// The share sheet is done, or the account changed: the file goes.
    func removeExportFiles() {
        DataExport.removeFiles(in: exportFolder)
    }

    // MARK: developer

    enum ConnectionResult: Equatable {
        case ok(String)
        case failed(String)
    }

    private(set) var testingConnection = false
    private(set) var connection: ConnectionResult?

    /// `GET /v1/me` against the live platform, then a sync and reload.
    func testConnection() async {
        testingConnection = true
        defer { testingConnection = false }
        guard settings.isConfigured else {
            connection = .failed(APIError.notConfigured.localizedDescription)
            return
        }
        guard auth.isSignedIn else {
            connection = .failed(APIError.signedOut.localizedDescription)
            return
        }
        do {
            let user = try await env.liveAPI.me()
            connection = .ok(String(localized: "Connected as \(user.name.isEmpty ? user.id.uuidString : user.name)"))
            await syncNow()
        } catch where error.isCancellation {
            return
        } catch {
            connection = .failed(error.localizedDescription)
        }
    }
}

// MARK: - sync details

private extension AccountBinding {
    /// Demo reports belong to demo data even when a live session is signed in underneath.
    var feedbackAccount: String? { demo ? "demo" : account }

    /// Check before touching local state and keep token fetches (including retries) on the opening account.
    @MainActor
    func perform(in env: AppEnvironment, _ action: @MainActor () async -> Void) async {
        guard isCurrent(in: env) else { return }
        if demo {
            await action()
        } else {
            try? await env.auth.withBoundAccount(self) { await action() }
        }
    }
}

/// Profile → Data → Sync details: the engine's state, each stream's progress and last
/// answer, the last requests and the queue, with what a user (or support) can do about it.
@MainActor
@Observable
final class SyncDetailsModel {
    private let state: AppState
    private let sync: SyncService
    private let coordinator: SyncCoordinator
    private let apiStatus: APIStatus
    /// Asked first about a gate's hold (`idleState`), as Today asks it.
    private let onboarding: OnboardingCoordinator?

    private(set) var isRunning = false
    private(set) var hasQueuedRun = false
    private var copiedBy: AccountBinding?
    var copied: Bool { copiedBy?.isCurrent(in: env) == true }

    #if DEBUG
    /// Sync details' body passes on this model: a hosted test pins how many opening the page costs (each pass reads the
    /// store). Not observed, so counting doesn't render.
    @ObservationIgnored private(set) var bodyPasses = 0
    func countBodyPass() { bodyPasses += 1 }
    #endif

    init(state: AppState, sync: SyncService, coordinator: SyncCoordinator, apiStatus: APIStatus? = nil,
         onboarding: OnboardingCoordinator? = nil) {
        self.state = state
        self.sync = sync
        self.coordinator = coordinator
        self.apiStatus = apiStatus ?? .shared
        self.onboarding = onboarding
    }

    private var env: AppEnvironment { state.env }
    var engine: SyncEngineState { sync.engineState }
    var requests: [APIStatus.RequestFailure] { apiStatus.requests }
    var cancelledRequests: Int { apiStatus.cancelledCount }
    var canSync: Bool { !sync.isSyncing && env.settings.isConfigured && env.auth.isSignedIn && !env.isDemo }

    /// One stream: how far it got and what the platform said to its last page.
    struct StreamRow: Identifiable, Equatable {
        let id: String
        let name: String
        let progress: SyncEngineState.StreamProgress?

        /// "Newest 10:40", "Newest Yesterday 22:10" (the time as the status line says it), or "Nothing sent yet".
        func newestLine(now: Date) -> String {
            guard let newest = progress?.newest else { return String(localized: "Nothing sent yet") }
            return String(localized: "Newest \(SyncLine.dataTime(newest, now: now))",
                          comment: "Sync details → Streams: the newest reading this stream sent. The argument is its time: \"10:40\".")
        }
        /// Sentence case ("Resting heart rate", "HRV", "VO₂ max").
        var title: String { name.prefix(1).uppercased() + name.dropFirst() }

        /// "1 200 accepted · 3 duplicates" for the last page.
        var lastPageText: String? {
            guard let p = progress, p.lastUploadAt != nil else { return nil }
            var parts = [String(localized: "\(p.lastAccepted.formatted()) accepted")]
            if let ignored = p.lastIgnored {
                if ignored.duplicate > 0 { parts.append(String(localized: "\(ignored.duplicate.formatted()) duplicates")) }
                if ignored.outsideWindow > 0 { parts.append(String(localized: "\(ignored.outsideWindow.formatted()) outside the window")) }
                if ignored.unknownType > 0 { parts.append(String(localized: "\(ignored.unknownType.formatted()) of an unknown type")) }
            }
            return parts.joined(separator: " · ")
        }
    }

    /// In the order the engine drains them.
    var streams: [StreamRow] {
        env.health.streams.map { StreamRow(id: $0.anchorID, name: $0.displayName, progress: engine.streams[$0.anchorID]) }
    }

    var phaseText: String {
        if let activity = sync.activity { return activity.text }
        if sync.waitingForUnlock { return String(localized: "Waiting for you to unlock your iPhone") }
        switch engine.phase {
        case .recent: return String(localized: "First score: the last 3\u{00A0}days")
        case .backfill: return String(localized: "Importing the last 90\u{00A0}days")
        case .incremental: return String(localized: "Only what's new")
        case .idle: return idleState.text
        }
    }

    /// Between runs: never "Up to date" after a held, failed or stopped run (`SyncIdleState`). A gate's hold asks
    /// onboarding first, as Today does: just agreed, with RYFT's word still out, it's "Paused", not "Action needed".
    var idleState: SyncIdleState {
        SyncIdleState.decide(pausedFor: sync.pausedFor, pendingGate: onboarding.map { $0.pendingGate }, offline: isOffline,
                             failed: engine.lastError != nil || sync.lastError != nil, backfillDone: engine.backfillDone,
                             backlog: sync.hasBacklog, uploaded: env.isDemo || env.settings.lastSync != nil)
    }

    /// The State row's value in `warning`: a hold or a failure, while nothing runs.
    var stateNeedsAttention: Bool {
        sync.activity == nil && !sync.waitingForUnlock && engine.phase == .idle && idleState.needsAttention
    }

    /// No connection, outside demo data: nothing is sent until it's back.
    var isOffline: Bool { !(env.isDemo || env.connectivity.isOnline) }

    /// "Sync last 3 days again" and "Full resync": they upload, so not offline (the footer says why).
    var canSyncAgain: Bool { canSync && !isOffline }

    /// Apple Health's last good upload (`Settings.lastSync`) and its real age: "5 minutes ago", "Never".
    func lastSyncText(now: Date) -> String { Self.lastSyncWords(env.settings.lastSync, now: now) }

    /// The last good upload's age in words, for Sync details and Profile's "Last sync" row alike.
    static func lastSyncWords(_ date: Date?, now: Date) -> String {
        guard let date else { return String(localized: "Never", comment: "Last sync time for a source that has never synced.") }
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        formatter.unitsStyle = .full
        // Both screens show the first minute as “now”, including when switching tabs after a sync.
        let displayed = now.timeIntervalSince(date) < 60 ? now : date
        return formatter.localizedString(for: displayed, relativeTo: now)
    }

    // MARK: waiting to send

    /// Train's outbox (`TrainCoordinator.sync`), when the app has one: its queued session writes and their gate.
    @ObservationIgnored var trainOutbox: TrainSyncService?
    /// Reports kept for later (`ReportProblemModel.waiting`); ProfileViewModel connects it.
    @ObservationIgnored var reportsWaiting: @MainActor () -> Int = { 0 }

    /// Activities and nights saved on this iPhone that the platform hasn't confirmed (`ActivityUploader.pendingCount`):
    /// a recording isn't one until Save gives it a revision.
    var unsentActivities: Int { env.uploader.pendingCount }
    /// Workout writes (sessions, completions) queued in Train's outbox for the client in use.
    var unsentWorkouts: Int { trainOutbox?.pendingCount ?? 0 }
    var unsentReports: Int { reportsWaiting() }

    /// Workouts an earlier version left without an owner, which RYFT sends nowhere (`TrainSyncService.quarantinedCount`).
    var unownedWorkouts: Int { trainOutbox?.quarantinedCount ?? 0 }

    /// Why those workouts weren't sent, under Workouts; nil when there are none.
    var unownedWorkoutsText: String? {
        let count = unownedWorkouts
        guard count > 0 else { return nil }
        return String(
            localized: "\(count) workouts from an earlier version weren't sent: RYFT can't tell whether they were logged with Demo data.",
            comment: "Sync details → Workouts: an earlier version kept these without an owner, so none was sent. 1: how many.")
    }

    /// Workouts RYFT queued again that wait until it has confirmed a custom exercise they use is in the account's exercise
    /// library (`TrainSyncService.exerciseHeldCount`). Nil when there are none.
    var exerciseHeldWorkoutsText: String? {
        let count = trainOutbox?.exerciseHeldCount ?? 0
        guard count > 0 else { return nil }
        return String(
            localized: "\(count) workouts wait on this iPhone: RYFT hasn't confirmed yet that a custom exercise they use is in your library.",
            comment: "Sync details → Workouts: RYFT queued these again, and they wait until it has read your exercise library and found their custom exercise there. 1: how many.")
    }

    /// "Send to my account"'s confirmation: how many go, all of them.
    var claimConfirmTitle: String {
        String(localized: "Send \(unownedWorkouts) workouts to your account?",
               comment: "Sync details → Send to my account → confirmation title. 1: how many workouts, all of them.")
    }

    /// "Send to my account" is offered: an account is signed in and Demo data is off (never to demo's platform).
    var canClaimUnownedWorkouts: Bool { unownedWorkouts > 0 && trainOutbox?.canClaimUnownedSessions == true }

    /// "Send to my account": the user says they're the signed-in account's; they're queued for it and go.
    func claimUnownedWorkouts() async {
        await trainOutbox?.claimUnownedSessions()
    }

    /// Why the queued workouts wait, when a gate holds them: Today's words for a gate the user can pass, asked of
    /// onboarding first as the State row does (`SyncIdleState.held`). A hold no step answers says what it waits for by
    /// its cause (code review S2; round 2, 6): RYFT's confirmation only while this phone's agreement is unsettled and no
    /// withdrawal holds instead (security review round 3, N-a), the policy in force, otherwise only that it's paused.
    var workoutsHeldText: String? {
        guard unsentWorkouts > 0, let hold = trainOutbox?.heldAt else { return nil }
        // Not during a withdrawal, on its way or without an answer: nothing waits for a confirmation then (N-a).
        let awaits = onboarding?.awaitsConfirmation ?? env.consent.awaitsConfirmation
        let cause = SyncIdleState.PauseCause.of(hold, agreementUnsettled: awaits)
        switch SyncIdleState.held(at: hold, pendingGate: onboarding.map { $0.pendingGate }) {
        case .actionNeeded(let step)?: return SyncIdleState.actionNeeded(step).text
        case .paused? where cause == .policy:
            return String(localized: "Waiting for the privacy policy",
                          comment: "Sync details → Waiting to send → Workouts: held until RYFT knows the privacy policy in force.")
        case .paused? where cause == .confirmation:
            return String(localized: "Waiting for RYFT to confirm your consent",
                          comment: "Sync details → Waiting to send → Workouts: held, nothing to do, until RYFT confirms the consent given on this iPhone.")
        case .paused?: return Self.workoutsPausedText
        default: return nil
        }
    }

    /// The workouts' pause with no cause named: its own key, not Plans' "Paused" (code review round 3, 5).
    static var workoutsPausedText: String {
        String(localized: "syncdetails.workouts.paused", defaultValue: "Paused",
               comment: "Sync details → Waiting to send → Workouts: held at a gate with nothing to name (a withdrawal, the account not known yet).")
    }

    /// A count, or "None".
    static func waitingText(_ count: Int) -> String {
        count > 0 ? count.formatted() : String(localized: "None")
    }

    var queueText: String {
        if isRunning { return hasQueuedRun ? String(localized: "Running, another queued") : String(localized: "Running") }
        return String(localized: "Idle")
    }

    /// When scoring began (`SyncService.scoringSince`), and the platform's estimate.
    private var scoringSince: Date? { sync.scoringSince(pendingDays: state.syncStatus?.pendingDays ?? []) }
    private var expectedScoringSec: Int {
        state.syncStatus?.expectedWithinSec ?? sync.lastScoring?.expectedWithinSec ?? SyncCoordinator.defaultExpectedScoring
    }

    /// "Waiting since 10:21 · usually 20 s"; the platform's pending days when this app isn't timing them;
    /// "Nothing waiting" when nothing is.
    var scoringText: String {
        guard let since = scoringSince else {
            let pending = state.syncStatus?.pendingDays ?? []
            return pending.isEmpty ? String(localized: "Nothing waiting")
                : String(localized: "Pending: \(pending.joined(separator: ", "))")
        }
        return String(localized: "Waiting since \(Fmt.time(since)) · usually \(expectedScoringSec)\u{00A0}s")
    }

    /// The same rule as Today's "Taking longer than usual" (`TodayStates.scoringSlow`).
    var scoringIsSlow: Bool {
        let listed = !(state.syncStatus?.pendingDays.isEmpty ?? true)
        return TodayStates.scoringSlow(since: scoringSince, expected: expectedScoringSec, now: env.clock.now(),
                                       checkedAt: listed ? sync.statusReadAt : nil)
    }

    var backlogText: String {
        guard let bytes = sync.backlogBytes else { return String(localized: "None") }
        return String(localized: "About \(bytes.formatted(.byteCount(style: .file)))")
    }

    var uploadedText: String {
        engine.bytesUploaded > 0 ? Int64(engine.bytesUploaded).formatted(.byteCount(style: .file)) : String(localized: "None")
    }

    var lastErrorText: String? {
        guard let error = engine.lastError else { return nil }
        return engine.lastRequestID.map { "\(error) · \($0)" } ?? error
    }

    /// The coordinator is an actor: asked when the screen appears and after each action.
    func loadQueue() async {
        let owner = currentOwner
        let running = await coordinator.isRunning
        let queued = await coordinator.hasQueuedRun
        guard owner.isCurrent(in: env) else { return }
        isRunning = running
        hasQueuedRun = queued
    }

    var currentOwner: AccountBinding { AccountBinding(env) }

    /// The upload and the reads can start in child tasks after another account has signed in.
    private func syncAgain(as owner: AccountBinding, _ action: @MainActor () async -> Void) async {
        await owner.perform(in: env) {
            await ReadScheduler.$requiredBinding.withValue(owner) { await action() }
            guard owner.isCurrent(in: env) else { return }
            await loadQueue()
        }
    }

    /// "Sync last 3 days again": the first score's window once more, then what's new.
    func resendRecent(as owner: AccountBinding) async {
        await syncAgain(as: owner) {
            sync.resendRecent()
            await state.pullToRefresh(coordinator: coordinator)
            // The pull returns before its upload ends. Don't wait for a different account's pull.
            guard owner.isCurrent(in: env) else { return }
            await state.pullUploaded?.value
        }
    }

    /// Forget the anchors, upload 90 days again, rescore them, reload.
    func fullResync(as owner: AccountBinding) async {
        await syncAgain(as: owner) {
            env.analytics.track(.featureUsed(.fullResync))
            await sync.fullResync()
            guard owner.isCurrent(in: env) else { return }
            let now = env.clock.now()
            try? await state.source.recompute(from: BodySettingsEditor.rescoreStart(ending: now), to: now)
            guard owner.isCurrent(in: env) else { return }
            await state.refresh()
        }
    }

    /// One resource the app reads: when it last loaded, how its last fetches went (Loaded data).
    struct ResourceRow: Identifiable, Equatable {
        let resource: ReadResource
        let name: String
        let state: ResourceState
        var id: String { resource.rawValue }

        /// "14:05", "Tue 14:05"; "Not loaded yet" when never.
        func fetchedText(now: Date) -> String {
            state.fetchedAt.map { SyncLine.dataTime($0, now: now) } ?? String(localized: "Not loaded yet")
        }

        /// "503 · consent_required · 12 s ago · 3 failed in a row"; "No errors" while the last fetch succeeded.
        func statusText(now: Date) -> String {
            guard state.consecutiveFailures > 0, let error = state.lastError else { return String(localized: "No errors") }
            var parts = [error.status.map(String.init) ?? String(localized: "No response")]
            if let code = error.code { parts.append(code) }
            parts.append(error.at.formatted(.relative(presentation: .numeric, unitsStyle: .abbreviated)))
            let n = state.consecutiveFailures
            parts.append(n >= RefreshPolicy.failuresBeforeIssue ? String(localized: "\(n) failed in a row")
                         : String(localized: "\(n) failed"))
            return parts.joined(separator: " · ")
        }

        /// Warning colour from the threshold on; words always say it too.
        var isWarning: Bool { state.consecutiveFailures >= RefreshPolicy.failuresBeforeIssue }

        /// "Profile, loaded 13:58, last error 503, 3 failed in a row".
        func spoken(now: Date) -> String {
            var parts = [name, state.fetchedAt.map { String(localized: "loaded \(SyncLine.dataTime($0, now: now))") }
                            ?? String(localized: "Not loaded yet")]
            if state.consecutiveFailures > 0 { parts.append(statusText(now: now)) }
            return parts.joined(separator: ", ")
        }
    }

    /// Loaded data (ui.md §6): what the app reads, as the read pipeline recorded it.
    var resources: [ResourceRow] {
        let states = state.resourceStates
        return ReadResource.allCases.compactMap { r in
            // My Day's read is listed once My Day shows.
            guard r != .activities || env.flags.isOn(.todayMyDay) else { return nil }
            // The coach brief and status reads are listed while the coach is enabled.
            guard (r != .coachBrief && r != .athleteStatus) || env.coachBriefEnabled else { return nil }
            return r.displayName.map { ResourceRow(resource: r, name: $0, state: states[r] ?? ResourceState()) }
        }
    }

    /// Everything above as text for support: no health data, only counts, dates and IDs.
    var diagnostics: String {
        let e = engine
        var lines = [
            "RYFT \(AppInfo.version) · \(AppInfo.osVersion)",
            "device \(env.settings.deviceId.uuidString.lowercased())",
            "phase \(e.phase.rawValue) · recent \(e.recentDone) · backfill \(e.backfillDone) · stream \(e.stream ?? "-")",
            "uploaded \(e.bytesUploaded) B · backlog \(sync.backlogBytes ?? 0) B · deletions kept \(e.pendingDeletions)",
            "queue running \(isRunning) · queued \(hasQueuedRun) · unlock \(sync.waitingForUnlock) · gate \(sync.pausedFor?.diagnosticName ?? "-")",
            "updated \(e.updatedAt.map { $0.ISO8601Format() } ?? "-") · full resync \(e.lastFullResyncAt.map { $0.ISO8601Format() } ?? "-")",
        ]
        if let error = e.lastError { lines.append("last error \(error) · request \(e.lastRequestID ?? "-")") }
        if let status = state.syncStatus {
            lines.append("server today \(status.today.day) \(status.today.state.rawValue) · pending \(status.pendingDays.joined(separator: ",")) · expected \(status.expectedWithinSec) s")
        }
        lines.append("scoring words \(ScoringWord.diagnosticLine(sync.scoringLedger))")
        lines.append("scoring since \(scoringSince.map { $0.ISO8601Format() } ?? "-") · expected \(expectedScoringSec) s · slow \(scoringIsSlow)")
        for row in streams {
            guard let p = row.progress else { lines.append("\(row.id): -"); continue }
            let ignored = p.lastIgnored.map { "dup \($0.duplicate) out \($0.outsideWindow) unk \($0.unknownType)" } ?? "-"
            lines.append("\(row.id): \(p.sent) rec \(p.bytes) B days \(p.days.count) newest \(p.newest.map { $0.ISO8601Format() } ?? "-") backfilled \(p.backfilled) last \(p.lastAccepted) ignored \(ignored) invalid \(p.invalid)")
        }
        lines.append("resources (resource | fetched_at | last_error status code request_id at | consecutive_failures):")
        let states = state.resourceStates
        lines += ReadResource.allCases.map { (states[$0] ?? ResourceState()).diagnosticLine($0) }
        lines.append(env.catalogStore.diagnosticLine)
        if let check = TrackerCheckRecord.forReport(env) { lines.append("sync check: " + check.lines.joined(separator: " · ")) }
        // The last Agree and continue: durations, statuses and counts only (`AgreeTiming`).
        if let agree = AgreeTiming.forReport(env) { lines.append(agree.line) }
        lines.append("requests (cancelled since launch: \(cancelledRequests)):")
        for r in requests {
            let duration = r.durationMs.map(String.init) ?? "-"
            lines.append("\(r.date.ISO8601Format()) \(r.status) \(r.code ?? "-") \(r.method) \(redactedPath(r.path)) \(r.requestID ?? "-") duration_ms=\(duration) transport=\(r.transport ?? "-")")
        }
        return lines.joined(separator: "\n")
    }

    func copyDiagnostics() {
        // Health times to the second: on this iPhone only, and not for long.
        LocalPasteboard.copy(diagnostics)
        copiedBy = AccountBinding(env)
    }

    /// How long "Copied" stays (§4.6).
    static let copiedFor: Duration = .seconds(2)
    @ObservationIgnored private var copyMark = 0

    /// "Copy diagnostics": copies, says "Copied" for `copiedFor` on the environment's clock, then the title again. A second
    /// tap meanwhile starts the time over.
    func copyAndConfirm() async {
        copyDiagnostics()
        copyMark += 1
        let mark = copyMark
        try? await env.clock.sleep(for: Self.copiedFor)
        if copyMark == mark { copiedBy = nil }
    }
}

// MARK: - body settings

/// The settings the platform scores against that the user may set: baseline sleep need,
/// maximum heart rate and birth year. Onboarding, the Sleep tab and Profile edit them
/// through one sheet each. A change saves at once (`PATCH /v1/me`). The editor's page shows
/// the value on its way; every other row shows the saved value, or "Saving…" while a change
/// of it is out. A failure says in words what happened while the value goes back, and
/// nothing reads as saved that the account doesn't hold. Past days keep their scores until
/// "Rescore the last 90 days" (`POST /v1/recompute`).
@MainActor
@Observable
final class BodySettingsEditor {
    private let state: AppState

    /// A `PATCH /v1/me` on its way: which, so every page and row that shows the setting says so, and a page opened meanwhile
    /// shows it too.
    enum Write: Equatable {
        /// A value of the user's own (`sleep_base_min`, `max_hr`).
        case value(BodySetting, Int)
        /// Back to RYFT's value (`sleep_base_manual` / `max_hr_manual: false`).
        case estimate(BodySetting)
        case birthYear(Int)
        case sex, weight, sexAndWeight

        var isBodyDetails: Bool {
            switch self {
            case .sex, .weight, .sexAndWeight: return true
            default: return false
            }
        }

        var setting: BodySetting? {
            switch self {
            case .value(let setting, _), .estimate(let setting): return setting
            case .birthYear, .sex, .weight, .sexAndWeight: return nil
            }
        }
    }

    private(set) var writing: Write?
    /// The last save's failure, for the page; cleared when a page opens with nothing in flight.
    private(set) var error: String?
    private(set) var errorDetails: String?
    /// The setting `error` is about.
    private(set) var errorSetting: BodySetting?
    /// `error` arrived while no editor page was open (the page went while its save was out): Profile's About you, and the
    /// need sheet for the baseline, show it where the user is.
    private(set) var errorMissed = false
    /// A birth year Profile's picker couldn't save (it has no form to say so in).
    private(set) var birthYearError: String?
    private(set) var birthYearErrorDetails: String?
    /// The change saved since the form opened, which the account holds: past days keep their scores until rescored. Its words
    /// are on its own setting's page only (`hasSaved(_:)`).
    private(set) var savedWrite: Write?
    private(set) var rescoring = false
    private(set) var rescoreStatus: String?
    /// Status and request ID of a failed rescore.
    private(set) var rescoreDetails: String?
    /// The last rescore failed: `rescoreStatus` says why (offline it has no `rescoreDetails`).
    private(set) var rescoreFailed = false
    /// The last rescore went through and its scores came back: the page's row waits for the next saved change.
    private(set) var rescored = false

    /// Editor pages on screen, one token each (`pageAppeared`, `pageDisappeared`): a page that appears twice, or goes without
    /// having appeared, counts once or not at all.
    private var openPages: Set<UUID> = []
    /// Writes started, never reset: a re-read speaks only while its write is the latest, and a write ends only its own.
    private var writes = 0
    /// Rescores started, never reset: a rescore ends only its own.
    private var rescores = 0
    /// A change that may have saved (no answer, a `5xx`, an answer the store dropped), not yet seen in the account: any
    /// later read of the user that holds it makes it "Saved." after all (`settle()`, while `userWatch` watches).
    @ObservationIgnored private var unsettled: Unsettled? {
        didSet { if unsettled == nil { userWatch = nil } }
    }
    @ObservationIgnored private var userWatch: ObservationWatch?
    /// Bumped when the account's state is forgotten: a write begun before leaves the words alone.
    private var generation = 0

    private struct PendingBodyDetails {
        let owner: Owner
        let previousConsent: String?
        var patch: UserPatch
    }

    private var pendingBodyDetails: PendingBodyDetails?
    private var localBodyDetails = UserPatch()
    private var bodyDetailsFailure: String? {
        didSet { bodyDetailsDetails = nil }
    }
    private(set) var isConfirmingProfileBodyConsent = false
    private(set) var profileBodyConsentError: String?
    /// Status and request ID of the failure `bodyDetailsMessage` says, for its Details (as birth year's); nil otherwise.
    private(set) var bodyDetailsDetails: String?
    @ObservationIgnored private var bodyConsentWatch: ObservationWatch?
    @ObservationIgnored var offerBodyDetailsConsent: (() -> Void)?
    @ObservationIgnored var didSetSex: (() -> Void)?

    /// A `PATCH` is out.
    var saving: Bool { writing != nil }
    /// A change was saved since the form opened (of any setting): the rescore has something to do.
    var savedChange: Bool { savedWrite != nil }
    /// `setting`'s page says Saved.
    func hasSaved(_ setting: BodySetting) -> Bool { savedWrite?.setting == setting }
    /// One thing at a time: a save during a rescore would be reported as rescored.
    var isBusy: Bool { saving || rescoring }

    /// How long a change waits for its answer before the editor stops waiting (C3 review 2, item 2): `SettingsWrite.deadline`,
    /// as every settings page's write.
    nonisolated static let answerDeadline: Duration = SettingsWrite.deadline

    /// What `PATCH /v1/me` takes: 4–12 h, in the sheet's 15-minute steps.
    nonisolated static let sleepBaseRange = 240...720
    nonisolated static let sleepBaseStep = 15
    nonisolated static let defaultSleepBase = 460
    /// 100–230 bpm.
    nonisolated static let maxHRRange = 100...230
    nonisolated static let defaultMaxHR = 190

    init(state: AppState) {
        self.state = state
        // A sign-out, another account or a wipe: nothing of the previous account's stays (its words, its value on its way).
        state.forgetsAccountState { [weak self] in self?.forgetAccount() }
    }

    private var env: AppEnvironment { state.env }
    private var user: User? { state.user }
    var canSave: Bool { state.hasDataSource }
    /// The account is here (cached or fetched): the values are the saved ones, not the defaults.
    var isLoaded: Bool { user != nil }
    /// A change can be sent: demo data always, an account while the iPhone has a network path (`SleepViewModel.isOnline`).
    var isOnline: Bool { state.isDemo || env.connectivity.isOnline }

    /// A form opens: a fresh start, no earlier refusal or note, unless a write is still out (then the page shows it, and
    /// its answer).
    func begin() {
        guard !isBusy else { return }
        clearWords()
    }

    /// An editor page appeared (`begin`), or went (its own token each time): a failure that arrives with none open is shown
    /// where the user is.
    func pageAppeared(_ page: UUID) {
        openPages.insert(page)
        errorMissed = false
        begin()
    }

    func pageDisappeared(_ page: UUID) {
        openPages.remove(page)
    }

    /// The previous account's words and its value on its way go (`AppState.forgetActivityState`): an answer for it that
    /// arrives later changes nothing here.
    func forgetAccount() {
        generation += 1
        writing = nil
        rescoring = false
        unsettled = nil
        clearWords()
        birthYearError = nil
        birthYearErrorDetails = nil
        pendingBodyDetails = nil
        localBodyDetails = UserPatch()
        bodyDetailsFailure = nil
        isConfirmingProfileBodyConsent = false
        profileBodyConsentError = nil
    }

    private func clearWords() {
        error = nil
        errorDetails = nil
        errorSetting = nil
        errorMissed = false
        savedWrite = nil
        unsettled = nil
        rescoreStatus = nil
        rescoreDetails = nil
        rescoreFailed = false
        rescored = false
    }

    // MARK: what's on its way

    /// The value on its way for `setting`: only the editor's page shows it.
    func pending(_ setting: BodySetting) -> Int? {
        if case .value(setting, let value)? = writing { return value }
        return nil
    }

    var pendingSleepBase: Int? { pending(.sleepBase) }
    var pendingMaxHR: Int? { pending(.maxHR) }

    /// A change of `setting` (a value or going back to RYFT's) is out.
    func isWriting(_ setting: BodySetting) -> Bool { writing?.setting == setting }

    /// A row that opens the editor (Profile, onboarding's About you, the need sheet): "Saving…" while a change of the setting
    /// is out, else the saved value as the row writes it. The value on its way is the editor page's alone.
    func rowValue(_ setting: BodySetting, saved: String) -> String { isWriting(setting) ? Self.savingWord : saved }

    /// The row's second line: where the saved value comes from; nothing while a change of it is out.
    func rowDetail(_ setting: BodySetting) -> String? {
        rowDetailParts(setting).map(Self.joinSource)
    }

    /// The second line's parts ("Learned", "updated Wed"), which Profile's rows stand one per line from AX1 (`PartsLine`).
    func rowDetailParts(_ setting: BodySetting) -> [String]? {
        guard !isWriting(setting) else { return nil }
        return setting == .sleepBase ? sleepBaseSourceParts : maxHRSourceParts
    }

    /// "Learned · updated Wed": a source's parts on one line.
    private static func joinSource(_ parts: [String]) -> String { parts.joined(separator: " · ") }

    static var savingWord: String {
        String(localized: "Saving…",
               comment: "Body setting editors and the rows that open them (Profile, About you, Sleep need): a change on its way.")
    }

    // MARK: baseline sleep need

    /// The saved baseline (the default while the account isn't here).
    var sleepBase: Int { user?.sleepBaseMin ?? Self.defaultSleepBase }
    var sleepBaseText: String { Fmt.duration(minutes: sleepBase) }
    var sleepBaseSource: SleepBaseSource? { user?.sleepBaseSource }

    /// Where the value comes from, beside it: "Learned · updated Mon", "Set by you · learned
    /// 7h 35m", "Default".
    var sleepBaseSourceText: String? { sleepBaseSourceParts.map(Self.joinSource) }

    /// The source's parts: "Learned", "updated Mon"; "Set by you", "learned 7h 35m"; "Default".
    var sleepBaseSourceParts: [String]? {
        guard let source = sleepBaseSource else { return nil }
        switch source {
        case .learned:
            guard let at = user?.sleepBaseLearnedAt else { return [String(localized: "Learned")] }
            // The key Profile's status row uses too ("updated %@").
            return [String(localized: "Learned"), String(localized: "updated \(at.formatted(.dateTime.weekday(.abbreviated)))")]
        case .manual:
            guard let learned = user?.sleepBaseLearnedMin else { return [String(localized: "Set by you")] }
            return [String(localized: "Set by you"),
                    String(localized: "learned \(Fmt.duration(minutes: learned))",
                           comment: "Baseline sleep need, after \"Set by you\": the baseline RYFT learned from the nights (\"learned 7h 52m\").")]
        case .default:
            return [String(localized: "Default")]
        }
    }

    /// Set by hand: offer going back (to the learned estimate, or the default without one).
    var canUseLearnedBase: Bool { sleepBaseSource == .manual }
    var usesLearnedTitle: String {
        sleepBaseLearned == nil ? Self.useDefaultTitle
            : String(localized: "Use RYFT's estimate",
                     comment: "Baseline sleep need editor: the row that goes back from your own baseline to the one RYFT learned from your nights.")
    }
    /// What RYFT learned from the nights, minutes; the "Use RYFT's estimate" row shows it.
    var sleepBaseLearned: Int? { user?.sleepBaseLearnedMin }

    /// The "Use …" row when RYFT has nothing of its own to go back to.
    static var useDefaultTitle: String {
        String(localized: "Use the default",
               comment: "Body setting editors: the row that goes back to RYFT's default (no learned baseline yet; no birth year for a heart-rate estimate).")
    }

    /// `PATCH /v1/me {sleep_base_min}`: the baseline becomes yours (`manual`), learning stops.
    @discardableResult
    func setSleepBase(_ minutes: Int) async -> Bool {
        let value = min(max(minutes, Self.sleepBaseRange.lowerBound), Self.sleepBaseRange.upperBound)
        return await save(UserPatch(sleepBaseMin: value), as: .value(.sleepBase, value),
                          refused: String(localized: "RYFT takes a baseline between 4 and 12\u{00A0}hours.")) {
            $0.sleepBaseMin == value && $0.sleepBaseSource == .manual
        }
    }

    /// `PATCH /v1/me {sleep_base_manual: false}`: back to the learned estimate (or the default).
    @discardableResult
    func useLearnedSleepBase() async -> Bool {
        await save(UserPatch(sleepBaseManual: false), as: .estimate(.sleepBase), refused: Self.notTaken) {
            $0.sleepBaseSource != .manual
        }
    }

    /// A refusal of a change without a range to name.
    private static var notTaken: String { String(localized: "RYFT couldn't take that change. Try again later.") }

    /// RYFT answered the change, and its read of the account after it holds another value: that value shows.
    static var changedElsewhere: String {
        String(localized: "This changed elsewhere, so your value wasn't saved. It now shows what RYFT holds.",
               comment: "Body setting editors: RYFT answered the change, but its read of the account shows another value (changed elsewhere meanwhile); the page shows RYFT's value.")
    }

    // MARK: maximum heart rate

    /// The saved maximum (the default while the account isn't here).
    var maxHR: Int { user?.maxHr ?? Self.defaultMaxHR }
    var maxHRText: String { "\(maxHR) bpm" }

    /// "Estimated from your age (born 1990)", "Set by you", "Default · add your birth year".
    var maxHRSourceText: String? { maxHRSourceParts.map(Self.joinSource) }

    /// The source's parts: one, or "Default", "add your birth year for an estimate".
    var maxHRSourceParts: [String]? {
        guard let u = user else { return nil }
        switch u.maxHrSource {
        case .estimated:
            return [u.birthYear.map { String(localized: "Estimated from your age (born \(String($0)))") }
                ?? String(localized: "Estimated from your age")]
        case .manual: return [String(localized: "Set by you")]
        case .default:
            return [String(localized: "Default"),
                    String(localized: "add your birth year for an estimate",
                           comment: "Maximum heart rate, after \"Default\": a birth year gives RYFT an estimate.")]
        }
    }

    /// Set by hand: offer the estimate again (or the default without a birth year).
    var canUseMaxHREstimate: Bool { user?.maxHrSource == .manual }
    var usesMaxHREstimateTitle: String {
        birthYear == nil ? Self.useDefaultTitle
            : String(localized: "Use the estimate",
                     comment: "Maximum heart rate editor: the row that goes back from your own value to RYFT's estimate from your age.")
    }

    /// `PATCH /v1/me {max_hr}`: yours from now on (`manual`).
    @discardableResult
    func setMaxHR(_ bpm: Int) async -> Bool {
        let value = min(max(bpm, Self.maxHRRange.lowerBound), Self.maxHRRange.upperBound)
        return await save(UserPatch(maxHr: value), as: .value(.maxHR, value),
                          refused: String(localized: "RYFT takes a maximum heart rate between 100 and 230\u{00A0}bpm.")) {
            $0.maxHr == value && $0.maxHrSource == .manual
        }
    }

    /// `PATCH /v1/me {max_hr_manual: false}`.
    @discardableResult
    func useMaxHREstimate() async -> Bool {
        await save(UserPatch(maxHrManual: false), as: .estimate(.maxHR), refused: Self.notTaken) { $0.maxHrSource != .manual }
    }

    // MARK: birth year

    var birthYear: Int? { user?.birthYear }

    /// The years offered: 1920 to this year − 16 (the minimum age), newest first. A year saved under
    /// the earlier rule (− 13) stays listed, so the picker shows it instead of a blank selection.
    var birthYears: [Int] {
        var years = OnboardingCoordinator.birthYears(now: env.clock.now())
        if let saved = birthYear, !years.contains(saved) {
            years.append(saved)
            years.sort(by: >)
        }
        return years
    }

    /// `PATCH /v1/me {birth_year}`: the estimate follows unless max HR is set by hand. A
    /// failure stays beside the picker (`birthYearError`).
    @discardableResult
    func setBirthYear(_ year: Int) async -> Bool {
        await save(UserPatch(birthYear: year), as: .birthYear(year), refused: Self.notTaken) { $0.birthYear == year }
    }

    // MARK: sex and weight

    var servesBodyFields: Bool { user?.servesBodyFields == true }
    /// The user's last choice: a change held for consent, then one kept in memory, then the account's (#170, Copilot). So
    /// Profile shows what will be sent, and its controls (Remove, picking the old value) act on that.
    private var heldBodyDetails: UserPatch? {
        pendingBodyDetails.flatMap { owns($0.owner) ? $0.patch : nil }
    }
    var sex: Sex? {
        if let held = heldBodyDetails?.sex { return held }
        return (localBodyDetails.sex ?? nil) ?? user?.sex
    }
    var weightKg: Double? {
        if let held = heldBodyDetails?.weightKg { return held }
        return (localBodyDetails.weightKg ?? nil) ?? user?.weightKg
    }
    var weightSource: WeightSource? {
        if let held = heldBodyDetails?.weightKg { return held == nil ? nil : .manual }
        return (localBodyDetails.weightKg ?? nil) == nil ? user?.weightSource : .manual
    }
    var isSavingWeight: Bool { writing == .weight || writing == .sexAndWeight }
    var isSavingSex: Bool { writing == .sex || writing == .sexAndWeight }
    var savedWeight: Bool { savedWrite == .weight }

    var needsBodyDetailsConsent: Bool {
        guard let pendingBodyDetails, owns(pendingBodyDetails.owner), servesBodyFields else { return false }
        let version = env.consent.latestPolicyVersion
        guard let version else { return env.consent.unsettledAgreement == nil }
        // An agreement on its way is waited for; a consent that can't cover them isn't asked again (#170).
        guard env.consent.unsettledAgreement != version, !env.consent.consentCurrentWithoutBodyDetails(of: user) else {
            return false
        }
        return !env.consent.coversBodyDetails(of: user)
    }

    private static var bodyDetailsKept: String {
        String(localized: "Your changes are kept on this device for now.")
    }

    var bodyDetailsMessage: String? {
        if let bodyDetailsFailure { return bodyDetailsFailure }
        if pendingBodyDetails != nil {
            return String(localized: "Your changes will be sent after you agree to the privacy policy.")
        }
        return localBodyDetails.carriesBodyDetails ? Self.bodyDetailsKept : nil
    }

    func beginBodyDetails() { if !isBusy { bodyDetailsFailure = nil } }

    func beginProfileBodyConsent() {
        if !isConfirmingProfileBodyConsent { profileBodyConsentError = nil }
    }

    /// Keep the request busy through the read-back, including when a previously recorded grant needs confirming.
    func confirmProfileBodyConsent(shown version: String, using onboarding: OnboardingCoordinator,
                                   isCurrent: @escaping @MainActor () -> Bool) async -> Bool {
        guard isCurrent(), !isConfirmingProfileBodyConsent, !onboarding.isWorking else { return false }
        let owner = Owner(env, generation: generation)
        let mayConfirm = {
            self.owns(owner) && isCurrent() && onboarding.ownsCurrentAccount && onboarding.flowStep == nil
                && self.servesBodyFields && onboarding.policyVersion == version && !onboarding.withdrawalHolds
        }
        guard mayConfirm(), ConsentState.namesProfileBody(version) else {
            profileBodyConsentError = SettingsWriteFailure.refused.saveMessage
            return false
        }
        isConfirmingProfileBodyConsent = true
        profileBodyConsentError = nil
        defer { if owns(owner) { isConfirmingProfileBodyConsent = false } }

        if let pending = env.consent.pendingAgreement, pending.version == version {
            _ = try? await state.repository.readUserBack(since: pending.at)
            guard mayConfirm() else { return false }
        }
        if onboarding.directionBodyDetailsGrantVersion == version { return true }

        let agreed = await onboarding.agree(shown: version, bodyDetailsNamed: true, maySend: mayConfirm)
        guard mayConfirm() else { return false }
        if agreed, onboarding.directionBodyDetailsGrantVersion == version { return true }
        profileBodyConsentError = onboarding.errorMessage ?? SettingsWriteFailure.refused.saveMessage
        return false
    }

    @discardableResult
    func setSex(_ sex: Sex?) async -> Bool { await saveBodyDetails(UserPatch(sex: .some(sex))) }

    @discardableResult
    func setWeight(_ weightKg: Double?) async -> Bool { await saveBodyDetails(UserPatch(weightKg: .some(weightKg))) }

    /// The form can finish once the change is saved, held for consent, or kept in memory.
    func saveBodyDetails(_ patch: UserPatch) async -> Bool {
        await saveBodyDetails(patch, replaying: false)
    }

    /// Something of sex and weight waits on this phone (held for a consent, or kept in memory): not an answer the account
    /// holds yet.
    var holdsBodyDetails: Bool { heldBodyDetails != nil || localBodyDetails.carriesBodyDetails }
    var keepsBodyDetailsOnDevice: Bool { localBodyDetails.carriesBodyDetails }
    /// The sex shown waits on this phone (held for a consent, or kept in memory): not the account's.
    var holdsSex: Bool { heldBodyDetails?.sex != nil || (localBodyDetails.sex ?? nil) != nil }
    /// The weight shown waits on this phone (held for a consent, or kept in memory): not the account's.
    var holdsWeight: Bool { heldBodyDetails?.weightKg != nil || (localBodyDetails.weightKg ?? nil) != nil }

    private func saveBodyDetails(_ patch: UserPatch, replaying: Bool) async -> Bool {
        guard servesBodyFields, patch.carriesBodyDetails else { return false }
        if let weight = patch.weightKg ?? nil, !BodyWeight.isValid(weight) {
            bodyDetailsFailure = BodyWeight.rangeMessage
            return false
        }
        // A clear cancels a held value even if the request to clear the account fails.
        if !patch.setsBodyDetails { forgetBodyDetails(in: patch) }
        // A value (never a clear, D316) leaves only under a consent this phone knows covers it (#170): fresh policy, a
        // confirmed grant from the list that names them, no withdrawal open. Any doubt holds it; `AppState.patchUser`
        // enforces the same rule, and the 403 stays the backstop for what the phone can't know.
        if patch.setsBodyDetails, !state.isDemo, !env.consent.coversBodyDetails(of: user) {
            let owner = Owner(env, generation: generation)
            // A stale policy answer is asked again first: staleness alone shouldn't raise the consent screen.
            if isOnline { try? await env.consent.revalidate() }
            guard owns(owner) else { return false }
            if !env.consent.coversBodyDetails(of: user) {
                holdBodyDetails(patch, owner: owner, replaying: replaying)
                return true
            }
        }
        let write: Write = patch.sex == nil ? .weight : (patch.weightKg == nil ? .sex : .sexAndWeight)
        let refused = write == .sex ? Self.notTaken : BodyWeight.rangeMessage
        return await save(patch, as: write, refused: refused, replayingBodyDetails: replaying) { user in
            if let sex = patch.sex, user.sex != sex { return false }
            if let weight = patch.weightKg {
                if let weight { return user.weightKg == weight && user.weightSource == .manual }
                return user.weightSource != .manual
            }
            return true
        }
    }

    private func holdBodyDetails(_ patch: UserPatch, owner: Owner, replaying: Bool) {
        let previousConsent = user?.consent?.policyVersion
        // Kept here only when the consent is the current policy's by a fresh answer and that version doesn't name sex
        // and weight: agreeing again can't cover them. Otherwise held for a consent (a grant from the old list included).
        let consentCantCover = env.consent.consentCurrentWithoutBodyDetails(of: user)
        if replaying || env.isDemo || consentCantCover {
            forgetBodyDetails(in: patch)
            keepBodyDetails(patch)
            return
        }

        var heldPatch = pendingBodyDetails?.patch ?? UserPatch()
        if let sex = patch.sex { heldPatch.sex = .some(sex) }
        if let weight = patch.weightKg { heldPatch.weightKg = .some(weight) }
        pendingBodyDetails = PendingBodyDetails(owner: owner, previousConsent: previousConsent, patch: heldPatch)
        offerBodyDetailsConsent?()
        if bodyConsentWatch == nil {
            bodyConsentWatch = ObservationWatch(read: { [weak self] in
                guard let self else { return }
                _ = self.state.user
                _ = self.env.consent.latestPolicyVersion
                _ = self.env.auth.accountChanges
                _ = self.env.consent.withdrawnAt
                _ = self.env.consent.withdrawalUnresolvedSince
                _ = self.isOnline
                _ = self.isBusy
            }, changed: { [weak self] in
                Task { await self?.replayBodyDetailsAfterConsent() }
            })
        }
    }

    /// In memory, for this session: not an answer the account holds, so Today's card stays for the next launch.
    private func keepBodyDetails(_ patch: UserPatch) {
        if let sex = patch.sex ?? nil { localBodyDetails.sex = .some(sex) }
        if let weight = patch.weightKg ?? nil { localBodyDetails.weightKg = .some(weight) }
    }

    /// A saved change supersedes any pending or locally held value for the same field.
    private func forgetBodyDetails(in patch: UserPatch) {
        if patch.sex != nil {
            pendingBodyDetails?.patch.sex = nil
            localBodyDetails.sex = nil
        }
        if patch.weightKg != nil {
            pendingBodyDetails?.patch.weightKg = nil
            localBodyDetails.weightKg = nil
        }
        if pendingBodyDetails?.patch.carriesBodyDetails == false { pendingBodyDetails = nil }
    }

    private func replayBodyDetailsAfterConsent() async {
        guard let pending = pendingBodyDetails else { return }
        guard owns(pending.owner) else {
            pendingBodyDetails = nil
            return
        }
        guard servesBodyFields, !isBusy else { return }
        if env.consent.consentCurrentWithoutBodyDetails(of: user) {
            // The consent RYFT holds is to the policy in force, and that version doesn't name them: kept here.
            pendingBodyDetails = nil
            keepBodyDetails(pending.patch)
            return
        }
        // Sent only under a consent that covers them (#170): the same rule `AppState.patchUser` enforces.
        guard isOnline, env.consent.coversBodyDetails(of: user) else { return }
        // Consume before sending. A second refusal keeps the changes here for this session, and so does any other
        // failure: the values were promised to be sent, never dropped (a later read that holds them clears them).
        pendingBodyDetails = nil
        if !(await saveBodyDetails(pending.patch, replaying: true)), owns(pending.owner) {
            keepBodyDetails(pending.patch)
        }
    }

    // MARK: rescoring

    /// Both dates are inclusive. Use the same fixed local window for the request and its follow-up.
    static func rescoreStart(ending today: Date) -> Date {
        DayFormat.shift(today, days: -(AppState.historyDays - 1))
    }

    /// The recompute endpoint only acknowledges queuing. A successful GET can still contain the old values.
    /// Compare server timestamps to server timestamps, never to the phone's clock.
    static func rescoreStillPending(previous: [DailyScore], refreshed: [DailyScore]) -> Bool {
        guard !refreshed.isEmpty, !refreshed.contains(where: { $0.scoringState == .pending }) else { return true }
        let byDay = Dictionary(refreshed.map { ($0.day, $0) }, uniquingKeysWith: { _, latest in latest })
        return previous.contains { row in
            guard let before = row.computedAt else { return false }
            guard let after = byDay[row.day]?.computedAt else { return true }
            return after <= before
        }
    }

    /// Rescores the last 90 days with the settings as they are (`POST /v1/recompute`), waits for scoring and reloads.
    /// Offline nothing is sent. After the `202` the status stays "Rescoring — scores update in a few seconds." unless the
    /// reload ran and brought scores back: only then does it say they're rescored.
    func rescore() async {
        guard !isBusy else { return }
        rescoreDetails = nil
        rescoreFailed = false
        rescored = false
        guard isOnline else {
            failRescore(.offline, details: nil)
            return
        }
        let owner = Owner(env, generation: generation)
        rescores += 1
        let mine = rescores
        rescoring = true
        // Only this rescore ends here: a forgetting (the Demo data switch, another account) may have let another begin.
        defer { if mine == rescores { rescoring = false } }
        let now = env.clock.now()
        let from = Self.rescoreStart(ending: now)
        let previous = state.repository.history(from: from, to: now)
        do {
            try await state.source.recompute(from: from, to: now)
            guard owns(owner) else { return }
            rescoreStatus = String(localized: "Rescoring — scores update in a few seconds.")
            let accepted = env.clock.now()
            try? await env.clock.sleep(for: SyncService.rescoreDelay)
            // Offline the reload doesn't run, and nothing says rescored.
            guard owns(owner), isOnline, !Task.isCancelled else { return }
            state.repository.trendsChanged(at: env.clock.now())
            do {
                try await state.repository.refreshHistory(from: from, to: now, mode: .changed(since: accepted))
            } catch {
                return
            }
            guard owns(owner), isOnline, !Task.isCancelled else { return }
            _ = try? await state.repository.refreshDay(env.clock.now(), mode: .changed(since: accepted))
            guard owns(owner), !Task.isCancelled else { return }
            let refreshed = state.repository.history(from: from, to: now)
            guard env.isDemo || !Self.rescoreStillPending(previous: previous, refreshed: refreshed) else { return }
            rescoreStatus = String(localized: "The last 90\u{00A0}days are rescored with your settings.")
            rescored = true
            savedWrite = nil
        } catch where error.isCancellation {
            return
        } catch {
            guard owns(owner) else { return }
            failRescore(SettingsWriteFailure(error), details: error.diagnosticDetails)
        }
    }

    private func failRescore(_ kind: SettingsWriteFailure, details: String?) {
        let failure = BodySettingsFailure(rescore: kind, details: details)
        rescoreStatus = failure.message
        rescoreDetails = failure.details
        rescoreFailed = true
    }

    // MARK: saving

    /// Whose answer a write waits for: the account then, and no forgetting since.
    private struct Owner {
        let binding: AccountBinding
        let generation: Int

        @MainActor
        init(_ env: AppEnvironment, generation: Int) {
            binding = AccountBinding(env)
            self.generation = generation
        }
    }

    private func owns(_ owner: Owner) -> Bool { owner.generation == generation && owner.binding.isCurrent(in: env) }

    /// One `PATCH /v1/me`: `true` once the account holds the change or the body editor holds it in memory.
    /// - Offline nothing is sent, and it says so at once.
    /// - A refusal (`422`) says `refused`; anything else says in words what happened (`SettingsWriteFailure`).
    /// - No answer within `answerDeadline`, or the network going while it's out, is no answer: the request is cancelled.
    /// - When the change may have gone through (no answer, a `5xx`, an answer the store dropped) RYFT is asked again: if the
    ///   account then holds it (`holds`), it's "Saved." after all, as it is when a later read of the user shows it
    ///   (`settle()`). Offline, or when the question fails, the cached user is marked so the next refresh asks.
    /// - An answer for an account that's gone (a sign-out, another account, a wipe, the Demo data switch) changes nothing
    ///   here, and the write ends all the same.
    private func save(_ patch: UserPatch, as write: Write, refused: String, replayingBodyDetails: Bool = false,
                      holds: @escaping (User) -> Bool) async -> Bool {
        guard !isBusy else { return false }
        clearSaveWords(for: write)
        guard isOnline else {
            fail(write, message: SettingsWriteFailure.offline.saveMessage, details: nil)
            return false
        }
        let owner = Owner(env, generation: generation)
        writes += 1
        let mine = writes
        writing = write
        unsettled = nil
        // Only this write ends here: a forgetting (the Demo data switch, another account) may have let another begin.
        defer { if mine == writes, writing == write { writing = nil } }
        do {
            let answer = try await answer(to: patch)
            guard owns(owner) else { return false }
            writing = nil
            if answer == .differs {
                // RYFT's read after the PATCH holds another value (changed elsewhere after it): that one shows, never
                // "Saved." for this one, and nothing is rescored for it (PR #255 review, 1).
                if write.isBodyDetails { forgetBodyDetails(in: patch) }
                fail(write, message: Self.changedElsewhere, details: nil)
                return false
            }
            guard answer == .stored else {
                // No answer in time, or the store dropped it (a change of the user begun meanwhile came first): never
                // "Saved." on its word; it may have saved, and RYFT is asked what it holds.
                fail(write, message: SettingsWriteFailure.noAnswer.saveMessage, details: nil)
                return await reread(write, patch: patch, owner: owner, mine: mine, holds: holds)
            }
            if write.isBodyDetails { forgetBodyDetails(in: patch) }
            saved(write)
            return true
        } catch where error.isCancellation {
            return false
        } catch is AppState.BodyDetailsHeld where write.isBodyDetails {
            // Nothing was sent: no consent on this phone covers them (#170).
            guard owns(owner) else { return false }
            writing = nil
            holdBodyDetails(patch, owner: owner, replaying: replayingBodyDetails)
            return true
        } catch let error as APIError where write.isBodyDetails && patch.setsBodyDetails && error.gate == .consentRequired {
            guard owns(owner) else { return false }
            // RYFT says the consent doesn't cover them: sex and weight are held for this account first, before any
            // await, and only fresh evidence of a covering grant ends it (an agreement from then on, confirmed:
            // `ConsentState.bodyDetailsHeldSince`); the re-read below never does, failed or not (#170, Codex round 2).
            // What this phone knows of it is read again
            // before the consent screen is offered (the policy in force and the account's consent), so it's offered
            // only when it can help.
            let asked = env.clock.now()
            env.consent.heldBodyDetails(at: asked)
            _ = try? await env.consent.fetchConfig()
            _ = try? await state.repository.readUserBack(since: asked)
            guard owns(owner) else { return false }
            writing = nil
            holdBodyDetails(patch, owner: owner, replaying: replayingBodyDetails)
            return true
        } catch let e as APIError where e.isFieldError {
            guard owns(owner) else { return false }
            writing = nil
            fail(write, message: refused, details: e.diagnosticDetails)
            return false
        } catch {
            guard owns(owner) else { return false }
            writing = nil
            let failure = BodySettingsFailure(save: error)
            fail(write, message: failure.message, details: failure.details)
            guard failure.kind.rereads else { return false }
            return await reread(write, patch: patch, owner: owner, mine: mine, holds: holds)
        }
    }

    /// `AppState.patchUserAnswer` (what the store made of it), or `nil` when none came within `answerDeadline` or the
    /// iPhone went offline first (`SettingsWrite`, one attempt): then the request is cancelled, and a late answer is the
    /// store's alone (the rows follow it).
    private func answer(to patch: UserPatch) async throws -> Repository.PatchedUser? {
        // Whose change it is and where it goes are this step's: the request's task starts a turn later.
        let change = state.repository.userChange(), source = state.source
        do {
            return try await SettingsWrite.answer(in: env) { [state] in
                try await state.patchUserAnswer(patch, begun: change, via: source)
            }
        } catch is SettingsWrite.NoAnswer {
            return nil
        }
    }

    /// `GET /v1/me`, asked now: the page shows what RYFT holds. Holding the change, the words become "Saved.". Offline the
    /// question would wait for the network, and when it fails it has no answer: the cached user is marked instead, so the next
    /// refresh asks (`Repository.userMayDiffer`). Either way a later read of the user that holds it settles it.
    private func reread(_ write: Write, patch: UserPatch, owner: Owner, mine: Int, holds: @escaping (User) -> Bool) async -> Bool {
        unsettled = Unsettled(write: write, patch: patch, owner: owner, mine: mine, holds: holds)
        if userWatch == nil {
            userWatch = ObservationWatch(read: { [weak self] in _ = self?.state.user }, changed: { [weak self] in self?.settle() })
        }
        guard isOnline else {
            state.repository.userMayDiffer()
            return false
        }
        do {
            try await state.repository.refreshUser(mode: .changed(since: env.clock.now()))
        } catch {
            if owns(owner) { state.repository.userMayDiffer() }
            return false
        }
        settle()
        // Settled here, or by the watch while the answer was being stored.
        return owns(owner) && mine == writes && savedWrite == write
    }

    /// A change that may have saved, and what says it did: the account holding it.
    private struct Unsettled {
        let write: Write
        let patch: UserPatch
        let owner: Owner
        let mine: Int
        let holds: (User) -> Bool
    }

    /// `unsettled`, against the user as cached now (after the re-read, and on every change of it: a refresh, a pull): held,
    /// it's "Saved."; another write, account or forgetting since, and it's no longer this editor's to say.
    @discardableResult
    private func settle() -> Bool {
        guard let change = unsettled else { return false }
        guard owns(change.owner), change.mine == writes, !saving else {
            unsettled = nil
            return false
        }
        guard let user, change.holds(user) else { return false }
        unsettled = nil
        clearSaveWords(for: change.write)
        if change.write.isBodyDetails { forgetBodyDetails(in: change.patch) }
        saved(change.write)
        return true
    }

    private func clearSaveWords(for write: Write) {
        savedWrite = nil
        if write.isBodyDetails {
            bodyDetailsFailure = nil
        } else if case .birthYear = write {
            birthYearError = nil
            birthYearErrorDetails = nil
        } else {
            error = nil
            errorDetails = nil
            errorSetting = nil
            errorMissed = false
        }
    }

    private func saved(_ write: Write) {
        if (write == .sex || write == .sexAndWeight), user?.sex != nil { didSetSex?() }
        savedWrite = write
        rescoreStatus = nil
        rescoreDetails = nil
        rescoreFailed = false
        rescored = false
    }

    private func fail(_ write: Write, message: String, details: String?) {
        if write.isBodyDetails {
            bodyDetailsFailure = message
            bodyDetailsDetails = details
        } else if case .birthYear = write {
            birthYearError = message
            birthYearErrorDetails = details
        } else {
            error = message
            errorDetails = details
            errorSetting = write.setting
            errorMissed = openPages.isEmpty
        }
    }
}

#if DEBUG
extension BodySettingsEditor {
    /// Previews: a change of `setting` that never heard back once its editor sheet had gone (`errorMissed`), as a save that
    /// timed out says it; About you and Profile show it under their card.
    func seedMissedFailureForPreview(_ setting: BodySetting) {
        fail(.value(setting, setting.range.lowerBound), message: SettingsWriteFailure.noAnswer.saveMessage, details: nil)
        errorMissed = true
    }
}
#endif

// MARK: - check sync

/// One signal's result in Check sync (design.md §4.4): what HealthKit showed, not words (`TrackerCheckText`).
enum SignalCheck: Equatable, Sendable {
    /// Queued, then while the probe reads (D2 K1).
    case waiting, checking
    /// From the tracker: a nightly signal since last night began, any other within 48 h.
    case arrived(Date)
    /// A nightly signal the tracker shares (`yes`) whose newest record is from before last night began.
    case notLastNight(lastSeen: Date)
    /// Expected: the catalog says the tracker doesn't share it (D2 K3).
    case notShared
    /// Neutral: `partial` or `unverified` without data, workouts without a workout, stages without sleep.
    case notSeenYet
    /// Neutral: this tracker should send it, but another selected one did (the platform takes one source per hour
    /// or night). Its code is `not_seen`.
    case elsewhere(app: String)
    /// Unexpected: the catalog says `yes` and nothing came (D2 K4). `visible`: RYFT sees the type from another
    /// source, so it may read it; otherwise RYFT can't tell "not allowed to read" from "nobody wrote it" (§4.5).
    case missing(visible: Bool)

    /// What `devices.check` and Report a problem keep (§4.7): no times, no names.
    var code: String? {
        switch self {
        case .waiting, .checking: return nil
        case .arrived: return "arrived"
        case .notLastNight: return "not_last_night"
        case .notShared: return "not_shared"
        case .notSeenYet, .elsewhere: return "not_seen"
        case .missing(let visible): return visible ? "missing_visible" : "missing_unknown"
        }
    }

    var isMissing: Bool { if case .missing = self { return true } else { return false } }
    var isArrived: Bool { if case .arrived = self { return true } else { return false } }
    var isNotLastNight: Bool { if case .notLastNight = self { return true } else { return false } }
}

/// One tracker's check: a row per signal in `TrackerSignal` order, and what they add up to.
struct TrackerCheck: Equatable, Sendable, Identifiable {
    /// First match wins: checking › cantRead › unknownTracker › unidentified › silent › needsFix › nightMissing › ok.
    enum Overall: String, Equatable, Sendable {
        case checking, ok, nightMissing = "night_missing", needsFix = "needs_fix", silent
        case cantRead = "cant_read", unknownTracker = "unknown_tracker"
        /// An Apple device: Apple Health has records from Apple devices RYFT can't tell apart (no device model), so
        /// nothing is claimed (design.md §10).
        case unidentified
    }

    struct Row: Equatable, Sendable, Identifiable {
        let signal: TrackerSignal
        var check: SignalCheck
        var id: TrackerSignal { signal }
    }

    let trackerID: String
    /// What the text calls it: the vendor's app ("Garmin Connect"), an Apple device ("Apple Watch", "iPhone"), else
    /// the tracker's name; nil for Other.
    let app: String?
    var overall: Overall
    var rows: [Row]
    /// D2's "4 of 6 expected signals are arriving": the rows that arrived, missed last night or should arrive and
    /// don't. `no`, `partial` and `unverified` without data don't count; data beats the catalog, so they do once
    /// they arrive.
    var expected: Int
    var arriving: Int
    /// Signals that arrived although the catalog says `no` (catalog drift, logged by the model).
    var drift: [TrackerSignal] = []

    var id: String { trackerID }
    var needsFix: Int { rows.filter(\.check.isMissing).count }
    /// Rows and counts that mean something (not silent, can't read, Other or unidentified).
    var isCounted: Bool { [.ok, .needsFix, .nightMissing].contains(overall) }
}

/// The §4.4 table, pure: the probe's samples in, one tracker's check out.
enum TrackerCheckRules {
    /// How far back the check looks.
    static let window: TimeInterval = 48 * 3_600
    /// A night's signals: one older than when last night began didn't come last night.
    static let nightly: Set<TrackerSignal> = [.hrv, .restingHR, .sleep, .sleepStages, .respiratoryRate, .spo2]
    /// Before this hour the night is still being written: the one before is "last night".
    static let wakeHour = 8
    /// What the probe asks HealthKit about (stages come with sleep).
    static var streams: [HealthStream] { TrackerSignal.allCases.compactMap(\.stream) }

    /// When last night began: 18:00 the evening before; from midnight until 08:00, the evening
    /// before that, since tonight isn't over yet.
    static func lastNightStart(before now: Date, calendar: Calendar = .current) -> Date {
        let yesterday = DayFormat.shift(now, days: -1, calendar: calendar)
        let start = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: yesterday) ?? yesterday
        guard calendar.component(.hour, from: now) < wakeHour else { return start }
        return calendar.date(byAdding: .day, value: -1, to: start) ?? start
    }

    /// Before the probe answers: every row waiting (Other's and the can't-read trackers' rows come with the result).
    static func waiting(_ tracker: Tracker) -> TrackerCheck {
        let rows = tracker.integration == .none ? [] : TrackerSignal.allCases.map { TrackerCheck.Row(signal: $0, check: .waiting) }
        return TrackerCheck(trackerID: tracker.id, app: name(tracker), overall: .checking, rows: rows, expected: 0, arriving: 0)
    }

    /// `catalog` matches sources to trackers (T1's `match`); `alongside` are the other selected trackers, whose data
    /// makes a gap here `elsewhere` instead of `missing`. Samples from RYFT itself never count.
    static func classify(_ tracker: Tracker, samples: [SourceSample], visible: Set<HealthStream>,
                         now: Date, calendar: Calendar = .current,
                         catalog: TrackerCatalog, alongside: [Tracker] = []) -> TrackerCheck {
        let catalog = including(tracker, in: catalog)
        let since = now.addingTimeInterval(-window)
        let recent = samples.filter { $0.newest >= since && !HealthProbe.isRYFT($0.source) }
        switch tracker.integration {
        case .none:
            return TrackerCheck(trackerID: tracker.id, app: name(tracker), overall: .cantRead, rows: [], expected: 0, arriving: 0)
        case .unknown:
            return unknown(tracker, recent: recent, catalog: catalog)
        case .appleBuiltin, .vendorApp:
            break
        }
        let mine = recent.filter { catalog.match($0.source)?.id == tracker.id }
        if mine.isEmpty, tracker.integration == .appleBuiltin, recent.contains(where: isAnonymousApple) {
            return TrackerCheck(trackerID: tracker.id, app: name(tracker), overall: .unidentified,
                                rows: TrackerSignal.allCases.map { TrackerCheck.Row(signal: $0, check: .notSeenYet) },
                                expected: 0, arriving: 0)
        }
        let night = lastNightStart(before: now, calendar: calendar)
        let others = alongside.filter { $0.id != tracker.id }
        let rows = TrackerSignal.allCases.map { signal in
            TrackerCheck.Row(signal: signal, check: check(signal, of: tracker, mine: mine, recent: recent, visible: visible,
                                                          night: night, catalog: catalog, others: others))
        }
        let overall: TrackerCheck.Overall
        if mine.isEmpty {
            overall = .silent
        } else if rows.contains(where: \.check.isMissing) {
            overall = .needsFix
        } else if rows.contains(where: \.check.isNotLastNight) {
            overall = .nightMissing
        } else {
            overall = .ok
        }
        let drift = rows.filter { $0.check.isArrived && tracker.capabilities[$0.signal] == .no }.map(\.signal)
        return TrackerCheck(trackerID: tracker.id, app: name(tracker), overall: overall, rows: rows,
                            expected: rows.filter { $0.check.isArrived || $0.check.isNotLastNight || $0.check.isMissing }.count,
                            arriving: rows.filter(\.check.isArrived).count, drift: drift)
    }

    /// Without a selection: the trackers whose sources wrote in the window, in picker order; the iPhone only when
    /// nothing else did; Other when nothing matched.
    static func seen(_ samples: [SourceSample], catalog: TrackerCatalog, now: Date) -> [Tracker] {
        let since = now.addingTimeInterval(-window)
        let ids = Set(samples.filter { $0.newest >= since && !HealthProbe.isRYFT($0.source) }
            .compactMap { catalog.match($0.source)?.id })
        let found = catalog.trackers.filter { ids.contains($0.id) && $0.id != "iphone" }
        if !found.isEmpty { return found }
        return [catalog.tracker(ids.contains("iphone") ? "iphone" : "other")].compactMap { $0 }
    }

    /// The name in the text: the vendor's app; an Apple device by what it is (the catalog's `app_name` for them is
    /// the companion app, "Watch" or "Health", which no sentence should ask to open); nil for Other.
    private static func name(_ tracker: Tracker) -> String? {
        switch tracker.integration {
        case .vendorApp: return tracker.appName ?? tracker.name
        case .appleBuiltin: return tracker.id == "iphone" ? "iPhone" : tracker.name
        case .none: return tracker.name
        case .unknown: return nil
        }
    }

    /// A record from an Apple device that didn't say which (no device model): neither the watch nor the iPhone.
    private static func isAnonymousApple(_ sample: SourceSample) -> Bool {
        (sample.source.bundleID ?? "").lowercased().hasPrefix("com.apple.health.") && sample.source.deviceModel == nil
    }

    // swiftlint:disable:next function_parameter_count
    private static func check(_ signal: TrackerSignal, of tracker: Tracker, mine: [SourceSample], recent: [SourceSample],
                              visible: Set<HealthStream>, night: Date, catalog: TrackerCatalog,
                              others: [Tracker]) -> SignalCheck {
        let capability = tracker.capabilities[signal] ?? .unverified
        let newest: Date?
        if signal == .sleepStages {
            // Stages are a detail of sleep: nothing to judge without a night.
            let sleep = mine.filter { $0.stream == .sleep }
            guard !sleep.isEmpty else { return .notSeenYet }
            newest = sleep.filter { $0.hasStages == true }.map(\.newest).max()
        } else {
            newest = mine.filter { $0.stream == signal.stream }.map(\.newest).max()
        }
        if let newest {
            // Only a night the tracker promises can be missing: never the iPhone's, never a partly shared signal.
            let late = nightly.contains(signal) && newest < night && capability == .yes && tracker.id != "iphone"
            return late ? .notLastNight(lastSeen: newest) : .arrived(newest)
        }
        switch capability {
        case .no:
            return .notShared
        case .partial, .unverified:
            return .notSeenYet
        case .yes:
            // A day without a workout is no gap.
            if signal == .workouts { return .notSeenYet }
            if signal == .sleepStages { return .missing(visible: true) }
            let elsewhere = others.first { other in
                recent.contains { $0.stream == signal.stream && catalog.match($0.source)?.id == other.id }
            }
            if let elsewhere, let app = name(elsewhere) { return .elsewhere(app: app) }
            return .missing(visible: signal.stream.map(visible.contains) ?? false)
        }
    }

    /// Other (D2 C4): rows only for what apps the catalog doesn't know sent; nothing is promised, so nothing is
    /// missing.
    private static func unknown(_ tracker: Tracker, recent: [SourceSample], catalog: TrackerCatalog) -> TrackerCheck {
        let unmatched = recent.filter { catalog.match($0.source) == nil }
        let rows: [TrackerCheck.Row] = TrackerSignal.allCases.compactMap { signal in
            let newest = signal == .sleepStages
                ? unmatched.filter { $0.stream == .sleep && $0.hasStages == true }.map(\.newest).max()
                : unmatched.filter { $0.stream == signal.stream }.map(\.newest).max()
            return newest.map { TrackerCheck.Row(signal: signal, check: .arrived($0)) }
        }
        return TrackerCheck(trackerID: tracker.id, app: nil, overall: .unknownTracker, rows: rows,
                            expected: rows.count, arriving: rows.count)
    }

    /// A tracker from another copy of the catalog still matches its own sources.
    private static func including(_ tracker: Tracker, in catalog: TrackerCatalog) -> TrackerCatalog {
        guard catalog.tracker(tracker.id) == nil else { return catalog }
        return TrackerCatalog(version: catalog.version, trackers: [tracker] + catalog.trackers, healthAccess: catalog.healthAccess)
    }
}

/// Check sync's words (ui.md §5.7, design.md §4.5): what RYFT can know, never "denied". In the screen's language:
/// the app's own (`.main`), or a preview's `\.locale` (`String(localized:)` alone ignores that).
struct TrackerCheckText {
    let bundle: Bundle
    let locale: Locale

    init(locale: Locale = .autoupdatingCurrent) {
        self.locale = locale
        bundle = .strings(for: locale)
    }

    private func s(_ value: String.LocalizationValue) -> String {
        String(localized: value, bundle: bundle, locale: locale)
    }

    /// A row's name.
    func name(_ signal: TrackerSignal) -> String {
        switch signal {
        case .heartRate: return s("Heart rate")
        case .hrv: return s("HRV")
        case .restingHR: return s("Resting heart rate")
        case .sleep: return s("Sleep")
        case .sleepStages: return s("Sleep stages")
        case .respiratoryRate: return s("Breathing rate")
        case .spo2: return s("Blood oxygen")
        case .workouts: return s("Workouts")
        case .steps: return s("Steps")
        }
    }

    /// Inside a sentence: "RYFT can read resting heart rate, but …".
    func phrase(_ signal: TrackerSignal) -> String {
        switch signal {
        case .heartRate: return s("heart rate")
        case .hrv: return s("HRV")
        case .restingHR: return s("resting heart rate")
        case .sleep: return s("sleep")
        case .sleepStages: return s("sleep stages")
        case .respiratoryRate: return s("breathing rate")
        case .spo2: return s("blood oxygen")
        case .workouts: return s("workouts")
        case .steps: return s("steps")
        }
    }

    /// The row's trailing result: real clock times, never "x min ago".
    func result(_ check: SignalCheck, signal: TrackerSignal, app: String?, now: Date, calendar: Calendar = .current) -> String {
        switch check {
        case .waiting: return s("waiting…")
        case .checking: return s("checking…")
        case .arrived(let date):
            if signal == .sleep || signal == .sleepStages,
               date >= TrackerCheckRules.lastNightStart(before: now, calendar: calendar) {
                return s("last night")
            }
            return calendar.isDate(date, inSameDayAs: now) ? s("last \(Fmt.time(date, locale: locale))") : time(date, now: now, calendar: calendar)
        case .notLastNight(let date): return time(date, now: now, calendar: calendar)
        case .notShared: return app.map { s("Not shared by \($0)") } ?? s("Not shared")
        case .notSeenYet: return s("not seen yet")
        case .elsewhere(let other): return s("from \(other) instead")
        case .missing: return s("should arrive, nothing yet")
        }
    }

    /// `SyncLine.dataTime` in this language: "Yesterday 22:10", "Tue 22:10", then the date.
    private func time(_ date: Date, now: Date, calendar: Calendar) -> String {
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return s("Yesterday \(Fmt.time(date, locale: locale))")
        }
        let style = now.timeIntervalSince(date) < 6 * 86_400
            ? Date.FormatStyle(locale: locale).weekday(.abbreviated).hour().minute()
            : Date.FormatStyle(locale: locale).day().month(.abbreviated).hour().minute()
        return date.formatted(style)
    }

    /// VoiceOver's value for a row.
    func spoken(_ check: SignalCheck, signal: TrackerSignal, app: String?, now: Date) -> String {
        let result = result(check, signal: signal, app: app, now: now)
        switch check {
        case .waiting: return s("Waiting")
        case .checking: return s("Checking")
        case .arrived: return s("Arriving, \(result)")
        case .notLastNight: return s("Not since last night, last seen \(result)")
        case .notShared: return s("\(result), expected")
        case .notSeenYet: return s("Not seen yet")
        case .elsewhere: return result
        case .missing: return s("Should arrive, nothing yet. Fix available")
        }
    }

    /// "4 of 6 expected signals are arriving." and, with gaps, "2 need a fix."
    func summary(expected: Int, arriving: Int, needsFix: Int) -> String {
        let count = s("\(arriving) of \(expected) expected signals are arriving.")
        guard needsFix > 0 else { return count }
        return count + " " + s("\(needsFix) need a fix.")
    }

    /// The one announcement when the check is done: the counts of the trackers that have them, then what a silent
    /// tracker's card says.
    func announcement(_ checks: [TrackerCheck]) -> String {
        var parts = [s("Check finished.")]
        let counted = checks.filter(\.isCounted)
        if !counted.isEmpty {
            parts.append(summary(expected: counted.reduce(0) { $0 + $1.expected },
                                 arriving: counted.reduce(0) { $0 + $1.arriving },
                                 needsFix: counted.reduce(0) { $0 + $1.needsFix }))
        }
        parts += checks.filter { $0.overall == .silent }.map(silent)
        return parts.joined(separator: " ")
    }

    /// The fix's first sentence (§4.5): one signal with what RYFT can know about it, or several.
    func fixLead(_ check: TrackerCheck) -> String {
        let app = check.app ?? check.trackerID
        let missing = check.rows.filter(\.check.isMissing)
        guard missing.count == 1, let row = missing.first else {
            if check.trackerID == "apple_watch" || check.trackerID == "iphone" {
                return s("Several signals should arrive from \(app) and don't.")
            }
            return s("Several signals should arrive and don't. The cause is usually one permission in \(app).")
        }
        if row.check == .missing(visible: true) {
            return s("RYFT can read \(phrase(row.signal)), but none came from \(app) in the last 2\u{00A0}days.")
        }
        return s("RYFT doesn't see any \(phrase(row.signal)) in Apple Health. Either RYFT isn't allowed to read it, or \(app) isn't writing it.")
    }

    /// K5: nothing from the tracker. An app to open; an Apple device to wear; Other without a name.
    func silent(_ check: TrackerCheck) -> String {
        switch check.trackerID {
        case "iphone":
            return s("Nothing from this iPhone in the last 2\u{00A0}days. Carry it with you for a while, then tap Check again.")
        case "apple_watch":
            return s("No data from your Apple Watch yet. Wear it and keep it near your iPhone so it syncs, then tap Check again.")
        default:
            guard let app = check.app else {
                return s("No data from your tracker's app yet. Open it and let it sync, then tap Check again.")
            }
            return s("No data from \(app) yet. Open \(app) and let it sync, then tap Check again.")
        }
    }

    /// An Apple device RYFT can't tell apart from the others: neutral, nothing to fix.
    var unidentified: String {
        s("Apple Health has data from an Apple device, but RYFT can't tell which one. Nothing to fix here.")
    }
}

/// What the last check found, for the signed-in account: codes only (design.md §4.7). Report a problem sends it
/// as `sync_check`; Devices & sync (T2) reads it for "Last checked". `CachedDocument` "devices.check", wiped with
/// the account's other documents on sign-out. Entries, not a dictionary: the cache's snake-case coder would rename
/// dictionary keys.
struct TrackerCheckRecord: Codable, Equatable, Sendable {
    struct Entry: Codable, Equatable, Sendable {
        let tracker: String
        /// A `TrackerSignal` raw value, or "overall".
        let signal: String
        let code: String
    }

    static let documentKey = "devices.check"
    /// Diagnostics leave an older check out: it no longer says how the sync is.
    static let reportAge: TimeInterval = 14 * 86_400

    let account: String
    let at: Date
    let entries: [Entry]

    init(account: String, at: Date, checks: [TrackerCheck]) {
        self.account = account
        self.at = at
        entries = checks.flatMap { check in
            [Entry(tracker: check.trackerID, signal: "overall", code: check.overall.rawValue)]
                + check.rows.compactMap { row in
                    row.check.code.map { Entry(tracker: check.trackerID, signal: row.signal.rawValue, code: $0) }
                }
        }
    }

    /// "checked 2026-10-22", then per tracker "garmin needs_fix heart_rate=arrived hrv=not_shared …": ids and codes,
    /// the check's day, never a time of day or a source's name.
    var lines: [String] {
        var order: [String] = []
        var byTracker: [String: [Entry]] = [:]
        for entry in entries {
            if byTracker[entry.tracker] == nil { order.append(entry.tracker) }
            byTracker[entry.tracker, default: []].append(entry)
        }
        return ["checked \(DayFormat.string(from: at))"] + order.map { tracker in
            let list = byTracker[tracker] ?? []
            let overall = list.first { $0.signal == "overall" }?.code ?? "-"
            return ([tracker, overall] + list.filter { $0.signal != "overall" }.map { "\($0.signal)=\($0.code)" })
                .joined(separator: " ")
        }
    }

    /// Demo data's last check: in memory, never in the account's store.
    @MainActor static var demo: TrackerCheckRecord?

    /// The signed-in account's last check (demo data's own in demo mode); nothing for another account.
    @MainActor static func load(_ env: AppEnvironment) -> TrackerCheckRecord? {
        if env.isDemo { return demo }
        guard let account = env.auth.accountID,
              let record = env.persistence.document(Self.self, key: documentKey), record.account == account else { return nil }
        return record
    }

    /// What diagnostics carry (Report a problem, Copy diagnostics): the last check, unless it's over 14 days old.
    /// It names tracker ids, so it goes with `devices.setup` on, like `trackers`.
    @MainActor static func forReport(_ env: AppEnvironment) -> TrackerCheckRecord? {
        guard env.flags.isOn(.devicesSetup) else { return nil }
        return load(env).flatMap { env.clock.now().timeIntervalSince($0.at) <= reportAge ? $0 : nil }
    }
}

/// Check sync (ui.md §5): the selected trackers, what HealthKit has from each in the last 48 h, and the fix for
/// what's missing. Only the user starts it, in the foreground: on appearance and with Check again. The reads run in
/// `HealthProbe`, off the main actor.
@MainActor
@Observable
final class TrackerCheckModel {
    enum Phase: Equatable {
        case idle, running, done
        /// RYFT never asked for Health access (D2 K9).
        case notAsked
        /// Apple Health was put off with "Not now" (`Settings.healthIntroDeclined`) and this check keeps to it
        /// (`keepsHealthDecline`): nothing read, nothing asked; Today's Connect Apple Health is the way back (RFT-192 D2).
        case healthDeferred
        /// No Apple Health on this device.
        case unavailable
        /// The phone is locked (protected data): unlock and check again.
        case locked
        case failed
    }

    let catalog: TrackerCatalog
    /// The selection, in its order (resolved once; it doesn't change under the screen).
    let selection: [Tracker]
    /// What the cards show: the selection; without one, the trackers seen in Apple Health by the latest run.
    private(set) var trackers: [Tracker]
    private(set) var phase: Phase = .idle
    private(set) var checks: [TrackerCheck]
    /// Types RYFT sees from any source but itself.
    private(set) var visible: Set<HealthStream> = []
    private(set) var checkedAt: Date?

    @ObservationIgnored private let env: AppEnvironment
    @ObservationIgnored private let health: HealthStore
    @ObservationIgnored private var started = false
    /// Tracker setup's check (onboarding, and its sheet from Today): after "Not now" on Apple Health it neither probes
    /// nor asks iOS. Profile's and Today's own Check sync don't: their Allow access is an explicit request (plan D1).
    @ObservationIgnored private let keepsHealthDecline: Bool

    /// `trackers`: catalog ids (`TrackerSelectionStore.trackers` once T2 lands); unknown ids are dropped.
    init(env: AppEnvironment, health: HealthStore, trackers ids: [String], catalog: TrackerCatalog? = nil,
         keepsHealthDecline: Bool = false) {
        let catalog = catalog ?? env.trackerCatalog
        var seen = Set<String>()
        let chosen = ids.filter { seen.insert($0).inserted }.compactMap(catalog.tracker)
        self.env = env
        self.health = health
        self.keepsHealthDecline = keepsHealthDecline
        self.catalog = catalog
        selection = chosen
        trackers = chosen
        checks = chosen.map(TrackerCheckRules.waiting)
    }

    /// The one place that picks the store: in demo mode the `-RyftSyncCheck` scenario's (Debug), else the
    /// Garmin-like or Apple Watch one, never this iPhone's Health; otherwise `env.health`.
    static func make(env: AppEnvironment, trackers: [String], keepsHealthDecline: Bool = false) -> TrackerCheckModel {
        guard env.isDemo else {
            return TrackerCheckModel(env: env, health: env.health, trackers: trackers, keepsHealthDecline: keepsHealthDecline)
        }
        let requested = SyncCheckScenario.requested
        let scenario = requested ?? (trackers.contains("garmin") ? .garmin : .appleWatch)
        return TrackerCheckModel(env: env, health: scenario.store(now: env.clock.now()),
                                 trackers: requested?.trackers ?? trackers)
    }

    var isRunning: Bool { phase == .running }
    var now: Date { env.clock.now() }
    /// No connection, outside demo data: RYFT can't be reached, though the check (Apple Health on this iPhone) still runs.
    var isOffline: Bool { !(env.isDemo || env.connectivity.isOnline) }
    /// Totals over the trackers with counts.
    var expected: Int { checks.filter(\.isCounted).reduce(0) { $0 + $1.expected } }
    var arriving: Int { checks.filter(\.isCounted).reduce(0) { $0 + $1.arriving } }
    var needsFix: Int { checks.reduce(0) { $0 + $1.needsFix } }
    /// The strong hint (§4.5): not one type visible, not even the iPhone's steps, so RYFT *may* not be allowed to
    /// read at all. Never "is".
    var mayNotRead: Bool { phase == .done && visible.isEmpty }
    /// K7, last on the screen: whenever a tracker is silent or has an unexpected gap.
    var showsPermissionCard: Bool {
        phase == .done && (mayNotRead || checks.contains { $0.overall == .silent || $0.needsFix > 0 })
    }

    /// On appearance: once per screen.
    func start(stagger: Bool) async {
        guard !started else { return }
        await run(stagger: stagger)
    }

    /// Reads HealthKit and classifies. `stagger` shows the rows top-down, 150 ms apart (off under Reduce Motion).
    func run(stagger: Bool = false) async {
        guard phase != .running else { return }
        // Before the first await, so a second tap can't start another run.
        started = true
        // Before anything touches HealthKit, `accessStatus()` included.
        guard !healthDeferred else { phase = .healthDeferred; return }
        phase = .running
        let account = env.auth.accountID
        guard health.isAvailable else { phase = .unavailable; return }
        guard await health.accessStatus() != .notAsked else { phase = .notAsked; return }
        checks = Self.checking(trackers)
        let now = env.clock.now()
        do {
            let found = try await HealthProbe(health: health)
                .run(TrackerCheckRules.streams, since: now.addingTimeInterval(-TrackerCheckRules.window))
            visible = found.visible
            if selection.isEmpty {
                // Every run looks again: a tracker that synced since the last one is found now.
                trackers = TrackerCheckRules.seen(found.samples, catalog: catalog, now: now)
                checks = Self.checking(trackers)
            }
            let results = trackers.map {
                TrackerCheckRules.classify($0, samples: found.samples, visible: found.visible, now: now,
                                           catalog: catalog, alongside: trackers)
            }
            if stagger { await reveal(results) }
            checks = results
            checkedAt = now
            phase = .done
            results.forEach { HealthProbe.logDrift(tracker: $0.trackerID, signals: $0.drift) }
            save(results, at: now, account: account)
        } catch {
            checks = trackers.map(TrackerCheckRules.waiting)
            phase = ProtectedData.isLocked(error) ? .locked : .failed
        }
    }

    /// K9's Allow access: the system prompt, then the check. Never while this check keeps a "Not now": that request is
    /// Today's Connect Apple Health.
    func requestAccess() async {
        let owner = AccountBinding(env)
        if !healthDeferred { await HealthBootstrap.requestAccess(in: env, using: health) }
        guard owner.isCurrent(in: env), !Task.isCancelled, !env.auth.isLeaving else { return }
        await run()
    }

    /// "Not now" on Apple Health holds for this check (`keepsHealthDecline`); demo data has no decline.
    private var healthDeferred: Bool {
        keepsHealthDecline && !env.isDemo && env.settings.healthIntroDeclined
    }

    private static func checking(_ trackers: [Tracker]) -> [TrackerCheck] {
        trackers.map { tracker in
            var check = TrackerCheckRules.waiting(tracker)
            for i in check.rows.indices { check.rows[i].check = .checking }
            return check
        }
    }

    /// Each row's result 150 ms after its predecessor's, so the list reads top-down; a cancelled screen skips it.
    private func reveal(_ results: [TrackerCheck]) async {
        for (i, result) in results.enumerated() where i < checks.count && checks[i].trackerID == result.trackerID {
            for row in result.rows {
                guard let j = checks[i].rows.firstIndex(where: { $0.signal == row.signal }) else { continue }
                guard (try? await env.clock.sleep(for: .milliseconds(150))) != nil else { return }
                checks[i].rows[j].check = row.check
            }
        }
    }

    /// Only for the account the check began under: a sign-out or switch meanwhile keeps nothing.
    private func save(_ results: [TrackerCheck], at date: Date, account: String?) {
        if env.isDemo {
            TrackerCheckRecord.demo = TrackerCheckRecord(account: "demo", at: date, checks: results)
            return
        }
        guard let account, env.auth.accountID == account else { return }
        env.persistence.saveDocument(TrackerCheckRecord(account: account, at: date, checks: results),
                                     key: TrackerCheckRecord.documentKey, at: date)
    }

    /// Previews and screenshots: the screen in one state, without reading.
    func stage(_ phase: Phase, checks: [TrackerCheck]? = nil, visible: Set<HealthStream>? = nil) {
        started = true
        self.phase = phase
        if let checks { self.checks = checks }
        if let visible { self.visible = visible }
        if phase == .running {
            self.checks = trackers.map { tracker in
                var check = TrackerCheckRules.waiting(tracker)
                for i in check.rows.indices where i < 3 { check.rows[i].check = i < 2 ? .arrived(now) : .checking }
                return check
            }
        }
    }
}

// MARK: - report a problem

/// What a report is about when it comes from an error's Details (ui.md §5.3: the chip and the prefill).
struct ReportContext: Equatable, Sendable {
    /// The resource's name as Details shows it ("Today").
    let resource: String
    /// "503", or "No response" for a transport failure or timeout.
    let status: String
    /// Exactly as the platform sent it; it goes into `request_ids`.
    let requestID: String?
    /// The error body's `code` (`consent_required`), if any.
    var code: String?

    /// "403 consent_required".
    var statusText: String { [status, code ?? ""].filter { !$0.isEmpty }.joined(separator: " ") }
}

/// The install a report comes from: the top-level fields of `POST /v1/feedback`, and the locale.
struct FeedbackAbout: Equatable, Sendable {
    var appVersion: String
    var build: String
    var deviceModel: String
    var osVersion: String
    /// "de_DE": which strings the reporter saw.
    var locale: String

    @MainActor static var current: FeedbackAbout {
        FeedbackAbout(appVersion: AppInfo.marketingVersion, build: AppInfo.build, deviceModel: AppInfo.deviceModel,
                      osVersion: AppInfo.osVersion, locale: Locale.current.identifier)
    }
}

/// The sync as a report carries it: the phase, the queue and the backlog, and per data type how many records went
/// up on how many days, with the newest record's **day** only (a time of day from Apple Health can be a wake time).
struct FeedbackSync: Equatable, Sendable {
    struct Stream: Equatable, Sendable {
        /// `HealthStream.anchorID` ("sleep", "heartRate").
        let id: String
        let records: Int
        let days: Int
        /// Only its day is sent.
        let newest: Date?
        /// Records the platform would have refused, left out (`StreamProgress.invalid`); in the line when there are any.
        var invalid = 0
    }

    var phase = SyncEngineState.Phase.idle.rawValue
    var recentDone = false
    var backfillDone = false
    var running = false
    var queued = false
    var backlogBytes = 0
    var streams: [Stream] = []
}

extension FeedbackSync {
    /// The engine's state and Sync details' rows, in the order the engine drains them.
    init(engine: SyncEngineState, backlogBytes: Int?, running: Bool, queued: Bool,
         streams: [SyncDetailsModel.StreamRow]) {
        self.init(phase: engine.phase.rawValue, recentDone: engine.recentDone, backfillDone: engine.backfillDone,
                  running: running, queued: queued, backlogBytes: backlogBytes ?? 0,
                  streams: streams.map { row in
                      Stream(id: row.id, records: row.progress?.sent ?? 0, days: row.progress?.days.count ?? 0,
                             newest: row.progress?.newest, invalid: row.progress?.invalid ?? 0)
                  })
    }
}

/// `POST /v1/feedback` within API.md's limits: message 1–4000 characters, the four strings up to 64, at most
/// 20 request IDs of up to 64, diagnostics up to 32 KiB of JSON.
///
/// The diagnostics go through an allow-list: the keys in `keys`, each value built from one line template of
/// counts, statuses, codes, IDs, days and request times. Never a health value, never a time of day from Apple
/// Health, never a query string, never free text (Sync details' support text isn't sent).
enum FeedbackPayload {
    static let maxMessage = 4000
    static let maxField = 64
    static let maxRequestIDs = 20
    static let maxDiagnosticsBytes = 32 * 1024
    /// The last requests sent along (`APIStatus` keeps as many).
    static let maxRequests = 20
    /// Every key `diagnostics` may carry.
    static let keys: Set<String> = ["requests", "resources", "sync", "gates", "flags", "locale", "report_context", "trackers",
                                    "sync_check", "agree"]

    /// Characters as the platform counts them (Unicode scalars: Go's runes).
    static func length(_ text: String) -> Int { text.unicodeScalars.count }

    // swiftlint:disable:next function_parameter_count
    static func make(message: String, category: FeedbackCategory, includeDiagnostics: Bool,
                     requests: [APIStatus.RequestFailure], resources: [ReadResource: ResourceState] = [:],
                     sync: FeedbackSync, gates: Set<APIErrorCode>,
                     flags: [String: Bool], trackers: [String]? = nil, syncCheck: [String]? = nil,
                     agree: String? = nil, context: ReportContext?, about: FeedbackAbout) -> FeedbackPost {
        let text = clipped(message.trimmingCharacters(in: .whitespacesAndNewlines), to: maxMessage)
        // Off: nothing is attached but the message (ui.md §5.2).
        guard includeDiagnostics else { return FeedbackPost(message: text, category: category) }
        return FeedbackPost(message: text, category: category,
                            appVersion: clipped(about.appVersion, to: maxField),
                            build: clipped(about.build, to: maxField),
                            deviceModel: clipped(about.deviceModel, to: maxField),
                            osVersion: clipped(about.osVersion, to: maxField),
                            requestIds: requestIDs(context: context, requests: requests, resources: resources),
                            diagnostics: diagnostics(requests: requests, resources: resources, sync: sync,
                                                     gates: gates, flags: flags, trackers: trackers, syncCheck: syncCheck,
                                                     agree: agree, context: context, locale: about.locale))
    }

    /// The context's ID first, then the failed requests' IDs (newest first), then the resources' last errors'
    /// (`ReadResource` order): each once, 1–64 bytes, at most 20.
    static func requestIDs(context: ReportContext?, requests: [APIStatus.RequestFailure],
                           resources: [ReadResource: ResourceState] = [:]) -> [String] {
        let failed = requests.filter { !(200..<300).contains($0.status) }.compactMap(\.requestID)
        let lastErrors = ReadResource.allCases.compactMap { resources[$0]?.lastError?.requestID }
        var seen = Set<String>()
        let ids = ([context?.requestID].compactMap { $0 } + failed + lastErrors)
            .filter { !$0.isEmpty && $0.utf8.count <= maxField && seen.insert($0).inserted }
        return Array(ids.prefix(maxRequestIDs))
    }

    /// One request: "GET /v1/sleep/plan 200 - 01a14ffa-eb7c-73e3-9cf9-262c70d5ed9c 2026-10-21T18:12:03Z 412ms"
    /// (method, path through `redactedPath`, status, code, request ID, time, and the duration when measured).
    static func line(_ r: APIStatus.RequestFailure) -> String {
        var line = "\(r.method) \(redactedPath(r.path)) \(r.status) \(r.code ?? "-") \(r.requestID ?? "-") \(r.date.ISO8601Format())"
        if let ms = duration(of: r) { line += " \(ms)ms" }
        return line
    }

    /// How long the round trip took, as `APIClient` measured it (nil: not measured).
    static func duration(of request: APIStatus.RequestFailure) -> Int? { request.durationMs }

    /// What the app read, one line per resource (`ReadResource` order): "today 2026-10-21T14:05:12Z - - -",
    /// "me 2026-10-21T13:58:02Z 503 - 01a14ffa-…" (resource, last loaded, then the last error's status, code and
    /// request ID). From the read pipeline's record and nothing else: no counts, no retry times.
    static func resourceLines(_ states: [ReadResource: ResourceState]) -> [String] {
        ReadResource.allCases.map { resource in
            let state = states[resource] ?? ResourceState()
            let error = state.lastError
            return [resource.rawValue, state.fetchedAt.map { $0.ISO8601Format() } ?? "-", error?.statusText ?? "-",
                    error?.code ?? "-", error?.requestID ?? "-"].joined(separator: " ")
        }
    }

    /// The sync, one line each:
    /// "phase incremental · recent true · backfill true"
    /// "queue running false · queued false · backlog 0 B"
    /// "stream sleep · 412 rec · 31 days · newest 2026-10-21" (or "newest -")
    static func syncLines(_ sync: FeedbackSync) -> [String] {
        ["phase \(sync.phase) · recent \(sync.recentDone) · backfill \(sync.backfillDone)",
         "queue running \(sync.running) · queued \(sync.queued) · backlog \(sync.backlogBytes) B"]
            + sync.streams.map { s in
                "stream \(s.id) · \(s.records) rec · \(s.days) days · newest \(s.newest.map(DayFormat.string) ?? "-")"
                    + (s.invalid > 0 ? " · invalid \(s.invalid)" : "")
            }
    }

    // swiftlint:disable function_parameter_count
    /// The allow-list: `requests` (newest first), `resources`, `sync`, `gates`, `flags`, `locale`, with
    /// `devices.setup` on `trackers` (catalog ids, "garmin,oura", never a device's name), after a Check sync
    /// `sync_check` (`TrackerCheckRecord.lines`: tracker ids and result codes), after an Agree and continue `agree`
    /// (`AgreeTiming.text`: durations, statuses and counts) and, from an error's Details, `report_context`. Over 32 KiB
    /// the oldest requests go first, then resources and sync.
    static func diagnostics(requests: [APIStatus.RequestFailure], resources: [ReadResource: ResourceState],
                            sync: FeedbackSync, gates: Set<APIErrorCode>, flags: [String: Bool],
                            trackers: [String]? = nil, syncCheck: [String]? = nil, agree: String? = nil,
                            context: ReportContext?, locale: String) -> [String: String] {
        // swiftlint:enable function_parameter_count
        var base = [
            "gates": gates.isEmpty ? "-" : gates.map(\.rawValue).sorted().joined(separator: ","),
            "flags": flags.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value ? 1 : 0)" }.joined(separator: ","),
            "locale": locale,
        ]
        if let context {
            base["report_context"] = [context.resource, context.statusText, context.requestID ?? "-"]
                .joined(separator: " · ")
        }
        if let trackers { base["trackers"] = trackers.isEmpty ? "-" : trackers.joined(separator: ",") }
        if let syncCheck, !syncCheck.isEmpty { base["sync_check"] = syncCheck.joined(separator: "\n") }
        if let agree { base["agree"] = agree }
        let syncText = syncLines(sync).joined(separator: "\n")
        let resourcesText = resourceLines(resources).joined(separator: "\n")
        func assembled(_ lines: [String]) -> [String: String] {
            var d = base
            d["sync"] = syncText
            d["resources"] = resourcesText
            if !lines.isEmpty { d["requests"] = lines.joined(separator: "\n") }
            return d
        }
        var lines = requests.prefix(maxRequests).map(line)
        while size(assembled(lines)) > maxDiagnosticsBytes, !lines.isEmpty { lines.removeLast() }
        let whole = assembled(lines)
        if size(whole) <= maxDiagnosticsBytes { return whole }
        return size(base) <= maxDiagnosticsBytes ? base : [:]
    }

    /// The bytes the platform measures: the object as the shared encoder writes it.
    static func size(_ diagnostics: [String: String]) -> Int {
        (try? APIClient.jsonEncoder.encode(diagnostics).count) ?? .max
    }

    static func clipped(_ text: String, to limit: Int) -> String {
        guard length(text) > limit else { return text }
        var view = String.UnicodeScalarView()
        view.append(contentsOf: text.unicodeScalars.prefix(limit))
        return String(view)
    }
}

/// A report waiting for a connection: the `FeedbackPost` as it will go out (the mirror stays `Encodable`), and the
/// account it belongs to. The diagnostics are pairs, so the cache's snake-case coder can't rename their keys.
struct QueuedFeedback: Codable, Equatable, Identifiable {
    struct Entry: Codable, Equatable {
        let key: String
        let value: String
    }

    let id: UUID
    /// `AuthService.accountID` when it was written ("demo" in demo mode): it never goes out as anyone else.
    let account: String
    let queuedAt: Date
    let message: String
    let category: FeedbackCategory?
    let appVersion: String?
    let build: String?
    let deviceModel: String?
    let osVersion: String?
    let requestIds: [String]
    let diagnostics: [Entry]?

    init(_ post: FeedbackPost, account: String, id: UUID = UUID(), queuedAt: Date) {
        self.id = id
        self.account = account
        self.queuedAt = queuedAt
        message = post.message
        category = post.category
        appVersion = post.appVersion
        build = post.build
        deviceModel = post.deviceModel
        osVersion = post.osVersion
        requestIds = post.requestIds
        diagnostics = post.diagnostics.map { pairs in
            pairs.sorted { $0.key < $1.key }.map { Entry(key: $0.key, value: $0.value) }
        }
    }

    var post: FeedbackPost {
        FeedbackPost(message: message, category: category, appVersion: appVersion, build: build,
                     deviceModel: deviceModel, osVersion: osVersion, requestIds: requestIds,
                     diagnostics: diagnostics.map { entries in
                         Dictionary(entries.map { ($0.key, $0.value) }) { _, last in last }
                     })
    }
}

/// Where reports wait for a connection. Tests replace it to make saving fail.
@MainActor
protocol FeedbackQueueStore: AnyObject {
    func load() -> [QueuedFeedback]
    /// `false`: the list didn't reach the disk.
    @discardableResult func save(_ items: [QueuedFeedback]) -> Bool
}

/// `CachedDocument` "feedback.queue", wiped with the account's other documents on sign-out. Demo data's
/// reports wait under their own key, so they never reach the account's platform.
@MainActor
final class PersistentFeedbackQueue: FeedbackQueueStore {
    static let key = "feedback.queue"
    static let demoKey = "feedback.queue.demo"

    private let env: AppEnvironment
    /// A delivery keeps the queue it started in, even if Demo data changes while it waits.
    private let key: String

    init(env: AppEnvironment) {
        self.env = env
        key = env.isDemo ? Self.demoKey : Self.key
    }

    func load() -> [QueuedFeedback] {
        env.persistence.document([QueuedFeedback].self, key: key) ?? []
    }

    @discardableResult
    func save(_ items: [QueuedFeedback]) -> Bool {
        let store = env.persistence
        if items.isEmpty {
            store.removeDocument(key: key)
        } else {
            store.saveDocument(items, key: key, at: env.clock.now())
        }
        // The store logs a failed save and keeps the change pending: then it isn't on disk.
        return load().map(\.id) == items.map(\.id) && !store.context.hasChanges
    }
}

/// Profile → About → Report a problem, and "Send to RYFT" from an error's Details (ui.md §5).
///
/// A report is saved before it's posted, so closing the app or losing the connection doesn't lose it.
/// `204` → sent; no connection, a timeout or `5xx` → queued and sent on reconnect (`flush`); `429` (10 a day)
/// → rate limited, the message kept, nothing queued; `400`/`413`/`422` → rejected, dropped. A report belongs to
/// the account it was written in: signed out nothing is queued, and a queued report goes out only as that account.
@MainActor
@Observable
final class ReportProblemModel {
    /// `sent` and `queued` replace the form; the others show on it, with the message kept.
    enum Result: Equatable { case sent, queued, rateLimited, rejected, saveFailed, signedOut }

    /// How a post went.
    enum Delivery {
        case delivered
        case rateLimited(Error)
        case rejected(Error)
        case later
    }

    /// The character count shows above this (ui.md §5.2).
    static let countFrom = 3500
    /// Reports kept for later at most (the platform takes 10 a day).
    static let maxQueued = 20

    private let env: AppEnvironment
    private let apiStatus: APIStatus
    private let sync: @MainActor () -> FeedbackSync
    private let resources: @MainActor () -> [ReadResource: ResourceState]
    /// What the user wears (ids), while `devices.setup` is on; nil: not sent.
    private let trackers: @MainActor () -> [String]?
    private let queueOverride: FeedbackQueueStore?
    private var queue: FeedbackQueueStore { queueOverride ?? PersistentFeedbackQueue(env: env) }

    var message = ""
    var category: FeedbackCategory = .other
    var includeDiagnostics = false
    private(set) var context: ReportContext?
    private(set) var result: Result?
    /// The refusal's status and request ID, for Details.
    private(set) var resultDetails: String?
    private(set) var sending = false
    /// Reports saved for later: "1 waiting to send".
    private(set) var waiting = 0
    /// Being posted (by `send` or `flush`): never twice at once.
    @ObservationIgnored private var inFlight: Set<UUID> = []
    @ObservationIgnored private var flushing = false
    /// Bumped on an account change: a post that returns afterwards doesn't touch the new account's screen.
    @ObservationIgnored private var generation = 0
    /// A preview or screenshot staged the screen: the next `prepare` leaves it.
    @ObservationIgnored private var staged = false

    /// `resources` is the read pipeline's record and `sync` Sync details' state, read when a report is written
    /// (only `FeedbackPayload.resourceLines`' and `FeedbackSync`'s fields go out).
    init(env: AppEnvironment, apiStatus: APIStatus, queue: FeedbackQueueStore? = nil,
         resources: @escaping @MainActor () -> [ReadResource: ResourceState] = { [:] },
         trackers: @escaping @MainActor () -> [String]? = { nil },
         sync: @escaping @MainActor () -> FeedbackSync) {
        self.env = env
        self.apiStatus = apiStatus
        self.resources = resources
        self.trackers = trackers
        self.sync = sync
        queueOverride = queue
        reloadWaiting()
    }

    /// Captured when the form opens, before Send schedules its task.
    var currentOwner: AccountBinding { AccountBinding(env) }
    /// Demo data: a report goes to the in-memory platform, and the sent state says so.
    var isDemo: Bool { stagedDemo ?? env.isDemo }
    /// Previews and screenshots run on demo data but show the live wording unless they ask.
    @ObservationIgnored private var stagedDemo: Bool?

    // MARK: form

    var length: Int { FeedbackPayload.length(message) }
    var showsCount: Bool { length > Self.countFrom }
    var isTooLong: Bool { length > FeedbackPayload.maxMessage }

    var canSend: Bool {
        !sending && !isTooLong && result != .rateLimited
            && !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func prefill(_ context: ReportContext) -> String {
        String(localized: "Refreshing \(context.resource) didn't work.")
    }

    /// The screen appears: from Details (`context`) a bug report about it, pre-filled; from Profile the draft
    /// as it was. A report that was sent or queued starts a fresh one.
    func prepare(_ context: ReportContext?) {
        if staged {
            staged = false
            return
        }
        result = nil
        resultDetails = nil
        let oldPrefill = self.context.map(Self.prefill)
        let hadContext = self.context != nil
        self.context = context
        if let context {
            category = .bug
            if message.isEmpty || message == oldPrefill { message = Self.prefill(context) }
        } else if hadContext {
            category = .other
            if message == oldPrefill { message = "" }
        }
        reloadWaiting()
    }

    /// Signed out or another account: the draft was the previous account's.
    func accountChanged() {
        generation += 1
        staged = false
        clearDraft()
        context = nil
        result = nil
        resultDetails = nil
        reloadWaiting()
    }

    /// The request as it would go out now.
    func payload() -> FeedbackPost {
        FeedbackPayload.make(message: message, category: category, includeDiagnostics: includeDiagnostics,
                             requests: apiStatus.requests, resources: includeDiagnostics ? resources() : [:],
                             sync: includeDiagnostics ? sync() : FeedbackSync(),
                             gates: apiStatus.gates, flags: flagValues, trackers: trackers(),
                             syncCheck: includeDiagnostics ? syncCheck : nil, agree: includeDiagnostics ? agreeLine : nil,
                             context: context, about: .current)
    }

    /// "What's included" lists the trackers only when they go out.
    var includesTrackers: Bool { trackers() != nil }

    /// The last Check sync as diagnostics carry it (ids and codes), when there is a recent one: "What's included"
    /// lists it only then.
    var syncCheck: [String]? { TrackerCheckRecord.forReport(env)?.lines }

    /// The last Agree and continue's timings as diagnostics carry them (durations, statuses, counts): "What's included"
    /// lists them only when there are some.
    var agreeLine: String? { AgreeTiming.forReport(env)?.text }

    private var flagValues: [String: Bool] {
        Dictionary(uniqueKeysWithValues: FeatureFlag.allCases.map { ($0.rawValue, env.flags.isOn($0)) })
    }

    func copyMessage() {
        LocalPasteboard.copy(message)
    }

    // MARK: sending

    func send(as owner: AccountBinding) async {
        guard owner.isCurrent(in: env), canSend else { return }
        result = nil
        resultDetails = nil
        // Signed out there's no account to send it as, nor to keep it for.
        guard let account = owner.feedbackAccount else {
            result = .signedOut
            return
        }
        sending = true
        defer { sending = false }
        let generation = generation, queue = queue
        let item = QueuedFeedback(payload(), account: account, queuedAt: env.clock.now())
        // Saved first: a report the app is closed on, or that meets no connection, isn't lost.
        let saved = queue.save(Array((queue.load() + [item]).suffix(Self.maxQueued)))
        reloadWaiting()
        // A concurrent flush must skip this item until settlement, including after the POST returns.
        inFlight.insert(item.id)
        defer { inFlight.remove(item.id) }
        let delivery = env.connectivity.isOnline ? await deliver(item, as: owner) : .later
        let outcome: Result
        var refusal: Error?
        switch delivery {
        case .delivered:
            outcome = .sent
        case .rateLimited(let error):
            outcome = .rateLimited
            refusal = error
        case .rejected(let error):
            outcome = .rejected
            refusal = error
        case .later:
            outcome = saved ? .queued : .saveFailed
        }

        // Settle the original queue even if the form now belongs to another account or mode.
        if outcome != .queued { dequeue(item, from: queue) }
        reloadWaiting()
        guard generation == self.generation else { return }
        // Demo data can change without accountChanged clearing this draft.
        let finished = outcome == .sent || outcome == .queued
        if finished { clearDraft() }
        guard owner.isCurrent(in: env) else { return }
        if finished { env.analytics.track(.featureUsed(.problemReported)) }
        result = outcome
        resultDetails = refusal?.diagnosticDetails
    }

    /// Back online, or the app became active: what's queued for this account goes out, oldest first; another
    /// account's reports are dropped. The queue is read again before every post, so a report `send` is posting
    /// or has settled is never posted again. It stops at a report that can't go yet (no connection, `5xx`) or at
    /// the daily cap; the rest waits for the next time.
    func flush() async {
        guard !flushing else { return }
        flushing = true
        defer {
            flushing = false
            reloadWaiting()
        }
        var tried: Set<UUID> = []
        while env.connectivity.isOnline {
            let owner = currentOwner, queue = queue
            guard let account = owner.feedbackAccount else { return }
            let items = queue.load()
            if items.contains(where: { $0.account != account }) {
                queue.save(items.filter { $0.account == account })
            }
            let next = items
                .filter { $0.account == account && !inFlight.contains($0.id) && !tried.contains($0.id) }
                .min { $0.queuedAt < $1.queuedAt }
            guard let item = next else { return }
            tried.insert(item.id)
            inFlight.insert(item.id)
            defer { inFlight.remove(item.id) }
            let delivery = await deliver(item, as: owner)
            switch delivery {
            case .delivered, .rejected: dequeue(item, from: queue)
            case .rateLimited, .later: return
            }
            guard owner.isCurrent(in: env) else { return }
        }
    }

    /// `429` is the daily cap. `400`, `413` and `422` refuse the report itself: dropped. No connection, a
    /// timeout, `5xx`, an ended session or a route that isn't live yet: later.
    nonisolated static func classify(_ error: Error) -> Delivery {
        switch (error as? APIError)?.status {
        case 429?: return .rateLimited(error)
        case 400?, 413?, 422?: return .rejected(error)
        default: return .later
        }
    }

    private func deliver(_ item: QueuedFeedback, as owner: AccountBinding) async -> Delivery {
        guard owner.feedbackAccount == item.account else { return .later }
        // A refused binding never enters the action. Like a cancelled token fetch it leaves the item for later.
        var delivery = Delivery.later
        await owner.perform(in: env) {
            do {
                try await env.api.postFeedback(item.post)
                delivery = .delivered
            } catch {
                delivery = Self.classify(error)
            }
        }
        return delivery
    }

    private func clearDraft() {
        message = ""
        category = .other
        includeDiagnostics = false
    }

    private func dequeue(_ item: QueuedFeedback, from queue: FeedbackQueueStore) {
        var items = queue.load()
        if let index = items.firstIndex(where: { $0.id == item.id && $0.account == item.account }) {
            items.remove(at: index)
            queue.save(items)
        }
    }

    /// The queue may have changed underneath (sign-out wipes it).
    func reloadWaiting() {
        waiting = queue.load().count
    }

    // MARK: previews and screenshots

    /// One state of the screen, without a platform.
    func stage(message: String = "", category: FeedbackCategory = .other, includeDiagnostics: Bool = true,
               context: ReportContext? = nil, result: Result? = nil, sending: Bool = false, waiting: Int = 0,
               demo: Bool = false) {
        staged = true
        stagedDemo = demo
        self.message = message
        self.category = category
        self.includeDiagnostics = includeDiagnostics
        self.context = context
        self.result = result
        resultDetails = result == .rateLimited ? "HTTP 429 · Request ID 01a14ffa-eb7c-73e3-9cf9-262c70d5ed9c" : nil
        self.sending = sending
        self.waiting = waiting
    }
}

extension ProfileViewModel {
    /// Signed out or another account (`previous`: the account before): a report's draft was that account's, and must
    /// never go out as this one. Its last requests (and the responses still on their way) were forgotten inside the
    /// wipe already, before the new session was published (`AppState.bindAccountHooks`); a first sign-in leaves no
    /// account behind, so its first requests (Apple authorization, the gate check) stay.
    func accountChanged(from previous: String?) {
        report.accountChanged()
        // An export's share sheet (and its file) was the previous account's (or demo data's).
        forgetExport()
        // So is a Check with RYFT that brought no word (and its request ID).
        forgetConsentCheck()
    }
}

/// Copies text for this iPhone only (not Handoff's universal clipboard), gone after ten minutes: Copy message
/// and Copy diagnostics.
enum LocalPasteboard {
    static let lifetime: TimeInterval = 10 * 60

    @MainActor static func copy(_ text: String) {
        UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: text]],
                                      options: [.localOnly: true, .expirationDate: Date.now.addingTimeInterval(lifetime)])
    }
}

extension AppInfo {
    /// "1.0.0".
    static var marketingVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    /// "20261021.081500".
    static var build: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    /// The hardware model, "iPhone17,1" (in the simulator, the model it simulates).
    static var deviceModel: String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] { return simulated }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: info.machine) { raw in
            String(bytes: raw.prefix { $0 != 0 }, encoding: .utf8) ?? "unknown"
        }
    }
}

// MARK: - devices & sync

/// What the user wears, for one account (design.md §3.1): catalog ids in picker order, `["iphone"]` for just the
/// iPhone, and which guides were finished or put off.
struct TrackerSelection: Codable, Equatable, Sendable {
    let account: String
    var trackers: [String]
    var updatedAt: Date
    /// Guides marked "Done".
    var setUp: [String] = []
    /// "Show me again later" (Devices & sync: "Set up later").
    var later: [String] = []
}

/// The selection, stored like the read record (`reads.state`): a `CachedDocument` "devices.selection" for the
/// signed-in account only, carrying its account ID and read only when that matches. Sign-out wipes it with the
/// store, and an account change reloads (`accountChanged`). Demo data keeps its own in memory. Local until API.md
/// has `User.trackers` (design.md §3.4).
@MainActor
@Observable
final class TrackerSelectionStore {
    static let documentKey = "devices.selection"
    /// "Just my iPhone": on its own or not at all.
    nonisolated static let iPhone = "iphone"
    /// Demo data wears an Apple Watch, unless a run says otherwise (`-RyftTrackers garmin,oura`, Debug).
    static let demoTrackers = ["apple_watch"]

    @ObservationIgnored private let env: AppEnvironment
    /// The signed-in account's, as stored.
    private var live: TrackerSelection?
    private var demo: TrackerSelection
    /// Previews and screenshot runs on a real account (`stage`): shown, never saved.
    private var staged: [String]?
    /// `-RyftTrackers` (Debug): shown over a real account's choice for the launch, never saved.
    private let launch: [String]?

    init(env: AppEnvironment, launch: [String]? = TrackerSelectionStore.launchTrackers) {
        self.env = env
        self.launch = launch
        var ids = Self.demoTrackers
        #if DEBUG
        // `-RyftSyncCheck <scenario>`: the trackers the scenario's check reads.
        if let scenario = SyncCheckScenario.requested { ids = scenario.trackers }
        #endif
        if let launch { ids = launch }
        demo = TrackerSelection(account: "demo", trackers: ids, updatedAt: .distantPast)
        accountChanged()
    }

    /// nil: nothing chosen (the step was skipped, or another account's answer).
    var selection: TrackerSelection? {
        if env.isDemo { return demo }
        guard let account = env.auth.accountID else { return nil }
        // A staged or (Debug) `-RyftTrackers` choice on a real account shows over the stored one, in memory only;
        // what was marked set up or later stays the stored one's.
        if let ids = shown {
            return TrackerSelection(account: account, trackers: ids, updatedAt: stored?.updatedAt ?? .distantPast,
                                    setUp: stored?.setUp ?? [], later: stored?.later ?? [])
        }
        return stored
    }

    /// What's stored for the signed-in account (demo data's own in demo mode): the only choice that marks and
    /// saves touch, so a staged or launch choice never becomes the account's.
    private var stored: TrackerSelection? {
        if env.isDemo { return demo }
        guard let account = env.auth.accountID, let live, live.account == account else { return nil }
        return live
    }

    private var shown: [String]? { staged ?? launch }

    /// `-RyftTrackers garmin,oura` (Debug builds; nil in Release): the demo choice, and a real account's for the
    /// launch.
    nonisolated static var launchTrackers: [String]? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "RyftTrackers").map {
            $0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        }
        #else
        nil
        #endif
    }

    /// The catalog's trackers that were picked, in picker order (a remote copy may have dropped one). Nothing
    /// chosen: nothing read (the catalog may not be decoded yet at launch).
    var trackers: [String] {
        guard let picked = selection?.trackers, !picked.isEmpty else { return [] }
        return Self.normalized(picked, catalog: env.trackerCatalog)
    }

    /// Direction's bundled Wear choices survive catalog omissions. Only saved choices belong in a checkpoint.
    var directionTrackerIDs: [String] {
        env.isDemo ? trackers : stored?.trackers ?? []
    }

    /// The sources Today's night hint may weigh (design.md §6.2, §9.3): with `devices.setup` on and a choice made,
    /// a source the catalog matches to a tracker that wasn't chosen goes; everything else stays, the iPhone's own
    /// records and sources no tracker claims included (an Apple Watch without a device model is still a candidate,
    /// as T1's rule has it). Without a choice, all of them.
    func worn(_ freshness: [SourceFreshness]) -> [SourceFreshness] {
        guard env.flags.isOn(.devicesSetup) else { return freshness }
        let chosen = Set(trackers)
        guard !chosen.isEmpty else { return freshness }
        let catalog = env.trackerCatalog
        return freshness.filter { source in
            if source.isPhone { return true }
            guard let tracker = catalog.match(source.ref) else { return true }
            return chosen.contains(tracker.id)
        }
    }

    /// Saves what was picked: known ids only, de-duplicated, in picker order; "Just my iPhone" alone. Guides of
    /// trackers no longer worn are forgotten. Wear can keep hidden saved choices and skip writing an unchanged selection.
    func set(_ ids: [String], preservingHiddenTrackers: Bool = false) {
        let catalog = env.trackerCatalog
        var picked = Self.normalized(ids, catalog: catalog)
        if preservingHiddenTrackers {
            guard picked != trackers else { return }
            // "Just my iPhone" stays alone, hidden choices included.
            if picked != [Self.iPhone] { picked += stored?.trackers.filter { catalog.tracker($0) == nil } ?? [] }
        }
        save(picked)
    }

    /// Direction's fixed rows are backed by the bundled catalog even if a remote catalog omits one.
    func setDirectionWear(_ id: String) {
        save([id])
    }

    private func save(_ picked: [String]) {
        staged = nil // a real choice replaces a staged one
        mutate { s in
            s.trackers = picked
            s.setUp.removeAll { !picked.contains($0) }
            s.later.removeAll { !picked.contains($0) }
        }
    }

    /// Only for a tracker in the stored choice (a staged one stays unmarked).
    func markSetUp(_ id: String) {
        guard stored?.trackers.contains(id) == true else { return }
        mutate { s in
            s.later.removeAll { $0 == id }
            if !s.setUp.contains(id) { s.setUp.append(id) }
        }
    }

    func markLater(_ id: String) {
        guard stored?.trackers.contains(id) == true else { return }
        mutate { s in
            s.setUp.removeAll { $0 == id }
            if !s.later.contains(id) { s.later.append(id) }
        }
    }

    func isLater(_ id: String) -> Bool { selection?.later.contains(id) ?? false }

    /// Signed in, out, or as someone else: that account's answer, or none.
    func accountChanged() {
        staged = nil
        guard let account = env.auth.accountID,
              let saved = env.persistence.document(TrackerSelection.self, key: Self.documentKey), saved.account == account
        else {
            live = nil
            return
        }
        live = saved
    }

    /// Previews and screenshot runs: this choice, in memory. Demo data's becomes demo's own; a real account's is only
    /// shown, never saved or marked.
    func stage(_ ids: [String]) {
        if env.isDemo {
            demo.trackers = ids
        } else {
            staged = ids
        }
    }

    private func mutate(_ change: (inout TrackerSelection) -> Void) {
        let now = env.clock.now()
        if env.isDemo {
            change(&demo)
            demo.updatedAt = now
            return
        }
        guard let account = env.auth.accountID else { return }
        // From what's stored, never a staged or launch choice (those stay in memory).
        var s = stored ?? TrackerSelection(account: account, trackers: [], updatedAt: now)
        change(&s)
        s.updatedAt = now
        live = s
        env.persistence.saveDocument(s, key: Self.documentKey, at: now)
    }

    /// Known ids only, once each, in the catalog's order; "Just my iPhone" excludes the rest.
    nonisolated static func normalized(_ ids: [String], catalog: TrackerCatalog) -> [String] {
        let known = Set(ids.filter { catalog.tracker($0) != nil })
        if known.contains(iPhone) { return [iPhone] }
        return catalog.trackers.map(\.id).filter(known.contains)
    }

    /// A tile tapped (ui.md §2.3): "Just my iPhone" clears every other choice, any other tile clears it.
    /// `cleared`: other choices went, which VoiceOver announces.
    nonisolated static func toggled(_ id: String, in picked: [String]) -> (picked: [String], cleared: Bool) {
        if picked.contains(id) { return (picked.filter { $0 != id }, false) }
        if id == iPhone { return ([iPhone], !picked.isEmpty) }
        return (picked.filter { $0 != iPhone } + [id], false)
    }

    /// A tracker whose data needs more than Apple Health itself: everything but the Apple Watch and the iPhone.
    nonisolated static func needsSetup(_ tracker: Tracker) -> Bool { tracker.integration != .appleBuiltin }
}

/// Profile → Data → Devices & sync (ui.md §4): what the user wears and each tracker's card, what Apple Health
/// has seen (`User.sources`, with RYFT's names), RYFT's own Health access, and the way to Sync details.
@MainActor
@Observable
final class DevicesViewModel {
    private let state: AppState
    let selection: TrackerSelectionStore
    private(set) var healthStatus: HealthAccess = .unknown

    init(state: AppState, selection: TrackerSelectionStore) {
        self.state = state
        self.selection = selection
    }

    private var env: AppEnvironment { state.env }
    var catalog: TrackerCatalog { env.trackerCatalog }
    /// `devices.setup`: off, Profile looks as it did.
    var isEnabled: Bool { env.flags.isOn(.devicesSetup) }

    var trackers: [Tracker] { selection.trackers.compactMap(catalog.tracker) }

    /// Profile → Data's row: "Garmin · Oura", "Garmin · Oura · +1", or "Not set".
    var summary: String {
        let names = trackers.map(\.title)
        guard !names.isEmpty else {
            return String(localized: "devices.summary.none", defaultValue: "Not set",
                          comment: "Profile → Data → Devices & sync row when no tracker is chosen.")
        }
        let shown = names.prefix(2).joined(separator: " · ")
        return names.count > 2 ? "\(shown) · +\(names.count - 2)" : shown
    }

    /// The last Check sync (`TrackerCheckRecord`), reloaded when the screen shows again.
    private(set) var lastCheck: TrackerCheckRecord?

    func reloadCheck() { lastCheck = TrackerCheckRecord.load(env) }

    /// Under each tracker's name: put off, else the last check's verdict for it, else "Not checked yet".
    func status(of tracker: Tracker) -> String {
        if selection.isLater(tracker.id) { return String(localized: "Set up later") }
        let code = lastCheck?.entries.first { $0.tracker == tracker.id && $0.signal == "overall" }?.code
        switch code.flatMap(TrackerCheck.Overall.init(rawValue:)) {
        case .ok?: return String(localized: "Data arrives")
        case .needsFix?: return String(localized: "Needs a fix")
        case .nightMissing?: return String(localized: "Last night missing")
        case .silent?: return String(localized: "Nothing in the last 2\u{00A0}days")
        case .cantRead?: return String(localized: "Can't be read on iPhone")
        case .unknownTracker?, .unidentified?: return String(localized: "Checked")
        case .checking?, nil: return String(localized: "Not checked yet")
        }
    }

    /// Under Check sync: "Last checked Yesterday 22:10", or "Not checked yet".
    var lastCheckedText: String {
        guard let at = lastCheck?.at else { return String(localized: "Not checked yet") }
        return String(localized: "Last checked \(SyncLine.dataTime(at, now: env.clock.now()))")
    }

    /// The picker sheet's Done.
    func save(_ ids: [String]) { selection.set(ids) }

    // MARK: seen in Apple Health

    struct SourceRow: Identifiable, Equatable {
        let id: String
        /// RYFT's name for it ("Garmin Connect"), or HealthKit's.
        let name: String
        /// "Heart rate, sleep and steps".
        let kinds: String
        let lastSeen: Date
        /// A tracker in the catalog, or one of Apple's own devices; otherwise "Not a tracker RYFT knows".
        let known: Bool
    }

    /// `User.sources`: what sent data in the last 30 days, newest first, by RYFT's names.
    var sources: [SourceRow] {
        let catalog = catalog
        return (state.user?.sources ?? []).filter { $0.origin == .healthkit }.map { s in
            let ref = SourceRef(name: s.name, bundleID: s.bundleId, deviceModel: nil)
            let apple = s.bundleId?.lowercased().hasPrefix("com.apple.") ?? false
            return SourceRow(id: s.bundleId ?? s.name, name: catalog.displayName(ref), kinds: Self.kinds(s.kinds),
                             lastSeen: s.lastSeen, known: apple || catalog.match(ref) != nil)
        }
    }

    func lastSeenText(_ row: SourceRow) -> String {
        String(localized: "Last data \(SyncLine.dataTime(row.lastSeen, now: env.clock.now()))")
    }

    /// What the list may claim about itself: loading, not loaded, or an earlier load's while offline or failing.
    var sourcesFreshness: SourcesFreshness {
        let me = state.resourceStates[.me]
        return SourcesFreshness.decide(hasList: state.user != nil, isDemo: env.isDemo, isOnline: env.connectivity.isOnline,
                                       fetchedAt: me?.fetchedAt, failures: me?.consecutiveFailures ?? 0,
                                       lastError: me?.lastError)
    }

    /// The stale list's footer: "Showing what RYFT last loaded, 14:05." (the time as the rows' "Last data" is).
    func lastLoadedText(_ date: Date?) -> String {
        guard let date else {
            // Not known when: "Offline" only when it is (a refusal or failing loads happen online too).
            return env.isDemo || env.connectivity.isOnline
                ? String(localized: "Showing your last loaded data.",
                         comment: "Devices & sync → Seen in Apple Health's footer: the list is from an earlier load whose time isn't known.")
                : String(localized: "Offline. Showing your last loaded data.")
        }
        let time = SyncLine.dataTime(date, now: env.clock.now())
        return String(localized: "Showing what RYFT last loaded, \(time).",
                      comment: "Devices & sync → Seen in Apple Health's footer for a list from an earlier load; the argument is its time (\"14:05\").")
    }

    static func kinds(_ kinds: [SourceKind]) -> String {
        let names = kinds.map { kind -> String in
            switch kind {
            case .energy: return String(localized: "active energy")
            case .hr: return String(localized: "heart rate")
            case .hrv: return String(localized: "HRV")
            case .resp: return String(localized: "breathing rate")
            case .sleep: return String(localized: "sleep")
            case .spo2: return String(localized: "blood oxygen")
            case .steps: return String(localized: "steps")
            case .workout: return String(localized: "workouts")
            }
        }
        let text = names.formatted(.list(type: .and))
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    // MARK: Apple Health access

    var healthStatusText: String {
        switch healthStatus {
        case .unavailable: return String(localized: "Not available")
        case .notAsked: return String(localized: "Not requested")
        case .asked: return String(localized: "Requested")
        case .unknown: return Fmt.placeholder
        }
    }

    var canAskForHealth: Bool { healthStatus == .notAsked }
    /// The status asks something of the user: `warning`, with its word (`HealthAccess.needsAttention`, as on Profile).
    var healthNeedsAttention: Bool { healthStatus.needsAttention }
    /// The catalog's route to RYFT's own read permission (Health → … → Apps → RYFT).
    var healthAccessSteps: [String] { catalog.healthAccess.current }

    func refreshHealthStatus() async { healthStatus = await env.health.accessStatus() }

    func requestHealthAccess() async {
        await HealthBootstrap.requestAccess(in: env, using: env.health)
        await refreshHealthStatus()
    }

    /// On appearance: the catalog when due (never in demo mode or offline).
    func appeared() async {
        await refreshHealthStatus()
        await env.catalogStore.refreshIfDue()
    }
}

/// What a tracker's matrix means for RYFT's features (design.md §8, ui.md §3.2): the setup card's line. Mirrors
/// the platform's model: Strain needs heart rate; Sleep needs sleep; Recovery and Readiness need sleep and resting
/// heart rate, and Recovery uses whichever of HRV, resting heart rate, sleep and breathing rate arrive. What's
/// missing is said in words, never as ✗. Pure.
enum RyftFeatures {
    /// Resting heart rate derived from overnight heart rate: false until API.md documents it (lead's decision 10);
    /// the ticket that lands that contract flips it.
    static let restingHRFromHeartRate = false
    /// Readiness without HRV: the platform calibrating from resting-heart-rate nights alone (design.md §7). False
    /// until API.md documents it (the ticket that lands that contract flips it): today a day's baselines need HRV
    /// nights as well (`baseline_days = min(N_hrv, N_rhr)`), so without HRV there's no Readiness.
    static let baselinesWithoutHRV = false

    enum Feature: CaseIterable, Sendable {
        case strain, sleep, recovery, readiness

        var name: String {
            switch self {
            case .strain: return String(localized: "Strain")
            case .sleep: return String(localized: "Sleep")
            case .recovery: return String(localized: "Recovery")
            case .readiness: return String(localized: "Readiness")
            }
        }
    }

    /// The line and how VoiceOver says it ("✓" as "yes").
    struct Line: Equatable, Sendable {
        let text: String
        let spoken: String
    }

    /// nil for "Other": what arrives depends on the tracker.
    static func line(for tracker: Tracker, derivedRestingHR: Bool = restingHRFromHeartRate,
                     baselinesWithoutHRV: Bool = baselinesWithoutHRV) -> Line? {
        switch tracker.integration {
        case .unknown:
            return nil
        case .none:
            return line(ok: [String(localized: "Steps")],
                        rest: [String(localized: "Sleep, Strain, Recovery and Readiness stay empty without data from your tracker")])
        case .appleBuiltin where tracker.isJustIPhone:
            return line(ok: [String(localized: "Steps")],
                        rest: [String(localized: "Sleep, Strain, Recovery and Readiness stay empty: they need heart rate and sleep from a watch or ring.")])
        case .appleBuiltin, .vendorApp:
            break
        }
        let level = { (s: TrackerSignal) in Level(tracker.capabilities[s] ?? .unverified) }
        let restingHR = derivedRestingHR ? max(level(.restingHR), level(.heartRate)) : level(.restingHR)
        let recovery = min(level(.sleep), restingHR)
        // Readiness needs settled baselines: HRV's too, until the platform calibrates without it.
        let readiness = baselinesWithoutHRV ? recovery : min(recovery, level(.hrv))
        let levels: [Feature: Level] = [.strain: level(.heartRate), .sleep: level(.sleep), .recovery: recovery,
                                        .readiness: readiness]
        var ok = [Feature.strain, .sleep].filter { levels[$0] == .yes }.map(\.name)
        var rest: [String] = []
        if recovery == .yes {
            if level(.hrv) == .no {
                let inputs = [(TrackerSignal.restingHR, restingHR), (.sleep, level(.sleep)), (.respiratoryRate, level(.respiratoryRate))]
                    .filter { $0.1 >= .partial }.map { $0.0.inline }
                rest.append(String(localized: "Recovery from \(inputs.formatted(.list(type: .and))), no HRV"))
                if readiness == .yes { rest.append(String(localized: "Readiness from the same")) }
            } else {
                ok.append(Feature.recovery.name)
                if readiness == .yes { ok.append(Feature.readiness.name) }
            }
        }
        let partly = Feature.allCases.filter { levels[$0] == .partial }.map(\.name)
        if !partly.isEmpty { rest.append(String(localized: "\(partly.formatted(.list(type: .and))) in part")) }
        // Features that can't fill, grouped by the signals they lack ("Recovery and Readiness need resting heart rate").
        var needs: [(features: [Feature], signals: [TrackerSignal])] = []
        for feature in Feature.allCases where levels[feature] == .no {
            let signals: [TrackerSignal] = switch feature {
            case .strain: [.heartRate]
            case .sleep: [.sleep]
            case .recovery: [(TrackerSignal.sleep, level(.sleep)), (.restingHR, restingHR)].filter { $0.1 == .no }.map(\.0)
            case .readiness:
                ([(TrackerSignal.sleep, level(.sleep)), (.restingHR, restingHR)] + (baselinesWithoutHRV ? [] : [(.hrv, level(.hrv))]))
                    .filter { $0.1 == .no }.map(\.0)
            }
            if let i = needs.firstIndex(where: { $0.signals == signals }) {
                needs[i].features.append(feature)
            } else {
                needs.append(([feature], signals))
            }
        }
        let app = tracker.appName ?? tracker.name
        for need in needs {
            let features = need.features.map(\.name).formatted(.list(type: .and))
            let signals = need.signals.map(\.inline).formatted(.list(type: .and))
            rest.append(need.features.count == 1
                        ? String(localized: "\(features) needs \(signals), which \(app) doesn't share")
                        : String(localized: "\(features) need \(signals), which \(app) doesn't share"))
        }
        let unconfirmed = Feature.allCases.filter { levels[$0] == .unverified }.map(\.name)
        if !unconfirmed.isEmpty { rest.append(String(localized: "Not confirmed yet: \(unconfirmed.formatted(.list(type: .and)))")) }
        return line(ok: ok, rest: rest)
    }

    /// The collapsed card's one line (ui.md §3.3): "Heart rate, sleep, workouts · no HRV".
    static func verdict(for tracker: Tracker) -> String {
        switch tracker.integration {
        case .none: return String(localized: "Can't be read on iPhone today")
        case .unknown: return String(localized: "Depends on your tracker's app")
        case .appleBuiltin, .vendorApp: break
        }
        let arriving = [TrackerSignal.heartRate, .sleep, .workouts, .steps, .restingHR, .respiratoryRate]
            .filter { tracker.capabilities[$0] == .yes }.prefix(3).map(\.inline)
        guard !arriving.isEmpty else { return String(localized: "Not confirmed yet") }
        let list = arriving.joined(separator: ", ")
        let text = list.prefix(1).uppercased() + list.dropFirst()
        return tracker.capabilities[.hrv] == .no ? String(localized: "\(text) · no HRV") : text
    }

    private static func line(ok: [String], rest: [String]) -> Line {
        // A no-break space keeps "✓" with its feature.
        Line(text: (ok.map { String(localized: "\($0)\u{00A0}✓") } + rest).joined(separator: " · "),
             spoken: (ok.map { String(localized: "\($0), yes") } + rest).joined(separator: ". "))
    }

    /// no < not confirmed < partly < yes: a feature is as good as the worst signal it needs.
    enum Level: Int, Comparable, Sendable {
        case no, unverified, partial, yes

        init(_ capability: Capability) {
            switch capability {
            case .no: self = .no
            case .unverified: self = .unverified
            case .partial: self = .partial
            case .yes: self = .yes
            }
        }

        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }
}

extension TrackerSignal {
    /// The capability rows' order (ui.md §3.2): sleep stages are a detail of Sleep.
    static let rows: [TrackerSignal] = [.heartRate, .hrv, .restingHR, .sleep, .respiratoryRate, .spo2, .workouts, .steps]

    /// A row's name ("Heart rate", "HRV", "SpO₂").
    var title: String {
        switch self {
        case .heartRate: return String(localized: "Heart rate")
        case .hrv: return String(localized: "HRV")
        case .restingHR: return String(localized: "Resting heart rate")
        case .sleep: return String(localized: "Sleep")
        case .sleepStages: return String(localized: "Sleep stages")
        case .respiratoryRate: return String(localized: "Breathing rate")
        case .spo2: return String(localized: "SpO₂")
        case .workouts: return String(localized: "Workouts")
        case .steps: return String(localized: "Steps")
        }
    }

    /// What VoiceOver says ("Heart rate variability", "Blood oxygen").
    var spoken: String {
        switch self {
        case .hrv: return String(localized: "Heart rate variability")
        case .spo2: return String(localized: "Blood oxygen")
        default: return title
        }
    }

    /// Inside a sentence ("needs resting heart rate").
    var inline: String {
        switch self {
        case .heartRate: return String(localized: "heart rate")
        case .hrv: return String(localized: "HRV")
        case .restingHR: return String(localized: "resting heart rate")
        case .sleep: return String(localized: "sleep")
        case .sleepStages: return String(localized: "sleep stages")
        case .respiratoryRate: return String(localized: "breathing rate")
        case .spo2: return String(localized: "blood oxygen")
        case .workouts: return String(localized: "workouts")
        case .steps: return String(localized: "steps")
        }
    }
}

extension Tracker {
    /// The tracker's glyph, the one mapping every tracker view uses (tiles, cards, rows, the sync check): the
    /// form factor only, never a logo, and Apple's silhouettes only for the Apple Watch and the iPhone themselves.
    var symbol: String {
        switch id {
        case "apple_watch": return "applewatch"
        case TrackerSelectionStore.iPhone: return "iphone"
        default: break
        }
        switch form {
        case .watch: return "watch.analog"
        case .band: return "figure.run.circle"
        case .ring: return "circle.circle"
        case .phone, .other: return "ellipsis.circle"
        }
    }

    /// "Just my iPhone": decided by its id, never by what a copy says its form is.
    var isJustIPhone: Bool { id == TrackerSelectionStore.iPhone }

    /// The app named in sentences: "Garmin Connect", or the tracker's own name.
    var appTitle: String { appName ?? name }
}

extension Localized {
    /// The text for a view's language (previews set it; the app follows its own).
    func value(in locale: Locale) -> T { value(for: locale.language.languageCode?.identifier) }
}
