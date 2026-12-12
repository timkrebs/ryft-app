import SwiftUI

enum SleepDestination: Hashable {
    case night, tonight, history
    case schedule(SleepScheduleView.Opening)

    static func path(mode: SleepMode, showingNight: Bool, schedule: SleepScheduleView.Opening?) -> [Self] {
        switch mode {
        case .day: showingNight ? [.night] : []
        case .plan: schedule.map { [.tonight, .schedule($0)] } ?? [.tonight]
        case .week, .month: [.history]
        }
    }

    static func mode(for path: [Self], current: SleepMode) -> SleepMode {
        switch path.last {
        case .tonight, .schedule: .plan
        case .history: current == .month ? .month : .week
        case .night, nil: .day
        }
    }
}

struct RyftSleepStack: View {
    let model: SleepViewModel
    let coach: CoachRowSlot?
    @Environment(ScreenModels.self) private var screens
    @Environment(AppState.self) private var state
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var phase
    @State private var schedule: SleepScheduleView.Opening?
    #if DEBUG
    @State private var showingNight = UserDefaults.standard.string(forKey: "RyftSleepMode") == "night"
    #else
    @State private var showingNight = false
    #endif
    @State private var checkin: CheckinSheetModel?

    private var recovery: RecoveryCheckinStore { screens.recoveryCheckin }

    // One source of truth for external navigation, the history chips and the interactive back gesture.
    private var path: Binding<[SleepDestination]> {
        Binding(get: { SleepDestination.path(mode: model.mode, showingNight: showingNight, schedule: schedule) }, set: { pages in
            if case .schedule(let opening) = pages.last { schedule = opening } else { schedule = nil }
            showingNight = pages.last == .night
            model.mode = SleepDestination.mode(for: pages, current: model.mode)
        })
    }

    private var tonight: CoachBriefPresentation? {
        let coach = screens.coachBrief
        guard let brief = coach.brief, brief.day == coach.accountToday, !brief.stale else { return nil }
        return coach.presentation(strainSoFar: nil, locale: locale)
    }

    private var scheduledPlan: SleepPlan? {
        let bedtime = screens.bedtime
        guard let schedule = bedtime.schedule, let plan = bedtime.plan, bedtime.asOf == nil else { return nil }
        let wake = schedule.nextWake(after: state.env.clock.now(), calendar: bedtime.calendar)
        return BedtimePlanner.matches(plan, wake: wake, calendar: bedtime.calendar) ? plan : nil
    }

    private func recommendation(includesCachedPlan: Bool) -> SleepBedtimeRecommendation? {
        let bedtime = screens.bedtime
        let now = state.env.clock.now()
        let scheduledWake = bedtime.schedule?.nextWake(after: now, calendar: bedtime.calendar)
        let wake = model.planner.pickerMoved ? model.planner.wake : scheduledWake ?? model.planner.wake
        let plan = model.planner.plan.flatMap { plan -> SleepPlan? in
            guard includesCachedPlan || model.planner.asOf == nil else { return nil }
            return plan.wake > now && BedtimePlanner.matches(plan, wake: wake, calendar: bedtime.calendar) ? plan : nil
        } ?? scheduledPlan.flatMap { BedtimePlanner.matches($0, wake: wake, calendar: bedtime.calendar) ? $0 : nil }
        return SleepBedtimeRecommendation(brief: tonight, plan: plan, goal: bedtime.schedule?.goal ?? .peak, calendar: bedtime.calendar, locale: locale)
    }

    private struct OverviewPlanLoad: Equatable {
        let owner: BedtimePlanner.Owner
        let day: String
        let schedule: SleepSchedule?
        let needed: Bool
        let online: Bool
    }

    private var offersCheckin: Bool {
        guard let status = recovery.sheetStatus, status.date == model.selectedDay else { return false }
        switch recovery.card {
        case .due, .done, .skipped: return true
        default: return false
        }
    }

    var body: some View {
        NavigationStack(path: path) {
            ScreenScaffold(showsHeader: false, ryftPage: true) {
                overview
            }
            .navigationDestination(for: SleepDestination.self) { destination in
                switch destination {
                case .night: RyftSleepNight(model: model)
                case .tonight: RyftSleepTonight(model: model, brief: tonight, recommendation: recommendation(includesCachedPlan: true))
                case .history: RyftSleepHistory(model: model)
                case .schedule(let opening): SleepScheduleView(planner: screens.bedtime, opening: opening)
                }
            }
        }
        .onChange(of: model.mode) { _, mode in
            if mode != .day { showingNight = false }
            if mode != .plan { schedule = nil }
        }
        .onChange(of: model.modes, initial: true) { _, modes in
            if !modes.contains(model.mode) { model.mode = .day }
        }
        .sheet(item: $checkin, onDismiss: { recovery.isPresentingSheet = false }) {
            CheckinSheet(model: $0).environment(\.ryftScope, true).presentedRoot()
        }
        .onChange(of: recovery.owner) { _, _ in checkin = nil }
        .onChange(of: recovery.offersSheet) { _, offered in
            if !offered, checkin?.isWorking != true { checkin = nil }
        }
        .onChange(of: recovery.sheetStatus?.date) { _, date in
            if let sheet = checkin, !sheet.isWorking, sheet.wakeDay != date { checkin = nil }
        }
        .task(id: CheckinLoad(owner: recovery.owner, day: recovery.today, enabled: recovery.enabled,
                              refreshed: state.lastUpdated, active: phase == .active)) {
            await recovery.load()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            if checkin?.isWorking != true { checkin = nil }
            Task { await recovery.load() }
        }
    }

