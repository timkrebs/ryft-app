import SwiftUI

struct ReviewEntrance: ViewModifier {
    let delay: Double
    let duration: Double
    @State private var entered = false
    private var motion = DirectionLoadingMotion()
    var reduceMotion: Bool { motion.paused }
    func body(content: Content) -> some View {
        let ready = reduceMotion || entered
        content.opacity(ready ? 1 : 0).offset(y: ready ? 0 : 6)
            .onAppear {
                withAnimation(reduceMotion ? nil : .easeOut(duration: duration).delay(delay)) { entered = true }
            }
    }
}

struct ReviewFigure: View {
    let trail: TrailSnapshot
    var hero = false
    @State private var start = Date.now
    @State private var finished = false
    private var motion = DirectionLoadingMotion()
    var reduceMotion: Bool { motion.paused }

    var body: some View {
        let length = hero ? 1.6 : 4.7
        let still = reduceMotion || finished
        if let kind = trail.companion {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || finished)) { tick in
                let t = still ? 1 : min(1, max(0, tick.date.timeIntervalSince(start) / length))
                let jump = hero ? pow(sin(.pi * t), 4) : 0
                CompanionFigure(kind: kind, level: trail.level ?? 1, pose: hero ? .celebrate : .idle, seconds: t * 6)
                    .rotationEffect(.degrees((kind == .loop ? 9 : 2) * sin(t * 2 * .pi)))
                    .offset(x: kind == .zip ? 10 * jump : 0, y: -(kind == .bloc ? 3 : kind == .moa ? 15 : 10) * jump)
            }.task(id: reduceMotion) {
                guard !reduceMotion else { return }
                do { try await Task.sleep(for: .seconds(length)) } catch { return }
                finished = true
            }
        }
    }
}

struct ReviewHero: View {
    let data: ReviewData
    let text: String
    var footer: String?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @State private var settled = false
    private var motion = DirectionLoadingMotion()
    var reduceMotion: Bool { motion.paused }
    var body: some View {
        let large = size >= .xxLarge
        VStack(alignment: .leading, spacing: 10) {
            if let kind = data.trail.companion {
                let level = data.trail.level.map { " · " + DirectionDetailFormat.text("trail_level", locale: locale, $0) } ?? ""
                Text(String(kind.name + level)).font(.caption.bold())
            }
            Text(String(text)).font(.title.weight(.heavy)).tracking(-0.7)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.trailing, data.trail.companion == nil || large ? 0 : 106)
            Spacer(minLength: large ? 136 : 54)
            if let footer {
                Text(String(footer)).font(.caption.bold()).foregroundStyle(DirectionColor.pure).padding(.trailing, 108)
            }
        }.padding(20).frame(maxWidth: .infinity, minHeight: 194, alignment: .leading)
            .background(alignment: .bottomTrailing) {
                ReviewFigure(trail: data.trail, hero: true).frame(width: 154, height: 139).padding(.trailing, 12)
            }
            .background {
                TrailPanorama.landscape.scaleEffect(settled || reduceMotion ? 1 : 1.09)
                    .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 4)) { settled = true } }
            }.clipShape(RoundedRectangle(cornerRadius: 24))
    }
}

struct ReviewLine: View {
    let values: [Double?]
    @State private var drawn = false
    private var motion = DirectionLoadingMotion()
    var reduceMotion: Bool { motion.paused }
    var body: some View {
        let points = values.compactMap { $0 }
        let base = points.min() ?? 0
        let span = (points.max() ?? 0) - base
        GeometryReader { proxy in
            let coords: [CGPoint?] = values.enumerated().map { index, value in
                value.map { CGPoint(x: proxy.size.width * Double(index) / 2,
                                    y: proxy.size.height * (span == 0 ? 0.5 : 1 - ($0 - base) / span)) }
            }
            Path { p in
                for i in coords.indices {
                    guard let point = coords[i] else { continue }
                    if i == 0 || coords[i - 1] == nil { p.move(to: point) } else { p.addLine(to: point) }
                }
            }.trim(from: 0, to: reduceMotion || drawn ? 1 : 0).stroke(lineWidth: 2)
            ForEach(coords.indices, id: \.self) { i in
                if let point = coords[i] { Circle().frame(width: 7, height: 7).position(point) }
            }
        }.foregroundStyle(DirectionColor.trailLime)
            .onAppear { withAnimation(reduceMotion ? nil : .linear(duration: 1.1)) { drawn = true } }
            .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview {
    VStack {
        ReviewHero(data: .fixture(), text: "RYFT")
        ReviewFigure(trail: ReviewData.fixture().trail)
        ReviewLine(values: [1, 2, 4])
    }.directionPresented()
}
#endif
