import SwiftUI

/// The five unnamed rows of 132:1118 are strokes and off switches in the drawing.
struct DirectionOnboardingHealth: View {
    private let metrics = DirectionOnboardingMetrics.self
    private let dots = [DirectionColor.strain, DirectionColor.sleep, DirectionColor.recovery, DirectionColor.inactive, DirectionColor.volt]

    var body: some View {
        VStack(spacing: 0) {
            Text("health_access", tableName: "Direction").directionText(.cardTitle)
                .frame(minHeight: metrics.healthTitleSlot, alignment: .top)
            Text("turn_on_all", tableName: "Direction").directionText(.bodyLMedium)
                .padding(.horizontal, DirectionSpacing.controlPadding)
                .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea, alignment: .leading)
                .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: metrics.healthButtonRadius))
                .overlay {
                    RoundedRectangle(cornerRadius: metrics.healthButtonRadius)
                        .strokeBorder(DirectionColor.volt, lineWidth: metrics.healthHighlight)
                }.contentShape(Rectangle())
            VStack(spacing: 0) {
                ForEach(dots.indices, id: \.self) { index in
                    HStack(spacing: metrics.healthPadding) {
                        Circle().fill(dots[index]).frame(width: metrics.healthDot, height: metrics.healthDot)
                        Capsule().fill(DirectionColor.hairline)
                            .frame(maxWidth: index.isMultiple(of: 2) ? metrics.healthShort : metrics.healthLong)
                            .frame(height: metrics.healthLine)
                        Spacer(minLength: 0)
                        Toggle(isOn: .constant(false)) { EmptyView() }
                            .toggleStyle(DirectionToggleStyle(showsLabel: false)).allowsHitTesting(false)
                    }
                    .padding(.leading, metrics.pageDot)
                    .frame(minHeight: DirectionHeight.hitArea)
                    .overlay(alignment: .bottom) {
                        if index < dots.count - 1 {
                            DirectionColor.hairline.frame(height: DirectionStroke.hairline).padding(.leading, metrics.healthLineInset)
                        }
                    }
                }
            }
            .padding(.top, metrics.healthRowsTop)
            .padding(.bottom, metrics.healthRowsBottom)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, metrics.healthPadding).padding(.top, metrics.healthTitleTop)
        .background {
            RoundedRectangle(cornerRadius: metrics.healthCorner, style: .circular)
                .fill(DirectionColor.pure)
                .shadow(color: metrics.healthShadow, radius: metrics.healthCorner / 2, y: DirectionSpacing.cardGap)
        }
        .padding(.horizontal, metrics.healthInset)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("preview_of_the_apple_health_access_screen", tableName: "Direction"))
        .accessibilityAddTraits(.isStaticText)
        .accessibilityRemoveTraits(.isButton)
    }
}

struct DirectionOnboardingTimeline: View {
    let timeline: [DirectionTimelineStep]
    var compact = false
    private let metrics = DirectionOnboardingMetrics.self

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(timeline.indices, id: \.self) { index in
                    HStack(alignment: .top, spacing: DirectionSpacing.cardPadding) {
                        VStack(spacing: metrics.pageDot) {
                            Circle().fill(index == 0 ? DirectionColor.carbon : DirectionColor.inactive)
                                .frame(width: metrics.timelineDot, height: metrics.timelineDot)
                            if index < timeline.count - 1 {
                                Capsule().fill(DirectionColor.hairline)
                                    .frame(width: metrics.timelineLineWidth, height: compact ? metrics.compactTimelineLine : metrics.timelineLineHeight)
                            }
                        }
                        .padding(.top, metrics.timelineDotTop).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(String(timeline[index].title)).directionText(.cardTitle)
                                .frame(minHeight: metrics.timelineTitleSlot, alignment: .topLeading)
                            Text(timeline[index].detail, tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
                        }
                    }
                    .frame(minHeight: compact ? metrics.compactTimelineRow : metrics.timelineRow, alignment: .topLeading)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, metrics.timelineInset)
            .padding(.top, compact ? DirectionSpacing.cardPadding : metrics.timelineInset)
            .padding(.bottom, compact ? DirectionSpacing.cardPadding : metrics.timelineBottom)
        }
    }
}
