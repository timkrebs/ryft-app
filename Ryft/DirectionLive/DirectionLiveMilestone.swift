import SwiftUI

struct DirectionLiveMilestone: View {
    let milestone: OnboardingCoordinator.DirectionMilestone
    let model: OnboardingCoordinator
    @Environment(\.appEnvironment) private var env
    let isCurrent: () -> Bool

    @State private var goal: DirectionProfileGoal?

    init(milestone: OnboardingCoordinator.DirectionMilestone, model: OnboardingCoordinator, isCurrent: @escaping () -> Bool) {
        self.milestone = milestone
        self.model = model
        self.isCurrent = isCurrent
        _goal = State(initialValue: Self.choice(for: model.user?.goal))
    }

    var body: some View {
        switch milestone {
        case .goal: goalPage
        case .connected: connected
        case .allSet: allSet
        }
    }

    private var goalPage: some View {
        DirectionOnboardingFrame(route: .goal, lead: Text("Choose a goal to save to your profile.")) {
            VStack(spacing: DirectionOnboardingMetrics.rowGap) {
                ForEach(goalChoices, id: \.self) { choice in
                    DirectionSelectRow(choice.title, kind: .radio, selected: goal == choice) {
                        if isCurrent() { goal = choice }
                    }
                    .disabled(model.isWorking || wireGoal(choice) == nil)
                    .accessibilityIdentifier("onboarding.goal." + choice.rawValue)
                    .accessibilityHint(wireGoal(choice) == nil ? Text("coming_soon", tableName: "Direction") : Text(""))
                }
                DirectionGateNote(text: Text("More goals are coming soon."), style: .caption)
                model.directionGateError
            }
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionGateButton(title: DirectionGateCopy.continueTitle, busy: model.isWorking) {
                    if let goal, let wire = wireGoal(goal) { answerGoal(wire) }
                }
                .disabled(goal == nil)
                .accessibilityIdentifier("onboarding.goal.continue")
                DirectionQuietButton("decide_later") { answerGoal(nil) }
                    .disabled(model.isWorking)
                    .accessibilityIdentifier("onboarding.goal.later")
            }
        }
    }

    private var goalChoices: [DirectionProfileGoal] {
        let choices = DirectionProfileGoal.prototypeChoices
        if let saved = Self.choice(for: model.user?.goal), !choices.contains(saved) {
            return choices + [saved]
        }
        return choices
    }

    private static func choice(for saved: UserGoal?) -> DirectionProfileGoal? {
        DirectionLiveProfile.wireGoals.first { $0.1 == saved }?.0
    }

    private func wireGoal(_ choice: DirectionProfileGoal) -> UserGoal? {
        DirectionLiveProfile.wireGoals.first { $0.0 == choice }?.1
    }

    private func answerGoal(_ goal: UserGoal?) {
        let owner = AccountBinding(env)
        Task { if isCurrent() { await model.answerDirectionGoal(goal, owner: owner) } }
    }

    private var connected: some View {
        let latest = model.syncStatus?.latest ?? [:]
        let received: [DirectionOnboardingRow] = [
            received(.sleep, in: latest, label: "sleep", icon: .moon),
            received(.workout, in: latest, label: "profile_workouts", icon: .dumbbell),
            received(.hr, in: latest, label: "onboarding_heart_rate", icon: .heart),
        ].compactMap { $0 }
        return DirectionOnboardingFrame(route: .connected,
                                        title: received.isEmpty ? Text("Connection status") : nil,
                                        lead: received.isEmpty ? Text("RYFT has no confirmed data from this setup yet.")
                                            : Text("These records have reached your RYFT account."),
                                        back: back, backDisabled: model.isWorking,
                                        connectionConfirmed: !received.isEmpty) {
            if !received.isEmpty { DirectionOnboardingRows(items: received) }
        } actions: {
            DirectionPrimaryButton("continue") {
                if isCurrent() { model.reviewDirectionConnection(owner: AccountBinding(env)) }
            }
            .accessibilityIdentifier("onboarding.connected.continue")
        }
    }

    private func received(_ kind: SourceKind, in latest: [String: Date], label: LocalizedStringKey, icon: DirectionIcon) -> DirectionOnboardingRow? {
        guard let date = latest[kind.rawValue] else { return nil }
        return DirectionOnboardingRow(label, icon, subtitle: Fmt.date(date))
    }

    private var allSet: some View {
        DirectionOnboardingFrame(route: .allSet, title: model.pendingGate == nil ? nil : Text("Finish setup for now"),
                                 back: back, backDisabled: model.isWorking) {
            DirectionOnboardingTimeline(timeline: [
                .init(title: String(localized: "Today"), detail: "onboarding_all_set_today"),
                .init(title: String(localized: "As data arrives"), detail: "onboarding_all_set_data"),
                .init(title: String(localized: "Any time"), detail: "onboarding_all_set_profile"),
            ])
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                Text("ryft_is_not_a_medical_device_and_does_not_re", tableName: "Direction")
                    .directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
                    .multilineTextAlignment(.center)
                DirectionPrimaryButton("open_today") {
                    if isCurrent() { model.finishDirectionRun(owner: AccountBinding(env)) }
                }
                .accessibilityIdentifier("onboarding.allSet.openToday")
            }
        }
    }

    private var back: (() -> Void)? {
        model.directionBackAction(from: milestone).map { action in
            { if isCurrent() { action() } }
        }
    }
}
