import SwiftUI

private enum TrainingWeekKey: EnvironmentKey {
    static let defaultValue: ((TrainingMetric) -> Void)? = nil
}

extension EnvironmentValues {
    var trainingWeekOpen: ((TrainingMetric) -> Void)? {
        get { self[TrainingWeekKey.self] }
        set { self[TrainingWeekKey.self] = newValue }
    }
}

extension View {
    func trainingWeek(data: DirectionTrainData) -> some View { modifier(TrainingWeekHost(data: data)) }
}

private struct TrainingWeekHost: ViewModifier {
    let data: DirectionTrainData
    @State private var week: TrainingMetric?
    @Environment(\.directionPageVisible) private var visible

    func body(content: Content) -> some View {
        content.environment(\.trainingWeekOpen) { week = $0 }
            .environment(\.directionPageVisible, visible && week == nil)
            .sheet(item: $week) { kind in
                TrainingWeek(data: data, kind: kind).presentationDetents([.medium, .large])
                    .presentationBackground(DirectionColor.pure).presentationDragIndicator(.visible)
                    .directionPresented()
            }
    }
}

struct TrainingWeek: View {
    let data: DirectionTrainData
    let kind: TrainingMetric
    @State private var selected = 6
    @State private var risen = false
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.directionQuietMotion) private var quiet
    private var reduceMotion: Bool { reduced || quiet }
    private var values: [Int?] { kind.values(data) }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text("training_period", tableName: "Direction").directionText(.labelStrong)
                Text(kind.title, tableName: "Direction").directionText(.titleSheet)
                if kind == .minutes {
                    Text(String(data.basis(locale))).directionText(.small)
                } else {
                    Text(String(DirectionDetailFormat.text("train_measured_days", locale: locale, values.compactMap { $0 }.count, 7)))
                }
                VStack(spacing: 12) {
                    HStack(alignment: .bottom, spacing: 0) {
                        ForEach(0..<7, id: \.self) { bar($0) }
                    }
                    Divider().overlay(DirectionColor.scoreTrack)
                    HStack {
                        if data.weekDates.indices.contains(selected) {
                            Text(String(DirectionDetailFormat.dayLabel(data.weekDates[selected], locale: locale, calendar: data.calendar)))
                        }
                        Spacer()
                        Text(String(value(selected)))
                    }.directionText(.labelStrong)
                }
                .foregroundStyle(DirectionColor.pure).padding(.vertical, 16).padding(.horizontal, 8)
                .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
                Button { dismiss() } label: {
                    Text("close", tableName: "Direction").directionText(.button).frame(maxWidth: .infinity, minHeight: 54)
                        .background(DirectionColor.volt, in: Capsule())
                }.buttonStyle(.plain).accessibilityIdentifier("direction.train.week.close")
            }
            .padding(16).padding(.top, 8).foregroundStyle(DirectionColor.carbon)
        }
        .onAppear { risen = true }
    }

    private func value(_ index: Int) -> String {
        guard let number = values[index] else { return DirectionUnwiredNotice.localized("training_missing", locale: locale) }
        let count = DirectionDetailFormat.integer(number, locale: locale)
        return kind == .steps ? count : count + " " + UnitDuration.minutes.symbol
    }

    private func bar(_ index: Int) -> some View {
        let peak = max(1, values.compactMap { $0 }.max() ?? 1)
        let proportion = CGFloat(values[index] ?? 0) / CGFloat(peak)
        return Button { withAnimation(reduceMotion ? nil : DirectionMotion.select) { selected = index } } label: {
            VStack(spacing: 5) {
                Text(String(values[index].map { DirectionDetailFormat.integer($0, locale: locale) } ?? "—"))
                    .directionText(.captionStrong).lineLimit(1).minimumScaleFactor(0.5)
                RoundedRectangle(cornerRadius: 7).fill(index == selected ? kind.tint : DirectionColor.scoreTrack)
                    .frame(width: 25, height: max(0, 92 * proportion))
                    .scaleEffect(y: risen || reduceMotion ? 1 : 0, anchor: .bottom)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.55), value: risen)
                if data.week.indices.contains(index) {
                    Text(data.week[index], tableName: "Direction").directionText(.captionMedium).underline(index == 6)
                }
            }
            .foregroundStyle(index == selected ? kind.tint : DirectionColor.pure)
            .frame(maxWidth: .infinity, minHeight: 144, alignment: .bottom).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityValue(Text(String(value(index))))
        .accessibilityAddTraits(index == selected ? .isSelected : [])
        .accessibilityIdentifier("direction.train.week.\(index)")
    }
}

#if DEBUG
#Preview {
    TrainingWeek(data: DirectionDeviceFixtures.device.trainData, kind: .minutes).directionPresented()
}
#endif
