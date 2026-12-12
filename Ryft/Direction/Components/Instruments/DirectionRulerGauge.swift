#if DEBUG
import SwiftUI

struct DirectionRulerGauge: View {
    enum DirectionIndicator { case needle, fill }

    private let label: LocalizedStringKey
    private let value: String
    private let fraction: CGFloat
    private let band: ClosedRange<CGFloat>?
    private let tint: Color
    private let indicator: DirectionIndicator

    init(_ label: LocalizedStringKey, value: String, fraction: CGFloat, band: ClosedRange<CGFloat>? = nil,
         tint: Color, indicator: DirectionIndicator = .needle) {
        self.label = label
        self.value = value
        self.fraction = fraction
        self.band = band
        self.tint = tint
        self.indicator = indicator
    }

    var body: some View {
        Canvas { context, size in
            let height = DirectionInstrumentMetrics.rulerTrack
            let track = CGRect(x: 0, y: (size.height - height) / 2, width: size.width, height: height)
            func pill(_ rect: CGRect, _ color: Color) {
                guard rect.width > 0 else { return }
                let radius = min(rect.width, rect.height) / 2
                context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
            }
            func x(_ fraction: CGFloat) -> CGFloat { min(1, max(0, fraction)) * size.width }
            pill(track, DirectionColor.cloud)
            if let band {
                let start = x(band.lowerBound)
                pill(CGRect(x: start, y: track.minY, width: x(band.upperBound) - start, height: height),
                     tint.opacity(DirectionInstrumentMetrics.bandOpacity))
            }
            switch indicator {
            case .fill:
                pill(CGRect(x: 0, y: track.minY, width: x(fraction), height: height), tint)
            case .needle:
                let needle = DirectionInstrumentMetrics.needle
                let left = max(0, min(size.width - needle.width, x(fraction) - needle.width / 2))
                pill(CGRect(x: left, y: (size.height - needle.height) / 2, width: needle.width, height: needle.height), DirectionColor.carbon)
            }
        }
        .frame(height: DirectionInstrumentMetrics.rulerHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityValue(Text(String(value)))
    }
}

#Preview {
    VStack {
        DirectionComponentSpecimen.ruler.preview
        DirectionRulerGauge("recovery", value: 82.formatted(), fraction: 0.82, tint: DirectionColor.recovery, indicator: .fill)
    }
    .directionPresented()
}
#endif
