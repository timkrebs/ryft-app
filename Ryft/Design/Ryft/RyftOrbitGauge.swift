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

    func isEstimated(in mode: OrbitGaugeMode) -> Bool {
        switch self {
        case .sleep: mode.drawnValues?.sleepEstimated == true
        case .recovery: mode.drawnValues?.recoveryEstimated == true
        case .strain: false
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

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var appeared = false

    var body: some View {
        VStack(spacing: Theme.Ryft.grid) {
            rings.overlay {
                if showsReadout && !typeSize.isAccessibilitySize {
                    readout
                        .lineLimit(1)
                        .minimumScaleFactor(0.35)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: Self.centreWidth * side / Self.side)
                }
            }
            if showsReadout && typeSize.isAccessibilitySize {
                readout.fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear { appeared = true }
    }

    private var showsReadout: Bool { side >= OrbitGauge.minDialForNumber }

    private var rings: some View {
        ZStack {
            ForEach(RyftOrbitRing.allCases, id: \.self) { ring in
                let diameter = ring.diameter * side / Self.side
                let color = mode.isPending ? Theme.Ryft.muted : Theme.Ryft.primary(ring.topic)
                ZStack {
                    Circle().stroke(Theme.Ryft.line, lineWidth: 2)
                    if let value = ring.fraction(in: mode) {
                        let fraction = appeared || !animatesEntrance || reduceMotion ? value : 0
                        // Outline the same trimmed, dashed stroke. Each dash keeps its ink edge and its gap.
                        let dash: [CGFloat] = ring.isEstimated(in: mode) ? [4, 8] : []
                        let arc = Circle().trim(from: 0, to: fraction)
                        let width = Theme.Ryft.grid
                        arc.stroke(Theme.Ryft.ink, style: StrokeStyle(lineWidth: width, lineCap: .round, dash: dash))
                            .overlay {
                                arc.stroke(color, style: StrokeStyle(lineWidth: width - 2 * Theme.Ryft.lineWidth,
                                                                    lineCap: .round, dash: dash))
                            }
                            .rotationEffect(.degrees(-90))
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
        }
        .frame(width: side, height: side)
    }

    private var readout: some View {
        VStack(spacing: typeSize.isAccessibilitySize ? Theme.Ryft.grid : 2) {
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
    }
}
