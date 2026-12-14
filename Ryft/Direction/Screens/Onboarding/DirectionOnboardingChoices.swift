#if DEBUG
import SwiftUI

struct DirectionOnboardingChoices: View {
    private let route: DirectionOnboardingRoute
    private let state: DirectionOnboardingState
    @Environment(\.locale) private var locale
    private let metrics = DirectionOnboardingMetrics.self
    private let fixture = DirectionOnboardingFixtures.self

    init(route: DirectionOnboardingRoute, state: DirectionOnboardingState) {
        self.route = route
        self.state = state
    }

    var body: some View {
        VStack(spacing: metrics.rowGap) {
            switch route {
            case .consent:
                DirectionSelectRow("process_my_health_data", subtitle: "needed_to_calculate_your_scores", kind: .check,
                                   selected: state.processHealth) { state.processHealth.toggle() }
                DirectionSelectRow("share_anonymous_usage_data", subtitle: "optional_helps_improve_ryft", kind: .check,
                                   selected: state.anonymousUsage) { state.anonymousUsage.toggle() }
                Text("you_can_withdraw_either_one_in_profile_priva", tableName: "Direction").directionText(.labelParagraph)
                    .foregroundStyle(DirectionColor.muted).multilineTextAlignment(.center)
                    .padding(.horizontal, metrics.subtitleInset - DirectionSpacing.controlPadding)
                    .padding(.top, metrics.sampleGap)
            case .goal:
                ForEach(DirectionProfileGoal.allCases, id: \.self) { goal in
                    DirectionSelectRow(goal.title, kind: .radio, selected: state.goal == goal) { state.goal = goal }
                }
            case .aboutYou: aboutYou
            case .wear:
                ForEach(DirectionWearable.allCases, id: \.self) { device in
                    DirectionSelectRow(.init(device.rawValue), subtitle: device == .garmin || device == .suunto ? "direct_connection_available" : nil,
                                       subtitleDot: DirectionColor.recovery, kind: .check, selected: state.wearables.contains(device)) {
                        if state.wearables.remove(device) == nil { state.wearables.insert(device) }
                    }
                }
            default: EmptyView()
            }
        }
    }

    private var aboutYou: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            DirectionLabeledField("birth_year", readout: fixture.birthYear.formatted(IntegerFormatStyle<Int>(locale: locale).grouping(.never)))
            DirectionLabeledField("sex", readout: DirectionDetailFormat.text("male"))
            DirectionLabeledField("weight", readout: DirectionDetailFormat.text("weight_kg", fixture.weight.formatted()))
            DirectionLabeledField("units", readout: DirectionDetailFormat.text("metric_from_your_iphone"))
            DirectionCard {
                VStack(alignment: .leading, spacing: 0) {
                    Text("from_this_ryft_estimates", tableName: "Direction").directionText(.smallMedium)
                        .foregroundStyle(DirectionColor.muted)
                        .frame(minHeight: metrics.estimateTitleSlot, alignment: .top)
                    Text(String(fixture.estimate(locale: locale))).directionText(.bodyMStrong)
                }
                .padding(.horizontal, metrics.estimateInset)
                .padding(.top, metrics.sampleGap)
                .frame(minHeight: metrics.estimateHeight, alignment: .topLeading)
                .accessibilityElement(children: .combine)
            }.padding(.top, DirectionSpacing.controlPadding - DirectionSpacing.cardGap)
        }
    }
}
#endif
