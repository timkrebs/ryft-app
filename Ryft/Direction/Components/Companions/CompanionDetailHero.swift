#if DEBUG
import SwiftUI

struct CompanionDetailHero: View {
    let kind: CompanionKind
    let level: Int
    let enabled: Bool
    var artwork: FocusCardChart.FocusMotif?
    let change: () -> Void
    @Environment(\.companionDay) private var day
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var zone
    @Environment(\.scenePhase) private var scene
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.directionDetailBackdrop) private var backdrop
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var onScreen = false
    private var motion = DirectionLoadingMotion()

    var body: some View {
        let showing = visible && !backdrop && scene == .active && onScreen
        Group {
            if let minute = day.previewMinute {
                content(minute, active: showing)
            } else {
                TimelineView(AnimationTimelineSchedule(minimumInterval: 15, paused: !showing)) { frame in
                    content(CompanionDayTime.minute(frame.date, zone: zone), active: showing)
                }
            }
        }
        .onScrollVisibilityChange(threshold: 0.1) { onScreen = $0 }
    }

    private func content(_ minute: Double, active: Bool) -> some View {
        let palette = DirectionDayPalette(minute: minute)
        let pose = CompanionDayTime.pose(minute, training: day.workout != nil)
        let running = active && enabled && !motion.paused
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text("companion_detail_your", tableName: "Direction").directionText(.bodyMMedium)
                Text(String(kind.name)).directionText(.titleScreen)
                let trait = DirectionDetailFormat.text("companion_detail_" + kind.rawValue, locale: locale)
                let label = DirectionDetailFormat.text("companion_progress", locale: locale, level)
                Text(String(label + " · " + trait)).directionText(.labelMedium)
                Spacer(minLength: DirectionSpacing.cardGap)
                Button(action: change) {
                    Text("companion_detail_change", tableName: "Direction").directionText(.labelStrong)
                        .padding(.horizontal, DirectionSpacing.controlPadding)
                        .frame(minHeight: DirectionHeight.hitArea)
                        .foregroundStyle(palette.buttonInk)
                        .background(palette.button, in: Capsule())
                }
                .buttonStyle(DirectionPressStyle())
                .accessibilityIdentifier("companion.detail.change")
            }
            .foregroundStyle(artwork == nil ? palette.ink : DirectionColor.pure)
            .padding(.vertical, DirectionSpacing.controlPadding)
            .padding(.leading, DirectionSpacing.controlPadding)
            .frame(maxWidth: .infinity, minHeight: 197, alignment: .leading)
            Color.clear.frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        }
        .fixedSize(horizontal: false, vertical: true)
        .background {
            GeometryReader { proxy in
                let width = proxy.size.width
                let height = proxy.size.height
                let figure = min(width * 0.5, height * 122 / 112)
                TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 30, paused: !running)) { _ in
                    let seconds = running ? CompanionDayTime.seconds : 0
                    ZStack(alignment: .topTrailing) {
                        if let artwork {
                            Image(artwork.asset).resizable().scaledToFill().frame(width: width, height: height).clipped()
                                .overlay {
                                    LinearGradient(stops: [
                                        .init(color: DirectionColor.carbon.opacity(0.86), location: 0),
                                        .init(color: DirectionColor.carbon.opacity(0.7), location: 0.5),
                                        .init(color: .clear, location: 0.84),
                                    ], startPoint: .leading, endPoint: .trailing)
                                }
                        } else {
                            DirectionDayLandscape(palette: palette, seconds: seconds, quiet: !running, detail: true)
                                .frame(width: width * 1.25, height: height)
                        }
                        CrewMotionView(kind: kind, level: level, pose: pose, visible: running, quiet: !running, panorama: true)
                            .frame(width: figure, height: figure * 112 / 122)
                        .offset(x: figure / 2 - width * 61 / 280, y: height * 98 / 112 - figure * 98 / 122)
                    }
                    .frame(width: width, height: height, alignment: .trailing)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .clipShape(RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner))
    }
}

#Preview {
    ScrollView {
        CompanionDetailHero(kind: .pli, level: 9, enabled: true, change: {})
            .environment(\.companionDay, CompanionDayContext(previewMinute: 910))
    }
    .directionPresented()
}
#endif
