// The states the Direction screens draw (loading, calibrating, offline, a sync or page error, busy, empty, no device),
// as values. The shell renders whichever state it is given; a producer decides it (the Debug scenarios today, the
// live app in F2).
import SwiftUI

/// The screen state the shell renders.
enum DirectionScreenState: Equatable {
    case device
    case noDevice
    case noDeviceCheckedIn
    case loading
    case calibrating
    case offline
    case empty
    case syncError
    case pageError
    case busy

    /// The no-device frames replace Today and Health.
    var usesNoDeviceFrames: Bool { self == .noDevice || self == .noDeviceCheckedIn }
}

/// Every screen that has a loading frame.
enum DirectionLoadingScreen: String, CaseIterable {
    case today, train, fuel, health
    case recoveryDetail, sleepDetail, trainLoad, nutritionScore, ryftAge
    case selectActivity, muscleGroups, profile, ryftPlus

    var rows: [DirectionSkeletonRow] {
        switch self {
        case .today: DirectionLoadingMetrics.today
        case .train: DirectionLoadingMetrics.train
        case .fuel: DirectionLoadingMetrics.fuel
        case .health: DirectionLoadingMetrics.health
        case .recoveryDetail: DirectionLoadingMetrics.recoveryDetail
        case .sleepDetail: DirectionLoadingMetrics.sleepDetail
        case .trainLoad: DirectionLoadingMetrics.trainLoad
        case .nutritionScore: DirectionLoadingMetrics.nutritionScore
        case .ryftAge: DirectionLoadingMetrics.ryftAge
        case .selectActivity: DirectionLoadingMetrics.selectActivity
        case .muscleGroups: DirectionLoadingMetrics.muscleGroups
        case .profile: DirectionLoadingMetrics.profile
        case .ryftPlus: DirectionLoadingMetrics.ryftPlus
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .recoveryDetail: "recovery"
        case .sleepDetail: "sleep"
        case .trainLoad: "training_load"
        case .nutritionScore: "nutrition"
        case .ryftAge: "ryft_age"
        case .selectActivity: "select_activity"
        case .muscleGroups: "muscle_groups"
        case .ryftPlus: "ryft_plus"
        default: .init(rawValue)
        }
    }
}

/// Which screens are still loading, and how a screen reports that it appeared. `run` changes with every new loading
/// run, so a screen's wait starts again. The shell carries it into its presentations through the environment.
struct DirectionLoading {
    var run: Int
    /// The screens whose loading frame shows now (empty when nothing loads).
    var pending: Set<DirectionLoadingScreen>
    /// Whether the placeholders shimmer.
    var animatesPlaceholders: Bool
    var repeatsShimmer: Bool
    /// A screen's loading frame appeared: the producer starts or resumes its wait.
    var appear: (DirectionLoadingScreen) async -> Void

    init(run: Int, pending: Set<DirectionLoadingScreen>, animatesPlaceholders: Bool, repeatsShimmer: Bool = false,
         appear: @escaping (DirectionLoadingScreen) async -> Void = { _ in }) {
        self.run = run
        self.pending = pending
        self.animatesPlaceholders = animatesPlaceholders
        self.repeatsShimmer = repeatsShimmer
        self.appear = appear
    }

    func isLoading(_ screen: DirectionLoadingScreen) -> Bool { pending.contains(screen) }

    static let none = DirectionLoading(run: 0, pending: [], animatesPlaceholders: false)
    static let liveToday = DirectionLoading(run: 0, pending: [.today], animatesPlaceholders: true, repeatsShimmer: true)
}

private enum DirectionLoadingKey: EnvironmentKey {
    static let defaultValue = DirectionLoading.none
}

extension EnvironmentValues {
    var directionLoading: DirectionLoading {
        get { self[DirectionLoadingKey.self] }
        set { self[DirectionLoadingKey.self] = newValue }
    }
}

