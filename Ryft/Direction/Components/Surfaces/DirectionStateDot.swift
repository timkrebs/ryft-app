#if DEBUG
import SwiftUI

struct DirectionStateDot: View {
    private let tint: Color
    private let style: DirectionTextStyle
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.directionTypeface) private var typeface

    init(_ tint: Color, alignedTo style: DirectionTextStyle) {
        self.tint = tint
        self.style = style
    }

    var body: some View {
        let dot = Circle().fill(tint)
            .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot)
            .accessibilityHidden(true)
        if typeSize.isAccessibilitySize {
            let font = style.uiFont(typeface, scaledSize: style.scaledSize(for: typeSize))
            dot.alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + font.capHeight / 2 }
        } else {
            dot
        }
    }
}

struct DirectionDetailState: View {
    let value: String
    let tint: Color?
    let style: DirectionTextStyle

    let spacing: CGFloat

    init(_ value: String, tint: Color?, style: DirectionTextStyle, spacing: CGFloat = DirectionControlMetrics.dotGap) {
        self.spacing = spacing
        self.value = value
        self.tint = tint
        self.style = style
    }

    var body: some View {
        HStack(spacing: spacing) {
            if let tint { DirectionStateDot(tint, alignedTo: style) }
            Text(String(value)).directionText(style)
        }.foregroundStyle(DirectionColor.carbon)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: DirectionControlMetrics.dotGap) {
        DirectionDetailState(68.formatted(), tint: DirectionColor.recovery, style: .label)
        DirectionDetailState(14.formatted(), tint: DirectionColor.sleep, style: .label)
        DirectionDetailState(9.formatted(), tint: DirectionColor.strain, style: .label)
        DirectionDetailState(0.formatted(), tint: nil, style: .label)
    }
    .padding()
    .environment(\.colorScheme, DirectionTheme.colorScheme)
}
#endif
