import SwiftUI

struct DirectionCalibratingScore: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    /// The night the baseline is on, of the nights it needs.
    let night: Int64
    let nights: Int64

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
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: DirectionTodayMetrics.scoreHeight, maxHeight: .infinity, alignment: .topLeading)
        }.accessibilityElement(children: .combine)
    }

    @ViewBuilder private var nightProgress: some View {
        let numeral = Text(String(night.formatted())).directionText(.scoreXL)
        let format = Bundle.main.localizedString(forKey: "of_nights", value: nil, table: "Direction", localizations: [locale.language])
        let unit = Text(String(format: format, locale: locale, nights)).directionText(.labelMedium)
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
            ForEach(0..<Int(nights), id: \.self) { index in
                Capsule().fill(index < night ? DirectionColor.carbon : DirectionColor.cloud)
                    .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : DirectionStateMetrics.nightBarWidth)
            }
        }.frame(height: DirectionStateMetrics.nightBarHeight).accessibilityHidden(true)
    }
}

#if DEBUG
#Preview {
    DirectionCalibratingScore(night: DirectionStateFixtures.data.calibrationNight, nights: DirectionStateFixtures.data.calibrationNights)
        .directionPresented()
}
#endif
