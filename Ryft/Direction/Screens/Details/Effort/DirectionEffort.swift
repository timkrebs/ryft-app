import SwiftUI

struct DirectionEffort: View {
    static let question: LocalizedStringKey = "how_hard_was_it"

    private let data: DirectionEffortData
    private let metrics = DirectionCoverMetrics.self
    @Environment(\.directionFinishEffort) private var finish
    @State private var value: Int

    init(data: DirectionEffortData) {
        self.data = data
        _value = State(initialValue: data.initial)
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    DirectionCoverHeader(close: finish)
                    readout
                    DirectionEffortScale(value: $value, range: data.range)
                    Text("drag_to_change", tableName: "Direction").directionText(.caption)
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
            Text(Self.question, tableName: "Direction").directionText(.titleLarge)
                .accessibilityAddTraits(.isHeader)
                .frame(minHeight: metrics.questionSlot, alignment: .top)
            Text(String(DirectionDetailFormat.text("workout_title_and_duration", data.workoutTitle, data.workoutMinutes.formatted())))
                .directionText(.bodyLParagraph).foregroundStyle(DirectionColor.muted)
                .frame(minHeight: metrics.sessionSlot, alignment: .top)
            Text(String(value.formatted())).directionText(.scoreXL)
                .frame(minHeight: metrics.scoreSlot, alignment: .top)
            Text(String(DirectionEffortScale.maximum(data.range))).directionText(.label).foregroundStyle(DirectionColor.muted)
                .frame(minHeight: metrics.maximumSlot, alignment: .top)
            VStack(spacing: 0) {
                if value == data.initial {
                    Text("hard", tableName: "Direction").directionText(.titleSheet)
                        .frame(minHeight: metrics.labelSlot, alignment: .top)
                    Text("heavy_breathing_short_sentences_only", tableName: "Direction").directionText(.bodyLParagraph)
                        .foregroundStyle(DirectionColor.muted)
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
    private let range: ClosedRange<Int>
    private let metrics = DirectionCoverMetrics.self

    init(value: Binding<Int>, range: ClosedRange<Int>) {
        _value = value
        self.range = range
    }

    /// "of 10": the top of the scale.
    static func maximum(_ range: ClosedRange<Int>) -> String { DirectionDetailFormat.text("of_scale_maximum", range.upperBound) }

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
        .accessibilityLabel(Text(DirectionEffort.question, tableName: "Direction"))
        .accessibilityValue(Text(String(value.formatted() + " " + Self.maximum(range))))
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

#if DEBUG
#Preview {
    DirectionEffort(data: DirectionDeviceFixtures.device.effortData).directionPresented()
}
#endif
