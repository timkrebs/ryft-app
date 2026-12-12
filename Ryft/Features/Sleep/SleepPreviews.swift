// Sleep's previews (Nocturne, docs/work/2026-11-16-nocturne/design.md §P4-10): dark only, each state at the default size
// and at AX3. The nights are the board's night from `MockData` (T4.0) and the variants the states need, built here so
// `MockData` stays as Today needs it. The shots and hosted tests use the same scenes.
import SwiftUI

/// One state of Sleep → Day as values: the header, the board and the night under it.
struct SleepPreviewScene {
    enum Night: String, CaseIterable {
        case latest, thin, oldest, older, loading, failed, noSleep, pending, noStages, noTimeline, noNeed, reduceTransparency
        /// Pending with `sleep: null` (the API's placeholder day): Apple Health's raw night; and without one either.
        case pendingRaw, pendingEmpty
        /// `waiting_for_sleep` with `sleep: null` (a watch charging overnight): Apple Health has a night, the platform
        /// none; Sleep says what Today says and hides the raw night.
        case waitingForSleep
        /// A failed load the platform answered (503 with a request ID): the busy sentence, Details.
        case failedBusy
        /// Failed signed out: Sign in instead of Try again; an outdated app: no button (trying again fixes neither).
        case failedSignedOut, failedTooOld
    }

    /// Apple Health's night for `pendingRaw`: 7:17 asleep, woken at 06:52 (Today's pending scenario's night).
    static func rawNight(today: Date) -> RawNight {
        let wake = today.addingTimeInterval(6 * 3_600 + 52 * 60)
        return RawNight(asleepMin: 437, bedtime: wake.addingTimeInterval(-8 * 3_600 + 25 * 60), wake: wake,
                        source: "Garmin Connect")
    }

    let night: Night
    let date: Date
    let header: SleepHeaderContent
    let board: SleepBoard
    let sleep: SleepDetail?
    let score: DailyScore?
    /// A failed load's symbol and Details.
    let failure: SleepLoadFailure?

    /// Days back: an older night with a need, and `MockData.BoardWeek`'s night scored without one (its `nil` share, week
    /// index 2 of offsets 6 … 0).
    static let olderNight = 2, noNeedNight = 4

    var numeralStyle: DotNumeral.Style { night == .thin ? .light : .dots }
    var reduceTransparency: Bool? { night == .reduceTransparency ? true : nil }

    init(_ night: Night) {
        let today = Calendar.current.startOfDay(for: .now)
        var date = today
        var detail: DayDetail? = MockData.todayDetail
        var isLoading = false
        var failure: SleepLoadFailure?
        var rawNight: RawNight?
        switch night {
        case .latest, .thin, .reduceTransparency:
            break
        case .older:
            date = DayFormat.shift(today, days: -Self.olderNight)
            detail = MockData.detail(for: date)
        case .oldest:
            date = DayFormat.shift(today, days: -(MockData.historyDays - 1))
            detail = MockData.detail(for: date)
        case .noNeed:
            // MockData's night without a need (BoardWeek): no zone, no middle label, "Asleep" alone.
            date = DayFormat.shift(today, days: -Self.noNeedNight)
            detail = MockData.detail(for: date)
        case .loading:
            detail = nil
            isLoading = true
        case .failed:
            detail = nil
            // What `SleepViewModel.load()` keeps when the request fails offline and nothing is cached.
            failure = SleepLoadFailure(APIError.transport(URLError(.notConnectedToInternet)), isOnline: false, at: .now)
        case .failedBusy:
            detail = nil
            failure = SleepLoadFailure(APIError.http(503, "", requestID: "01JD8K2V9Q7M3X"), isOnline: true, at: .now)
        case .failedSignedOut:
            detail = nil
            failure = SleepLoadFailure(APIError.signedOut, isOnline: true, at: .now)
        case .failedTooOld:
            detail = nil
            failure = SleepLoadFailure(reason: .appTooOld)
        case .noSleep:
            detail?.sleep = nil
        case .pending:
            // The raw night is in, the score isn't.
            detail?.score = DailyScore(day: DayFormat.string(from: today), sleepActualMin: 468, scoringState: .pending)
        case .pendingRaw, .pendingEmpty:
            // What `GET /v1/days/{day}` answers while the night is scored: the placeholder score, `sleep: null`.
            detail = DayDetail(score: DailyScore(day: DayFormat.string(from: today), scoringState: .pending), sleep: nil,
                               workouts: [])
            rawNight = night == .pendingRaw ? Self.rawNight(today: today) : nil
        case .waitingForSleep:
            detail = DayDetail(score: DailyScore(day: DayFormat.string(from: today), scoringState: .waitingForSleep),
                               sleep: nil, workouts: [])
            rawNight = Self.rawNight(today: today)
        case .noStages:
            detail?.sleep?.stages = []
            detail?.sleep?.hasStages = false
            detail?.sleep?.segments = []
        case .noTimeline:
            detail?.sleep?.segments = []
        }
        let score = detail?.score
        let marker = DayMarker.kind(for: score)
        let week = (0..<SleepBoard.weekNights).reversed().map { back in
            Self.score(DayFormat.shift(date, days: -back))?.sleepConsistency
        }
        self.night = night
        self.date = date
        header = SleepHeaderContent(mode: .day, night: date, today: today, marker: marker,
                                    canStepBack: night != .oldest, canStepForward: date < today)
        board = SleepBoard(sleep: detail?.sleep, score: score,
                           previousDebt: Self.score(DayFormat.shift(date, days: -1))?.sleepDebtMin,
                           weekConsistency: week,
                           scoring: SleepBoard.NightScoring(score?.scoringState, isToday: date == today,
                                                            hasNight: detail?.sleep != nil,
                                                            dayIsScored: score.map(TodayStates.isScored)),
                           isLoading: isLoading, error: failure?.message, rawNight: rawNight)
        sleep = detail?.sleep
        self.failure = failure
        self.score = score
    }

