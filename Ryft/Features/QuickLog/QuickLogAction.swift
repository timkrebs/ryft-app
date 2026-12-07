import Foundation

enum QuickLogAction: Hashable, Identifiable {
    case route(QuickLogRoute)
    case water

    var id: String {
        switch self {
        case .route(let route): route.id
        case .water: "water"
        }
    }

    static func available(_ routes: [QuickLogRoute], hydration: Bool) -> [Self] {
        let actions = routes.map(Self.route)
        return hydration ? actions + [.water] : actions
    }
}

/// Quick log selections presented by the tab container. Water is presented by QuickLogSheet.
enum QuickLogRoute: String, CaseIterable, Identifiable {
    case meal, barcode, workout, activity, journal, sleep

    var id: String { rawValue }

    /// `sleep`: where Add sleep goes (`QuickLogSleepRoute.resolve`); nil hides the row.
    static func available(nutrition: Bool, train: Bool, myDay: Bool, canAddActivity: Bool,
                          journal: Bool, sleep: QuickLogSleepRoute?) -> [Self] {
        allCases.filter { action in
            switch action {
            case .meal, .barcode: nutrition
            case .workout: train
            case .activity: myDay && canAddActivity
            case .journal: journal
            case .sleep: sleep != nil
            }
        }
    }

    static func available(nutrition: Bool, train: Bool, myDay: Bool, canAddActivity: Bool,
                          journal: Bool, offersAddSleep: Bool) -> [Self] {
        available(nutrition: nutrition, train: train, myDay: myDay, canAddActivity: canAddActivity, journal: journal,
                  sleep: myDay && offersAddSleep ? .manual : nil)
    }

    static func activityDay(selectedTab: AppTab, fitnessDay: Date, today: Date) -> Date {
        selectedTab == .strain ? fitnessDay : today
    }

    var analytics: AnalyticsQuickLogAction {
        switch self {
        case .meal: .logMeal
        case .barcode: .scanBarcode
        case .workout: .startWorkout
        case .activity: .addActivity
        case .journal: .journal
        case .sleep: .addSleep
        }
    }
}

/// Where Quick log's Add sleep goes (A4, `docs/work/2026-11-28-structure-p2/plan.md`). Quick log exists only with
/// `app.structure_v2`. The morning check-in (`recovery.checkin`) wins when it's offered for the night, i.e. no tracker
/// (wearable) sleep and no superseded check-in (`RecoveryCheckinStore.offersSheet`) and a status read; else the manual
/// Add sleep where My Day offers it; else no row. Both flags off: no Quick log, as on main.
enum QuickLogSleepRoute: Equatable {
    case checkin, manual

    static func resolve(structureV2: Bool, checkinEnabled: Bool, checkinOffered: Bool,
                        manualOffered: Bool) -> Self? {
        guard structureV2 else { return nil }
        if checkinEnabled, checkinOffered { return .checkin }
        return manualOffered ? .manual : nil
    }
}

enum QuickLogDestination: Identifiable {
    case activity(AddActivityModel)
    case journal(JournalSheetModel)
    case sleep(AddSleepModel)
    /// Add sleep with `recovery.checkin` on and no tracker sleep for the night (A4).
    case checkin(CheckinSheetModel)

    var id: QuickLogRoute {
        switch self {
        case .activity: .activity
        case .journal: .journal
        case .sleep, .checkin: .sleep
        }
    }
}
