import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

struct DirectionNoDeviceHealth: View {
    @Environment(\.directionOpen) private var open
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.directionPageVisible) private var visible
    @State private var breathing = false
    private let prototype: DirectionNoDeviceData?
    private let live: DirectionNoDeviceReadings?

    init(data: DirectionNoDeviceData) {
        prototype = data
        live = nil
    }

    init(live: DirectionNoDeviceReadings) {
        prototype = nil
        self.live = live
    }

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            HealthLakeHero { breathing = true }
                .environment(\.directionPageVisible, visible && !breathing)
                .onChange(of: visible) { _, active in
                    if !active { breathing = false }
                }
                .sheet(isPresented: $breathing) {
                    HealthBreathSheet { breathing = false }
                        .environment(\.directionPageVisible, true)
                        .directionPresented()
                }
            if let live {
                DirectionHealthAge()
                liveEntries(live)
            } else if let prototype {
                entries(prototype)
            }
            DirectionUnavailableMetrics(health: true, showsTemperature: live == nil)
            if prototype != nil {
                DirectionDetailCard(height: Metrics.ageHeight) {
                    Text("ryft_age", tableName: "Direction").directionText(.cardTitle).frame(minHeight: Metrics.sectionLabelSlot, alignment: .top)
                    Text("needs_your_resting_heart_rate_a_device_measu", tableName: "Direction").directionText(.caption, lineHeight: Metrics.ageLineHeight)
                        .foregroundStyle(DirectionColor.muted).fixedSize(horizontal: false, vertical: true)
                }
            }
            Self.deviceRow("unlocks_everything_above", locale: locale) { open(.devices) }
        }
    }

    private func entries(_ data: DirectionNoDeviceData) -> some View {
        DirectionDetailCard(height: Metrics.entriesHeight) {
                DirectionDetailHeading("from_your_entries", note: DirectionDetailFormat.text("last_days", locale: locale, data.nights))
                    .frame(minHeight: Metrics.entriesHeadingSlot, alignment: .top)
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.tileGap) {
                        metric(sleep: false, data: data)
                        metric(sleep: true, data: data)
                    }
                } else {
                    HStack(alignment: .top, spacing: 0) {
                        metric(sleep: false, data: data).frame(maxWidth: .infinity)
                        metric(sleep: true, data: data).padding(.leading, Metrics.sleepColumnInset)
                        .padding(.trailing, Metrics.sleepColumnOutset).frame(maxWidth: .infinity)
                    }.overlay {
                        DirectionColor.hairline.frame(width: DirectionStroke.hairline, height: Metrics.entryColumnHeight)
                    }
                }
            }
    }

    private func liveEntries(_ input: DirectionNoDeviceReadings) -> some View {
        DirectionDetailCard(height: Metrics.entriesHeight) {
            DirectionDetailHeading("from_your_entries", note: DirectionDetailFormat.text("last_days", locale: locale, input.week.count))
                .frame(minHeight: Metrics.entriesHeadingSlot, alignment: .top)
            DirectionDetailPair {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    Text("readiness_estimate", tableName: "Direction").directionText(.labelMedium)
                    DirectionMeasurementText(value: input.readiness?.formatted()).directionText(.headline)
                    if input.readinessWeek.contains(where: { $0 != nil }) {
                        DirectionTrend("readiness_estimate", dailySamples: input.readinessWeek, tint: DirectionColor.carbon, size: Metrics.healthTrend)
                            .accessibilityHidden(true)
                    }
                    if let confidence = input.confidence {
                        Text(String(confidence)).directionText(.small).foregroundStyle(DirectionColor.muted)
                    } else {
                        Text("no_night_data", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    Text("time_in_bed", tableName: "Direction").directionText(.labelMedium)
                    let value = input.night.map { DirectionDetailFormat.duration(minutes: $0.minutes, locale: locale) }
                    DirectionMeasurementText(value: value).directionText(.headline)
                    if input.week.contains(where: { $0 != nil }) {
                        DirectionBars("time_in_bed", fractions: input.week.map { CGFloat($0?.minutes ?? 0) / 960 },
                                      activeCount: input.week.count, value: value, tint: DirectionColor.sleep,
                                      size: Metrics.healthBars, barWidth: DirectionDetailMetrics.recoveryBarWidth, radius: Metrics.barRadius)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.bottom, DirectionSpacing.cardGap)
        }
    }

    private func metric(sleep: Bool, data: DirectionNoDeviceData) -> some View {
        let duration = DirectionDetailFormat.duration(minutes: data.asleep, locale: locale)
        let value = sleep ? duration : data.readiness.formatted()
        return VStack(alignment: .leading, spacing: 0) {
            Text(sleep ? "sleep" : "readiness_estimate", tableName: "Direction").directionText(.labelMedium)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: typeSize.isAccessibilitySize ? DirectionSurfaceMetrics.tileGap : 0) {
                    Text(String(value)).directionText(.headline).fixedSize()
                        .frame(minWidth: sleep ? Metrics.sleepValueWidth : Metrics.readinessValueWidth, alignment: .leading)
                        .padding(.top, DirectionOnboardingMetrics.smallGap)
                    chart(sleep: sleep, value: value, data: data)
                }.fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading) {
                    Text(String(value)).directionText(.headline)
                    chart(sleep: sleep, value: value, data: data)
                }
            }.frame(minHeight: Metrics.entryValueSlot, alignment: .topLeading)
            Text(sleep ? "entered_by_you" : "from_check_ins", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
        }
        .frame(maxWidth: .infinity, minHeight: Metrics.entryColumnHeight, alignment: .topLeading)
    }

    @ViewBuilder private func chart(sleep: Bool, value: String, data: DirectionNoDeviceData) -> some View {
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

    static func deviceRow(_ subtitle: String, locale: Locale = .current, action: @escaping () -> Void) -> some View {
        DirectionCard {
            DirectionSettingsRow("add_a_device", icon: .watch, subtitle: DirectionDetailFormat.text(subtitle, locale: locale), accessory: .chevron(action))
        }
    }
}

struct DirectionUnavailableMetrics: View {
    @Environment(\.locale) private var locale
    let health: Bool
    var showsTemperature = true
    private var rows: [(String, DirectionIcon?)] {
        guard health else { return [("sleep_score", nil), ("sleep_stages", nil), ("overnight_hrv", nil)] }
        let measurements: [(String, DirectionIcon?)] = [("hrv", .pulse), ("resting_heart_rate_2", .heart), ("spo2", .drop)]
        return showsTemperature ? measurements + [("skin_temperature", .thermo)] : measurements
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DirectionDetailState(DirectionDetailFormat.text("needs_a_device", locale: locale), tint: DirectionColor.inactive, style: .labelMedium)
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
