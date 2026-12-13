#if DEBUG
import SwiftUI

struct DirectionTodayScores: View {
    @Environment(\.locale) private var locale
    private let fixture: DirectionDeviceFixtures
    @Environment(\.dynamicTypeSize) private var typeSize
    private let recovery: Bool

    private let comparison: String.LocalizationValue

    init(fixture: DirectionDeviceFixtures, recovery: Bool, comparison: String.LocalizationValue = "delta_vs_days") {
        self.comparison = comparison
        self.fixture = fixture
        self.recovery = recovery
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                Text(recovery ? "recovery" : "strain", tableName: "Direction").directionText(.bodyMStrong)
                    .offset(y: recovery ? DirectionTodayMetrics.titleTop : 0)
                Spacer(minLength: 0)
                if recovery {
                    Text("high", tableName: "Direction").directionText(.microMedium)
                        .padding(.horizontal, DirectionTodayMetrics.titleInset)
                        .padding(.vertical, DirectionTodayMetrics.rangeStroke)
                        .background(DirectionColor.pure.opacity(DirectionTodayMetrics.chipOpacity), in: Capsule())
                        .padding(.trailing, DirectionTodayMetrics.highBadgeTrailing - DirectionSpacing.controlPadding)
                } else {
                    Text("of_target", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                }
            }
            .padding(.top, recovery ? 0 : DirectionTodayMetrics.titleTop)
            .frame(minHeight: DirectionTodayMetrics.scoreTitleSlot, alignment: .top)
            DirectionTodayScore(value: recovery ? fixture.recovery : fixture.strain, style: .scoreXL,
                                numeralWidth: recovery ? DirectionTodayMetrics.recoveryNumeralWidth : DirectionTodayMetrics.strainNumeralWidth)
                .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: DirectionTodayMetrics.scoreSlot, alignment: .topLeading)
            if recovery {
                hrvPlot
                HStack(alignment: .firstTextBaseline, spacing: DirectionTodayMetrics.footerGap) {
                    Text(String(localizedHRV)).directionText(.smallStrong)
                    Text(String(delta)).directionText(.small).opacity(DirectionTodayMetrics.deltaOpacity)
                }
                .padding(.top, DirectionTodayMetrics.footerGap)
            } else {
                optimalRange.padding(.top, DirectionTodayMetrics.rangeTop)
            }
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.top, DirectionTodayMetrics.scoreTop)
        .padding(.bottom, typeSize.isAccessibilitySize ? DirectionTodayMetrics.cardInset : 0)
        .frame(maxWidth: .infinity, minHeight: DirectionTodayMetrics.scoreHeight, alignment: .topLeading)
        .foregroundStyle(recovery ? DirectionColor.pure : DirectionColor.carbon)
        .background {
            if recovery {
                DirectionColor.recovery.overlay(alignment: .topLeading) {
                    ZStack(alignment: .topLeading) {
                        ForEach(DirectionTodayMetrics.lights.indices, id: \.self) { index in
                            let (color, size, origin, blur) = DirectionTodayMetrics.lights[index]
                            Ellipse().fill(color).frame(width: size.width, height: size.height)
                                .blur(radius: blur).offset(x: origin.x, y: origin.y)
                        }
                    }
                    .fixedSize()
                }
            } else { DirectionColor.pure }
        }
        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var localizedHRV: String {
        String.localizedStringWithFormat(String(localized: "hrv_value", table: "Direction"), fixture.hrv.formatted())
    }

    private var delta: String {
        String.localizedStringWithFormat(String(localized: comparison, table: "Direction"),
                                         fixture.signedDelta(locale: locale), fixture.comparisonDays.formatted())
    }

    private var hrvPlot: some View {
        let size = DirectionTodayMetrics.barSize
        return Color.clear.frame(height: size.height)
            .overlay(alignment: .leading) {
                DirectionBars("hrv", fractions: fixture.barHeights.map { $0 / size.height }, activeCount: fixture.barHeights.count,
                              value: localizedHRV, tint: DirectionColor.pure.opacity(0.5), size: size, barWidth: DirectionTodayMetrics.barWidth)
                    .offset(y: -DirectionTodayMetrics.barBaselineInset)
            }
            .frame(maxWidth: DirectionTodayMetrics.barClipWidth, alignment: .leading)
            .clipped()
    }

    private var optimalRange: some View {
        let range = fixture.optimalRange
        let formatted = String.localizedStringWithFormat(String(localized: "percent_range", table: "Direction"), range.lowerBound.formatted(),
                                                         DirectionDeviceFixtures.percent(range.upperBound, locale: locale))
        return VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
            Text(String(formatted)).directionText(.bodyMStrong)
                .padding(.leading, DirectionTodayMetrics.rangeNumberInset)
            Text("optimal_range", tableName: "Direction").directionText(.tiny).foregroundStyle(DirectionColor.muted)
                .padding(.leading, DirectionTodayMetrics.rangeCaptionInset)
        }
        .frame(maxWidth: .infinity, minHeight: DirectionTodayMetrics.rangeHeight, alignment: .leading)
        .overlay {
            RoundedRectangle(cornerRadius: DirectionControlMetrics.setRadius, style: .circular)
                .strokeBorder(DirectionTodayMetrics.rangeOutline, lineWidth: DirectionTodayMetrics.rangeStroke)
        }
        .overlay(alignment: .topLeading) {
            Capsule().fill(DirectionColor.strain)
                .frame(width: DirectionTodayMetrics.rangeSegment, height: DirectionTodayMetrics.rangeStroke)
                .overlay(alignment: .trailing) {
                    Circle().fill(DirectionColor.strain).strokeBorder(DirectionColor.pure, lineWidth: DirectionTodayMetrics.scoreOutset)
                        .frame(width: DirectionTodayMetrics.rangeDot, height: DirectionTodayMetrics.rangeDot)
                        .offset(x: DirectionTodayMetrics.rangeDot / 2)
                }
                .padding(.leading, DirectionTodayMetrics.rangeLead)
        }
    }
}

struct DirectionTodayScore: View {
    @Environment(\.locale) private var locale
    let value: Int
    let style: DirectionTextStyle

    @ScaledMetric private var numeralWidth: CGFloat
    @ScaledMetric private var unitWidth: CGFloat
    private let unitLift: CGFloat

    init(value: Int, style: DirectionTextStyle, numeralWidth: CGFloat, unitWidth: CGFloat = 0, unitLift: CGFloat = 0) {
        self.unitLift = unitLift
        _numeralWidth = ScaledMetric(wrappedValue: numeralWidth, relativeTo: .largeTitle)
        _unitWidth = ScaledMetric(wrappedValue: unitWidth, relativeTo: .subheadline)
        self.value = value
        self.style = style
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(String(value.formatted())).directionText(style)
                .fixedSize()
                .frame(minWidth: numeralWidth, alignment: .leading)
            Text(String(NumberFormatter().percentSymbol)).directionText(.cardTitle)
                .fixedSize(horizontal: true, vertical: false)
                .frame(minWidth: unitWidth, alignment: .leading)
                .offset(y: -unitLift)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(DirectionDeviceFixtures.percent(value, locale: locale))))
    }
}
#endif
