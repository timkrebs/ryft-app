import SwiftUI

/// A sample of 278:4554–4907. Coordinates are relative to the centre of the 393 × 264 stage.
struct DirectionWelcomeFrame {
    enum Pillar: Int, CaseIterable {
        case recovery, sleep, strain

        var color: Color {
            switch self {
            case .recovery: DirectionColor.recovery
            case .sleep: DirectionColor.sleep
            case .strain: DirectionColor.strain
            }
        }

        var icon: DirectionIcon {
            switch self {
            case .recovery: .pulse
            case .sleep: .moon
            case .strain: .flame
            }
        }

        var label: LocalizedStringKey {
            switch self {
            case .recovery: "recovery"
            case .sleep: "sleep"
            case .strain: "strain"
            }
        }

        var turn: Double { [0.9, 2.4, 3.9][rawValue] }
        var delay: Double { Double(rawValue) * 0.09 }
        var dialAngle: Double { 60 + Double(rawValue) * 120 }

        // The Figma vectors give the centre-line bounds before the round stroke.
        var pill: (center: CGPoint, length: Double, tilt: Double) {
            switch self {
            case .recovery: (CGPoint(x: -48.5, y: -36), 62, -35)
            case .sleep: (CGPoint(x: 53.5, y: -16), 46, 55)
            case .strain: (CGPoint(x: -10.5, y: 46), 74, -8)
            }
        }
    }

    /// The same round stroke contracts to a dot, widens into a disc, then unfurls into an arc.
    struct Piece {
        var center: CGPoint
        var width: Double
        var opacity = 1.0
        var length = 0.0
        var angle = 0.0
        var radius = 0.0
        var sweep = 0.0
        var flatten = 0.0

        var path: Path {
            let radians = angle * .pi / 180
            var path = Path()
            // Tiny arcs can collapse to a single point with invalid stroked bounds.
            // Keep the tangent until its arc is at least as long as the round dot's centre line.
            let minimumLength = 0.001
            if flatten > 0 {
                // Shorten the chord and flatten the same arc in its tangent frame. Stroke after
                // transforming the centre line so both round caps keep their full diameter.
                let chord = 2 * radius * sin(sweep * .pi / 360)
                let transform = CGAffineTransform(translationX: center.x, y: center.y)
                    .rotated(by: radians)
                    .scaledBy(x: 1 + (length / chord - 1) * flatten, y: 1 - flatten)
                path.addRelativeArc(center: CGPoint(x: 0, y: radius), radius: radius, startAngle: .degrees(-90 - sweep / 2),
                                    delta: .degrees(sweep), transform: transform)
            } else if radius * sweep * .pi / 180 >= minimumLength {
                let origin = CGPoint(x: center.x - radius * sin(radians), y: center.y + radius * cos(radians))
                path.addRelativeArc(center: origin, radius: radius, startAngle: .degrees(angle - 90 - sweep / 2),
                                    delta: .degrees(sweep))
            } else {
                // A zero length line has no caps on some renderers.
                let half = max(length, minimumLength) / 2
                let dx = half * cos(radians)
                let dy = half * sin(radians)
                path.move(to: CGPoint(x: center.x - dx, y: center.y - dy))
                path.addLine(to: CGPoint(x: center.x + dx, y: center.y + dy))
            }
            return path
        }
    }

    static let pills = 0.9
    static let dial = 7.0
    static let unlock = dial + 1.5
    static let returnDuration = 1.6
    static let loopDuration = unlock + returnDuration + 0.3 - pills
    private static let assembly = 5.4
    private static let lock = 6.26
    private static let expansionStart = 6.0
    let time: Double

    // Only the very first pass grows the pills from nothing. Every later pass starts
    // with three full strokes. Sample one monotonic origin even after missed frames.
    init(time: Double) {
        let sincePills = time - Self.pills
        self.time = sincePills < Self.loopDuration ? time : Self.pills + sincePills.truncatingRemainder(dividingBy: Self.loopDuration)
    }

