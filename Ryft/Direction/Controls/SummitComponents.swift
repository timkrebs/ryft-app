#if DEBUG
import SwiftUI

extension View {
    func summitCard(dark: Bool = false) -> some View {
        padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(dark ? DirectionColor.pure : DirectionColor.scoreSurface)
            .background(dark ? DirectionColor.scoreSurface : DirectionColor.pure, in: RoundedRectangle(cornerRadius: 24))
    }
}

struct SummitPress: ButtonStyle {
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

struct SummitButton: View {
    let title: String
    let action: () -> Void
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        Button(action: action) {
            Text(verbatim: title).font(.subheadline.bold()).multilineTextAlignment(.center)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(DirectionColor.pure)
                .background(DirectionColor.scoreSurface, in: Capsule())
                .opacity(enabled ? 1 : 0.55)
        }
        .buttonStyle(SummitPress())
    }
}

struct SummitAvatar: View {
    let model: SummitModel
    let pose: CompanionPose
    let size: CGFloat

    var body: some View {
        if let kind = model.kind {
            CompanionFigure(kind: kind, level: 9, pose: pose).frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}

struct SummitHero: View {
    let model: SummitModel
    let pose: CompanionPose
    let eyebrow: String
    let title: String
    @Environment(\.scenePhase) private var phase
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    @Environment(\.dynamicTypeSize) private var type
    @State private var start = Date.now
    @State private var owner: SummitRoute?
    @State private var mounted = false

    private var paused: Bool {
        reduceMotion || phase != .active || !mounted || owner != model.current || model.race.chatting
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(verbatim: eyebrow).font(.caption.bold()).padding(.horizontal, 9).padding(.vertical, 5)
                .background(DirectionColor.pure.opacity(0.82), in: Capsule())
            Text(verbatim: title).font(.largeTitle.weight(.black)).tracking(-1.4)
                .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
        }
        .foregroundStyle(DirectionColor.scoreSurface)
        .padding(16).padding(.trailing, type.isAccessibilitySize || model.kind == nil ? 0 : 94)
        .padding(.bottom, type.isAccessibilitySize ? 132 : 48)
        .frame(maxWidth: .infinity, minHeight: 184, alignment: .topLeading)
        .background {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || paused)) { tick in
                let t = reduceMotion ? 0 : max(0, tick.date.timeIntervalSince(start))
                ZStack(alignment: .bottomTrailing) {
                    SummitRange(seconds: t, quiet: reduceMotion)
                    if let kind = model.kind {
                        CompanionPanoramaFigure(kind: kind, level: 9, pose: pose, seconds: pose == .celebrate ? min(t, 1.5) : t)
                            .frame(width: 136, height: 128)
                            .padding(.trailing, 12).padding(.bottom, 6)
                    }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 25))
        .onAppear {
            if !mounted {
                owner = model.current
                start = .now
                mounted = true
            }
        }
    }
}

private struct SummitRange: View {
    let seconds: Double
    let quiet: Bool
    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 350, y: size.height / 184)
            let sun = quiet ? 0 : 45 * pow(max(0, 1 - seconds / 1.6), 3)
            let drift = quiet ? 0 : 13 * (1 - cos(seconds * .pi / 10))
            context.fill(Path(ellipseIn: CGRect(x: 192, y: 82 + sun, width: 68, height: 68)), with: .color(DirectionDayPalette.sunlight))
            for x in [65.0, 250.0] {
                context.fill(Path(roundedRect: CGRect(x: x + drift, y: 78, width: 58, height: 6), cornerRadius: 3),
                             with: .color(DirectionColor.pure.opacity(0.64)))
            }
            for (index, heights) in [[128, 120, 132, 137, 132, 112, 98, 116, 100],
                                     [145, 138, 149, 142, 151, 141, 130, 105, 117],
                                     [152, 166, 160, 156, 153, 164, 151, 149, 141]].enumerated() {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: 184))
                for (i, y) in heights.enumerated() {
                    path.addLine(to: CGPoint(x: CGFloat(i) * 43.75, y: CGFloat(y)))
                }
                path.addLine(to: CGPoint(x: 350, y: 184))
                path.closeSubpath()
                context.fill(path, with: .color(SummitInk.ranges[index]))
            }
        }
        .background(LinearGradient(colors: SummitInk.sky, startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

#Preview {
    SummitHero(model: SummitModel(), pose: .morning, eyebrow: "RYFT", title: "Pli")
        .preferredColorScheme(.light)
}
#endif
