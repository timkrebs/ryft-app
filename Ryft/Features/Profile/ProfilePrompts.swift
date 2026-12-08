import Observation
import SwiftUI

/// The prompts Profile presents over its navigation stack, including those raised from a pushed page.
@MainActor
@Observable
final class ProfilePrompts {
    var showLogOutConfirm = false
    /// Activities and nights that haven't reached RYFT when Log out was tapped (design.md §8.4).
    var unsentAtLogOut = 0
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
        unsentAtLogOut = model.unconfirmedActivities
        showLogOutConfirm = true
    }

    func logOutHint(_ model: ProfileViewModel) -> Text {
        Text(verbatim: model.withdrawingConsent ? ProfileViewModel.withdrawalHoldReason : "")
    }
}