    private func ease(_ elapsed: Double, _ duration: Double) -> Double {
        DirectionMotion.Reveal.step(0, duration, elapsed)
    }

    private func polar(_ degrees: Double, _ radius: Double) -> CGPoint {
        let angle = degrees * .pi / 180
        return CGPoint(x: sin(angle) * radius, y: -cos(angle) * radius)
    }

    private func mix(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }

    var orbitOpacity: Double { ease(time - 0.9, 0.7) * (1 - ease(time - Self.assembly, 0.2)) }

    // Quintic interpolation has zero speed and acceleration at both ends.
    private func settle(_ u: Double) -> Double {
        guard u > 0 else { return 0 }
        guard u < 1 else { return 1 }
        return u * u * u * (10 + u * (6 * u - 15))
    }

    private var expansion: Double { settle((time - Self.expansionStart) / (Self.dial - Self.expansionStart)) }
    private var release: Double {
        let end = Self.unlock + 0.36
        return settle((time - Self.unlock) / (end - Self.unlock))
    }

    var tileOpacity: Double { settle((expansion - 0.22) / 0.58) * (1 - release) }
    var tileScale: Double { 0.88 + 0.12 * expansion - 0.2 * release }

    func labelOpacity(_ pillar: Pillar) -> Double {
        let t = time - pillar.turn
        return ease(t, 0.2) * (1 - ease(t - (pillar == .strain ? 1.5 : 1.3), 0.2))
    }

    func iconOpacity(_ pillar: Pillar) -> Double {
        let t = time - pillar.turn
        return ease(t - 0.35, 0.3) * (1 - ease(t - 1.5, 0.2))
    }

    private func orbitAngle(_ pillar: Pillar, at seconds: Double) -> Double {
        switch pillar {
        case .recovery: 136 + (seconds - 2.4) * 80
        case .sleep: seconds < 3.9 ? 26 + (seconds - 0.9) * 80 : 16 + (seconds - 3.9) * 80
        case .strain: 201 + (seconds - 0.9) * 80
        }
    }

    private func turnPiece(_ pillar: Pillar, at seconds: Double) -> Piece {
        let pill = pillar.pill
        let entrance = ease(seconds - pillar.delay, 0.7)
        let scale = 0.6 + 0.4 * entrance
        let gather = ease(seconds - 0.9, 0.7)
        let local = seconds - pillar.turn
        let entering = ease(local, 0.7)
        let leaving = pillar == .strain ? 0 : ease(local - 1.5, 0.7)
        let focus = entering - leaving
        // At the three held samples the two dots sit at 130°/305°, 65°/240° and 0°/120°.
        // Sleep leaves the centre on the dial bearing to avoid winding backwards in assembly.
        // Recovery takes the inside bend during the first swap.
        let angle = orbitAngle(pillar, at: seconds)
        let bend = 61 * (sin(.pi * entering) - (pillar == .recovery ? sin(.pi * leaving) : 0))
        // Leave room for both round caps between poses without shifting the held dots.
        let clearance = 8 * sin(.pi * focus) + (pillar == .strain ? 8 * sin(.pi * gather) : 0)
        let orbit = polar(angle + bend, 96 * (1 - focus) + clearance)
        let destination = pillar == .recovery && local < 1.5 ? CGPoint.zero : orbit
        let center = mix(pill.center, destination, gather)
        let pulse = sin(.pi * min(1, max(0, (local - 0.7) / 0.6)))
        let width = 28 * scale * (1 - gather) + 18 * gather + 114 * focus + 6.6 * pulse * pulse
        return Piece(center: center, width: width, opacity: entrance, length: pill.length * scale * (1 - gather), angle: pill.tilt)
    }

    // One clockwise turn for every arm. This polynomial travels 44° in 1.6 s, starting
    // at the orbit's 80°/s with zero acceleration and decelerating all the way to rest.
    private var remainingTurn: Double {
        let u = min(1, (time - Self.assembly) / (Self.dial - Self.assembly))
        return pow(1 - u, 4) * (44 + u * (48 - 72 * u))
    }

