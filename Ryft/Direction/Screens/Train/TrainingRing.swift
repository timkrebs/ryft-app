import SwiftUI

enum TrainingMetric: String, Identifiable {
    case steps, minutes
    var id: String { rawValue }
    var title: LocalizedStringKey { self == .steps ? "steps" : "active_time" }
    var tint: Color { self == .steps ? DirectionColor.trainingGreen : DirectionColor.trainingLavender }

    func values(_ data: DirectionTrainData) -> [Int?] {
        let series = self == .steps ? data.dailySteps : data.dailyMinutes
        var days = Array(repeating: nil as Int?, count: max(0, 7 - series.count)) + Array(series.suffix(7))
        if self == .steps { days[6] = data.steps }
        return days
    }
}

struct TrainingRing: View {
    let data: DirectionTrainData
    let kind: TrainingMetric
    let entered: Bool
    @Environment(\.trainingWeekOpen) private var show
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.directionQuietMotion) private var quiet
    private var reduceMotion: Bool { reduce || quiet }
    @ScaledMetric private var diameter: CGFloat = 102

    var body: some View {
        let active = kind == .minutes
        let amount = active ? data.activeMinutes : data.steps
        let goal = active ? data.minuteGoal : data.stepGoal
        let percent = active ? data.activePercent : data.stepPercent
        let fill = goal > 0 ? min(1, max(0, Double(amount ?? 0) / Double(goal))) : 0
        let target = DirectionDetailFormat.integer(goal, locale: locale)
        return Button { show?(kind) } label: {
            VStack(spacing: 7) {
                HStack {
                    Text(kind.title, tableName: "Direction").directionText(.bodyMStrong)
                    Spacer(minLength: 2)
                    Image(systemName: "chevron.right").imageScale(.small)
                }
                ZStack {
                    Circle().stroke(DirectionColor.scoreTrack, lineWidth: 7)
                    Circle().trim(from: 0, to: entered ? fill : 0)
                        .stroke(kind.tint, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90)).opacity(fill == 0 ? 0 : 1)
                        .animation(reduceMotion ? nil : .timingCurve(0.33, 1, 0.67, 1, duration: 1.28)
                            .delay(active ? 0.30 : 0.12), value: entered)
                        .animation(reduceMotion ? nil : DirectionMotion.stateSwap, value: fill)
                        .id(reduceMotion)
                    VStack(spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(String(amount.map { DirectionDetailFormat.integer($0, locale: locale) } ?? "—"))
                                .directionText(.titleSection).monospacedDigit()
                            if active, amount != nil { Text(String(UnitDuration.minutes.symbol)).directionText(.tiny) }
                        }
                        Text(String(percent.map { DirectionDetailFormat.percent($0, locale: locale) } ?? "—"))
                            .directionText(.labelStrong).foregroundStyle(DirectionColor.scoreSecondary)
                    }
                    .lineLimit(1).minimumScaleFactor(0.55).padding(10)
                }
                .frame(maxWidth: min(230, diameter)).aspectRatio(1, contentMode: .fit).padding(.vertical, 4)
                Text(String(DirectionDetailFormat.text(active ? "training_goal_week" : "training_goal_day", locale: locale, target)))
                    .directionText(.captionMedium).foregroundStyle(DirectionColor.scoreSecondary)
            }
            .padding(14).frame(maxWidth: .infinity)
            .foregroundStyle(DirectionColor.pure).background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("direction.train." + kind.rawValue)
    }
}

#if DEBUG
#Preview {
    TrainingRing(data: DirectionDeviceFixtures.device.trainData, kind: .minutes, entered: true).directionPresented()
}
#endif
