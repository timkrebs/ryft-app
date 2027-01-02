import SwiftUI

/// The companion environment is available only in the companion experiment.
/// Text-only and off share the same landscape and breathing action.
struct HealthLakeActor: Equatable {
    #if DEBUG
    let kind: CompanionKind
    let level: Int
    let animated: Bool

    init?(_ sample: CompanionSample?, previewLevel: Int?) {
        guard let sample, sample.mode == .illustrated, let kind = sample.kind else { return nil }
        self.kind = kind
        level = previewLevel ?? sample.level
        animated = sample.motion
    }
    #else
    private init() {}
    var animated: Bool { false }
    #endif

    func label(locale: Locale) -> String {
        #if DEBUG
        DirectionDetailFormat.text("health_lake_level", locale: locale, kind.name, level)
        #else
        ""
        #endif
    }
}

struct HealthLakeHero: View {
    let breathe: () -> Void
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.directionLaunchCovered) private var covered
    @State private var entered = false
    var motion = DirectionLoadingMotion()
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var type
    #if DEBUG
    @Environment(\.companionSample) private var sample
    @Environment(\.companionDay) private var day
    private var actor: HealthLakeActor? { HealthLakeActor(sample?.wrappedValue, previewLevel: day.previewLevel) }
    #else
    private var actor: HealthLakeActor? { nil }
    #endif

    #if DEBUG
    @Environment(\.ritualInput) private var rituals
    #endif

    var body: some View {
        #if DEBUG
        if let rituals {
            VStack(spacing: 8) {
                RitualHero(input: rituals, scene: .health)
                Button(action: breathe) {
                    Text("health_lake_action", tableName: "Direction")
                        .directionText(.labelStrong).frame(minHeight: 44)
                }.accessibilityIdentifier("direction.health.breathe")
            }
        } else { standard }
        #else
        standard
        #endif
    }

    private var standard: some View {
        let reduceMotion = motion.paused
        return Button(action: breathe) {
            Group {
                if type >= .xLarge {
                    VStack(alignment: .leading, spacing: 0) {
                        copy.padding(16)
                        HealthLakePlayback(actor: actor).frame(height: 166)
                    }
                    .background(HealthLakePalette.sky)
                } else {
                    LakeCopyLayout {
                        copy.padding(.leading, 16).padding(.top, 13).padding(.bottom, 11)
                    }
                    .background { HealthLakePlayback(actor: actor) }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 23, style: .circular))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .multilineTextAlignment(.leading)
        .accessibilityLabel(Text("health_lake_spoken", tableName: "Direction"))
        .accessibilityValue(Text(String(actor?.label(locale: locale) ?? "")))
        .accessibilityIdentifier("direction.health.breathe")
        .opacity(entered || reduceMotion ? 1 : 0)
        .offset(y: entered || reduceMotion ? 0 : 10)
        .animation(reduceMotion ? nil : DirectionMotion.lakeEntrance, value: entered)
        .onChange(of: visible && !covered, initial: true) { _, active in
            if active { entered = true }
        }
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let actor {
                Text(String(actor.label(locale: locale))).directionText(.captionMedium)
                    .foregroundStyle(HealthLakePalette.birds)
                    .padding(.bottom, 8)
            }
            Text("health_lake_moment", tableName: "Direction").directionText(.titleSection, lineHeight: 25)
                .foregroundStyle(DirectionColor.scoreSurface)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 13)
            HStack(spacing: 6) {
                Path { p in
                    p.move(to: CGPoint(x: 2, y: 1.5))
                    p.addLine(to: CGPoint(x: 12, y: 7))
                    p.addLine(to: CGPoint(x: 2, y: 12.5))
                    p.closeSubpath()
                }
                .fill(DirectionColor.pure).frame(width: 14, height: 14)
                Text("health_lake_action", tableName: "Direction")
                    .directionText(.labelStrong)
                    .foregroundStyle(DirectionColor.pure)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12).padding(.vertical, 7)
            .frame(minHeight: 44)
            .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 22))
        }
    }

    private struct LakeCopyLayout: Layout {
        private func textWidth(_ width: CGFloat) -> CGFloat { width * 0.56 }

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
            let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 350
            let copy = subviews[0].sizeThatFits(.init(width: textWidth(width), height: nil))
            return CGSize(width: width, height: max(166, copy.height))
        }

        func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
            subviews[0].place(at: bounds.origin, anchor: .topLeading, proposal: .init(width: textWidth(bounds.width), height: bounds.height))
        }
    }
}

/// A change of measurement or weekday never replaces this clock.
private struct HealthLakePlayback: View {
    let actor: HealthLakeActor?
    @State private var visible = false
    @State private var clock = HealthLakeClock()
    var motion = DirectionLoadingMotion()

    var body: some View {
        let running = visible && !motion.paused && actor?.animated != false
        TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 30, paused: !running)) { _ in
            HealthLakeFrame(actor: actor, seconds: clock.seconds(at: .now))
        }
        .onScrollVisibilityChange(threshold: 0.1) { visible = $0 }
        .onChange(of: running, initial: true) { _, active in clock.setRunning(active, at: .now) }
        .onDisappear {
            visible = false
            clock.setRunning(false, at: .now)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct HealthLakeFrame: View {
    let actor: HealthLakeActor?
    let seconds: Double

    var body: some View {
        FiligreeLandscape(scene: .health, seconds: seconds)
            .overlay {
                #if DEBUG
                if let actor {
                    Self.figure(actor, seconds: seconds)
                }
                #endif
            }
    }

    #if DEBUG
    static func figure(_ actor: HealthLakeActor, seconds: Double) -> some View {
        Canvas { context, size in
            // The review drawing uses a seat and a shared local hand/prop transform.
            let scale = min(size.width * 0.41 / 160, size.height / 166)
            context.translateBy(x: size.width * 0.795 - 3, y: size.height * 151 / 166)
            context.scaleBy(x: scale, y: scale)
            context.fill(Path(ellipseIn: CGRect(x: -48, y: -7, width: 96, height: 8)),
                         with: .color(DirectionColor.carbon.opacity(0.19)))
            let scene = CrewScene(kind: actor.kind, level: actor.level, pose: .review)
            CrewFrame.sample(scene.kind, scene.level, scene.pose, seconds * scene.speed).drawGrounded(context)
        }
        .accessibilityHidden(true)
    }
    #endif
}

#if DEBUG
#Preview("Am See") {
    ScrollView {
        HealthLakeHero(breathe: {})
            .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
            .environment(\.locale, Locale(identifier: "de_DE"))
        HealthLakeHero(breathe: {})
            .environment(\.locale, Locale(identifier: "en_US"))
            .dynamicTypeSize(.accessibility1)
    }
    .padding(14).directionPresented()
}

#Preview("Lake review poses") {
    VStack {
        ForEach(CompanionKind.allCases) { kind in
            let sample = CompanionSample(kind: kind, mode: .illustrated)
            HealthLakeFrame(actor: HealthLakeActor(sample, previewLevel: 20), seconds: 2.5)
                .frame(width: 280, height: 133)
        }
    }.directionPresented()
}
#endif
