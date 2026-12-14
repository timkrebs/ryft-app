#if DEBUG
import SwiftUI

struct DirectionWhatsNewSheet: View {
    let close: () -> Void

    var body: some View {
        let version = DirectionProfileFixtures.version.formatted(.number.served(digits: 1).locale(Locale(identifier: "en_US_POSIX")))
        ScrollView {
            VStack(spacing: 0) {
                DirectionSheetHeader("what_s_new", subtitle: Text(String(DirectionDetailFormat.text("profile_release", version))), close: close)
                    .frame(minHeight: DirectionAnnouncementMetrics.featuresTop, alignment: .top)
                VStack(spacing: DirectionAnnouncementMetrics.buttonGap) {
                    DirectionCard {
                        VStack(spacing: 0) {
                            DirectionFeatureRow("a_lighter_design", detail: "cards_type_and_colour_reworked", icon: .sun)
                                .directionProfileDivider(leading: DirectionAnnouncementMetrics.dividerInset)
                            DirectionFeatureRow("quick_add", detail: "log_a_workout_meal_or_note_from_any_tab", icon: .plus)
                                .directionProfileDivider(leading: DirectionAnnouncementMetrics.dividerInset)
                            DirectionFeatureRow("muscle_groups", detail: "load_and_freshness_per_muscle", icon: .dumbbell)
                        }
                    }
                    DirectionPrimaryButton("continue", action: close)
                        .accessibilityIdentifier("direction.whatsNew.continue")
                }
                .padding(.horizontal, DirectionSpacing.controlPadding)
            }
        }
        .scrollIndicators(.hidden)
    }
}

#Preview {
    DirectionRoot(arguments: ["RYFT", "-DirectionStart", "app", "-DirectionScenario", "whatsNew", "-DirectionFont", "inter"])
        .directionPresented(typeface: .inter)
}
#endif
