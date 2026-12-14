#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionShot.Screen {
    @MainActor func captureStore(options: DirectionLaunchOptions, defaults: DirectionDefaults) -> DirectionScenarioStore {
        let profile = self == .appIcon ? DirectionProfileStore(iconClient: DirectionTestAppIconClient()) : nil
        let store = DirectionScenarioStore(options: options, defaults: defaults, onboardingPath: onboardingRoute?.initialPath ?? [],
                                           clock: .held, profile: profile)
        if self == .welcomeSleep { store.onboarding.welcomePage = .sleep }
        if self == .welcomeStrain { store.onboarding.welcomePage = .strain }
        if let loadingScreen { store.retryLoading(loadingScreen) }
        return store
    }

    var launchPhase: DirectionLaunchPhase {
        switch self {
        case .launchStart: .appearance(0)
        case .launchMark: .hold
        case .launchHandoff: .handoff(1)
        default: .finished
        }
    }

    var baseScreen: Self? {
        switch self {
        case .loadingToday, .calibratingToday, .offlineToday, .syncError, .busy, .signedOut: .today
        case .loadingTrain, .emptyTrain: .train
        case .loadingFuel, .emptyFuel: .fuel
        case .loadingHealth, .emptyHealth: .health
        case .loadingRecovery, .pageError: .recoveryDetail
        case .loadingSleep, .emptySleep: .sleepDetail
        case .loadingTrainLoad: .trainLoad
        case .loadingNutrition: .nutritionScore
        case .loadingAge: .ryftAge
        case .loadingActivity, .emptyActivity: .selectActivity
        case .loadingMuscles: .muscleGroups
        case .loadingProfile: .profile
        case .loadingPlus: .ryftPlus
        case .signInError: .onboardingAccount
        default: nil
        }
    }

    var loadingScreen: DirectionLoadingScreen? {
        switch self {
        case .loadingToday: .today
        case .loadingTrain: .train
        case .loadingFuel: .fuel
        case .loadingHealth: .health
        case .loadingRecovery: .recoveryDetail
        case .loadingSleep: .sleepDetail
        case .loadingTrainLoad: .trainLoad
        case .loadingNutrition: .nutritionScore
        case .loadingAge: .ryftAge
        case .loadingActivity: .selectActivity
        case .loadingMuscles: .muscleGroups
        case .loadingProfile: .profile
        case .loadingPlus: .ryftPlus
        default: nil
        }
    }

    var onboardingRoute: DirectionOnboardingRoute? {
        if self == .welcomeSleep || self == .welcomeStrain { return .welcome }
        if self == .signInError { return .account }
        let prefix = "onboarding-"
        guard rawValue.hasPrefix(prefix) else { return nil }
        return DirectionOnboardingRoute(rawValue: String(rawValue.dropFirst(prefix.count)))
    }

    private var profileRoute: DirectionProfileRoute? {
        switch self {
        case .bodyBaselines: .body
        case .goal: .goal
        case .account: .account
        case .notifications: .notifications
        case .unitsDisplay: .units
        case .appIcon: .appIcon
        case .training: .training
        case .journal: .journal
        case .bedtimeWake: .bedtime
        case .devicesSync: .devices
        case .advanced: .advanced
        case .appleHealth: .appleHealth
        case .privacyData: .privacy
        case .whatsNew: .whatsNew
        case .howRyftScores: .scores
        case .helpFeedback: .help
        case .legalText: .legal
        default: nil
        }
    }

    var profileEntry: DirectionProfileEntry {
        guard let route = profileRoute else { return .top }
        return switch route {
        case .advanced: .path([.devices, .advanced])
        case .appIcon: .path([.units, .appIcon])
        case .devices, .appleHealth, .privacy, .whatsNew, .scores, .help, .legal: .path([route])
        default: .top
        }
    }

    var gatedEntries: Set<DirectionComingSoonArea> {
        if let baseScreen { return baseScreen.gatedEntries }
        return switch self {
        case .fuel: [.fuel]
        case .nutritionScore, .nutritionQuality: [.fuel, .nutrition]
        case .ryftAge: [.ryftAge]
        case .ryftPlus: [.plus]
        default: []
        }
    }

    var activationPath: [String] {
        if let baseScreen { return baseScreen.activationPath }
        let profile = ["profile.avatar"]
        if let route = profileRoute {
            if case .path = profileEntry { return profile }
            return profile + ["profile.row." + route.rawValue]
        }
        return switch self {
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
        case .morningCheckIn: ["noDevice.banner"]
        case .addSleep, .enteredSleep: ["noDevice.sleep"]
        case .noDeviceHealth: ["tab.health"]
        case .profile: profile
        case .profileMore: profile + ["profile.more"]
        case .ryftPlus: profile + ["profile.plus"]
        default: []
        }
    }

    private var heading: String.LocalizationValue? {
        if let baseScreen { return baseScreen.heading }
        if let profileRoute { return String.LocalizationValue(profileRoute.rawValue) }
        return switch self {
        case .morningCheckIn: "morning_check_in"
        case .addSleep: "add_sleep"
        case .enteredSleep: "sleep"
        case .recoveryDetail: "recovery"
        case .sleepDetail: "sleep"
        case .trainLoad: "training_load"
        case .muscleGroups: "muscle_groups"
        case .selectActivity: "select_activity"
        case .effort: "how_hard_was_it"
        case .nutritionScore: "nutrition"
        case .nutritionQuality: "food_quality"
        case .ryftAge: "ryft_age"
        case .profile, .profileMore: "profile"
        default: nil
        }
    }

    @MainActor func open(in window: HostedWindow) async throws {
        @MainActor func nodes() -> [HostedWindow.Node] { window.nodes(in: window.presentedView) }
        if let route = onboardingRoute {
            try await window.wait("injected " + rawValue) {
                nodes().contains { $0.identifier == "direction.onboarding." + route.rawValue }
            }
            return
        }
        for step in activationPath {
            let id = "direction." + step
            try await window.wait(step) { nodes().contains { $0.identifier == id } }
            let target = try #require(nodes().first { $0.identifier == id })
            try #require(target.activate())
            if step == "profile.avatar" || step == "quick-add" {
                try await window.wait("presentation finished for " + step) {
                    guard let controller = window.host.presentedViewController else { return false }
                    return controller.viewIfLoaded?.window === window.window && !controller.isBeingPresented && controller.transitionCoordinator == nil
                }
            } else if step == "profile.plus" {
                try await window.wait("Plus cover") {
                    nodes().contains { node in
                        self == .loadingPlus ? node.label == DirectionDetailFormat.text("loading_prices") : node.identifier == "direction.plus.yearly"
                    }
                }
            } else if step.hasPrefix("tab.") {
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

extension HostedWindow {
    var profileDataHeadingY: CGFloat? {
        let data = String(localized: "data", table: "Direction")
        return nodes(in: presentedView).first { $0.label == data && $0.traits.contains(.button) }?.frame.minY
    }
}
#endif