    private static func score(_ date: Date) -> DailyScore? {
        let day = DayFormat.string(from: date)
        return MockData.history.first { $0.day == day }
    }
}

/// Sleep → Day for a scene, as `SleepView` lays it out.
struct SleepPreviewPage: View {
    let scene: SleepPreviewScene
    /// Today's brief, the Recovery slice (`app.structure_v2`), or none.
    var coach: CoachRowContent?

    init(_ night: SleepPreviewScene.Night, coach: CoachRowContent? = nil) {
        scene = SleepPreviewScene(night)
        self.coach = coach
    }

    var body: some View {
        NavigationStack {
            SleepPage(header: scene.header, mode: .constant(.day), modes: SleepMode.allCases, step: { _ in },
                      structureV2: coach != nil) {
                SleepDay(board: scene.board, sleep: scene.sleep, score: scene.score, night: scene.date,
                         numeralStyle: scene.numeralStyle, reduceTransparency: scene.reduceTransparency,
                         failure: scene.failure, retry: scene.failure != nil ? {} : nil,
                         signIn: scene.failure != nil ? {} : nil,
                         coachRow: coach.map { CoachRowSlot(content: $0) {} })
            }
        }
    }
}

/// The real screen in another mode (Week, Month, Bedtime keep their content under the header and the picker).
private struct SleepModePreview: View {
    let mode: SleepMode
    @Environment(ScreenModels.self) private var screens

    var body: some View {
        SleepView().onAppear { screens.sleep.mode = mode }
    }
}

private extension View {
    func ax3() -> some View { environment(\.dynamicTypeSize, .accessibility3) }
}

