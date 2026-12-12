#if DEBUG
import SwiftUI

struct DirectionBars: View {
    private let label: LocalizedStringKey
    private let value: String?
    private let samples: [CGFloat]
    private let activeCount: Int
    private let tint: Color

    init(_ label: LocalizedStringKey, fractions: [CGFloat], activeCount: Int, value: String? = nil, tint: Color) {
        self.label = label
        samples = fractions
        self.activeCount = activeCount
        self.value = value
        self.tint = tint
    }

    var body: some View {
        let chart = Canvas { context, size in
            let width = DirectionInstrumentMetrics.barWidth
            let spacing = (size.width - width) / CGFloat(max(1, samples.count - 1))
            for (index, fraction) in samples.enumerated() {
                let height = size.height * min(1, max(0, fraction))
                let frame = CGRect(x: (CGFloat(index) * spacing).rounded(), y: size.height - height, width: width, height: height)
                let bar = Path(roundedRect: frame, cornerRadius: min(height, width) / 2)
                context.fill(bar, with: .color(index < activeCount ? tint : DirectionColor.inactive))
            }
        }
        .frame(width: DirectionInstrumentMetrics.barsSize.width, height: DirectionInstrumentMetrics.barsSize.height)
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
