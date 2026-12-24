import Testing
@testable import Ryft

/// `DirectionGoalHandoff.decide`, rule by rule and in order (docs/work/2026-12-23-direction-week/design.md §B).
@MainActor
@Suite("Direction goal handoff: decide")
struct DirectionGoalHandoffTests {
    private typealias Facts = DirectionGoalHandoff.Facts

    /// A new setup with a goal this server stores and uploads open: the one case that writes.
    private static let eligible = Facts(firstRun: true, owns: true, demo: false, userKnown: true, goalSet: false,
                                        deferredLocally: false, hasGoal: true, skipped: false, claimed: true,
                                        accountHint: false, profileTraces: false, patchAvailable: true, uploadOpen: true)

    private func decide(_ change: (inout Facts) -> Void = { _ in }) -> DirectionGoalHandoff.Decision {
        var facts = Self.eligible
        change(&facts)
        return DirectionGoalHandoff.decide(facts)
    }

    @Test func aNewSetupWithOpenUploadsIsAdopted() {
        #expect(decide() == .adopt)
    }

    @Test func rule1_notTheFirstRunNotOwnedOrDemoIsDiscarded() {
        #expect(decide { $0.firstRun = false } == .discard)
        #expect(decide { $0.owns = false } == .discard)
        #expect(decide { $0.demo = true } == .discard)
    }

    @Test func rule1_comesBeforeWaitingForTheAccount() {
        let changes: [(inout Facts) -> Void] = [{ $0.firstRun = false }, { $0.owns = false }, { $0.demo = true }]
        for change in changes {
            #expect(decide { change(&$0); $0.userKnown = false } == .discard)
        }
    }

    @Test func rule2_anUnknownAccountWaits() {
        #expect(decide { $0.userKnown = false } == .wait)
        // Nothing else is read before /me: not a goal, a skip or a missing mapping.
        #expect(decide { $0.userKnown = false; $0.goalSet = true; $0.skipped = true; $0.patchAvailable = false } == .wait)
    }

    @Test func rule3_aGoalOrADeferralIsNeverOverwritten() {
        #expect(decide { $0.goalSet = true } == .discard)
        #expect(decide { $0.deferredLocally = true } == .discard)
    }

    @Test func rule3_comesBeforeTheSkipAndTheProposal() {
        // A skip on an account that has a goal defers nothing, and an ambiguous account with a goal is shown nothing.
        #expect(decide { $0.goalSet = true; $0.skipped = true; $0.hasGoal = false } == .discard)
        #expect(decide { $0.goalSet = true; $0.claimed = false } == .discard)
        #expect(decide { $0.deferredLocally = true; $0.accountHint = true } == .discard)
    }

    @Test func rule4_aSkipIsDeferredOnlyForANewSetup() {
        let skip: (inout Facts) -> Void = { $0.skipped = true; $0.hasGoal = false; $0.patchAvailable = false }
        #expect(decide(skip) == .deferGoal)
        // The deferral is local: it needs no open upload gate.
        #expect(decide { skip(&$0); $0.uploadOpen = false } == .deferGoal)
        #expect(decide { skip(&$0); $0.claimed = false } == .discard)
        #expect(decide { skip(&$0); $0.accountHint = true } == .discard)
        #expect(decide { skip(&$0); $0.profileTraces = true } == .discard)
    }

    @Test func rule4_comesBeforeTheGoal() {
        // "Choose later" wins over a goal the value still carries: nothing is written.
        #expect(decide { $0.skipped = true } == .deferGoal)
        #expect(decide { $0.skipped = true; $0.claimed = false } == .discard)
    }

    @Test func rule5_noGoalOrNoMappingIsDiscarded() {
        #expect(decide { $0.patchAvailable = false } == .discard)
        #expect(decide { $0.hasGoal = false } == .discard)
        // Also where it would only be proposed: this server cannot store it, so the normal goal page asks.
        #expect(decide { $0.patchAvailable = false; $0.claimed = false } == .discard)
        #expect(decide { $0.patchAvailable = false; $0.uploadOpen = false } == .discard)
    }

    @Test func rule6_aNewSetupWithClosedUploadsIsProposed() {
        #expect(decide { $0.uploadOpen = false } == .propose)
    }

    @Test func rule7_everythingAmbiguousIsProposed() {
        #expect(decide { $0.claimed = false } == .propose)
        #expect(decide { $0.accountHint = true } == .propose)
        #expect(decide { $0.profileTraces = true } == .propose)
        // Open uploads never turn an ambiguous account into a write.
        #expect(decide { $0.claimed = false; $0.uploadOpen = true } == .propose)
        #expect(decide { $0.accountHint = true; $0.profileTraces = true; $0.uploadOpen = false } == .propose)
    }

    /// Adopt needs every condition at once: flipping any single fact gives another decision.
    @Test func adoptNeedsEveryFact() {
        let changes: [(inout Facts) -> Void] = [
            { $0.firstRun = false }, { $0.owns = false }, { $0.demo = true }, { $0.userKnown = false }, { $0.goalSet = true },
            { $0.deferredLocally = true }, { $0.hasGoal = false }, { $0.skipped = true }, { $0.claimed = false },
            { $0.accountHint = true }, { $0.profileTraces = true }, { $0.patchAvailable = false }, { $0.uploadOpen = false },
        ]
        for change in changes {
            #expect(decide(change) != .adopt)
        }
    }
}
