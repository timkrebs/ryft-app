import Observation
import SwiftUI

/// The prompts Profile presents over its navigation stack, including those raised from a pushed page.
@MainActor
@Observable
final class ProfilePrompts {
    var showLogOutConfirm = false
    /// What hasn't reached RYFT and logging out would delete, as the confirmation lists it (design.md §8.4, D1): counted
    /// when Log out was tapped, and again each time it asks again.
    var lossAtLogOut = LogOutLoss()
    /// Whose log-out the confirmation asks about: its buttons do nothing for anyone else.
    private(set) var logOutOwner: AccountBinding?
    @ObservationIgnored private var confirmationRevision = 0
    /// How many items that is, every kind together.
    var unsentAtLogOut: Int { lossAtLogOut.total }
    var sendsFirst = false
    var deleteConfirmation: AccountBinding?
    var showChangePassword = false
    var showWithdrawConfirm = false
    /// Demo data switched off while workouts logged in the demo exist: what the confirmation counts (ADR 0019).
    var confirmDemoExit: DemoWorkouts?
    var editing: BodySetting?
    /// Apple's subscription settings (RYFT Plus): from the Plus page, the Account footer or the delete alert.
    var showsManageSubscriptions = false

    /// A page to push on Profile's stack: Log out's Sign-in methods "before you log out" (RFT-195). `ProfileView` pushes it
    /// and clears it.
    var pushedRoute: ProfileRoute?
    /// From Log out until the account's sign-in methods are known (social builds only): the Log out controls are busy.
    private(set) var checkingSignInMethods = false
    /// That check in flight (tests await it); nil when Log out went straight to the confirmation.
    @ObservationIgnored private(set) var logOutCheck: Task<Void, Never>?

    /// Log out's tap, both entry points (the pill and the Account page's row). An account this build couldn't sign in to
    /// again (email only, in a build without email sign-in) gets Sign-in methods first; every other Log out opens the
    /// confirmation at once, as before.
    func requestLogOut(_ model: ProfileViewModel) {
        guard model.logOutMayNeedSignInMethod else { return confirmLogOut(model) }
        guard !checkingSignInMethods else { return }
        checkingSignInMethods = true
        logOutCheck = Task {
            defer { checkingSignInMethods = false }
            let needsMethod = await model.logOutNeedsSignInMethod()
            // The session ended meanwhile (an expiry, another sign-out): nothing to log out of.
            guard model.isSignedIn else { return }
            if needsMethod {
                pushedRoute = .signInMethodsBeforeLogOut
            } else {
                confirmLogOut(model)
            }
        }
    }

    /// The log-out confirmation, with what logging out would delete. Sign-in methods' Log out anyway comes here too.
    func confirmLogOut(_ model: ProfileViewModel) {
        confirmationRevision += 1
        lossAtLogOut = model.logOutLoss
        logOutOwner = model.logOutOwner
        showLogOutConfirm = true
    }

    /// SwiftUI may already have dismissed the dialog. Clear a stale session's snapshot even then,
    /// but leave any confirmation opened while the previous action was suspended alone.
    private func ownsConfirmation(_ revision: Int, for model: ProfileViewModel) -> Bool {
        guard revision == confirmationRevision else { return false }
        guard logOutOwner == model.logOutOwner else {
            showLogOutConfirm = false
            logOutOwner = nil
            lossAtLogOut = LogOutLoss()
            return false
        }
        return true
    }

    /// "Log out" and "Log out anyway": the log-out, unless this iPhone holds more by now than the confirmation listed.
    /// Then nobody is logged out and it asks again with what's here (`ProfileViewModel.logOut(discarding:confirmedFor:)`).
    /// Never asked again under a held Log out (D6).
    func logOutAsConfirmed(_ model: ProfileViewModel, isCurrent: () -> Bool) async {
        let revision = confirmationRevision
        guard ownsConfirmation(revision, for: model), isCurrent() else { return }
        let more = await model.logOut(discarding: lossAtLogOut, confirmedFor: logOutOwner)
        guard ownsConfirmation(revision, for: model), let more, isCurrent(), !model.withdrawingConsent else { return }
        lossAtLogOut = more
        showLogOutConfirm = true
    }

    /// "Send first": the queues go up, then the log-out if nothing is left. Anything left (the limit, a gate, a workout
    /// in progress, something saved meanwhile) is asked about again, counted now; never under a held Log out (D6:
    /// `.held`, or a withdrawal that began as the wait ended).
    func sendFirstThenLogOut(_ model: ProfileViewModel, isCurrent: () -> Bool) async {
        let revision = confirmationRevision
        guard ownsConfirmation(revision, for: model), isCurrent() else { return }
        sendsFirst = true
        let outcome = await model.sendFirstThenLogOut()
        sendsFirst = false
        guard ownsConfirmation(revision, for: model), case .unsent = outcome, isCurrent(), !model.withdrawingConsent else { return }
        lossAtLogOut = model.logOutLoss
        showLogOutConfirm = true
    }

    func logOutHint(_ model: ProfileViewModel) -> Text {
        Text(verbatim: model.withdrawingConsent ? ProfileViewModel.withdrawalHoldReason : "")
    }
}
