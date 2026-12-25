import SwiftUI

struct DirectionLiveMilestone: View {
    let milestone: OnboardingCoordinator.DirectionMilestone
    let model: OnboardingCoordinator
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(TrainCoordinator.self) private var train: TrainCoordinator?
    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    let isCurrent: () -> Bool

    @State private var goalsShown = false
    @State private var draftGoal: DirectionProfileGoal?

    /// The tap on this page, then the saved goal, then the goal chosen in the preview before sign-in (proposed only:
    /// nothing is written until Continue).
    private var goal: DirectionProfileGoal? { draftGoal ?? Self.savedChoice(for: model.user) ?? model.directionGoalProposal }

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
            completion(owner: owner).id(owner)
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
        let choices = DirectionProfileGoal.prototypeChoices.filter { goalPatch($0) != nil }
        return DirectionOnboardingFrame(route: .goal) {
            VStack(spacing: DirectionOnboardingMetrics.rowGap) {
                ForEach(Array(choices.enumerated()), id: \.element) { index, choice in
                    DirectionSelectRow(choice.title, kind: .radio, selected: goal == choice) {
                        if isCurrent() { draftGoal = choice }
                    }
                    .disabled(model.isWorking)
                    .accessibilityIdentifier("onboarding.goal." + choice.rawValue)
                    .directionStaggeredAppear(index: index, count: choices.count, active: goalsShown)
                }
                // Only while the row from the preview is the one selected: the sentence is about it.
                if let proposal = model.directionGoalProposal, goal == proposal {
                    DirectionGateNote(text: Text("onboarding_goal_from_preview", tableName: "Direction"))
                        .accessibilityIdentifier("onboarding.goal.fromPreview")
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
        .onAppear { goalsShown = true }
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

    private var recordingAvailable: Bool {
        guard isCurrent(), let train else { return false }
        return DirectionRecordingAccess(env: env, train: train, onboarding: model) != nil
    }

    #if DEBUG
    /// Fixture onboarding has no account. Mirror the rollout and exact preview argument only for its static copy.
    static func fixtureRecordingAvailable(flags: any FeatureFlagProvider, arguments: [String] = ProcessInfo.processInfo.arguments) -> Bool {
        if flags.isOn(.activitiesRecording) && flags.newest(.activitiesRecording) { return true }
        let key = "-RyftRecordingPreview"
        guard let index = arguments.firstIndex(of: key), index == arguments.lastIndex(of: key) else { return false }
        return arguments.dropFirst(index + 1).first == "1"
    }
    #endif

    private func summary(wearable: Bool) -> DirectionSetupSummary {
        let trackers = screens.devices.directionTrackerIDs
        let live = model.directionWearConnections
        let held = live.account == env.auth.accountID ? live.current?.connections ?? [] : []
        let direct = DirectionWearable.directProviders.first { device in
            trackers.contains(device.rawValue) && DirectionLiveInputs.confirmedDirect(
                trackers: [device.rawValue], connections: held, sources: model.syncStatus?.sources ?? []
            )
        }
        let source: DirectionSetupSummary.Source
        if let direct, model.pendingGate == nil { source = .connected(direct) }
        else if wearable && model.syncStatus?.latest.isEmpty == false { source = .received }
        else { source = wearable ? .waiting : .later }
        let canNotify = env.flags.isOn(.pushEnabled) && env.flags.newest(.pushEnabled)
        return DirectionSetupSummary(goal: DirectionLiveProfile.goalChoice(for: model.user), source: source,
                                     recordings: recordingAvailable, notificationsAllowed: canNotify ? screens.push.isAllowed : nil)
    }

    private func completion(owner: AccountBinding) -> some View {
        let wearable = model.pendingGate == nil && DirectionLiveInputs.hasDataSource(state: state, screens: screens)
        func title(_ key: String) -> String {
            Bundle.main.localizedString(forKey: key, value: nil, table: nil, localizations: [locale.language])
        }
        return DirectionOnboardingCompletion(
            recordingAvailable: recordingAvailable,
            alreadyShown: model.hasShownDirectionAllSet || model.explainedDirectionRoute,
            title: model.pendingGate == nil ? nil : Text("Finish setup for now"),
            summary: summary(wearable: wearable),
            tour: {
                if isCurrent(), owner.isCurrent(in: env) { model.openDirectionIntro(owner: owner) }
            },
            timeline: wearable ? DirectionOnboardingCopy.wearableTimeline(locale: locale) : [
                .init(title: title("Today"), detail: "onboarding_all_set_today"),
                .init(title: title("As data arrives"), detail: "onboarding_all_set_data"),
            ],
            onAllSet: {
                if isCurrent(), owner.isCurrent(in: env) { model.showDirectionAllSet(owner: owner) }
            },
            openToday: {
                guard isCurrent(), owner.isCurrent(in: env) else { return }
                model.showDirectionAllSet(owner: owner)
                model.finishFromDirectionSummary(owner: owner)
            }
        )
        .task {
            if isCurrent(), owner.isCurrent(in: env), env.flags.isOn(.pushEnabled) {
                await screens.push.readAuthorizationStatus()
            }
        }
    }

    private var back: (() -> Void)? {
        model.directionBackAction(from: milestone).map { action in
            { if isCurrent() { action() } }
        }
    }
}
