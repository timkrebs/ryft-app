import SwiftUI

struct DirectionLiveMilestone: View {
    let milestone: OnboardingCoordinator.DirectionMilestone
    let model: OnboardingCoordinator
    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    let isCurrent: () -> Bool

    @State private var draftGoal: DirectionProfileGoal?

    private var goal: DirectionProfileGoal? { draftGoal ?? DirectionLiveProfile.goalChoice(for: model.user) }

    init(milestone: OnboardingCoordinator.DirectionMilestone, model: OnboardingCoordinator, isCurrent: @escaping () -> Bool) {
        self.milestone = milestone
        self.model = model
        self.isCurrent = isCurrent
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
                        if isCurrent() { draftGoal = choice }
                    }
                    .disabled(model.isWorking || goalPatch(choice) == nil)
                    .accessibilityIdentifier("onboarding.goal." + choice.rawValue)
                    .accessibilityHint(goalPatch(choice) == nil ? Text("coming_soon", tableName: "Direction") : Text(""))
                }
                if model.user?.servesGoalDetail != true {
                    DirectionGateNote(text: Text("More goals are coming soon."), style: .caption)
                }
                model.directionGateError
            }
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionGateButton(title: DirectionGateCopy.continueTitle, busy: model.isWorking) {
                    if let goal, let patch = goalPatch(goal) { answerGoal(patch) }
                }
                .disabled(goal.flatMap(goalPatch) == nil)
                .accessibilityIdentifier("onboarding.goal.continue")
                DirectionQuietButton("decide_later") { answerGoal(nil) }
                    .disabled(model.isWorking)
                    .accessibilityIdentifier("onboarding.goal.later")
            }
        }
    }

    private var goalChoices: [DirectionProfileGoal] {
        let choices = DirectionProfileGoal.prototypeChoices
        if let saved = DirectionLiveProfile.goalChoice(for: model.user), !choices.contains(saved) {
            return choices + [saved]
        }
        return choices
    }

    private func goalPatch(_ choice: DirectionProfileGoal) -> UserPatch? {
        DirectionLiveProfile.goalPatch(for: choice, user: model.user)
    }

    private func answerGoal(_ patch: UserPatch?) {
        let owner = AccountBinding(env)
        Task { if isCurrent() { await model.answerDirectionGoal(patch, owner: owner) } }
    }

    private var connected: some View {
        let connection = Self.connection(model.syncStatus, locale: locale, timeZone: timeZone)
        let owner = AccountBinding(env)
        let hasCoverage = connection.complete != nil
        let pollOwner = connection.complete == false ? owner : nil
        return DirectionOnboardingFrame(route: .connected,
                                        title: connection.rows.isEmpty ? Text("Connection status") : nil,
                                        lead: hasCoverage ? nil : connection.rows.isEmpty ? Text("RYFT has no confirmed data from this setup yet.")
                                            : Text("These records have reached your RYFT account."),
                                        back: back, backDisabled: model.isWorking,
                                        connectionConfirmed: !connection.rows.isEmpty) {
            if let complete = connection.complete {
                DirectionConnectedCounts(rows: connection.rows, complete: complete)
            } else if !connection.rows.isEmpty {
                DirectionOnboardingRows(items: connection.rows)
            }
        } actions: {
            DirectionPrimaryButton("continue") {
                if isCurrent() { model.reviewDirectionConnection(owner: owner) }
            }
            .accessibilityIdentifier("onboarding.connected.continue")
        }
        .task(id: pollOwner) {
            guard let pollOwner, isCurrent() else { return }
            await model.followDirectionImport(owner: pollOwner)
        }
    }

    static func connection(_ status: SyncStatus?, locale: Locale = .autoupdatingCurrent,
                           timeZone: TimeZone = .autoupdatingCurrent) -> (rows: [DirectionOnboardingRow], complete: Bool?) {
        if let coverage = status?.importCoverage {
            let counts = DirectionConnectedCounts.rows(sleepNights: coverage.sleepNights, workouts: coverage.workouts,
                                                       heartRateDays: coverage.heartRateDays, complete: coverage.complete)
            return (counts, coverage.complete)
        }
        let latest = status?.latest ?? [:]
        let format = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, timeZone: timeZone)
        func received(_ kind: SourceKind, label: LocalizedStringKey, icon: DirectionIcon) -> DirectionOnboardingRow? {
            latest[kind.rawValue].map { DirectionOnboardingRow(label, icon, subtitle: $0.formatted(format)) }
        }
        let receipts: [DirectionOnboardingRow] = [
            received(.sleep, label: "sleep", icon: .moon),
            received(.workout, label: "profile_workouts", icon: .dumbbell),
            received(.hr, label: "onboarding_heart_rate", icon: .heart),
        ].compactMap { $0 }
        return (receipts, nil)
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
