import SwiftUI

enum DirectionRoute: String, Hashable, Identifiable, CaseIterable {
    case recoveryDetail, sleepDetail, trainLoad, ryftAge, nutritionScore, nutritionQuality
    case muscleGroups, selectActivity, effort, profile

    case morningCheckIn, addSleep, enteredSleep, journal, bedtime, devices, advanced, appleHealth, help

    case strainDetail, focusHRV, focusPulse, focusSleep, focusOxygen
    #if DEBUG
    case companionDetail
    #endif

    static func focusDetail(_ metric: DirectionFocusMetric) -> Self {
        switch metric {
        case .hrv: .focusHRV
        case .rhr: .focusPulse
        case .sleep: .focusSleep
        case .spo2: .focusOxygen
        }
    }

    var focusMetric: DirectionFocusMetric? {
        DirectionFocusMetric.allCases.first { Self.focusDetail($0) == self }
    }

    var panoramaSource: Bool {
        #if DEBUG
        if self == .companionDetail { return true }
        #endif
        return self == .strainDetail || self == .recoveryDetail || self == .sleepDetail || focusMetric != nil
    }

    var profilePage: DirectionProfileRoute? {
        switch self {
        case .bedtime: .bedtime
        case .devices: .devices
        case .advanced: .advanced
        case .appleHealth: .appleHealth
        case .help: .help
        default: nil
        }
    }

    var id: Self { self }

    var isCover: Bool {
        switch self {
        case .muscleGroups, .selectActivity, .effort, .profile, .morningCheckIn, .addSleep, .journal: true
        default: false
        }
    }

    /// The page this route opens, built from the shell's content.
    @ViewBuilder func page(_ content: DirectionContent, pushProfile: @escaping (DirectionProfileRoute) -> Void = { _ in }) -> some View {
        let data = content.data
        switch self {
        #if DEBUG
        case .companionDetail: CompanionDetail(data: data.today)
        #endif
        case .focusHRV, .focusPulse, .focusSleep, .focusOxygen:
            DirectionFocusDetail(metric: focusMetric ?? .hrv, health: data.health)
        case .strainDetail: DirectionStrainDetail(today: data.today, recovery: data.recovery)
        case .recoveryDetail: DirectionRecoveryDetail(data: data.recovery)
        case .sleepDetail: DirectionSleepDetail(data: data.sleep)
        case .trainLoad: DirectionTrainLoad(data: data.load, day: data.today.day)
        case .ryftAge: DirectionRyftAge(data: data.age)
        case .nutritionScore: DirectionNutritionScore(data: data.nutrition)
        case .nutritionQuality: DirectionNutritionQuality(data: data.nutrition)
        case .muscleGroups: DirectionMuscleGroups(data: data.muscles)
        case .selectActivity: DirectionSelectActivity(data: data.activities, effort: data.effort, query: data.states.searchQuery)
        case .effort: DirectionEffort(data: data.effort)
        case .profile: DirectionProfile(profile: content.profile)
        case .morningCheckIn: DirectionMorningCheckIn(ratings: data.noDevice.ratings, entry: content.entry)
        case .addSleep: DirectionAddSleep(entry: content.entry)
        case .enteredSleep: DirectionEnteredSleep(data: data.noDevice)
        case .journal: DirectionDetailPage("journal") { DirectionUnwiredNotice() }
        case .bedtime, .devices, .advanced, .appleHealth, .help:
            if let profilePage { DirectionProfilePage(profilePage, profile: content.profile, push: pushProfile) }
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
    @Environment(\.directionDetailBackdrop) private var isBackdrop
    let route: DirectionRoute
    let identifier: String
    let comingSoon: Bool

    init(route: DirectionRoute, identifier: String, comingSoon: Bool) {
        self.route = route
        self.identifier = identifier
        self.comingSoon = comingSoon
    }

    func body(content: Content) -> some View {
        if comingSoon {
            VStack(alignment: .leading, spacing: 0) {
                content
                DirectionComingSoonTag()
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                    .padding(.bottom, DirectionSpacing.cardGap)
            }
            .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.banner))
            .accessibilityElement(children: .combine)
            .accessibilityRemoveTraits(.isButton)
            .accessibilityIdentifier(identifier)
        } else if isBackdrop {
            content
        } else {
            Button { open(route) } label: {
                content.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(identifier)
        }
    }
}

extension View {
    func directionRoute(_ route: DirectionRoute, id: String, comingSoon: Bool = false) -> some View {
        modifier(DirectionRouteButton(route: route, identifier: id, comingSoon: comingSoon))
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
