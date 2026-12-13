#if DEBUG
import SwiftUI

struct DirectionBars: View {
    private let label: LocalizedStringKey
    private let value: String?
    private let samples: [CGFloat]
    private let activeCount: Int
    private let tint: Color

    private let size: CGSize
    private let barWidth: CGFloat

    private let pitch: CGFloat?
    private let radius: CGFloat?
    private let opacities: [Double]

    init(_ label: LocalizedStringKey, fractions: [CGFloat], activeCount: Int, value: String? = nil, tint: Color,
         size: CGSize = DirectionInstrumentMetrics.barsSize, barWidth: CGFloat = DirectionInstrumentMetrics.barWidth,
         pitch: CGFloat? = nil, radius: CGFloat? = nil, opacities: [Double] = []) {
        self.pitch = pitch
        self.radius = radius
        self.opacities = opacities
        self.size = size
        self.barWidth = barWidth
        self.label = label
        samples = fractions
        self.activeCount = activeCount
        self.value = value
        self.tint = tint
    }

    var body: some View {
        let chart = Canvas { context, size in
            let width = barWidth
            let spacing = (size.width - width) / CGFloat(max(1, samples.count - 1))
            for (index, fraction) in samples.enumerated() {
                let height = size.height * min(1, max(0, fraction))
                let x = pitch.map { CGFloat(index) * $0 } ?? (CGFloat(index) * spacing).rounded()
                let frame = CGRect(x: x, y: size.height - height, width: width, height: height)
                let bar = Path(roundedRect: frame, cornerRadius: radius ?? min(height, width) / 2)
                let color = index < activeCount ? tint : DirectionColor.inactive
                context.fill(bar, with: .color(color.opacity(opacities.indices.contains(index) ? opacities[index] : 1)))
            }
        }
        .frame(width: size.width, height: size.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        if let value { chart.accessibilityValue(Text(String(value))) } else { chart }
    }
}

#Preview {
    VStack {
        DirectionInstrumentSample.bars(activeCount: 11)
        DirectionInstrumentSample.bars(activeCount: 7)
    }
    .directionPresented(typeface: .inter)
}
#endif
