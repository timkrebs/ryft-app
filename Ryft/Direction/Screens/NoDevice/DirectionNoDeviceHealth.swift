import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

struct DirectionNoDeviceHealth: View {
    @Environment(\.directionOpen) private var open
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    private let data: DirectionNoDeviceData

    init(data: DirectionNoDeviceData) { self.data = data }

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            DirectionDetailCard(height: Metrics.entriesHeight) {
                DirectionDetailHeading("from_your_entries", note: DirectionDetailFormat.text("last_days", data.nights))
                    .frame(minHeight: Metrics.entriesHeadingSlot, alignment: .top)
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.tileGap) {
                        metric(sleep: false)
                        metric(sleep: true)
                    }
                } else {
                    HStack(alignment: .top, spacing: 0) {
                        metric(sleep: false).frame(maxWidth: .infinity)
                        metric(sleep: true).padding(.leading, Metrics.sleepColumnInset).padding(.trailing, Metrics.sleepColumnOutset).frame(maxWidth: .infinity)
                    }.overlay {
                        DirectionColor.hairline.frame(width: DirectionStroke.hairline, height: Metrics.entryColumnHeight)
                    }
                }
            }
            DirectionUnavailableMetrics(health: true)
            DirectionDetailCard(height: Metrics.ageHeight) {
                Text("ryft_age", tableName: "Direction").directionText(.cardTitle).frame(minHeight: Metrics.sectionLabelSlot, alignment: .top)
                Text("needs_your_resting_heart_rate_a_device_measu", tableName: "Direction").directionText(.caption, lineHeight: Metrics.ageLineHeight)
                    .foregroundStyle(DirectionColor.muted).fixedSize(horizontal: false, vertical: true)
            }
            Self.deviceRow("unlocks_everything_above") { open(.devices) }
        }
    }

    private func metric(sleep: Bool) -> some View {
        let duration = DirectionDetailFormat.duration(minutes: data.asleep, locale: locale)
        let value = sleep ? duration : data.readiness.formatted()
        return VStack(alignment: .leading, spacing: 0) {
            Text(sleep ? "sleep" : "readiness_estimate", tableName: "Direction").directionText(.labelMedium)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: typeSize.isAccessibilitySize ? DirectionSurfaceMetrics.tileGap : 0) {
                    Text(String(value)).directionText(.headline).fixedSize()
                        .frame(minWidth: sleep ? Metrics.sleepValueWidth : Metrics.readinessValueWidth, alignment: .leading)
                        .padding(.top, DirectionOnboardingMetrics.smallGap)
                    chart(sleep: sleep, value: value)
                }.fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading) {
                    Text(String(value)).directionText(.headline)
                    chart(sleep: sleep, value: value)
                }
            }.frame(minHeight: Metrics.entryValueSlot, alignment: .topLeading)
            Text(sleep ? "entered_by_you" : "from_check_ins", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
        }
        .frame(maxWidth: .infinity, minHeight: Metrics.entryColumnHeight, alignment: .topLeading)
    }

    @ViewBuilder private func chart(sleep: Bool, value: String) -> some View {
        if sleep {
            DirectionBars("sleep", fractions: data.healthBars.map { $0 / Metrics.healthBars.height }, activeCount: data.nights,
                          value: value, tint: DirectionColor.sleep, size: Metrics.healthBars,
                          barWidth: DirectionDetailMetrics.recoveryBarWidth, radius: Metrics.barRadius)
                .padding(.top, DirectionOnboardingMetrics.smallGap)
        } else {
            DirectionTrend("readiness_estimate", samples: data.trend, value: value, tint: DirectionColor.carbon, size: Metrics.healthTrend,
                           line: .straight)
        }
    }

    static func deviceRow(_ subtitle: String.LocalizationValue, action: @escaping () -> Void) -> some View {
        DirectionCard {
            DirectionSettingsRow("add_a_device", icon: .watch, subtitle: DirectionDetailFormat.text(subtitle), accessory: .chevron(action))
        }
    }
}

struct DirectionUnavailableMetrics: View {
    let health: Bool
    private var rows: [(String, DirectionIcon?)] {
        health ? [("hrv", .pulse), ("resting_heart_rate_2", .heart), ("spo2", .drop), ("skin_temperature", .thermo)]
            : [("sleep_score", nil), ("sleep_stages", nil), ("overnight_hrv", nil)]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DirectionDetailState(DirectionDetailFormat.text("needs_a_device"), tint: DirectionColor.inactive, style: .labelMedium)
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, DirectionTodayMetrics.titleInset)
                .frame(minHeight: Metrics.sectionLabelSlot, alignment: .topLeading)
            DirectionCard {
                VStack(spacing: 0) {
                    ForEach(rows, id: \.0) { key, icon in
                        HStack(spacing: DirectionSurfaceMetrics.tileGap) {
                            if let icon {
                                DirectionIconView(icon, size: DirectionSurfaceMetrics.settingsIcon).foregroundStyle(DirectionColor.carbon)
                                    .frame(width: DirectionSurfaceMetrics.settingsTile, height: DirectionSurfaceMetrics.settingsTile)
                                    .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileSmall))
                                    .accessibilityHidden(true)
                            }
                            Text(LocalizedStringKey(key), tableName: "Direction").directionText(.bodyLMedium)
                            Spacer()
                            Text("unavailable_readout", tableName: "Direction").directionText(.bodyM)
                        }
                        .foregroundStyle(DirectionColor.muted)
                        .padding(.leading, health ? DirectionSpacing.cardPadding : DirectionSpacing.controlPadding)
                        .padding(.trailing, DirectionSpacing.controlPadding)
                        .frame(minHeight: DirectionHeight.listRow)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(LocalizedStringKey(key), tableName: "Direction"))
                        .accessibilityValue(Text("needs_a_device", tableName: "Direction"))
                        .overlay(alignment: .bottom) {
                            if key != rows.last?.0 {
                                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                                    .padding(.leading, health ? Metrics.metricDividerInset : DirectionSpacing.controlPadding)
                                    .padding(.trailing, DirectionSpacing.controlPadding)
                            }
                        }
                    }
                }
            }
        }.padding(.top, DirectionDetailMetrics.sectionGap)
    }
}

#if DEBUG
#Preview("No-device Health") {
    DirectionTabPage(.health, day: DirectionDeviceFixtures.device.day) { DirectionNoDeviceHealth(data: DirectionNoDeviceFixtures.data) }
        .directionTabScroll()
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}

#Preview("Needs a device") { DirectionUnavailableMetrics(health: false).directionPresented() }
#endif