    private func unwind(_ pillar: Pillar) -> Piece {
        let t = time - Self.unlock
        guard time < Self.unlock + Self.returnDuration else { return turnPiece(pillar, at: Self.pills) }
        let pill = pillar.pill
        let turn = settle(t / Self.returnDuration)
        // Keep the ring clear of the departing tile. Pull the strokes inward as they straighten.
        let pull = settle((t - 0.30) / (Self.returnDuration - 0.30))
        let radius = 78 + (hypot(pill.center.x, pill.center.y) - 78) * pull
        let bearing = atan2(pill.center.x, -pill.center.y) * 180 / .pi + (pillar == .strain ? 360 : 0)
        let tilt = pill.tilt + (pillar == .strain ? 180 : 0)
        let center = polar(pillar.dialAngle + (bearing - pillar.dialAngle) * turn, radius)
        let tangent = pillar.dialAngle + (tilt - pillar.dialAngle) * turn
        return Piece(center: center, width: 28, length: pill.length, angle: tangent, radius: 78, sweep: 96, flatten: turn)
    }

    func piece(_ pillar: Pillar) -> Piece {
        if time > Self.unlock { return unwind(pillar) }
        guard time >= Self.assembly else { return turnPiece(pillar, at: time) }

        // Stagger the gather only. The arms share a radius and sweep before the tile appears.
        let start = Self.assembly + Double(pillar.rawValue) * 0.03
        let t = max(0, time - start)
        let gather = settle(t / (Self.lock - start))
        let angle = pillar.dialAngle - remainingTurn
        let sourceRadius = pillar == .strain ? 0.0 : 96.0
        let radius = 52 + 26 * expansion + (sourceRadius - 52) * (1 - gather)
        let sourceWidth = pillar == .strain ? 132.0 : 18.0
        let width = sourceWidth + (28 - sourceWidth) * settle(t / 0.68)
        return Piece(center: polar(angle, radius), width: width, angle: angle, radius: radius, sweep: 60 * gather + 36 * expansion)
    }
}

/// A single drawing surface for the orbit and all three strokes. The existing icon and wordmark views
/// keep their original vector paths and proportions.
struct DirectionWelcomeStage: View {
    let frame: DirectionWelcomeFrame

    var body: some View {
        ZStack {
            Canvas { context, size in
                context.translateBy(x: size.width / 2, y: size.height / 2)
                if frame.orbitOpacity > 0 {
                    let orbit = Path(ellipseIn: CGRect(x: -96, y: -96, width: 192, height: 192))
                    context.stroke(orbit, with: .color(DirectionColor.hairline.opacity(frame.orbitOpacity)), lineWidth: DirectionStroke.hairline)
                }
                for pillar in DirectionWelcomeFrame.Pillar.allCases {
                    let piece = frame.piece(pillar)
                    context.stroke(piece.path, with: .color(pillar.color.opacity(piece.opacity)),
                                   style: StrokeStyle(lineWidth: piece.width, lineCap: .round))
                }
            }
            ForEach(DirectionWelcomeFrame.Pillar.allCases, id: \.self) { pillar in
                if frame.iconOpacity(pillar) > 0 {
                    DirectionIconView(pillar.icon, size: 52).opacity(frame.iconOpacity(pillar))
                }
                if frame.labelOpacity(pillar) > 0 {
                    Text(pillar.label, tableName: "Direction").directionText(.cardTitle)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .offset(y: 129).opacity(frame.labelOpacity(pillar))
                }
            }
            if frame.tileOpacity > 0 {
                DirectionWordmarkView(width: 47)
                    .frame(width: 72, height: 72)
                    .background(DirectionColor.volt, in: RoundedRectangle(cornerRadius: 16))
                    .scaleEffect(frame.tileScale).opacity(frame.tileOpacity)
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .frame(height: 264)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