    private struct CheckinLoad: Equatable {
        let owner: RecoveryCheckinStore.Owner
        let day: String
        let enabled: Bool
        let refreshed: Date?
        let active: Bool
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: Theme.Ryft.space(3)) {
            ScreenHeaderStack {
                HStack {
                    Text("Sleep").ryftType(.heading).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Theme.Ryft.grid)
                    HeaderActions()
                }
            } dates: {
                SleepHeader(content: model.header, step: model.step(by:), showsTitle: false)
            }
            if model.isDemo { Text("Demo data").ryftType(.utility) }
            NavigationLink(value: SleepDestination.night) {
                RyftScoreTile(topic: .sleep) {
                    VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
                        let night = model.isToday ? String(localized: "Last night") : model.date.formatted(.dateTime.month(.abbreviated).day().locale(locale))
                        let timeRange = model.sleep.flatMap { sleep in
                            sleep.start.flatMap { start in sleep.end.map { "\(Fmt.time(start, locale: locale))–\(Fmt.time($0, locale: locale))" } }
                        }
                        Text(verbatim: [night, timeRange].compactMap { $0 }.joined(separator: " · ")).ryftType(.utility)
                        RyftSleepSummary(model: model, detailed: false)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("sleep.overview.night")
            if let failure = model.failure { model.ryftFailure(failure) }
            if model.hasNoHealthData, model.board.look == .noSleep { HealthAccessHint() }
            if let sleep = model.sleep { RyftSleepStages(sleep: sleep) }
            if let coach {
                let row = coach.content
                GroupedCard {
                    GroupedRow.push(Text(verbatim: row.kicker), value: Text(verbatim: row.value),
                                    detail: Text(verbatim: ([row.noun, row.tag].compactMap { $0 } + row.captions).joined(separator: " · "))) {
                        state.env.analytics.track(.coachAction(.recommendationOpened))
                        coach.open()
                    }
                    .accessibilityLabel(Text(verbatim: row.accessibilityLabel))
                    .accessibilityHint(Text(verbatim: row.accessibilityHint))
                }
            }
            if model.modes.contains(.plan) {
                let bedtime = screens.bedtime
                let recommendation = recommendation(includesCachedPlan: false)
                let load = OverviewPlanLoad(owner: bedtime.owner, day: recovery.today, schedule: bedtime.schedule,
                                            needed: model.mode == .day && tonight?.sleepWindow?.fromMinute == nil, online: model.isOnline)
                GroupedCard(Text("Tonight")) {
                    let title = recommendation.flatMap { $0.endTime == nil ? nil : Text("Bedtime \($0.time)") } ?? Text("Bedtime")
                    let subtitle = recommendation.map { bedtime in
                        let need = Fmt.sleepDuration(bedtime.need)
                        return bedtime.endTime == nil ? Text("Sleep need: \(need)") : Text("so you reach \(need)")
                    } ?? Text(String(localized: "coach.recover.none", defaultValue: "No sleep window yet",
                                     comment: "Coach Recover row: there is no sleep window."))
                    GroupedRow.push(title, detail: subtitle, icon: "moon",
                                    identifier: "sleep.overview.tonight", route: SleepDestination.tonight)
                }
                .task(id: load) {
                    guard load.needed else { return }
                    model.planner.follow(bedtime.schedule, tonight: scheduledPlan, tonightFetchedAt: bedtime.planFetchedAt)
                    await model.planner.load()
                }
                .padding(.top, Theme.Ryft.space(3))
            }
            GroupedCard(Text("More")) {
                GroupedRow.push(Text("Sleep history"), detail: Text("7 or 30 nights"), icon: "chart.bar",
                                identifier: "sleep.overview.history", route: SleepDestination.history)
                if offersCheckin {
                    GroupedRow.push(Text("Morning check-in"), detail: Text("If you slept without a watch"), icon: "pencil",
                                    identifier: "sleep.overview.checkin") {
                        guard let sheet = TodayViewModel.makeCheckinSheet(store: recovery) else { return }
                        recovery.isPresentingSheet = true
                        checkin = sheet
                    }
                }
            }
            .padding(.top, Theme.Ryft.space(3))
        }
        .foregroundStyle(Theme.Ryft.ink)
    }
}

struct RyftSleepPage<Content: View>: View {
    let title: Text
    let isDemo: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScreenScaffold(showsHeader: false, ryftPage: true) {
            VStack(alignment: .leading, spacing: Theme.Ryft.space(3)) {
                PushedHeader(title, identifierPrefix: "subpage").ryftTitleStyle(.body)
                if isDemo { Text("Demo data").ryftType(.utility).foregroundStyle(Theme.Ryft.muted) }
                content()
            }
        }
        .keepsBackSwipe()
    }
}

extension SleepViewModel {
    func ryftFailure(_ failure: SleepLoadFailure) -> some View {
        InlineMessage(message: failure.message, systemImage: failure.systemImage, retryTitle: failure.action.title,
                      details: failure.details, retry: failure.action.button(retry: { await self.load() },
                                                                             signIn: { await self.signIn() }),
                      identifier: "sleep.failure")
    }
}

#Preview("Sleep overview") {
    SleepView().ryftDesignPreview().previewEnvironment(.preview(flags: [.designRyft: true, .sleepPlanner: true]))
}
