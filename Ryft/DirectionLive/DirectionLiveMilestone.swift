import SwiftUI

struct DirectionLiveMilestone: View {
    let milestone: OnboardingCoordinator.DirectionMilestone
    let model: OnboardingCoordinator
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    let isCurrent: () -> Bool

    @State private var draftGoal: DirectionProfileGoal?

    private var goal: DirectionProfileGoal? { draftGoal ?? Self.savedChoice(for: model.user) }

    init(milestone: OnboardingCoordinator.DirectionMilestone, model: OnboardingCoordinator, isCurrent: @escaping () -> Bool) {
        self.milestone = milestone
        self.model = model
        self.isCurrent = isCurrent
    }

    var body: some View {
        let owner = AccountBinding(env)
        switch milestone {
        case .setupInterlude:
            DirectionSetupInterlude {
                if isCurrent() { model.continueDirectionSetup(owner: owner) }
            }
        case .goal: goalPage
        case .readingData:
            DirectionReadingData(offline: !env.connectivity.isOnline)
                .onAppear { if isCurrent() { model.observeDirectionReading(owner: owner) } }
        case .connected: connected
        case .allSet:
            allSet.onAppear { if isCurrent() { model.showDirectionAllSet(owner: owner) } }
        case .intro:
            if isCurrent(), let page = model.directionIntroPage {
                DirectionIntro(values: DirectionLiveIntro.values(state: state, screens: screens, locale: locale),
                               page: DirectionIntroPage(rawValue: page) ?? .welcome, select: { next in
                                   if isCurrent() { model.selectDirectionIntroPage(next.rawValue, owner: owner) }
                               }, finish: {
                                   if isCurrent() { model.finishDirectionRun(owner: owner) }
                               }, close: {
                                   if isCurrent() { model.finishDirectionRun(owner: owner, closing: true) }
                               })
                    .task(id: state.pickerDayBoundary.scheduleRevision) { await state.pickerDayBoundary.followWhileVisible() }
            }
        }
    }

    private var goalPage: some View {
        DirectionOnboardingFrame(route: .goal) {
            VStack(spacing: DirectionOnboardingMetrics.rowGap) {
                ForEach(DirectionProfileGoal.prototypeChoices, id: \.self) { choice in
                    DirectionSelectRow(choice.title, kind: .radio, selected: goal == choice) {
                        if isCurrent() { draftGoal = choice }
                    }
                    .disabled(model.isWorking || goalPatch(choice) == nil)
                    .accessibilityIdentifier("onboarding.goal." + choice.rawValue)
                    .accessibilityHint(goalPatch(choice) == nil ? Text("coming_soon", tableName: "Direction") : Text(""))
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

    private static func savedChoice(for user: User?) -> DirectionProfileGoal? {
        DirectionLiveProfile.goalChoice(for: user).flatMap { DirectionProfileGoal.prototypeChoices.contains($0) ? $0 : nil }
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
                DirectionConnectionCalibrationNote()
            }
        } actions: {
            VStack(spacing: 0) {
                DirectionPrimaryButton("continue") {
                    if isCurrent() { model.reviewDirectionConnection(owner: owner) }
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
        let format = Date.FormatStyle(locale: locale, timeZone: timeZone).year().month(.abbreviated).day()
        func received(_ kind: SourceKind, label: LocalizedStringKey, icon: DirectionIcon, tint: Color) -> DirectionOnboardingRow? {
            latest[kind.rawValue].map { DirectionOnboardingRow(label, icon, value: $0.formatted(format), tint: tint) }
        }
        let receipts: [DirectionOnboardingRow] = [
            received(.sleep, label: "sleep", icon: .moon, tint: DirectionColor.sleep),
            received(.workout, label: "profile_workouts", icon: .dumbbell, tint: DirectionColor.strain),
            received(.hr, label: "onboarding_heart_rate", icon: .heart, tint: DirectionColor.recovery),
        ].compactMap { $0 }
        return (receipts, nil)
    }

    private var allSet: some View {
        let wearable = model.pendingGate == nil && DirectionLiveInputs.hasDataSource(state: state, screens: screens)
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
                    if isCurrent() { model.openDirectionIntro(owner: AccountBinding(env)) }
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
