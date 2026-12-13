#if DEBUG
import SwiftUI

struct DirectionOnboardingWelcome: View {
    private let metrics = DirectionOnboardingMetrics.self
    private let fixture = DirectionOnboardingFixtures.self
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    @ScaledMetric(relativeTo: .largeTitle) private var percentInset = DirectionOnboardingMetrics.recoveryPercentInset

    private var percentSymbol: String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .percent
        return formatter.percentSymbol
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DirectionWordmark()
                .frame(width: DirectionWordmark.size.width, height: DirectionWordmark.size.height)
                .padding(.leading, DirectionSpacing.titlePadding)
                .frame(minHeight: metrics.wordmarkSlot, alignment: .topLeading)
                .padding(.top, metrics.wordmarkTop).accessibilityHidden(true)
            VStack(spacing: metrics.sampleStackGap) {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: metrics.sampleGap)) : AnyLayout(HStackLayout(spacing: metrics.sampleGap))
                layout {
                    recovery
                    VStack(spacing: metrics.sampleStackGap) {
                        compact("sleep", value: fixture.sleep.formatted() + " " + percentSymbol,
                                fraction: fixture.sleepArc, tint: DirectionColor.sleep)
                        compact("strain", value: DirectionDetailFormat.decimal(fixture.strain, locale: locale),
                                fraction: fixture.strainArc, tint: DirectionColor.strain)
                    }.frame(maxWidth: .infinity)
                }
                summary
            }
            .padding(.horizontal, metrics.samplesInset)
            .padding(.bottom, metrics.samplesBottom)

            VStack(alignment: .leading, spacing: 0) {
                Text(LocalizedStringKey(DirectionOnboardingRoute.welcome.heading), tableName: "Direction").directionText(.titleScreen)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("direction.onboarding.welcome")
                    .padding(.bottom, metrics.titleSubtitleGap)
                Text(LocalizedStringKey(DirectionOnboardingRoute.welcome.subtitle), tableName: "Direction").directionText(.bodyLParagraph)
                    .foregroundStyle(DirectionColor.muted)
                    .padding(.trailing, metrics.rowGap)
                    .padding(.bottom, metrics.intro(.welcome).detailGap)
                HStack(spacing: metrics.pageDot) {
                    Capsule().fill(DirectionColor.carbon).frame(width: metrics.activeDot, height: metrics.pageDot)
                    Circle().fill(DirectionColor.inactive).frame(width: metrics.pageDot, height: metrics.pageDot)
                    Circle().fill(DirectionColor.inactive).frame(width: metrics.pageDot, height: metrics.pageDot)
                }
                .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea, alignment: .leading)
                .contentShape(Rectangle()).accessibilityHidden(true)
            }
            .padding(.horizontal, metrics.welcomeInset)
        }
    }

    private var recovery: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("recovery", tableName: "Direction").directionText(.labelStrong)
                .padding(.leading, DirectionSpacing.controlPadding - metrics.recoveryTextInset)
                .frame(minHeight: metrics.recoveryTitleSlot, alignment: .topLeading)
            HStack(alignment: .top, spacing: metrics.smallGap) {
                Text(String(fixture.recovery.formatted())).directionText(.scoreXL)
                Text(String(percentSymbol)).directionText(.cardTitle)
                    .padding(.top, percentInset)
            }
            .frame(minHeight: metrics.recoveryScoreSlot, alignment: .topLeading)
            Canvas { context, size in
                for bar in fixture.bars {
                    let rect = CGRect(x: bar.x * size.width / metrics.barSize.width, y: size.height - bar.height,
                                      width: metrics.barWidth, height: bar.height)
                    context.fill(Path(roundedRect: rect, cornerRadius: metrics.barWidth / 2), with: .color(metrics.barFill))
                }
            }
            .frame(maxWidth: metrics.barSize.width).frame(height: metrics.barSize.height)
            .padding(.leading, DirectionSpacing.controlPadding - metrics.recoveryTextInset)
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
        .padding(.top, metrics.recoveryTextInset)
        .padding(.bottom, DirectionSpacing.controlPadding)
        .frame(maxWidth: .infinity, minHeight: metrics.sampleHeight, alignment: .topLeading)
        .foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.recovery, in: RoundedRectangle(cornerRadius: metrics.recoveryRadius, style: .circular))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("recovery", tableName: "Direction"))
        .accessibilityValue(Text(String(DirectionDeviceFixtures.percent(fixture.recovery, locale: locale))))
    }

    private func compact(_ title: LocalizedStringKey, value: String, fraction: CGFloat, tint: Color) -> some View {
        HStack(spacing: metrics.sampleGap) {
            let ring = Circle().inset(by: metrics.ringStroke / 2)
            ZStack {
                ring.stroke(DirectionColor.hairline, lineWidth: metrics.ringStroke)
                ring.trim(from: 0, to: fraction)
                    .stroke(tint, style: StrokeStyle(lineWidth: metrics.ringStroke, lineCap: .round)).rotationEffect(.degrees(-90))
            }
            .frame(width: metrics.ringSize, height: metrics.ringSize)
            VStack(alignment: .leading, spacing: metrics.smallGap) {
                Text(title, tableName: "Direction").directionText(.labelStrong)
                Text(String(value)).directionText(.headline)
            }
        }
        .padding(.leading, DirectionSpacing.cardPadding)
        .frame(maxWidth: .infinity, minHeight: metrics.compactHeight, alignment: .leading)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title, tableName: "Direction")).accessibilityValue(Text(String(value)))
    }

    private var summary: some View {
        HStack(spacing: metrics.sampleGap) {
            DirectionIconView(.sun, size: metrics.summaryGlyph)
                .frame(width: metrics.summaryTile, height: metrics.summaryTile)
                .background(metrics.summaryTileFill, in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileLarge)).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: metrics.smallGap) {
                DirectionDetailState(DirectionDetailFormat.text("recovery_is_high"), tint: DirectionColor.recovery, style: .bodyMStrong)
                Text("a_good_day_for_a_hard_session", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
            }
        }
        .padding(.horizontal, metrics.sampleGap)
        .frame(maxWidth: .infinity, minHeight: metrics.summaryHeight, alignment: .leading)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: metrics.summaryRadius, style: .circular))
        .accessibilityElement(children: .combine)
    }
}
#endif
