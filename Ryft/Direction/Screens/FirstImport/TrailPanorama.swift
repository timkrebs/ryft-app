import SwiftUI

struct TrailPanorama: View {
    let model: TrailSnapshot
    var sample: Double?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @State private var visible = true
    @State private var salute: Date?
    private var motion = DirectionLoadingMotion()

    var body: some View {
        let wide = size > .xxLarge
        let backed = wide || model.warning || model.phase == .empty
        VStack(alignment: .leading, spacing: 10) {
            if let kind = model.companion {
                let text = model.level.map { kind.name + " · " + DirectionDetailFormat.text("trail_level", locale: locale, $0) } ?? kind.name
                Text(String(text)).font(.caption.bold())
            }
            Text(String(model.text(model.headline, locale))).font(.title3.weight(.heavy)).tracking(-0.6)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: wide ? 80 : 24)
            Text(String(model.text(model.message, locale))).font(.caption.weight(.semibold))
                .foregroundStyle(DirectionColor.pure).fixedSize(horizontal: false, vertical: true)
                .padding(backed ? 6 : 0)
                .background(backed ? DirectionColor.trailHills[3] : Color.clear, in: RoundedRectangle(cornerRadius: 9))
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.leading, 21).padding(.trailing, model.companion == nil ? 20 : (wide ? 100 : 138))
        .padding(.vertical, 19)
        .frame(maxWidth: .infinity, minHeight: 185, alignment: .leading)
        .background {
            Self.landscape
            if let kind = model.companion {
                GeometryReader { proxy in
                    let width = min(wide ? 120 : 154, proxy.size.width * 0.45)
                    figure(kind).frame(width: width, height: width * 0.9)
                        .position(x: proxy.size.width * 0.76, y: proxy.size.height - width * 0.45)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .onScrollVisibilityChange(threshold: 0.01) { visible = $0 }
        .onChange(of: model.complete) { _, done in
            salute = done && !motion.paused && visible ? .now : nil
        }
        .task(id: salute) {
            guard salute != nil else { return }
            try? await Task.sleep(for: .milliseconds(850))
            if !Task.isCancelled { salute = nil }
        }
    }

    private func figure(_ kind: CompanionKind) -> some View {
        let reduceMotion = motion.paused
        let plays = visible && !reduceMotion && (model.active || salute != nil)
        return TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || !plays || sample != nil)) { tick in
            let time = sample ?? tick.date.timeIntervalSinceReferenceDate
            let phase = model.complete ? 0.46 : (plays ? 0.092 + 0.07 * sin(2.7 * time) : 0)
            let pop = salute.map { sin(.pi * min(1, max(0, tick.date.timeIntervalSince($0) / 0.85))) } ?? 0
            let float = kind == .moa && plays ? sin(time * 1.6) * 4 : 0
            CompanionFigure(kind: kind, level: model.level ?? 1, pose: model.complete ? .celebrate : .idle, seconds: phase * 6)
                .rotationEffect(.degrees(kind == .loop && plays ? sin(time * 2.2) * 4 : 0))
                .offset(x: kind == .zip ? 7 * pop : 0, y: float - (reduceMotion ? 0 : pop * (kind == .bloc ? 2 : 10)))
        }
    }

    static var landscape: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 356, y: size.height / 185)
            context.translateBy(x: -17, y: -185)
            for radius: Double in [44, 28] {
                context.fill(Path(ellipseIn: CGRect(x: 221 - radius, y: 248 - radius, width: radius * 2, height: radius * 2)),
                             with: .color(DirectionColor.trailSun.opacity(radius == 44 ? 0.27 : 1)))
            }
            for (index, hill) in hills.enumerated() {
                context.fill(hill, with: .color(DirectionColor.trailHills[index]))
            }
        }
        .background(LinearGradient(colors: DirectionColor.trailSky, startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }

    private static let hills: [Path] = {
        var ridge = Path()
        let points: [(Double, Double)] = [(15, 302), (66, 268), (84, 279), (119, 256), (146, 274), (166, 271), (209, 291),
                                          (263, 249), (280, 259), (335, 219), (380, 246), (380, 370), (15, 370)]
        ridge.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        func hill(_ start: Double, _ x: Double, _ y: Double, _ mx: Double, _ my: Double, _ end: Double) -> Path {
            var p = Path()
            p.move(to: .init(x: 10, y: start))
            p.addQuadCurve(to: .init(x: mx, y: my), control: .init(x: x, y: y))
            p.addQuadCurve(to: .init(x: 390, y: end), control: .init(x: 2 * mx - x, y: 2 * my - y))
            p.addLine(to: .init(x: 390, y: 383))
            p.addLine(to: .init(x: 10, y: 383))
            return p
        }
        var road = Path()
        road.move(to: .init(x: 162, y: 371))
        road.addQuadCurve(to: .init(x: 226, y: 319), control: .init(x: 324, y: 340))
        road.addQuadCurve(to: .init(x: 239, y: 371), control: .init(x: 346, y: 342))
        return [ridge, hill(317, 77, 243, 161, 299, 260), hill(330, 119, 338, 224, 305, 283),
                hill(307, 91, 295, 177, 326, 314), road]
    }()
}

#if DEBUG
#Preview { TrailPanorama(model: .example(9), sample: 9).directionPresented() }
#endif
