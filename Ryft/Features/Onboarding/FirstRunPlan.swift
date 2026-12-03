/// The first run's counted steps, in screen order (docs/work/rft-192/ui.md §1). Welcome, the splash, the
/// account-hint sheet and the system sheets are not steps; Today is where the run ends, not a step.
enum FirstRunStep: String, CaseIterable, Sendable {
    case invite, consent, aboutYou, wear
    case analytics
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
}

/// "Step 3 of 7": where a first-run screen is in its run, for `FirstRunStepRule`. Never for a sheet.
struct FirstRunProgress: Equatable, Sendable {
    let step: Int
    let count: Int
}

/// A snapshot of the steps still due when the run starts. Answers keep their slots.
/// A tracker selection can add setup in screen order. A relaunch makes a new snapshot.
struct FirstRunPlan: Equatable, Sendable {
    /// What the app knows beyond `OnboardingCoordinator.Facts` when the run starts.
    struct Inputs: Equatable, Sendable {
        var analyticsStep = false
        /// Apple Health's explanation is still to come (`health.isAvailable && !healthIntroDone`).
        var healthIntro = false
        var notificationsPrimer = false
        var trackerSetup = false
    }

    let steps: [FirstRunStep]

    /// The plan for `facts` (the four the coordinator decides, with its invite and `devices.setup` rules) and `inputs`. Demo
    /// data has no first run.
    static func make(_ facts: OnboardingCoordinator.Facts, _ inputs: Inputs) -> FirstRunPlan {
        guard !facts.demo else { return FirstRunPlan(steps: []) }
        var steps = OnboardingCoordinator.missing(facts).map(FirstRunStep.init)
        if inputs.analyticsStep { steps.append(.analytics) }
        if inputs.healthIntro { steps.append(.health) }
        if inputs.notificationsPrimer { steps.append(.notifications) }
        if facts.devicesSetup, inputs.trackerSetup { steps.append(.trackerSetup) }
        return FirstRunPlan(steps: steps)
    }

    func including(_ step: FirstRunStep) -> FirstRunPlan {
        guard !steps.contains(step) else { return self }
        return FirstRunPlan(steps: FirstRunStep.allCases.filter { $0 == step || steps.contains($0) })
    }

    /// `step` as "n of m", 1-based; nil when it isn't in the plan, or the plan has fewer than
    /// `FirstRunStepRuleSpec.minimumCount` steps (a run of one has no progress).
    func progress(at step: FirstRunStep) -> FirstRunProgress? {
        guard steps.count >= FirstRunStepRuleSpec.minimumCount, let index = steps.firstIndex(of: step) else { return nil }
        return FirstRunProgress(step: index + 1, count: steps.count)
    }
}
