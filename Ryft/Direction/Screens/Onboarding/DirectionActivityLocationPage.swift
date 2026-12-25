import SwiftUI

/// The recorder owns the GPS choice. Continue only advances onboarding.
struct DirectionActivityLocationPage: View {
    let back: (() -> Void)?
    @Environment(\.locale) private var locale
    let step: Int
    let proceed: () -> Void

    init(back: (() -> Void)? = nil, step: Int = DirectionOnboardingProgress.steps.upperBound, proceed: @escaping () -> Void) {
        self.back = back
        self.step = step
        self.proceed = proceed
    }

    var body: some View {
        VStack(spacing: DirectionOnboardingMetrics.rowGap) {
            DirectionOnboardingProgress(step: step)
                .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
                .overlay(alignment: .leading) {
                    if let back {
                        DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud, action: back)
                            .accessibilityIdentifier("firstRun.back")
                    }
                }
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    Text("onboarding_activity_location_title", tableName: "Direction")
                        .dawnHeading()
                        .padding(.horizontal, 2).padding(.top, 4)
                        .accessibilityIdentifier("onboarding.activityLocation.title")
                    Text("onboarding_activity_location_body", tableName: "Direction")
                        .directionText(.bodyLParagraph)
                        .foregroundStyle(DirectionColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("onboarding.activityLocation.body")
                    DirectionActivityRouteArt()
                        .aspectRatio(1.82, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card, style: .continuous))
                    DirectionCard {
                        VStack(spacing: 0) {
                            DirectionSetupRow(icon: .mountain, tint: DirectionColor.nightLit, title: "dawn_route_active",
                                              detail: "dawn_route_start")
                            Divider()
                            DirectionSetupRow(icon: .shield, tint: DirectionColor.volt, title: "dawn_route_control",
                                              detail: "dawn_route_optional")
                        }
                        .padding(.horizontal, DirectionSpacing.cardPadding)
                        .padding(.vertical, DirectionOnboardingMetrics.smallGap)
                    }
                }
                .frame(maxWidth: 480, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            DawnCTA(title: DirectionDetailFormat.text("continue", locale: locale), action: proceed)
                .accessibilityIdentifier("onboarding.activityLocation.continue")
                .padding(.bottom, DirectionOnboardingMetrics.rowGap)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.top, -DirectionCoverMetrics.headerLift)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
    }
}

#if DEBUG
#Preview {
    DirectionActivityLocationPage {}
        .environment(\.directionQuietMotion, true)
        .directionPresented()
}
#endif
