#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionShot.Screen {
    var activationPath: [String] {
        switch self {
        case .specimen, .today, .quickAdd: []
        case .train, .health, .fuel: ["tab." + rawValue]
        case .recoveryDetail: ["today.briefing"]
        case .sleepDetail: ["today.sleep"]
        case .trainLoad: ["tab.train", "train.strain"]
        case .muscleGroups: ["tab.train", "train.strain", "load.muscular"]
        case .selectActivity: ["quick-add", "quick.start"]
        case .effort: ["tab.train", "train.activity"]
        case .nutritionScore: ["tab.fuel", "fuel.balance"]
        case .nutritionQuality: ["tab.fuel", "fuel.balance", "nutrition.score"]
        case .ryftAge: ["tab.health", "health.trends"]
        }
    }

    private var heading: String.LocalizationValue? {
        switch self {
        case .recoveryDetail: "recovery"
        case .sleepDetail: "sleep"
        case .trainLoad: "training_load"
        case .muscleGroups: "muscle_groups"
        case .selectActivity: "select_activity"
        case .effort: "how_hard_was_it"
        case .nutritionScore: "nutrition"
        case .nutritionQuality: "food_quality"
        case .ryftAge: "ryft_age"
        default: nil
        }
    }

    @MainActor func open(in window: HostedWindow) async throws {
        @MainActor func nodes() -> [HostedWindow.Node] { window.presentedNodes() ?? window.nodes() }
        for step in activationPath {
            let id = "direction." + step
            try await window.wait(step) { nodes().contains { $0.identifier == id } }
            let target = try #require(nodes().first { $0.identifier == id })
            try #require(target.activate())
            if step.hasPrefix("tab.") {
                try await window.wait("selected " + step) { nodes().contains { $0.identifier == id && $0.isSelected } }
            }
        }
        if let heading {
            let label = String(localized: heading, table: "Direction")
            try await window.wait("arrived at " + rawValue) {
                nodes().contains { $0.label == label && $0.traits.contains(.header) }
            }
        }
    }
}
#endif
