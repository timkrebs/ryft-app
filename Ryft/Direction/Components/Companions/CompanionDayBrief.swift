#if DEBUG
import SwiftUI

/// The shell supplies only an already-authorized session action and display eligibility.
struct CompanionDayContext {
    var interrupted = false
    var workout: DirectionWorkoutPill.Input?
    var loadAvailable = false
    var bedtimeAvailable = false
    var movement = CompanionDetailGoals()
    var previewMinute: Double?
    var previewLevel: Int?
}

extension EnvironmentValues {
    @Entry var companionDay = CompanionDayContext()
}

enum CompanionDayTime {
    // One monotonic phase, shared by source and destination without keeping a timer alive.
    private static let origin = ContinuousClock.now
    static var seconds: Double { origin.duration(to: .now) / .seconds(1) }

    static func minute(_ instant: Date, zone: TimeZone) -> Double {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let now = calendar.dateComponents([.hour, .minute, .second], from: instant)
        return Double((now.hour ?? 0) * 60 + (now.minute ?? 0)) + Double(now.second ?? 0) / 60
    }

    static func pose(_ minute: Double, training: Bool = false) -> CompanionPose {
        if training { return .training }
        switch minute {
        case 300..<565: return .morning
        case 565..<805: return .movement
        case 805..<995: return .water
        case 995..<1125: return .training
        case 1125..<1275: return .review
        default: return .night
        }
    }
}

struct CompanionDayMessage {
    let pose: CompanionPose
    let title: String
    let context: String?
    let button: String?
    let route: DirectionRoute?

    init(minute: Double, data: DirectionTodayData, support: CompanionDayContext, locale: Locale) {
        func label(_ key: String) -> String { DirectionDetailFormat.text(key, locale: locale) }
        let recovery = data.recovery.map {
            label("recovery") + " " + DirectionDetailFormat.percent($0, locale: locale)
        }
        let strain = DirectionScoreStatus.validStrain(data.strain).map {
            label("strain") + " " + DirectionDetailFormat.decimal($0, locale: locale) + " " + label("arc_unit")
        }
        pose = CompanionDayTime.pose(minute, training: support.workout != nil)
        switch pose {
        case .morning:
            title = label("panorama_morning")
            context = recovery
            route = recovery == nil ? nil : .recoveryDetail
            button = route == nil ? nil : label("companion_review")
        case .movement:
            title = label("panorama_move")
            context = label("panorama_move_hint")
            route = nil
            button = nil
        case .water:
            title = label("panorama_water")
            context = label("panorama_water_hint")
            route = nil
            button = nil
        case .training:
            if let workout = support.workout {
                title = label("panorama_active")
                context = workout.title
                button = label("panorama_resume")
                route = nil
            } else {
                title = label("panorama_afternoon")
                context = strain ?? recovery
                route = strain != nil && support.loadAvailable ? .trainLoad : nil
                button = route == nil ? nil : label("panorama_load")
            }
        case .night:
            title = label("panorama_night")
            context = data.night.bedBy.map { DirectionDetailFormat.text("bed_by_time", locale: locale, DirectionDetailFormat.clock($0)) }
                ?? label("panorama_unwind")
            route = support.bedtimeAvailable ? .bedtime : nil
            button = route == nil ? nil : label("panorama_bedtime")
        case .review, .idle, .celebrate:
            title = label("panorama_evening")
            context = strain ?? recovery
            route = recovery == nil ? nil : .recoveryDetail
            button = route == nil ? nil : label("companion_review")
        }
    }
}

/// Wall time controls light. The drawing has its own pausable monotonic playhead.
struct CompanionDayBrief: View {
    let data: DirectionTodayData
    let kind: CompanionKind
    let level: Int
    let motion: Bool
    let visible: Bool
    let details: () -> Void
    let progress: () -> Void
    @Environment(\.companionDay) private var support
    @Environment(\.directionOpen) private var open
    @Environment(\.directionPageVisible) private var pageVisible
    @Environment(\.directionLaunchCovered) private var covered
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var zone
    @Environment(\.scenePhase) private var scene
    @State private var onScreen = false

    var body: some View {
        let showing = visible && pageVisible && !covered && scene == .active && onScreen
        Group {
            if let minute = support.previewMinute {
                card(minute: minute, showing: showing)
            } else {
                TimelineView(AnimationTimelineSchedule(minimumInterval: 15, paused: !showing)) { frame in
                    card(minute: CompanionDayTime.minute(frame.date, zone: zone), showing: showing)
                }
            }
        }
        .onScrollVisibilityChange(threshold: 0.1) { onScreen = $0 }
    }

    private func card(minute: Double, showing: Bool) -> some View {
        let message = CompanionDayMessage(minute: minute, data: data, support: support, locale: locale)
        let action: (() -> Void)? = support.workout?.resume ?? message.route.map { route in { open(route) } }
        return DirectionDayCard(minute: minute, kind: kind, level: support.previewLevel ?? level, pose: message.pose,
                                title: message.title, subtitle: message.context, visible: showing, motionEnabled: motion,
                                actionTitle: message.button, action: action, openProgress: progress, openCompanion: details)
    }
}
#Preview("Day panorama • scenes") {
    ScrollView {
        VStack(spacing: DirectionSpacing.cardGap) {
            ForEach([420, 645, 910, 1050, 1185, 1335], id: \.self) { minute in
                CompanionDayBrief(data: DirectionDeviceFixtures.device.today, kind: .pli, level: 9, motion: true,
                                  visible: true, details: {}, progress: {})
                    .environment(\.companionDay, CompanionDayContext(loadAvailable: true, bedtimeAvailable: true,
                                                                   previewMinute: Double(minute)))
            }
        }
        .padding(DirectionSpacing.cardPadding)
    }
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
