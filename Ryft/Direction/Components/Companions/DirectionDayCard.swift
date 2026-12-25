#if DEBUG
import SwiftUI

/// Illustrated briefing for a selected companion. The caller supplies the local time, copy and available routes.
struct DirectionDayCard: View {
    let minute: Double
    let kind: CompanionKind
    let level: Int
    let pose: CompanionPose
    let title: String
    let subtitle: String?
    let visible: Bool
    var motionEnabled = true
    var actionTitle: String?
    var action: (() -> Void)?
    var openProgress: (() -> Void)?
    var openCompanion: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var onScreen = false
    @State private var lastAction: ContinuousClock.Instant?
    private var motion = DirectionLoadingMotion()

    init(minute: Double, kind: CompanionKind, level: Int, pose: CompanionPose, title: String, subtitle: String?,
         visible: Bool, motionEnabled: Bool = true, actionTitle: String? = nil, action: (() -> Void)? = nil,
         openProgress: (() -> Void)? = nil, openCompanion: (() -> Void)? = nil) {
        self.minute = minute
        self.kind = kind
        self.level = level
        self.pose = pose
        self.title = title
        self.subtitle = subtitle
        self.visible = visible
        self.motionEnabled = motionEnabled
        self.actionTitle = actionTitle
        self.action = action
        self.openProgress = openProgress
        self.openCompanion = openCompanion
    }

    var body: some View {
        let palette = DirectionDayPalette(minute: minute)
        let active = visible && onScreen && motionEnabled && !motion.paused
        CopyLayout(accessibilitySize: typeSize.isAccessibilitySize) {
            VStack(alignment: .leading, spacing: 0) {
                progress
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                    Text(String(title)).directionText(.bodyMStrong)
                    if let subtitle, !subtitle.isEmpty { Text(String(subtitle)).directionText(.captionMedium) }
                }
                .accessibilityElement(children: .combine)
                .allowsHitTesting(false)
                if let actionTitle, !actionTitle.isEmpty, let action {
                    Button {
                        let now = ContinuousClock.now
                        if let lastAction, lastAction.duration(to: now) < .milliseconds(500) { return }
                        lastAction = now
                        action()
                    } label: {
                        Text(String(actionTitle)).directionText(.labelStrong)
                            .foregroundStyle(palette.buttonInk)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, DirectionSpacing.cardPadding)
                            .padding(.vertical, DirectionSurfaceMetrics.valueChevronGap)
                            .background(palette.button, in: Capsule())
                            .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("direction.today.briefing")
                } else {
                    Color.clear.frame(height: DirectionSpacing.cardGap).accessibilityHidden(true)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(palette.ink)
            .multilineTextAlignment(.leading)
            .padding(.leading, DirectionSpacing.controlPadding)
        }
        .background {
            artwork(palette: palette, active: active)
            // Below the copy and the two foreground buttons, so a CTA never also pushes a detail.
            if let openCompanion {
                Button(action: openCompanion) {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHidden(true)
            }
        }
        .overlay {
            if let openCompanion {
                GeometryReader { proxy in
                    let box = Self.figureBox(in: proxy.size)
                    Button(action: openCompanion) {
                        Color.clear
                            .frame(width: max(DirectionHeight.hitArea, box.width), height: max(DirectionHeight.hitArea, box.height))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(String(DirectionDetailFormat.text("companion_profile", locale: locale) + ", " + kind.name)))
                    .accessibilityIdentifier("companion.details")
                    .position(x: box.midX, y: box.midY)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner, style: .circular))
        .onScrollVisibilityChange(threshold: 0.1) { onScreen = $0 }
    }

    private var progress: some View {
        let value = DirectionDetailFormat.text("companion_progress", locale: locale, level)
        let label = HStack(spacing: DirectionSurfaceMetrics.unitGap) {
            Text(String(kind.name + " · " + value)).directionText(.smallStrong)
            if openProgress != nil {
                DirectionIconView(.right, size: DirectionTextStyle.smallStrong.size).accessibilityHidden(true)
            }
        }
        .padding(.top, DirectionSpacing.cardGap)
        .padding(.bottom, DirectionSpacing.controlPadding)
        .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea, alignment: .topLeading)
        .contentShape(Rectangle())
        return Group {
            if let openProgress {
                Button(action: openProgress) { label }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("companion.progress")
            } else {
                label
            }
        }
        // The extra tap area extends over static copy only. Both other controls have separate targets.
        .padding(.bottom, -DirectionSpacing.cardPadding)
    }

    private func artwork(palette: DirectionDayPalette, active: Bool) -> some View {
        let running = active
        return GeometryReader { proxy in
            let box = Self.figureBox(in: proxy.size)
            TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 30, paused: !running)) { _ in
                let seconds: Double = running ? CompanionDayTime.seconds : 0
                ZStack(alignment: .topLeading) {
                    DirectionDayLandscape(palette: palette, seconds: seconds, quiet: !running)
                    ZStack {
                        CompanionPanoramaFigure(kind: kind, level: level, pose: pose, seconds: seconds)
                            .id(pose)
                            .transition(.opacity)
                    }
                    .animation(reduceMotion ? nil : (running ? DirectionMotion.stateSwap : nil), value: pose)
                    .frame(width: box.width, height: box.height)
                    .position(x: box.midX, y: box.midY)
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// The terrain stretches with the card. Only the ground anchor moves when text adds rows.
    private static func figureBox(in size: CGSize) -> CGRect {
        let scale = min(size.width / 350, size.height / 112)
        let ground = CGPoint(x: size.width * 289 / 350, y: size.height * 98 / 112)
        return CGRect(x: ground.x - 61 * scale, y: ground.y - 98 * scale, width: 122 * scale, height: 112 * scale)
    }

    private struct CopyLayout: Layout {
        let accessibilitySize: Bool

        private func textProposal(width: CGFloat) -> ProposedViewSize {
            .init(width: width * (accessibilitySize ? 210 : 193) / 350, height: nil)
        }

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
            let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 350
            let copy = subviews[0].sizeThatFits(textProposal(width: width))
            return CGSize(width: width, height: max(112, copy.height + (accessibilitySize ? DirectionSpacing.cardPadding : 0)))
        }

        func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
            subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: textProposal(width: bounds.width))
        }
    }
}

#Preview("Day panorama • available actions") {
    ScrollView {
        DirectionDayCard(minute: 420, kind: .pli, level: 9, pose: .morning, title: "Guten Morgen!",
                         subtitle: "Dein Plan für heute", visible: true, actionTitle: "Plan ansehen",
                         action: {}, openProgress: {}, openCompanion: {})
            .padding(DirectionSpacing.cardPadding)
    }
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
