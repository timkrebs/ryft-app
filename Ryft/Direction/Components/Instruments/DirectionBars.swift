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
        let chart = GeometryReader { proxy in
            let width = barWidth
            let spacing = (proxy.size.width - width) / CGFloat(max(1, samples.count - 1))
            ZStack(alignment: .topLeading) {
                ForEach(samples.indices, id: \.self) { index in
                    let height = proxy.size.height * min(1, max(0, samples[index]))
                    let x = pitch.map { CGFloat(index) * $0 } ?? (CGFloat(index) * spacing).rounded()
                    let color = index < activeCount ? tint : DirectionColor.inactive
                    RoundedRectangle(cornerRadius: radius ?? min(height, width) / 2)
                        .fill(color.opacity(opacities.indices.contains(index) ? opacities[index] : 1))
                        .frame(width: width, height: height)
                        .frame(height: proxy.size.height, alignment: .bottom)
                        .offset(x: x)
                }
            }
            .directionValueAnimation(samples)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        if let value { chart.accessibilityValue(Text(String(value))) } else { chart }
    }
}

#if DEBUG
#Preview {
    VStack {
        DirectionInstrumentSample.bars(activeCount: 11)
        DirectionInstrumentSample.bars(activeCount: 7)
    }
    .directionPresented()
}
#endif
