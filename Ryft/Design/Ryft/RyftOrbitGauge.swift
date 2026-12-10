import SwiftUI

/// Centreline diameters in t1 (97:492). The shared score model normalizes each metric to a turn.
enum RyftOrbitRing: CaseIterable {
    case strain, recovery, sleep

    var diameter: CGFloat {
        switch self {
        case .strain: 216
        case .recovery: 168
        case .sleep: 120
        }
    }

    var topic: RyftTopic {
        switch self {
        case .strain: .strain
        case .recovery: .recovery
        case .sleep: .sleep
        }
    }

    func fraction(in mode: OrbitGaugeMode) -> Double? {
        if case .calibrating(let count) = mode {
            guard self == .strain, count.required > 0 else { return nil }
            return Double(count.counted) / Double(count.required)
        }
        let values = mode.drawnValues
        return switch self {
        case .strain: values?.strainFraction
        case .recovery: values?.recoveryFraction
        case .sleep: values?.sleepFraction
        }
    }
}

struct RyftOrbitGauge: View {
    static let side: CGFloat = 236
    /// The centre stack's width (97:502).
    static let centreWidth: CGFloat = 84
    let mode: OrbitGaugeMode
    let side: CGFloat
    let reduceMotion: Bool
    let animatesEntrance: Bool

    @State private var appeared = false

    var body: some View {
        ZStack {
            ForEach(RyftOrbitRing.allCases, id: \.self) { ring in
                let diameter = ring.diameter * side / Self.side
                let color = mode.isPending ? Theme.Ryft.muted : Theme.Ryft.primary(ring.topic)
                let estimated = ring == .recovery && mode.drawnValues?.recoveryEstimated == true
                ZStack {
                    Circle().stroke(Theme.Ryft.line, lineWidth: 2)
                    if let value = ring.fraction(in: mode) {
                        let fraction = appeared || !animatesEntrance || reduceMotion ? value : 0
                        Circle().trim(from: 0, to: fraction)
                            .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: estimated ? [4, 8] : []))
                            .rotationEffect(.degrees(-90))
                        // ADR 0031 §3 rule 2: the endpoint marks the arc's extent, so its edge is ink.
                        Circle().fill(color)
                            .overlay { Circle().strokeBorder(Theme.Ryft.ink, lineWidth: Theme.Ryft.lineWidth) }
                            .frame(width: 12, height: 12)
                            .offset(y: -diameter / 2)
                            .rotationEffect(.degrees(fraction * 360))
                    }
                }
                .frame(width: diameter, height: diameter)
                .animation(Theme.Motion.respecting(reduceMotion, Theme.Motion.slow), value: ring.fraction(in: mode))
                .animation(Theme.Motion.respecting(reduceMotion, Theme.Motion.slow), value: appeared)
            }
            if side >= OrbitGauge.minDialForNumber {
                centre
            }
        }
        .frame(width: side, height: side)
        .onAppear { appeared = true }
    }

    private var centre: some View {
        VStack(spacing: 2) {
            if case .calibrating(let count) = mode {
                HStack(alignment: .firstTextBaseline, spacing: Theme.Ryft.grid) {
                    Text(verbatim: String(count.counted)).ryftType(.hero)
                    Text(verbatim: "/ \(count.required)").ryftType(.utility)
                }
                .foregroundStyle(Theme.Ryft.ink)
            } else {
                let score = mode.drawnValues?.readiness
                Text(verbatim: score.map(String.init) ?? Fmt.placeholder)
                    .ryftType(.hero)
                    .foregroundStyle(mode.isPending || score == nil ? Theme.Ryft.muted : Theme.Ryft.ink)
                Text("Readiness")
                    .ryftType(.utilityCaps)
                    .foregroundStyle(Theme.Ryft.muted)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.35)
        // Mitte 97:502: an 84 pt wide stack (scaled with the gauge); its height follows the text, so Hero 48 is never cut.
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: Self.centreWidth * side / Self.side)
    }
}
