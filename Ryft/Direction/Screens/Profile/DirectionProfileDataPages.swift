import SwiftUI

extension DirectionProfilePage {
    @ViewBuilder var devices: some View {
        DirectionCard {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    DirectionDetailState(DirectionDetailFormat.text("all_synced"), tint: DirectionColor.recovery, style: .headline,
                                         spacing: metrics.syncDotGap)
                        .frame(minHeight: metrics.syncTitleSlot, alignment: .topLeading)
                    Text(String(values.lastSync)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                .padding(.top, DirectionSpacing.controlPadding)
                .frame(minHeight: metrics.syncCardHeight, alignment: .topLeading)
                Spacer(minLength: metrics.textInset)
                Button {} label: {
                    Text("sync_now", tableName: "Direction").directionText(.labelStrong)
                        .padding(.horizontal, metrics.textInset)
                        .frame(minWidth: metrics.syncPill.width, minHeight: metrics.syncPill.height)
                        .background(DirectionColor.cloud, in: Capsule())
                        .frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
            .padding(.leading, metrics.summaryInset).padding(.trailing, DirectionSpacing.controlPadding)
        }
        group("sources") {
            iconRow("profile_garmin", icon: .watch, detail: "direct_sleep_hrv_workouts", tint: DirectionColor.recovery,
                    comingSoon: comingSoon.contains(.garmin))
                .directionProfileDivider(leading: iconDivider)
            iconRow("profile_apple_watch", icon: .watch, detail: "via_apple_health")
                .directionProfileDivider(leading: iconDivider)
            iconRow("add_a_device", icon: .plus)
        }.padding(.top, metrics.detailSectionGap)
        group("more") {
            DirectionSettingsRow("apple_health", value: "connected", stateDot: DirectionColor.recovery, accessory: .chevron { push(.appleHealth) })
                .accessibilityIdentifier("direction.devices.appleHealth")
                .directionProfileDivider()
            DirectionSettingsRow("advanced", accessory: .chevron { push(.advanced) })
                .accessibilityIdentifier("direction.devices.advanced")
        }.padding(.top, metrics.detailSectionGap)
    }

    var iconDivider: CGFloat { DirectionSpacing.cardPadding + DirectionSurfaceMetrics.settingsTile + DirectionSurfaceMetrics.tileGap }

    func iconRow(_ title: LocalizedStringKey, icon: DirectionIcon, detail: String.LocalizationValue? = nil,
                 formattedValue: String? = nil, tint: Color? = nil, comingSoon: Bool = false) -> some View {
        DirectionSettingsRow(title, icon: icon, subtitle: detail.map { DirectionDetailFormat.text($0) }, formattedValue: formattedValue,
                             tint: tint ?? DirectionColor.carbon, tile: tint?.opacity(DirectionSurfaceMetrics.factorTileOpacity) ?? DirectionColor.cloud,
                             accessory: .chevron {}, comingSoon: comingSoon)
    }

    private func sectionNote(_ title: LocalizedStringKey) -> some View {
        note(title)
            .padding(.bottom, metrics.detailSectionGap - metrics.textInset)
            .frame(minHeight: metrics.sectionNoteHeight, alignment: .topLeading)
    }

    @ViewBuilder var advanced: some View {
        group("profile_sync") {
            DirectionSettingsRow("last_sync", formattedValue: DirectionDetailFormat.text("today_time", DirectionDetailFormat.clock(minutes: values.syncTime)),
                                 accessory: .readout)
                .directionProfileDivider()
            DirectionSettingsRow("sync_details", accessory: .chevron {}).directionProfileDivider()
            DirectionSettingsRow("device_id", formattedValue: values.deviceID, accessory: .readout)
        }
        group("profile_scores") {
            DirectionSettingsRow("recalculate_scores", subtitle: DirectionDetailFormat.text("asks_the_platform_to_rescore_your_history"),
                                 accessory: .chevron {})
        }.padding(.top, metrics.detailSectionGap)
        sectionNote("use_this_after_changing_your_birth_year_or_m")
        group("debug_builds_only") {
            toggle("demo_data", \.demoData).directionProfileDivider()
            DirectionSettingsRow("profile_feature_flags", accessory: .chevron {}).directionProfileDivider()
            DirectionSettingsRow("catalogues", accessory: .chevron {})
        }
        note("this_group_is_not_part_of_release_builds")
    }

    @ViewBuilder var appleHealth: some View {
        group("ryft_reads") {
            ForEach(values.healthReads, id: \.key) { read in
                DirectionSettingsRow(.init(read.key), value: read.enabled ? "on" : "off",
                                     stateDot: read.enabled ? DirectionColor.recovery : DirectionColor.inactive, accessory: .readout)
                    .directionProfileDivider(after: read.key != values.healthReads.last?.key)
            }
        }
        group("ryft_writes") {
            toggle("strength_workouts", \.saveWorkouts)
        }.padding(.top, metrics.detailSectionGap)
        note("change_what_ryft_can_read_in_the_health_app_")
    }

    @ViewBuilder var privacy: some View {
        group("consent") {
            DirectionSettingsRow("health_data_processing", value: "granted", stateDot: DirectionColor.recovery, accessory: .chevron {})
                .directionProfileDivider()
            toggle("anonymous_usage_data", \.anonymousUsage)
        }
        sectionNote("withdrawing_consent_stops_all_syncing")
        group("your_data") {
            DirectionSettingsRow("export_my_data", subtitle: DirectionDetailFormat.text("a_copy_of_everything_ryft_stores"), accessory: .chevron {})
                .directionProfileDivider()
            DirectionSettingsRow("delete_account", subtitle: DirectionDetailFormat.text("permanent_asks_you_to_confirm"), accessory: .chevron {})
        }
    }
}

#if DEBUG
#Preview("Devices and sync") { DirectionProfilePage(.devices, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Advanced") { DirectionProfilePage(.advanced, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Apple Health") { DirectionProfilePage(.appleHealth, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Privacy and data") { DirectionProfilePage(.privacy, profile: DirectionProfileStore().input()).directionPresented() }
#endif
