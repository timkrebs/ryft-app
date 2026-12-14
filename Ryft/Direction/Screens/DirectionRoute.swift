#if DEBUG
import SwiftUI

enum DirectionRoute: String, Hashable, Identifiable, CaseIterable {
    case recoveryDetail, sleepDetail, trainLoad, ryftAge, nutritionScore, nutritionQuality
    case muscleGroups, selectActivity, effort, profile

    case morningCheckIn, addSleep, enteredSleep, bedtime, devices, advanced, appleHealth

    var profilePage: DirectionProfileRoute? {
        switch self {
        case .bedtime: .bedtime
        case .devices: .devices
        case .advanced: .advanced
        case .appleHealth: .appleHealth
        default: nil
        }
    }

    var id: Self { self }

    var isCover: Bool {
        switch self {
        case .muscleGroups, .selectActivity, .effort, .profile, .morningCheckIn, .addSleep: true
        default: false
        }
    }

    var page: some View { page(pushProfile: { _ in }) }

    @ViewBuilder func page(pushProfile: @escaping (DirectionProfileRoute) -> Void) -> some View {
        switch self {
        case .recoveryDetail: DirectionRecoveryDetail()
        case .sleepDetail: DirectionSleepDetail()
        case .trainLoad: DirectionTrainLoad()
        case .ryftAge: DirectionRyftAge()
        case .nutritionScore: DirectionNutritionScore()
        case .nutritionQuality: DirectionNutritionQuality()
        case .muscleGroups: DirectionMuscleGroups()
        case .selectActivity: DirectionSelectActivity()
        case .effort: DirectionEffort()
        case .profile: DirectionProfile()
        case .morningCheckIn: DirectionMorningCheckIn()
        case .addSleep: DirectionAddSleep()
        case .enteredSleep: DirectionEnteredSleep()
        case .bedtime, .devices, .advanced, .appleHealth:
            if let profilePage { DirectionProfilePage(profilePage, push: pushProfile) }
        }
    }
}

private enum DirectionOpenKey: EnvironmentKey {
    static let defaultValue: (DirectionRoute) -> Void = { _ in }
}

extension EnvironmentValues {
    var directionOpen: (DirectionRoute) -> Void {
        get { self[DirectionOpenKey.self] }
        set { self[DirectionOpenKey.self] = newValue }
    }
}

private struct DirectionRouteButton: ViewModifier {
    @Environment(\.directionOpen) private var open
    let route: DirectionRoute
    let identifier: String

    func body(content: Content) -> some View {
        Button { open(route) } label: { content.contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .accessibilityIdentifier(identifier)
    }
}

extension View {
    func directionRoute(_ route: DirectionRoute, id: String) -> some View {
        modifier(DirectionRouteButton(route: route, identifier: id))
    }
}

private enum DirectionFinishEntryKey: EnvironmentKey {
    static let defaultValue: (Bool) -> Void = { _ in }
}

extension EnvironmentValues {
    var directionFinishEntry: (Bool) -> Void {
        get { self[DirectionFinishEntryKey.self] }
        set { self[DirectionFinishEntryKey.self] = newValue }
    }
}

private enum DirectionFinishEffortKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var directionFinishEffort: () -> Void {
        get { self[DirectionFinishEffortKey.self] }
        set { self[DirectionFinishEffortKey.self] = newValue }
    }
}

/// SwiftUI disables the system edge swipe when the destination hides the navigation bar.
/// Lend it a depth-aware delegate only while this destination is visible.
struct DirectionBackSwipe: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> DirectionBackSwipeController { DirectionBackSwipeController() }
    func updateUIViewController(_ controller: DirectionBackSwipeController, context: Context) {}
}

final class DirectionBackSwipeController: UIViewController, UIGestureRecognizerDelegate {
    private weak var previousDelegate: UIGestureRecognizerDelegate?
    private weak var gesture: UIGestureRecognizer?
    private var wasEnabled = false

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard let recognizer = navigationController?.interactivePopGestureRecognizer, recognizer.delegate !== self else { return }
        previousDelegate = recognizer.delegate
        wasEnabled = recognizer.isEnabled
        gesture = recognizer
        recognizer.delegate = self
        recognizer.isEnabled = true
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if let gesture, gesture.delegate === self {
            gesture.delegate = previousDelegate
            // Disabling an in-flight edge swipe would cancel the interactive transition.
            if gesture.state == .possible { gesture.isEnabled = wasEnabled }
        }
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let navigationController else { return false }
        return navigationController.viewControllers.count > 1 && navigationController.transitionCoordinator == nil
    }
}
#endif
