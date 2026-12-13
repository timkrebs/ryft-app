#if DEBUG
import SwiftUI

struct DirectionRyftAge: View {
    private let fixture = DirectionAgeFixture()
    private let format = DirectionDetailFormat.self
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionDetailPage(fixture.ryftAgeLabel, date: format.text(fixture.asOfFormat, DirectionDeviceFixtures.device.dateLabel(locale: locale)),
                            trailing: .info) {
            score
            Text(String(format.text(fixture.nextUpdateFormat, fixture.nextUpdate))).directionText(.caption)
                .foregroundStyle(DirectionColor.muted)
                .frame(minHeight: DirectionDetailMetrics.ageUpdateSlot, alignment: .top)
            factors
            Text(fixture.estimateNote, tableName: "Direction").directionText(.caption)
                .multilineTextAlignment(.center).foregroundStyle(DirectionColor.muted).padding(.horizontal, DirectionSpacing.titlePadding)
                .padding(.top, DirectionDetailMetrics.ageNoteInset)
                .frame(minHeight: DirectionDetailMetrics.ageNoteSlot, alignment: .top)
            DirectionCard { DirectionSettingsRow(fixture.explanationLabel, icon: .info, accessory: .chevron {}) }
        }
    }

    private var score: some View {
        let age = format.decimal(fixture.age, locale: locale)
        return DirectionDetailCard(height: DirectionDetailMetrics.ageHeight) {
            HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.iconGap) {
                Text(String(age)).directionText(.scoreXL)
                Text(fixture.yearsLabel, tableName: "Direction").directionText(.bodyLMedium).foregroundStyle(DirectionColor.muted)
                    .offset(y: -DirectionDetailMetrics.ageUnitLift)
            }
            .padding(.leading, DirectionDetailMetrics.ageScoreInset - DirectionDetailMetrics.cardInset)
            .frame(minHeight: DirectionDetailMetrics.ageNumberSlot, alignment: .topLeading)
            DirectionDetailState(format.text(fixture.youngerDescriptionFormat, format.decimal(fixture.younger, locale: locale), 0),
                                 tint: DirectionColor.recovery, style: .captionMedium, spacing: DirectionDetailMetrics.ageDotGap)
                .padding(.horizontal, DirectionSurfaceMetrics.tileGap)
                .frame(minHeight: DirectionDetailMetrics.agePillHeight)
                .background(DirectionSurfaceMetrics.recoveryTint, in: Capsule())
                .padding(.leading, DirectionDetailMetrics.agePillInset - DirectionDetailMetrics.cardInset)
            DirectionRulerGauge(fixture.ryftAgeLabel, value: age, fraction: fixture.gauge, band: fixture.band, tint: DirectionColor.recovery)
                .overlay {
                    GeometryReader { proxy in
                        Capsule().fill(DirectionColor.muted)
                            .frame(width: DirectionDetailMetrics.ageMarker.width, height: DirectionDetailMetrics.ageMarker.height)
                            .position(x: proxy.size.width * fixture.calendarMark, y: proxy.size.height / 2)
                    }.accessibilityHidden(true)
                }
                .padding(.top, DirectionDetailMetrics.ageRulerInset)
            HStack {
                Text(String(fixture.range.lowerBound.formatted())).directionText(.micro)
                Spacer()
                Text(String(format.text(fixture.calendarAgeFormat, fixture.calendarAge))).directionText(.microMedium)
                Spacer()
                Text(String(fixture.range.upperBound.formatted())).directionText(.micro)
            }.foregroundStyle(DirectionColor.muted).padding(.top, DirectionSurfaceMetrics.iconGap)
        }
    }

    private var factors: some View {
        let rows = fixture.factors(locale: locale)
        return DirectionCard {
            VStack(spacing: 0) {
                DirectionDetailHeading(fixture.whatShapesItLabel, note: fixture.yearsNote)
                    .padding(.horizontal, DirectionDetailMetrics.cardInset).padding(.top, DirectionDetailMetrics.cardTop)
                    .frame(minHeight: DirectionDetailMetrics.ageShapesHeader, alignment: .top)
                ForEach(rows.indices, id: \.self) { index in
                    let row = rows[index]
                    let delta = (row.delta > 0 ? "+" : "") + format.decimal(row.delta, locale: locale)
                    DirectionSettingsRow(row.title, icon: row.icon, subtitle: row.subtitle, tint: row.tint,
                                         tile: row.icon == .wind ? DirectionColor.cloud : row.tint.opacity(DirectionSurfaceMetrics.factorTileOpacity),
                                         accessory: .contribution(delta, row.delta > 0 ? DirectionColor.muted : DirectionColor.recovery))
                        .overlay(alignment: .bottom) {
                            if index < rows.count - 1 {
                                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                                    .padding(.leading, DirectionHeight.hitArea + DirectionSpacing.cardPadding)
                                    .padding(.trailing, DirectionSpacing.controlPadding)
                            }
                        }
                }
            }
        }
    }
}

#Preview {
    DirectionRyftAge().directionPresented(typeface: .inter)
}
#endif