#Preview("Sleep · scored") { SleepView().previewEnvironment() }
#Preview("Sleep · scored · AX3") { SleepView().previewEnvironment().ax3() }
#Preview("Sleep · thin digits") { SleepPreviewPage(.thin).previewEnvironment() }
#Preview("Sleep · thin digits · AX3") { SleepPreviewPage(.thin).previewEnvironment().ax3() }
#Preview("Sleep · latest night") { SleepPreviewPage(.latest).previewEnvironment() }
#Preview("Sleep · coach row") {
    SleepPreviewPage(.latest, coach: MockCoach.presentation(.jonas).coachRow(.sleep))
        .previewEnvironment(.preview(flags: [.structureV2: true, .todayRecommendation: true]))
}
#Preview("Sleep · coach row · AX3") {
    SleepPreviewPage(.latest, coach: MockCoach.presentation(.mara).coachRow(.sleep))
        .previewEnvironment(.preview(flags: [.structureV2: true, .todayRecommendation: true])).ax3()
}
#Preview("Sleep · coach row · German") {
    SleepPreviewPage(.latest, coach: MockCoach.presentation(.jonas, locale: Locale(identifier: "de_DE")).coachRow(.sleep))
        .previewEnvironment(.preview(flags: [.structureV2: true, .todayRecommendation: true]))
        .environment(\.locale, Locale(identifier: "de_DE"))
}
#Preview("Sleep · latest night · AX3") { SleepPreviewPage(.latest).previewEnvironment().ax3() }
#Preview("Sleep · oldest night") { SleepPreviewPage(.oldest).previewEnvironment() }
#Preview("Sleep · oldest night · AX3") { SleepPreviewPage(.oldest).previewEnvironment().ax3() }
#Preview("Sleep · an older night") { SleepPreviewPage(.older).previewEnvironment() }
#Preview("Sleep · an older night · AX3") { SleepPreviewPage(.older).previewEnvironment().ax3() }
#Preview("Sleep · loading") { SleepPreviewPage(.loading).previewEnvironment() }
#Preview("Sleep · loading · AX3") { SleepPreviewPage(.loading).previewEnvironment().ax3() }
#Preview("Sleep · load error") { SleepPreviewPage(.failed).previewEnvironment() }
#Preview("Sleep · load error · AX3") { SleepPreviewPage(.failed).previewEnvironment().ax3() }
#Preview("Sleep · load error, the platform busy") { SleepPreviewPage(.failedBusy).previewEnvironment() }
#Preview("Sleep · load error, the platform busy · AX3") { SleepPreviewPage(.failedBusy).previewEnvironment().ax3() }
#Preview("Sleep · load error, signed out") { SleepPreviewPage(.failedSignedOut).previewEnvironment() }
#Preview("Sleep · load error, app too old") { SleepPreviewPage(.failedTooOld).previewEnvironment() }
#Preview("Sleep · no sleep") { SleepPreviewPage(.noSleep).previewEnvironment() }
#Preview("Sleep · no sleep · AX3") { SleepPreviewPage(.noSleep).previewEnvironment().ax3() }
#Preview("Sleep · pending score") { SleepPreviewPage(.pending).previewEnvironment() }
#Preview("Sleep · pending score · AX3") { SleepPreviewPage(.pending).previewEnvironment().ax3() }
#Preview("Sleep · pending, Apple Health's night") { SleepPreviewPage(.pendingRaw).previewEnvironment() }
#Preview("Sleep · pending, Apple Health's night · AX3") { SleepPreviewPage(.pendingRaw).previewEnvironment().ax3() }
#Preview("Sleep · pending, no night yet") { SleepPreviewPage(.pendingEmpty).previewEnvironment() }
#Preview("Sleep · pending, no night yet · AX3") { SleepPreviewPage(.pendingEmpty).previewEnvironment().ax3() }
#Preview("Sleep · waiting for last night") { SleepPreviewPage(.waitingForSleep).previewEnvironment() }
#Preview("Sleep · waiting for last night · AX3") { SleepPreviewPage(.waitingForSleep).previewEnvironment().ax3() }
#Preview("Sleep · no stages") { SleepPreviewPage(.noStages).previewEnvironment() }
#Preview("Sleep · no stages · AX3") { SleepPreviewPage(.noStages).previewEnvironment().ax3() }
#Preview("Sleep · no timeline") { SleepPreviewPage(.noTimeline).previewEnvironment() }
#Preview("Sleep · no timeline · AX3") { SleepPreviewPage(.noTimeline).previewEnvironment().ax3() }
#Preview("Sleep · no need") { SleepPreviewPage(.noNeed).previewEnvironment() }
#Preview("Sleep · no need · AX3") { SleepPreviewPage(.noNeed).previewEnvironment().ax3() }
#Preview("Sleep · Reduce Transparency") { SleepPreviewPage(.reduceTransparency).previewEnvironment() }
#Preview("Sleep · Reduce Transparency · AX3") { SleepPreviewPage(.reduceTransparency).previewEnvironment().ax3() }

