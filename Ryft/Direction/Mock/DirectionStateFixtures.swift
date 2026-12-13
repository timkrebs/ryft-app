#if DEBUG
import SwiftUI

enum DirectionStateFixtures {
    static let requestID = "a81f…c2"
    static var query: String { DirectionDetailFormat.text("activity_search_sample") }
    static let emptyCount = 0
    static let previousNight = Date(timeIntervalSince1970: 1_796_860_800)
    static let previousSleepMinutes = 432
    static let previousSleepPercent = 88
    static var formattedID: String { DirectionDetailFormat.text("profile_request_id", requestID) }

    static let night: Int64 = 3
    static let nights: Int64 = 7
    static let lastSync = DateComponents(hour: 7, minute: 12)

    static func tint(_ scenario: DirectionScenario) -> Color {
        switch scenario {
        case .calibrating: DirectionColor.sleep
        case .syncError: DirectionColor.strain
        case .offline: DirectionColor.inactive
        default: DirectionColor.inactive
        }
    }

    static func status(_ scenario: DirectionScenario, locale: Locale) -> String {
        let device = DirectionDeviceFixtures.device
        let time = device.clock(lastSync)
        switch scenario {
        case .calibrating: return DirectionDetailFormat.text("night_3_of_7_sat_dec_12", night, nights, device.dateLabel(locale: locale))
        case .syncError: return DirectionDetailFormat.text("couldn_t_update_data_from_07_12", time)
        case .offline: return DirectionDetailFormat.text("offline_data_from_07_12", time)
        default: return DirectionDetailFormat.text("updating_last_synced_07_12", time)
        }
    }
}

extension DirectionLoadingScreen {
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
#endif
