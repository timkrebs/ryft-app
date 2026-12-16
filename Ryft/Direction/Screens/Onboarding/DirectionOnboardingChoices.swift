#if DEBUG
import SwiftUI

struct DirectionOnboardingChoices: View {
    private let route: DirectionOnboardingRoute
    private let data: DirectionOnboardingData
    @Binding private var flow: DirectionOnboardingFlow
    @Environment(\.locale) private var locale
    private let metrics = DirectionOnboardingMetrics.self

    init(route: DirectionOnboardingRoute, data: DirectionOnboardingData, flow: Binding<DirectionOnboardingFlow>) {
        self.route = route
        self.data = data
        _flow = flow
    }

    var body: some View {
        VStack(spacing: metrics.rowGap) {
            switch route {
            case .consent:
                DirectionSelectRow("process_my_health_data", subtitle: "needed_to_calculate_your_scores", kind: .check,
                                   selected: flow.processHealth) { flow.processHealth.toggle() }
                DirectionSelectRow("share_anonymous_usage_data", subtitle: "optional_helps_improve_ryft", kind: .check,
                                   selected: flow.anonymousUsage) { flow.anonymousUsage.toggle() }
                Text("you_can_withdraw_either_one_in_profile_priva", tableName: "Direction").directionText(.labelParagraph)
                    .foregroundStyle(DirectionColor.muted).multilineTextAlignment(.center)
                    .padding(.horizontal, metrics.subtitleInset - DirectionSpacing.controlPadding)
                    .padding(.top, metrics.sampleGap)
            case .goal:
                ForEach(DirectionProfileGoal.prototypeChoices, id: \.self) { goal in
                    DirectionSelectRow(goal.title, kind: .radio, selected: flow.goal == goal) { flow.goal = goal }
                }
            case .aboutYou: aboutYou
            default: EmptyView()
            }
        }
    }

    private var aboutYou: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            DirectionLabeledField("birth_year", readout: data.birthYear.formatted(IntegerFormatStyle<Int>(locale: locale).grouping(.never)))
            DirectionLabeledField("sex", readout: DirectionDetailFormat.text("male"))
            DirectionLabeledField("weight", readout: DirectionDetailFormat.text("weight_kg", data.weight.formatted()))
            DirectionLabeledField("units", readout: DirectionDetailFormat.text("metric_from_your_iphone"))
            DirectionAboutYouEstimate(maxHeartRate: data.heartRate, sleepMinutes: data.sleepNeed)
        }
    }
}
#endif