#Preview("Sleep · with a nap") {
    // The board's night had a nap: the chip and its line open the details card.
    ScrollView {
        SleepNightCards(sleep: MockData.todayDetail.sleep ?? SleepDetail(), score: MockData.todayScore)
            .padding(20)
    }
    .background(Theme.background)
    .previewEnvironment()
}

#Preview("Sleep · with a nap · AX3") {
    ScrollView {
        SleepNightCards(sleep: MockData.todayDetail.sleep ?? SleepDetail(), score: MockData.todayScore)
            .padding(20)
    }
    .background(Theme.background)
    .previewEnvironment()
    .ax3()
}

#Preview("Sleep · Week") { SleepModePreview(mode: .week).previewEnvironment() }
#Preview("Sleep · Week · AX3") { SleepModePreview(mode: .week).previewEnvironment().ax3() }
#Preview("Sleep · Month") { SleepModePreview(mode: .month).previewEnvironment() }
#Preview("Sleep · Month · AX3") { SleepModePreview(mode: .month).previewEnvironment().ax3() }
#Preview("Sleep · Bedtime") { SleepModePreview(mode: .plan).previewEnvironment() }
#Preview("Sleep · Bedtime · AX3") { SleepModePreview(mode: .plan).previewEnvironment().ax3() }

#Preview("Sleep need") {
    let state = MockSleepNeedStates.state()
    SleepNeedSheet(need: MockSleepNeedStates.need, total: "8h 18m", night: "Last night · Sun, Nov 15",
                   editor: BodySettingsEditor(state: state))
        .previewEnvironment(state)
}

#Preview("Sleep need · AX3") {
    let state = MockSleepNeedStates.state()
    SleepNeedSheet(need: MockSleepNeedStates.needWithNap, total: "7h 53m", night: "Last night · Sun, Nov 15",
                   editor: BodySettingsEditor(state: state))
        .previewEnvironment(state)
        .ax3()
}

#Preview("Sleep need · no breakdown") {
    let state = MockSleepNeedStates.state()
    SleepNeedSheet(need: nil, total: "8h 18m", needMinutes: 498, night: "Last night · Sun, Nov 15",
                   editor: BodySettingsEditor(state: state))
        .previewEnvironment(state)
}

#Preview("Sleep need · no breakdown · AX3") {
    let state = MockSleepNeedStates.state()
    SleepNeedSheet(need: nil, total: "8h 18m", needMinutes: 498, night: "Last night · Sun, Nov 15",
                   editor: BodySettingsEditor(state: state))
        .previewEnvironment(state)
        .ax3()
}

#Preview("Sleep need · offline, no account") {
    let state = MockSleepNeedStates.state(account: false, online: false)
    SleepNeedSheet(need: MockSleepNeedStates.need, total: "8h 18m", night: "Last night · Sun, Nov 15",
                   editor: BodySettingsEditor(state: state))
        .previewEnvironment(state)
}

/// Uses the same model and loader as the tab for each pushed page.
struct SleepPreviewDestination: View {
    let destination: SleepDestination
    @Environment(ScreenModels.self) private var screens

    var body: some View {
        Group {
            switch destination {
            case .night: RyftSleepNight(model: screens.sleep)
            case .tonight:
                let bedtime = screens.bedtime
                let recommendation = SleepBedtimeRecommendation(brief: nil, plan: screens.sleep.planner.plan, goal: bedtime.schedule?.goal ?? .peak,
                                                                calendar: bedtime.calendar, locale: .current)
                RyftSleepTonight(model: screens.sleep, brief: nil, recommendation: recommendation)
            case .history: RyftSleepHistory(model: screens.sleep)
            case .schedule(let opening): SleepScheduleView(planner: screens.bedtime, opening: opening)
            }
        }
        .environment(\.ryftLinedRows, true)
        .task {
            screens.sleep.mode = SleepDestination.mode(for: [destination], current: .day)
            await screens.sleep.load(bedtime: screens.bedtime)
        }
    }
}

#Preview("Pushed sleep page") {
    SleepPreviewDestination(destination: .night).ryftDesignPreview().previewEnvironment()
}
