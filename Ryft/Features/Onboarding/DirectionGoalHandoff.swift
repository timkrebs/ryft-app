// What becomes of the goal chosen in the preview before sign-in, once its account is in its first run
// (docs/work/2026-12-23-direction-week/design.md §B). Pure: `OnboardingCoordinator` gathers the facts and acts.
import Foundation

enum DirectionGoalHandoff {
    /// Where the choice is on its way into the account's setup. Each case carries the session it is for.
    enum Phase: Equatable, Sendable {
        /// This account gave a fresh consent with the choice pending: a new setup, not decided yet.
        case claimed(AccountBinding)
        /// The one `PATCH /v1/me` is out. `timedOut`: for longer than the first run waits, so the goal page shows.
        case writing(AccountBinding, timedOut: Bool)
        /// The goal page shows the choice preselected. Nothing is written until Continue, and never adopted again.
        case proposed(AccountBinding)

        var owner: AccountBinding {
            switch self {
            case .claimed(let owner), .writing(let owner, _), .proposed(let owner): owner
            }
        }
    }

    enum Decision: Equatable, Sendable {
        /// `/me` isn't known yet.
        case wait
        /// Save the goal now, while the setup interlude is on screen. The goal page never shows.
        case adopt
        /// "Choose later" before sign-in, on a new setup: the same local "Decide later" as the goal page's. Nothing is sent.
        case deferGoal
        /// Show the goal page with the choice preselected.
        case propose
        /// Forget the choice. The goal page, if it is due, asks as usual.
        case discard
    }

    struct Facts: Equatable, Sendable {
        /// The account hasn't reached the tabs on this phone.
        var firstRun: Bool
        /// The choice was pending when this session signed in, and that session is still the one here.
        var owns: Bool
        var demo: Bool
        /// `GET /v1/me` answered.
        var userKnown: Bool
        /// `user.goal != nil || user.goalDetail != nil`.
        var goalSet: Bool
        /// "Decide later" on this phone, or a goal saved in this run.
        var deferredLocally: Bool
        var hasGoal: Bool
        /// "Choose later" in the preview.
        var skipped: Bool
        /// A fresh grant claimed the choice for this session (`Phase.claimed`).
        var claimed: Bool
        /// `user.accountHint != nil`: this phone synced another account.
        var accountHint: Bool
        /// A birth year, sex, weight or a data source: the account was set up before.
        var profileTraces: Bool
        /// This server can store the choice (`DirectionLiveProfile.goalPatch`).
        var patchAvailable: Bool
        /// `uploadGate(for: .healthKit) == nil`.
        var uploadOpen: Bool
    }

    /// The rules, in order (design.md §B). The handoff never overwrites a goal, and writes only for a new setup.
    nonisolated static func decide(_ f: Facts) -> Decision {
        // 1. Not this account's first run, not its choice, or Demo data.
        guard f.firstRun, f.owns, !f.demo else { return .discard }
        // 2. Nothing is decided from an account that isn't known.
        guard f.userKnown else { return .wait }
        // 3. A goal, or "Decide later": answered already.
        if f.goalSet || f.deferredLocally { return .discard }
        let newSetup = f.claimed && !f.accountHint && !f.profileTraces
        // 4. "Choose later" holds for a new setup only. Otherwise the goal page asks, and nothing is proposed.
        if f.skipped { return newSetup ? .deferGoal : .discard }
        // 5. No goal, or one this server cannot store.
        guard f.hasGoal, f.patchAvailable else { return .discard }
        // 6. A new setup: saved now when uploads are open, otherwise shown for a tap.
        if newSetup { return f.uploadOpen ? .adopt : .propose }
        // 7. Ambiguous (consent given before, a hint, traces of an earlier setup): shown for a tap.
        return .propose
    }
}
