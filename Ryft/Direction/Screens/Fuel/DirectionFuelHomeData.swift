import SwiftUI

enum FuelSlot: String, CaseIterable {
    case breakfast, lunch, dinner, snack, other

    var icon: DirectionIcon {
        switch self {
        case .breakfast: .oats
        case .lunch: .bowl
        case .dinner: .supper
        case .snack: .fruit
        case .other: .fork
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .breakfast: "fuel_home_breakfast"
        case .lunch: "fuel_home_lunch"
        case .dinner: "fuel_home_dinner"
        case .snack: "fuel_home_snack"
        case .other: "fuel_home_other"
        }
    }
}

struct FuelMealSummary: Equatable {
    var count: Int
    var kcal: Double?
    var foods: [String] = []
}

struct FuelAmount: Equatable {
    var value: Double?
    var target: Double?

    var actual: Double? { value.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil } }
    var goal: Double? { target.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } }
    var fraction: Double? {
        guard let actual, let goal else { return nil }
        return min(actual / goal, 1)
    }

    var remaining: Double? {
        guard let actual, let goal else { return nil }
        return goal - actual
    }
}

struct FuelHomeData {
    enum State: Equatable { case loading, ready, failed }

    var day: Date
    var today: Date
    var calendar: Calendar
    var state: State
    var energy = FuelAmount()
    var protein = FuelAmount()
    var carbs = FuelAmount()
    var fat = FuelAmount()
    var water: FuelAmount?
    var meals: [FuelSlot: FuelMealSummary] = [:]
    var busy = false
    var notice: String?
    var pending = false
    var activeEnergy: Double?
    var balanceRequest: UUID?
    var entryRequest: UUID?
    var diary = true
    var readOnly = false
    var waterReadOnly = false
    var mealConsent = false
    var waterConsent = false
    var waterDraft: String?
    var canSaveWaterDraft = false
    var waterGuide: String?

    var isToday: Bool { calendar.isDate(day, inSameDayAs: today) }
    var canLogWater: Bool { isToday && state == .ready && water != nil }
    var slots: [FuelSlot] {
        guard diary else { return [] }
        return FuelSlot.allCases.filter { $0 != .other || (meals[$0]?.count ?? 0) > 0 }
    }
}

struct FuelHomeActions {
    var day: ((Date) -> Void)?
    var retry: (() -> Void)?
    var search: ((FuelSlot?) -> Void)?
    var manual: (() -> Void)?
    var barcode: (() -> Void)?
    var scan: (() -> Void)?
    var meal: ((FuelSlot) -> Void)?
    var water: (() -> Void)?
    var glass: (() -> Void)?
    var undo: (() -> Void)?
    var goals: (() -> Void)?
    var quality: (() -> Void)?
    var score: (() -> Void)?
    var pending: (() -> Void)?
    var refresh: (() async -> Void)?
    var retryWater: (() -> Void)?
    var reviewConsent: (() -> Void)?
    var saveWaterDraft: (() -> Void)?
    var discardWaterDraft: (() -> Void)?
}
