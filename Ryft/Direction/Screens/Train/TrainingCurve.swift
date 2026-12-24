import SwiftUI

struct TrainingCurve: View {
    let data: DirectionTrainData
    let entered: Bool
    @Environment(\.locale) private var locale
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var selected: Int?

    private var series: [Double?] {
        let days = Array(data.dailyStrain.suffix(7))
        return Array(repeating: nil, count: 7 - days.count) + days
    }
    private var tint: Color { DirectionColor.trainingGreen }
    private var reduceMotion: Bool { quiet || reduced }
    private func label(_ value: Double?) -> String {
        guard let value else { return "—" }
        return DirectionDetailFormat.decimal(value, locale: locale) + " / 21"
    }

    var body: some View {
        VStack(spacing: 8) {
            DirectionScoreSource(route: .trainLoad, trainingSource: true) { show in
                Button(action: show) {
                    HStack {
                        VStack(alignment: .leading) {
                            if let selected, data.week.indices.contains(selected) {
                                Text(data.week[selected], tableName: "Direction").directionText(.bodyMStrong)
                            } else {
                                Text("training_average", tableName: "Direction").directionText(.bodyMStrong)
                            }
                            Text("training_period", tableName: "Direction").directionText(.caption)
                            let count = series.compactMap { $0 }.count
                            if count < 7 {
                                Text(String(DirectionDetailFormat.text("train_measured_days", locale: locale, count, 7)))
                                    .directionText(.caption)
                            }
                        }
                        Spacer()
                        Text(String(label(selected.map { series[$0] } ?? data.performance)))
                            .directionText(.titleSection).monospacedDigit().contentTransition(reduceMotion ? .identity : .numericText())
                        Image(systemName: "chevron.right").imageScale(.small)
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityIdentifier("direction.train.strain")
            }
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { index in
                    Button {
                        withAnimation(reduceMotion ? nil : DirectionMotion.select) { selected = selected == index ? nil : index }
                    } label: {
                        VStack {
                            Spacer(minLength: 60)
                            if data.week.indices.contains(index) { Text(data.week[index], tableName: "Direction").directionText(.captionStrong) }
                        }
                        .frame(maxWidth: .infinity).foregroundStyle(selected == index ? tint : DirectionColor.pure)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(Text(String(label(series[index]))))
                    .accessibilityAddTraits(selected == index ? .isSelected : [])
                    .accessibilityIdentifier("direction.train.day.\(index)")
                }
            }
            .background(alignment: .top) {
                Canvas { context, size in draw(&context, size: size) }
                    .frame(height: 60)
                    .mask { Rectangle().scaleEffect(x: entered || reduceMotion ? 1 : 0, anchor: .leading)
                        .animation(reduceMotion ? nil : .timingCurve(0.33, 1, 0.67, 1, duration: 1.65).delay(0.7), value: entered)
                        .id(reduceMotion)
                    }
                    .accessibilityHidden(true)
            }
        }
        .padding(14).foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
        .onChange(of: data.weekDates) { selected = nil }
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize) {
        let values = series
        let last = selected ?? values.lastIndex(where: { $0 != nil })
        var previous: CGPoint?
        for (index, sample) in values.enumerated() {
            guard let sample else { previous = nil; continue }
            let point = CGPoint(x: size.width * (Double(index) + 0.5) / 7, y: 6 + (size.height - 12) * (1 - sample / 21))
            if let previous {
                let mid = (previous.x + point.x) / 2
                var path = Path()
                path.move(to: previous)
                path.addCurve(to: point, control1: CGPoint(x: mid, y: previous.y), control2: CGPoint(x: mid, y: point.y))
                context.stroke(path, with: .color(tint), lineWidth: 2)
                path.addLine(to: CGPoint(x: point.x, y: size.height))
                path.addLine(to: CGPoint(x: previous.x, y: size.height))
                path.closeSubpath()
                context.fill(path, with: .linearGradient(Gradient(colors: [tint.opacity(0.35), .clear]),
                                                        startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            }
            let radius: CGFloat = index == last ? 5 : 3
            let dot = Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
            context.fill(dot, with: .color(index == last ? tint : DirectionColor.scoreSurface))
            context.stroke(dot, with: .color(tint), lineWidth: 1.5)
            previous = point
        }
    }
}

#if DEBUG
#Preview {
    TrainingCurve(data: DirectionDeviceFixtures.device.trainData, entered: true).directionPresented()
}
#endif
