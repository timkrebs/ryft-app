#if DEBUG
import SwiftUI

struct DirectionCalibratingScore: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    private let fixture = DirectionStateFixtures.self

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("recovery", tableName: "Direction").directionText(.bodyMStrong)
                    .frame(minHeight: DirectionStateMetrics.nightTitleSlot, alignment: .top)
                nightProgress
                DirectionDetailState(DirectionDetailFormat.text("calibrating"), tint: DirectionColor.sleep, style: .labelStrong)
                    .frame(minHeight: DirectionStateMetrics.nightDescriptionSlot, alignment: .topLeading)
                    .padding(.top, DirectionStateMetrics.nightCaptionTop)
                Text("your_baseline_is_forming", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
            }
            .padding(.horizontal, DirectionSpacing.controlPadding).padding(.top, DirectionSpacing.cardPadding)
            .padding(.bottom, typeSize.isAccessibilitySize ? DirectionTodayMetrics.cardInset : 0)
            .frame(minHeight: DirectionTodayMetrics.scoreHeight, alignment: .topLeading)
        }.accessibilityElement(children: .combine)
    }

    @ViewBuilder private var nightProgress: some View {
        let numeral = Text(String(fixture.night.formatted())).directionText(.scoreXL)
        let format = Bundle.main.localizedString(forKey: "of_7_nights", value: nil, table: "Direction", localizations: [locale.language])
        let unit = Text(String(format: format, locale: locale, fixture.nights)).directionText(.labelMedium)
            .foregroundStyle(DirectionColor.muted)
        if typeSize == .large {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                numeral.frame(minWidth: DirectionStateMetrics.nightNumeralWidth, alignment: .leading)
                unit.offset(y: -DirectionStateMetrics.nightUnitLift)
            }
            .padding(.leading, -DirectionTodayMetrics.scoreOutset)
            .frame(minHeight: DirectionStateMetrics.nightCountSlot, alignment: .topLeading)
            nightBars
        } else {
            VStack(alignment: .leading, spacing: DirectionStateMetrics.nightCountGap) {
                HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                    numeral.fixedSize()
                    unit.fixedSize(horizontal: false, vertical: true)
                }
                .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                nightBars
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var nightBars: some View {
        HStack(spacing: DirectionStateMetrics.nightBarGap) {
            ForEach(0..<Int(fixture.nights), id: \.self) { index in
                Capsule().fill(index < fixture.night ? DirectionColor.carbon : DirectionColor.cloud)
                    .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : DirectionStateMetrics.nightBarWidth)
            }
        }.frame(height: DirectionStateMetrics.nightBarHeight).accessibilityHidden(true)
    }
}

#Preview { DirectionCalibratingScore().directionPresented() }
#endif
