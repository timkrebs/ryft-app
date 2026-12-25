import SwiftUI

struct DirectionSetupSummary: Equatable {
    enum Source: Equatable {
        case later, waiting, received, connected(DirectionWearable)

        var title: LocalizedStringKey {
            switch self {
            case .later: "dawn_summary_later"
            case .waiting: "dawn_summary_wait"
            case .received: "dawn_summary_records"
            case let .connected(device): device.title
            }
        }
    }

    var goal: DirectionProfileGoal?
    var source: Source
    var recordings: Bool
    var notificationsAllowed: Bool?
}

struct DirectionSetupRow: View {
    let icon: DirectionIcon
    let tint: Color
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        HStack(spacing: DirectionSpacing.cardGap) {
            DirectionIconView(icon)
                .frame(width: 44, height: 44)
                .background(tint.opacity(0.35), in: RoundedRectangle(cornerRadius: 13))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title, tableName: "Direction").directionText(.cardTitle)
                Text(detail, tableName: "Direction").directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

struct DirectionSetupOverview: View {
    @Environment(\.locale) private var locale
    let data: DirectionSetupSummary
    let title: Text?
    let back: (() -> Void)?
    let timeline: [DirectionTimelineStep]
    let tour: () -> Void
    let openToday: () -> Void

    var body: some View {
        VStack(spacing: DirectionOnboardingMetrics.smallGap) {
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    DirectionOnboardingProgress(step: DirectionOnboardingProgress.steps.upperBound)
                        .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
                        .overlay(alignment: .leading) {
                            if let back {
                                DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud, action: back)
                                    .accessibilityIdentifier("firstRun.back")
                            }
                        }
                    (title ?? Text("you_re_all_set", tableName: "Direction"))
                        .dawnHeading()
                        .accessibilityIdentifier("direction.onboarding.all-set")
                    DirectionColor.cloud
                        .frame(height: 164)
                        .overlay {
                            DawnPanorama(seconds: 0, quiet: true)
                                .aspectRatio(380.0 / 360.0, contentMode: .fill)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
                        .accessibilityHidden(true)
                    summary
                    Text("dawn_summary_next", tableName: "Direction")
                        .directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                    DirectionOnboardingTimeline(timeline: timeline, compact: true)
                    Text("ryft_is_not_a_medical_device_and_does_not_re", tableName: "Direction")
                        .directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                .padding(.bottom, DirectionSpacing.cardGap)
            }
            .scrollBounceBehavior(.basedOnSize)
            DawnCTA(title: DirectionDetailFormat.text("open_today", locale: locale), action: openToday)
                .accessibilityIdentifier("onboarding.allSet.openToday")
            DirectionQuietButton("dawn_summary_intro", action: tour)
                .accessibilityIdentifier("onboarding.allSet.tour")
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.bottom, DirectionOnboardingMetrics.smallGap)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
    }

    private var summary: some View {
        DirectionCard {
            VStack(spacing: 0) {
                DirectionSetupRow(icon: .target, tint: DirectionColor.strain, title: "dawn_summary_goal",
                                  detail: data.goal?.title ?? "decide_later")
                Divider()
                DirectionSetupRow(icon: .watch, tint: DirectionColor.sleep, title: "dawn_summary_device", detail: data.source.title)
                if data.recordings {
                    Divider()
                    DirectionSetupRow(icon: .mountain, tint: DirectionColor.volt, title: "dawn_route_label", detail: "dawn_route_summary")
                }
                if let allowed = data.notificationsAllowed {
                    Divider()
                    DirectionSetupRow(icon: .bell, tint: DirectionColor.strain, title: "dawn_summary_push",
                                      detail: allowed ? "dawn_summary_allowed" : "dawn_summary_off")
                }
            }
            .padding(.horizontal, DirectionSpacing.cardPadding)
            .padding(.vertical, 6)
        }
    }
}

#if DEBUG
#Preview("Setup") {
    DirectionSetupOverview(data: .init(goal: .strength, source: .waiting, recordings: true, notificationsAllowed: false),
                           title: nil, back: nil, timeline: DirectionOnboardingCopy.wearableTimeline(locale: .current), tour: {}, openToday: {})
        .directionPresented()
}
#endif
