import SwiftUI

struct DirectionUsualRange {
    enum Position: String {
        case below, within, above

        var spoken: String {
            switch self {
            case .below: "usual_range_below"
            case .within: "usual_range_within"
            case .above: "usual_range_above"
            }
        }
    }

    let bounds: ClosedRange<Double>
    let position: Position

    // swiftlint:disable:next unneeded_synthesized_initializer
    init(bounds: ClosedRange<Double>, position: Position) {
        self.bounds = bounds
        self.position = position
    }
}

struct DirectionUsualRangeGeometry {
    let band: ClosedRange<CGFloat>
    let needle: CGFloat

    init(value: Double, range: DirectionUsualRange) {
        let metrics = DirectionInstrumentMetrics.self
        let low = range.bounds.lowerBound
        let high = range.bounds.upperBound
        let start = min(low, value)
        let end = max(high, value)
        let margin = max(end - start, metrics.recoveryRangeMinimumScaleSpan) * metrics.recoveryRangeMargin
        let scale = end - start + 2 * margin
        let bandCenter = ((low - start) + (high - start) + 2 * margin) / (2 * scale)
        let bandRadius = max((high - low) / (2 * scale), metrics.recoveryRangeMinimumBandRadius)
        band = CGFloat(bandCenter - bandRadius)...CGFloat(bandCenter + bandRadius)
        let x = CGFloat((value - start + margin) / scale)
        let clearance = metrics.recoveryNeedleClearance
        switch range.position {
        case .below: needle = min(x, band.lowerBound - clearance)
        case .within: needle = min(max(x, band.lowerBound), band.upperBound)
        case .above: needle = max(x, band.upperBound + clearance)
        }
    }
}

struct DirectionUsualRangeRuler: View {
    let value: Double
    let range: DirectionUsualRange?
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false
    private let metrics = DirectionInstrumentMetrics.self

    init(value: Double, range: DirectionUsualRange?, tint: Color) {
        self.value = value
        self.range = range
        self.tint = tint
    }

    var body: some View {
        if let range {
            let geometry = DirectionUsualRangeGeometry(value: value, range: range)
            GeometryReader { proxy in
                let width = proxy.size.width
                let band = geometry.band
                let needle = reduceMotion || settled ? geometry.needle : start(of: geometry, position: range.position)
                ZStack(alignment: .leading) {
                    Capsule().fill(DirectionColor.cloud).frame(height: metrics.rulerTrack)
                    Capsule().fill(tint.opacity(metrics.bandOpacity))
                        .frame(width: width * (band.upperBound - band.lowerBound), height: metrics.rulerTrack)
                        .offset(x: width * band.lowerBound)
                    RoundedRectangle(cornerRadius: metrics.needleCornerRadius).fill(DirectionColor.carbon)
                        .frame(width: metrics.needle.width, height: metrics.needle.height)
                        .offset(x: width * needle - metrics.needleCornerRadius)
                        .animation(reduceMotion ? nil : DirectionGaugeMotion.reveal, value: settled)
                }
                .frame(height: proxy.size.height)
            }
            .frame(width: metrics.recoveryRulerWidth, height: metrics.rulerHeight)
            .accessibilityHidden(true)
            .task {
                await Task.yield()
                if !Task.isCancelled { settled = true }
            }
        }
    }

    private func start(of geometry: DirectionUsualRangeGeometry, position: DirectionUsualRange.Position) -> CGFloat {
        switch position {
        case .below: metrics.recoveryNeedleStartInset
        case .within: (geometry.band.lowerBound + geometry.band.upperBound) / 2
        case .above: 1 - metrics.recoveryNeedleStartInset
        }
    }
}

#if DEBUG
#Preview("Usual range") {
    VStack(spacing: DirectionSpacing.cardGap) {
        DirectionUsualRangeRuler(value: 68, range: .init(bounds: 52...71, position: .within), tint: DirectionColor.recovery)
        DirectionUsualRangeRuler(value: 46, range: .init(bounds: 52...71, position: .below), tint: DirectionColor.sleep)
        DirectionUsualRangeRuler(value: 78, range: .init(bounds: 52...71, position: .above), tint: DirectionColor.strain)
        DirectionRecoveryDriverRow(driver: .init(metric: .hrv, value: 68, range: nil, hrvMetric: "SDNN"))
    }
    .directionPresented()
}
#endif
