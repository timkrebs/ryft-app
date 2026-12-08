/// The first run's counted steps, in screen order (docs/work/rft-192/ui.md §1). Welcome, the splash, the
/// account-hint sheet and the system sheets are not steps; Today is where the run ends, not a step.
enum FirstRunStep: String, CaseIterable, Sendable {
    case invite, consent, aboutYou, wear
    case analytics, crashReports
    case health, notifications
    case trackerSetup

    init(_ step: OnboardingCoordinator.Step) {
        switch step {
        case .invite: self = .invite
        case .consent: self = .consent
        case .aboutYou: self = .aboutYou
        case .wear: self = .wear
        }
    }

    /// The coordinator's own step (`OnboardingCoordinator.missing`) for the four it decides; nil for the screens after.
    var flowStep: OnboardingCoordinator.Step? {
        switch self {
        case .invite: .invite
        case .consent: .consent
        case .aboutYou: .aboutYou
        case .wear: .wear
        case .analytics, .crashReports, .health, .notifications, .trackerSetup: nil
        }
    }
}

/// "Step 3 of 7": where a first-run screen is in its run, for `FirstRunStepRule`. Never for a sheet.
struct FirstRunProgress: Equatable, Sendable {
    let step: Int
    let count: Int
}

/// The run's steps, derived each time from what was already shown and what the routing would still show
/// (`OnboardingCoordinator.isDue`): no copy of the inputs. A shown or answered step keeps its slot, in the order it was
/// shown, so a number already seen never moves; the steps not reached yet follow in screen order, and only they come
/// and go as eligibility changes (a late `devices.setup`, a flag turned off). A relaunch starts with nothing shown.
struct FirstRunPlan: Equatable, Sendable {
    let steps: [FirstRunStep]

    nonisolated static func backTarget(shown: [FirstRunStep], from current: FirstRunStep) -> FirstRunStep? {
        guard let index = shown.firstIndex(of: current), index > shown.startIndex else { return nil }
        switch (current, shown[index - 1]) {
        case (.wear, .aboutYou): return .aboutYou
        case (.analytics, .wear), (.crashReports, .wear), (.health, .wear), (.notifications, .wear), (.trackerSetup, .wear):
            return .wear
        default: return nil
        }
    }

    /// `shown`: in the order the screens were shown or answered. `due`: the routing's own predicate per step.
    static func make(shown: [FirstRunStep], due: (FirstRunStep) -> Bool) -> FirstRunPlan {
        var seen = Set<FirstRunStep>()
        let kept = shown.filter { seen.insert($0).inserted }
        return FirstRunPlan(steps: kept + FirstRunStep.allCases.filter { !seen.contains($0) && due($0) })
    }

    /// `step` as "n of m", 1-based; nil when it isn't in the plan, or the plan has fewer than
    /// `FirstRunStepRuleSpec.minimumCount` steps (a run of one has no progress).
    func progress(at step: FirstRunStep) -> FirstRunProgress? {
        guard steps.count >= FirstRunStepRuleSpec.minimumCount, let index = steps.firstIndex(of: step) else { return nil }
        return FirstRunProgress(step: index + 1, count: steps.count)
    }
}
