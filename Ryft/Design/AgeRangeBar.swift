import SwiftUI

/// The age marker, its range and a calendar tick. The adjacent caption speaks the numbers.
struct AgeRangeBar: View {
    let age: Double
    let low: Double
    let high: Double
    var reference: Double?
    var referenceLabel: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false
    @State private var labelWidth: CGFloat = 0

    var body: some View {
        VStack(spacing: 4) {
            if let reference {
                GeometryReader { geometry in
                    if let referenceLabel {
                        let width = geometry.size.width
                        Text(verbatim: referenceLabel)
                            .font(ChartStyle.axisFont)
                            .foregroundStyle(Theme.textTertiary)
                            .fixedSize()
                            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { labelWidth = $0 }
                            .position(x: clamped(position(reference, width: width), width: width, inset: labelWidth / 2), y: 7)
                    }
                }
                .frame(height: 14)
            }
            GeometryReader { geometry in
                let width = geometry.size.width
                let ageX = position(age, width: width)
                let from = position(low, width: width), to = position(high, width: width)
                let ready = settled || reduceMotion
                let bandWidth = min(width, ready ? max(4, to - from) : 4)
                let bandX = clamped(ready ? (from + to) / 2 : ageX, width: width, inset: bandWidth / 2)
                let markerX = clamped(ready ? ageX : width / 2, width: width, inset: 1)
                ZStack {
                    Capsule()
                        .fill(Theme.surfaceRaised)
                        .frame(height: 6)
                    if let reference {
                        Rectangle()
                            .fill(ChartStyle.reference)
                            .frame(width: 1, height: 12)
                            .position(x: clamped(position(reference, width: width), width: width, inset: 0.5), y: 8)
                            .zIndex(1)
                    }
                    Capsule()
                        .fill(Theme.textPrimary.opacity(0.45))
                        .frame(width: bandWidth, height: 6)
                        .position(x: bandX, y: 8)
                        .animation(Theme.Motion.respecting(reduceMotion, Theme.ringAnimation), value: bandWidth)
                        .animation(Theme.Motion.respecting(reduceMotion, Theme.ringAnimation), value: bandX)
                    Capsule()
                        .fill(Theme.textPrimary)
                        .frame(width: 2, height: 16)
                        .position(x: markerX, y: 8)
                        .animation(Theme.Motion.respecting(reduceMotion, Theme.ringAnimation), value: markerX)
                        .zIndex(2)
                }
            }
            .frame(height: 16)
        }
        .onAppear { settled = true }
        .accessibilityHidden(true)
    }

    private func position(_ value: Double, width: CGFloat) -> CGFloat {
        let start = min(low, reference ?? low), end = max(high, reference ?? high)
        let span = end - start
        guard span > 0 else { return width / 2 }
        let padding = max(0.5, 0.12 * span)
        return width * CGFloat((value - start + padding) / (span + 2 * padding))
    }

    private func clamped(_ x: CGFloat, width: CGFloat, inset: CGFloat) -> CGFloat {
        let inset = min(inset, width / 2)
        return min(max(inset, x), width - inset)
    }
}

private struct AgeRangeBarPreview: View {
    var body: some View {
        VStack(spacing: Theme.Metrics.sectionSpacing) {
            AgeRangeBar(age: 26.0, low: 25.9, high: 27.6, reference: 29, referenceLabel: "29")
            AgeRangeBar(age: 18.0, low: 18.0, high: 19.0, reference: 19, referenceLabel: "19")
            AgeRangeBar(age: 44.4, low: 42.7, high: 46.1, reference: 41, referenceLabel: "41")
            AgeRangeBar(age: 32.7, low: 32.7, high: 34.3, reference: 35, referenceLabel: "35")
            AgeRangeBar(age: 32.7, low: 31.6, high: 34.3)
        }
    }
}

#Preview("AgeRangeBar") { DarkPreview { AgeRangeBarPreview() } }
#Preview("AgeRangeBar · AX3") {
    DarkPreview { AgeRangeBarPreview() }.environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("AgeRangeBar · light") {
    AgeRangeBarPreview().padding(20).frame(width: 390).background(Theme.background).preferredColorScheme(.light)
}