/// The status line under a header: how fresh the data is.
enum DirectionSyncStatus {
    /// Loading: updating, with the last sync.
    case updating(lastSync: DateComponents)
    case liveUpdating(syncedTo: Date?)
    case todayPending(DirectionTodayPending)
    case calibrating(night: Int64, nights: Int64, day: Date)
    case syncError(lastSync: DateComponents)
    case offline(lastSync: DateComponents)

    var tint: Color {
        switch self {
        case .calibrating: DirectionColor.sleep
        case .syncError: DirectionColor.strain
        case .offline, .updating, .liveUpdating, .todayPending: DirectionColor.inactive
        }
    }

    func showsInHeader(sync: DirectionSyncHeader?, catchUp: DirectionCatchUpData?) -> Bool {
        switch self {
        case .todayPending(.waitingForSleep): return true
        case .todayPending(.scoring): return sync?.line?.kind != .updating && sync?.hidesUpdatingOn != .today
        default: return sync == nil && catchUp == nil
        }
    }

    func text(locale: Locale, timeZone: TimeZone = .current) -> String {
        switch self {
        case let .calibrating(night, nights, day):
            DirectionDetailFormat.text("calibration_night_and_date", night, nights, DirectionDetailFormat.dayLabel(day, locale: locale))
        case let .syncError(lastSync): DirectionDetailFormat.text("update_failed_last_sync", DirectionDetailFormat.clock(lastSync))
        case let .offline(lastSync): DirectionDetailFormat.text("offline_last_sync", DirectionDetailFormat.clock(lastSync))
        case let .updating(lastSync): DirectionDetailFormat.text("updating_last_sync", DirectionDetailFormat.clock(lastSync))
        case let .liveUpdating(syncedTo):
            Self.updatingText(syncedTo: syncedTo, locale: locale, timeZone: timeZone)
        case .todayPending(.scoring):
            DirectionDetailFormat.text("today_updating_scores", locale: locale)
        case .todayPending(.waitingForSleep):
            DirectionDetailFormat.text("today_waiting_for_sleep", locale: locale)
        }
    }

    private static func updatingText(syncedTo: Date?, locale: Locale, timeZone: TimeZone) -> String {
        guard let syncedTo else { return DirectionUnwiredNotice.localized("live_loading", locale: locale) }
        var calendar = DirectionDetailFormat.utcCalendar
        calendar.timeZone = timeZone
        let time = DirectionDetailFormat.clock(calendar.dateComponents([.hour, .minute], from: syncedTo))
        let format = DirectionUnwiredNotice.localized("updating_last_sync", locale: locale)
        return String(format: format, locale: locale, time)
    }
}

/// The values the state screens show: the request ID of an error, the sync time, the calibration progress, the busy wait
/// and the last recorded night.
struct DirectionStateData {
    let day: Date
    let requestID: String
    let lastSync: DateComponents
    let calibrationNight: Int64
    let calibrationNights: Int64
    /// How long a busy wait lasts, in seconds.
    let busySeconds: Int
    /// The count an empty journal shows.
    let emptyCount: Int
    /// What the activity search found nothing for.
    let searchQuery: String
    let previousNight: Date
    let previousSleepMinutes: Int
    let previousSleepPercent: Int

    init(day: Date, requestID: String, lastSync: DateComponents, calibrationNight: Int64, calibrationNights: Int64, busySeconds: Int,
         emptyCount: Int, searchQuery: String, previousNight: Date, previousSleepMinutes: Int, previousSleepPercent: Int) {
        self.day = day
        self.requestID = requestID
        self.lastSync = lastSync
        self.calibrationNight = calibrationNight
        self.calibrationNights = calibrationNights
        self.busySeconds = busySeconds
        self.emptyCount = emptyCount
        self.searchQuery = searchQuery
        self.previousNight = previousNight
        self.previousSleepMinutes = previousSleepMinutes
        self.previousSleepPercent = previousSleepPercent
    }

    var updating: DirectionSyncStatus { .updating(lastSync: lastSync) }

    /// "Request ID a81f…c2" as the error details show it.
    var formattedRequestID: String { DirectionDetailFormat.text("profile_request_id", requestID) }
}
