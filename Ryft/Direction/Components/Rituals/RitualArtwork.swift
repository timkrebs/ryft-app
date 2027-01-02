#if DEBUG
import SwiftUI

struct RitualArtwork: View {
    enum Framing { case card, story, photo }
    let kind: CompanionKind
    let level: Int
    let part: RitualPart
    let period: RitualPart
    let scene: FiligreeScene
    let framing: Framing
    var named = false
    var stars = false
    var second = false
    var finished = false
    var paused = false
    var reaction: Date?
    var ascent: CrewAscent?
    var breathing = false

    private var card: Bool { framing == .card }
    private var night: Bool { period == .stars }
    private var find: Bool { part == .discovery || (scene == .today && (card || named)) }

    var body: some View {
        Group {
            if framing == .photo || paused {
                painting(0, still: true)
            } else {
                DirectionSceneClock { time, still in
                    painting(still ? 0 : time, still: still)
                }
            }
        }
        .clipped().allowsHitTesting(false).accessibilityHidden(true)
    }

    func painting(_ time: Double, still: Bool) -> some View {
        ZStack {
            FiligreeLandscape(scene: scene, seconds: time)
            if night {
                LinearGradient(colors: [RitualPalette.midnight, RitualPalette.blue.opacity(0.78),
                                        RitualPalette.midnight.opacity(0.68)], startPoint: .top, endPoint: .bottom)
            } else if period == .reflection {
                LinearGradient(colors: [RitualPalette.dusk.opacity(0.62), RitualPalette.sand.opacity(0.38),
                                        DirectionColor.sleep.opacity(0.22)], startPoint: .top, endPoint: .bottom)
            }
            if card {
                let wash = night ? RitualPalette.midnight : DirectionColor.pure
                LinearGradient(stops: [.init(color: wash.opacity(0.98), location: 0),
                                       .init(color: wash.opacity(0.85), location: 0.4),
                                       .init(color: wash.opacity(0), location: 0.71)], startPoint: .leading, endPoint: .trailing)
            }
            Canvas { context, size in
                let sky = RitualSky(time: time, size: size, still: still)
                if night {
                    sky.sky(&context, card: card)
                    if stars { sky.trace(kind, into: &context, card: card) }
                }
                if find {
                    var lake = context
                    lake.translateBy(x: size.width * (card ? 0.545 : 0.18), y: size.height * (card ? 0.805 : 0.845))
                    RitualFind(kind: kind, time: time, lit: night, named: named,
                               sailing: part == .discovery && finished && !night && !still).draw(lake, card: card)
                }
                if ascent == nil { actor(&context, size, time, still) }
            }
            if let ascent {
                CrewEvolution(change: ascent, phase: still ? 1 : min(1, time / ascent.duration))
                    .padding(.top, 56)
            }
        }
    }

    private func actor(_ c: inout GraphicsContext, _ size: CGSize, _ time: Double, _ still: Bool) {
        let w = size.width, h = size.height
        let ratio = card ? 0.52 : (framing == .photo ? 0.59 : 0.77)
        let factor = min(w * ratio / 160, h * (night ? 0.54 : 0.78) / 144)
        let x = w * (card ? 0.783 : (find || night ? 0.637 : 0.52))
        let y = h * (card ? 0.88 : 0.87)
        c.translateBy(x: x, y: y)
        c.scaleBy(x: factor, y: factor)
        if scene == .today || scene == .health {
            let ledge = CGRect(x: -76, y: -7, width: 235, height: 94)
            c.fill(Path(ellipseIn: ledge), with: .color(night ? RitualPalette.blue : DirectionColor.lakeShore[0]))
            c.fill(Path(ellipseIn: ledge.offsetBy(dx: 10, dy: 17)), with: .color(night ? RitualPalette.midnight : DirectionColor.lakeShore[1]))
        }
        c.fill(Path(ellipseIn: CGRect(x: -48, y: -4, width: 96, height: 11)), with: .color(DirectionColor.crewInk.opacity(0.19)))
        if breathing {
            let t = still ? 0.6 : min(1, time / 10)
            let radius = 62 + 33 * sin(.pi * t)
            let ring = Path(ellipseIn: CGRect(x: -radius, y: -61 - radius, width: 2 * radius, height: 2 * radius))
            c.fill(ring, with: .color(DirectionColor.pure.opacity(0.23)))
            c.stroke(ring, with: .color(DirectionColor.pure.opacity(0.93)), lineWidth: 1.8)
        }
        var pose = part.pose
        if night && part == .discovery { pose = .night }
        if part == .run && kind == .pli { pose = .training }
        if part == .run && finished { pose = .celebrate }
        let profile = CrewScene(kind: kind, level: level, pose: pose)
        let touch = still ? nil : reaction.map { Date.now.timeIntervalSince($0) }
        let elapsed = time * profile.speed * (part == .run && !finished ? kind.tempo : 1)
        let cycle = Int(elapsed / 8)
        let age = touch ?? elapsed.truncatingRemainder(dividingBy: 8) - (finished ? 0 : 3)
        let gestures = profile.gestures
        let stretch = part == .morning && second
        let gesture = gestures.isEmpty ? nil : gestures[stretch ? gestures.count - 1 : cycle % gestures.count]
        let active = !still && age >= 0 && age < (gesture?.duration ?? 0)
        var frame = CrewFrame(kind: kind, level: level, pose: pose, phase: elapsed.truncatingRemainder(dividingBy: 6),
                              gesture: active ? gesture?.key : nil, age: active ? age : 0)
        if age >= 0 && !still && age < 3 {
            frame.attention = .reaction(kind, finished ? .celebrate : .greet, age: age)
        }
        frame.lakesideLap = part == .run && !finished
        frame.drawGrounded(c)
    }
}

#Preview {
    RitualArtwork(kind: .moa, level: 8, part: .stars, period: .stars, scene: .today, framing: .story,
                  named: true, stars: true).frame(height: 440).directionPresented()
}
#endif
