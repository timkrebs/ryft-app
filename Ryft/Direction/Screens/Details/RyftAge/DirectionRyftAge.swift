import SwiftUI

struct DirectionRyftAge: View {
    private let data: DirectionAgeData
    private let format = DirectionDetailFormat.self
    @Environment(\.locale) private var locale

    init(data: DirectionAgeData) { self.data = data }

    /// What shapes it: each factor, its measurement in the page's locale and its effect in years.
    private struct Factor {
        let title: LocalizedStringKey
        let icon: DirectionIcon
        let tint: Color
        let subtitle: String
        let delta: Double
    }

    private var factors: [Factor] {
        [
            .init(title: "resting_heart_rate_2", icon: .heart, tint: DirectionColor.recovery,
                  subtitle: format.text("heart_rate_bpm", data.restingHeartRate.formatted()), delta: data.restingEffect),
            .init(title: "sleep", icon: .moon, tint: DirectionColor.sleep,
                  subtitle: format.text("7h_32m_on_average", format.duration(data.sleepDuration, locale: locale)), delta: data.sleepEffect),
            .init(title: "activity", icon: .run, tint: DirectionColor.strain,
                  subtitle: format.text("5_2_h_per_week", format.decimal(data.activityHours, locale: locale)), delta: data.activityEffect),
            .init(title: "vo2_max", icon: .wind, tint: DirectionColor.carbon,
                  subtitle: data.vo2.formatted() + " " + format.text("oxygen_uptake_unit"), delta: data.vo2Effect),
        ]
    }

    var body: some View {
        DirectionDetailPage("ryft_age", date: format.text("as_of_sat_dec_12", format.dayLabel(data.day, locale: locale)),
                            trailing: .info) {
            score
            Text(String(format.text("next_update_in_6_days", data.nextUpdate))).directionText(.caption)
                .foregroundStyle(DirectionColor.muted)
                .frame(minHeight: DirectionDetailMetrics.ageUpdateSlot, alignment: .top)
            factorRows
            Text("an_estimate_from_your_data_not_a_medical_ass", tableName: "Direction").directionText(.caption)
                .multilineTextAlignment(.center).foregroundStyle(DirectionColor.muted).padding(.horizontal, DirectionSpacing.titlePadding)
                .padding(.top, DirectionDetailMetrics.ageNoteInset)
                .frame(minHeight: DirectionDetailMetrics.ageNoteSlot, alignment: .top)
            DirectionCard { DirectionSettingsRow("how_ryft_age_works", icon: .info, accessory: .chevron {}) }
        }
    }

    private var score: some View {
        let age = format.decimal(data.age, locale: locale)
        return DirectionDetailCard(height: DirectionDetailMetrics.ageHeight) {
            HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.iconGap) {
                Text(String(age)).directionText(.scoreXL)
                Text("years", tableName: "Direction").directionText(.bodyLMedium).foregroundStyle(DirectionColor.muted)
                    .offset(y: -DirectionDetailMetrics.ageUnitLift)
            }
            .padding(.leading, DirectionDetailMetrics.ageScoreInset - DirectionDetailMetrics.cardInset)
            .frame(minHeight: DirectionDetailMetrics.ageNumberSlot, alignment: .topLeading)
            DirectionDetailState(format.text("2_6_years_younger_than_your_calendar_age", format.decimal(data.younger, locale: locale), 0),
                                 tint: DirectionColor.recovery, style: .captionMedium, spacing: DirectionDetailMetrics.ageDotGap)
                .padding(.horizontal, DirectionSurfaceMetrics.tileGap)
                .frame(minHeight: DirectionDetailMetrics.agePillHeight)
                .background(DirectionSurfaceMetrics.recoveryTint, in: Capsule())
                .padding(.leading, DirectionDetailMetrics.agePillInset - DirectionDetailMetrics.cardInset)
            DirectionRulerGauge("ryft_age", value: age, fraction: data.gauge, band: data.band, tint: DirectionColor.recovery)
                .overlay {
                    GeometryReader { proxy in
                        Capsule().fill(DirectionColor.muted)
                            .frame(width: DirectionDetailMetrics.ageMarker.width, height: DirectionDetailMetrics.ageMarker.height)
                            .position(x: proxy.size.width * data.calendarMark, y: proxy.size.height / 2)
                    }.accessibilityHidden(true)
                }
                .padding(.top, DirectionDetailMetrics.ageRulerInset)
            HStack {
                Text(String(data.range.lowerBound.formatted())).directionText(.micro)
                Spacer()
                Text(String(format.text("calendar_age_31", data.calendarAge))).directionText(.microMedium)
                Spacer()
                Text(String(data.range.upperBound.formatted())).directionText(.micro)
            }.foregroundStyle(DirectionColor.muted).padding(.top, DirectionSurfaceMetrics.iconGap)
        }
    }

    private var factorRows: some View {
        let rows = factors
        return DirectionCard {
            VStack(spacing: 0) {
                DirectionDetailHeading("what_shapes_it", note: format.text("in_years"))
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

#if DEBUG
#Preview {
    DirectionRyftAge(data: DirectionDeviceFixtures.device.ageData).directionPresented()
}
#endif
