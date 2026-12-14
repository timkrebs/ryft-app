#if DEBUG
import SwiftUI

struct DirectionEffort: View {
    private let fixture = DirectionEffortFixture.self
    private let metrics = DirectionCoverMetrics.self
    @Environment(\.directionFinishEffort) private var finish
    @State private var value = DirectionEffortFixture.drawn

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    DirectionCoverHeader(close: finish)
                    readout
                    DirectionEffortScale(value: $value)
                    Text(fixture.hint, tableName: "Direction").directionText(.caption)
                        .foregroundStyle(DirectionColor.muted)
                    Spacer(minLength: DirectionSpacing.controlPadding)
                    VStack(spacing: DirectionTodayMetrics.headerLift) {
                        DirectionPrimaryButton("save", action: finish)
                        DirectionQuietButton("skip", action: finish)
                    }.padding(.horizontal, DirectionSpacing.controlPadding)
                }
                .frame(minHeight: proxy.size.height)
            }.scrollIndicators(.hidden)
        }
        .directionCoverSurface()
    }

    private var readout: some View {
        VStack(spacing: 0) {
            Text(fixture.question, tableName: "Direction").directionText(.titleLarge)
                .accessibilityAddTraits(.isHeader)
                .frame(minHeight: metrics.questionSlot, alignment: .top)
            Text(String(fixture.session)).directionText(.bodyLParagraph).foregroundStyle(DirectionColor.muted)
                .frame(minHeight: metrics.sessionSlot, alignment: .top)
            Text(String(value.formatted())).directionText(.scoreXL)
                .frame(minHeight: metrics.scoreSlot, alignment: .top)
            Text(String(fixture.maximum)).directionText(.label).foregroundStyle(DirectionColor.muted)
                .frame(minHeight: metrics.maximumSlot, alignment: .top)
            VStack(spacing: 0) {
                if value == fixture.drawn {
                    Text(fixture.hard, tableName: "Direction").directionText(.titleSheet)
                        .frame(minHeight: metrics.labelSlot, alignment: .top)
                    Text(fixture.description, tableName: "Direction").directionText(.bodyLParagraph).foregroundStyle(DirectionColor.muted)
                }
            }.frame(minHeight: metrics.labelSlot + metrics.descriptionSlot, alignment: .top)
        }
        .padding(.horizontal, metrics.scaleInset).padding(.top, metrics.questionTop)
        .multilineTextAlignment(.center)
    }
}

/// 133:1437. A single continuous hit area selects the nearest step, including the gaps.
struct DirectionEffortScale: View {
    @Binding private var value: Int
    private let range = DirectionEffortFixture.range
    private let metrics = DirectionCoverMetrics.self

    init(value: Binding<Int>) { _value = value }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { proxy in
                let scale = proxy.size.width / metrics.scaleWidth
                ZStack(alignment: .bottomLeading) {
                    ForEach(range, id: \.self) { step in
                        let index = step - range.lowerBound
                        let shape = RoundedRectangle(cornerRadius: metrics.stepRadius, style: .circular)
                        let alpha = metrics.stepAlphas[min(index, metrics.stepAlphas.count - 1)]
                        shape.fill(step <= value ? DirectionColor.strain.opacity(alpha) : DirectionColor.pure)
                            .overlay { if step == value { shape.strokeBorder(DirectionColor.carbon, lineWidth: metrics.selectedStroke) } }
                            .frame(width: metrics.stepWidth * scale, height: step == value ? metrics.selectedHeight : metrics.stepHeight)
                            .offset(x: CGFloat(index) * metrics.stepPitch * scale)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .contentShape(Rectangle())
                .onTapGesture { location in select(at: location.x, scale: scale) }
                .simultaneousGesture(DragGesture().onChanged { drag in
                    guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                    select(at: drag.location.x, scale: scale)
                })
            }.frame(height: metrics.selectedHeight)
            HStack {
                Text(String(range.lowerBound.formatted())).directionText(.captionMedium)
                Spacer()
                Text(String(range.upperBound.formatted())).directionText(.captionMedium)
            }
            .foregroundStyle(DirectionColor.muted).padding(.leading, DirectionSpacing.cardGap)
            .frame(minHeight: metrics.endsSlot, alignment: .top).padding(.top, metrics.endsTop)
        }
        .padding(.horizontal, metrics.scaleInset)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(DirectionEffortFixture.question, tableName: "Direction"))
        .accessibilityValue(Text(String(value.formatted() + " " + DirectionEffortFixture.maximum)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(range.upperBound, value + 1)
            case .decrement: value = max(range.lowerBound, value - 1)
            @unknown default: break
            }
        }
        .accessibilityIdentifier("direction.effort.scale")
    }

    private func select(at x: CGFloat, scale: CGFloat) {
        guard scale > 0 else { return }
        let offset = (x / scale - metrics.stepWidth / 2) / metrics.stepPitch
        value = min(range.upperBound, max(range.lowerBound, range.lowerBound + Int(offset.rounded())))
    }
}

#Preview {
    DirectionEffort().directionPresented(typeface: .inter)
}
#endif
