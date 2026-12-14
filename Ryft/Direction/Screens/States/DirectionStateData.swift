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
    /// A screen's loading frame appeared: the producer starts or resumes its wait.
    var appear: (DirectionLoadingScreen) async -> Void

    init(run: Int, pending: Set<DirectionLoadingScreen>, animatesPlaceholders: Bool,
         appear: @escaping (DirectionLoadingScreen) async -> Void = { _ in }) {
        self.run = run
        self.pending = pending
        self.animatesPlaceholders = animatesPlaceholders
        self.appear = appear
    }

    func isLoading(_ screen: DirectionLoadingScreen) -> Bool { pending.contains(screen) }

    static let none = DirectionLoading(run: 0, pending: [], animatesPlaceholders: false)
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
    case calibrating(night: Int64, nights: Int64, day: Date)
    case syncError(lastSync: DateComponents)
    case offline(lastSync: DateComponents)

    var tint: Color {
        switch self {
        case .calibrating: DirectionColor.sleep
        case .syncError: DirectionColor.strain
        case .offline, .updating: DirectionColor.inactive
        }
    }

    func text(locale: Locale) -> String {
        switch self {
        case let .calibrating(night, nights, day):
            DirectionDetailFormat.text("night_3_of_7_sat_dec_12", night, nights, DirectionDetailFormat.dayLabel(day, locale: locale))
        case let .syncError(lastSync): DirectionDetailFormat.text("couldn_t_update_data_from_07_12", DirectionDetailFormat.clock(lastSync))
        case let .offline(lastSync): DirectionDetailFormat.text("offline_data_from_07_12", DirectionDetailFormat.clock(lastSync))
        case let .updating(lastSync): DirectionDetailFormat.text("updating_last_synced_07_12", DirectionDetailFormat.clock(lastSync))
        }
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
