import SwiftUI

struct DirectionLiveMilestone: View {
    let milestone: OnboardingCoordinator.DirectionMilestone
    let model: OnboardingCoordinator
    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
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
        DirectionOnboardingFrame(route: .goal) {
            VStack(spacing: DirectionOnboardingMetrics.rowGap) {
                ForEach(DirectionProfileGoal.prototypeChoices, id: \.self) { choice in
                    DirectionSelectRow(choice.title, kind: .radio, selected: goal == choice) {
                        if isCurrent() { goal = choice }
                    }
                    .disabled(model.isWorking || wireGoal(choice) == nil)
                    .accessibilityIdentifier("onboarding.goal." + choice.rawValue)
                    .accessibilityHint(wireGoal(choice) == nil ? Text("coming_soon", tableName: "Direction") : Text(""))
                }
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

    private static func choice(for saved: UserGoal?) -> DirectionProfileGoal? {
        DirectionLiveProfile.wireGoals.first { $0.1 == saved && DirectionProfileGoal.prototypeChoices.contains($0.0) }?.0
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
            received(.sleep, in: latest, label: "sleep", icon: .moon, tint: DirectionColor.sleep),
            received(.workout, in: latest, label: "profile_workouts", icon: .dumbbell, tint: DirectionColor.strain),
            received(.hr, in: latest, label: "onboarding_heart_rate", icon: .heart, tint: DirectionColor.recovery),
        ].compactMap { $0 }
        return DirectionOnboardingFrame(route: .connected,
                                        title: received.isEmpty ? Text("Connection status") : nil,
                                        lead: received.isEmpty ? Text("RYFT has no confirmed data from this setup yet.")
                                            : Text("These records have reached your RYFT account."),
                                        back: back, backDisabled: model.isWorking,
                                        connectionConfirmed: !received.isEmpty) {
            if !received.isEmpty {
                DirectionOnboardingRows(items: received)
                DirectionConnectionCalibrationNote()
            }
        } actions: {
            VStack(spacing: 0) {
                DirectionPrimaryButton("continue") {
                    if isCurrent() { model.reviewDirectionConnection(owner: AccountBinding(env)) }
                }
                .accessibilityIdentifier("onboarding.connected.continue")
                if model.firstRunShown.contains(.wear), env.flags.isOn(.devicesSetup), let back {
                    DirectionSecondaryButton("connect_another_device", action: back)
                        .disabled(model.isWorking)
                        .padding(.vertical, DirectionOnboardingMetrics.rowGap)
                        .accessibilityIdentifier("onboarding.connected.anotherDevice")
                }
            }
        }
    }

    private func received(_ kind: SourceKind, in latest: [String: Date], label: LocalizedStringKey, icon: DirectionIcon,
                          tint: Color) -> DirectionOnboardingRow? {
        guard let date = latest[kind.rawValue] else { return nil }
        return DirectionOnboardingRow(label, icon, value: date.formatted(.dateTime.year().month(.abbreviated).day().locale(locale)), tint: tint)
    }

    private var allSet: some View {
        let wearable = model.pendingGate == nil && DirectionLiveInputs.hasTracker(model.devices.trackers)
        return DirectionOnboardingFrame(route: .allSet, title: model.pendingGate == nil ? nil : Text("Finish setup for now")) {
            DirectionOnboardingTimeline(timeline: wearable ? DirectionOnboardingCopy.wearableTimeline(locale: locale) : [
                .init(title: String(localized: "Today"), detail: "onboarding_all_set_today"),
                .init(title: String(localized: "As data arrives"), detail: "onboarding_all_set_data"),
            ])
        } actions: {
            VStack(spacing: 0) {
                Text("ryft_is_not_a_medical_device_and_does_not_re", tableName: "Direction")
                    .directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DirectionOnboardingMetrics.subtitleInset - DirectionSpacing.controlPadding)
                    .frame(maxWidth: .infinity, minHeight: DirectionOnboardingMetrics.medicalSlot, alignment: .top)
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
