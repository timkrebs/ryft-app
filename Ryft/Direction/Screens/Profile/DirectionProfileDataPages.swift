import SwiftUI

extension DirectionProfilePage {
    @ViewBuilder var devices: some View {
        DirectionCard {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    DirectionDetailState(DirectionDetailFormat.text("all_synced", locale: locale), tint: DirectionColor.recovery, style: .headline,
                                         spacing: metrics.syncDotGap)
                        .frame(minHeight: metrics.syncTitleSlot, alignment: .topLeading)
                    if let status = values.lastSync(locale: locale) { Text(String(status)).directionText(.caption).foregroundStyle(DirectionColor.muted) }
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
            if !comingSoon.contains(.garmin) {
                iconRow("profile_garmin", icon: .watch, detail: "direct_sleep_hrv_workouts", tint: DirectionColor.recovery)
                    .directionProfileDivider(leading: iconDivider)
            }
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

    private func syncCaption(_ data: DirectionDevicesData) -> String? {
        guard let date = profile.resources?.syncDate else { return values.lastSync(locale: locale) }
        let stamp = DirectionDetailFormat.syncStamp(date, now: syncHeader?.now() ?? .now, locale: locale, timeZone: timeZone)
        guard data.sources != nil else { return DirectionDetailFormat.text("last_sync_time", locale: locale, stamp) }
        return DirectionDetailFormat.text("last_sync_time_and_sources", locale: locale, stamp, values.sourceCount)
    }

    @ViewBuilder func liveDevices(_ data: DirectionDevicesData) -> some View {
        DirectionCard {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    let waiting = data.allSynced && garminWaiting
                    let headline = waiting ? DirectionUnwiredNotice.localized("garmin_sync_waiting", locale: locale) : data.syncHeadline
                    DirectionDetailState(headline, tint: data.allSynced && !waiting ? DirectionColor.recovery : nil, style: .headline,
                                         spacing: metrics.syncDotGap)
                        .frame(minHeight: metrics.syncTitleSlot, alignment: .topLeading)
                    DirectionMeasurementText(value: syncCaption(data)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                .padding(.top, DirectionSpacing.controlPadding)
                .frame(minHeight: metrics.syncCardHeight, alignment: .topLeading)
                .accessibilityElement(children: .combine)
                Spacer(minLength: metrics.textInset)
                Button {
                    Task { await data.sync() }
                } label: {
                    Text(data.syncing ? "live_syncing" : "sync_now", tableName: "Direction").directionText(.labelStrong)
                        .padding(.horizontal, metrics.textInset)
                        .frame(minWidth: metrics.syncPill.width, minHeight: metrics.syncPill.height)
                        .background(DirectionColor.cloud, in: Capsule())
                        .frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!data.canSync || data.syncing)
                .accessibilityIdentifier("direction.devices.syncNow")
            }
            .padding(.leading, metrics.summaryInset).padding(.trailing, DirectionSpacing.controlPadding)
        }
        if let message = data.syncError { Text(String(message)).directionText(.label).padding(metrics.textInset) }
        if let details = data.syncDetails { Text(String(details)).directionText(.caption).padding(metrics.textInset) }
        group("sources") {
            if let direct = data.directConnection {
                // Garmin's own account: its status, the one next step, and Refresh and Disconnect on demand. While Garmin is
                // only Coming soon the rows draw nothing (D13); the clip keeps their rule from showing on its own.
                direct(comingSoon.contains(.garmin)).directionProfileDivider(leading: iconDivider).clipped()
                    .onPreferenceChange(DirectionGarminWaitingKey.self) { garminWaiting = $0 }
            } else if !comingSoon.contains(.garmin), data.addDevice != nil, data.sources?.contains(where: { $0.name == "Garmin" }) != true {
                iconRow("profile_garmin", icon: .watch, detail: "direct_sleep_hrv_workouts", tint: DirectionColor.recovery,
                        accessory: .chevron { showsTrackerPicker = true })
                    .directionProfileDivider(leading: iconDivider)
            }
            if let sources = data.sources {
                ForEach(sources.indices, id: \.self) { index in
                    sourceRow(sources[index]).directionProfileDivider(leading: iconDivider)
                }
            }
            if let status = data.sourceStatus {
                Text(String(status)).directionText(.caption).padding(metrics.textInset)
            }
            iconRow("add_a_device", icon: .plus, accessory: .chevron { showsTrackerPicker = true })
                .disabled(data.addDevice == nil)
                .accessibilityIdentifier("direction.devices.add")
        }
        .padding(.top, metrics.detailSectionGap)
        .sheet(isPresented: $showsTrackerPicker) {
            if profile.live?.isCurrentAccount() != false {
                data.addDevice?().directionPresented()
            }
        }
        group("more") {
            let health = profile.resources
            let connected = health?.appleHealthConnected == true
            DirectionSettingsRow("apple_health", value: connected ? "connected" : nil,
                                 formattedValue: connected ? nil : (health?.appleHealthStatus ?? "—"),
                                 accessory: .chevron { push(.appleHealth) })
                .accessibilityIdentifier("direction.devices.appleHealth")
                .directionProfileDivider()
            DirectionSettingsRow("advanced", accessory: .chevron { push(.advanced) })
                .accessibilityIdentifier("direction.devices.advanced")
        }
        .padding(.top, metrics.detailSectionGap)
        KnowledgeSection(context: .devices)
    }

    private func sourceRow(_ source: DirectionDeviceSource) -> some View {
        let seen = DirectionDetailFormat.sourceStamp(source.lastSeen, locale: locale)
        let samples: String = switch source.samples {
        case let count?: String(format: DirectionUnwiredNotice.localized("live_week_samples", locale: locale), locale: locale, count)
        case nil: DirectionUnwiredNotice.localized("live_samples_unavailable", locale: locale)
        }
        let lastSeen = String(format: DirectionUnwiredNotice.localized("live_source_last_seen", locale: locale), locale: locale, seen)
        let subtitle = [source.origin, lastSeen, samples].joined(separator: "\n")
        return DirectionSettingsRow(text: Text(String(source.name)), icon: source.icon, subtitle: subtitle, accessory: .readout)
            .padding(.bottom, DirectionSurfaceMetrics.tileGap)
    }

    @ViewBuilder func liveAppleHealth(_ data: DirectionDevicesData) -> some View {
        if let connect = data.connectHealth {
            group {
                Text("live_health_deferred_detail", tableName: "Direction")
                    .directionText(.bodyM)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(metrics.textInset)
                if healthConnectionFailed {
                    note("live_health_retry").accessibilityIdentifier("direction.appleHealth.retry")
                }
                DirectionPrimaryButton("live_health_reconnect") {
                    guard !connectingHealth else { return }
                    healthConnectionFailed = false
                    connectingHealth = true
                    Task {
                        let connected = await connect()
                        healthConnectionFailed = !connected
                        connectingHealth = false
                    }
                }
                .disabled(connectingHealth)
                .accessibilityIdentifier("direction.appleHealth.connect")
                .padding([.horizontal, .bottom], metrics.textInset)
            }
            .padding(.bottom, metrics.detailSectionGap)
        }
        group("ryft_reads") {
            ForEach(data.streams.indices, id: \.self) { index in
                let stream = data.streams[index]
                let status: LocalizedStringKey = switch stream.arriving {
                case true?: "live_data_arriving"
                case false?: "live_nothing_yet"
                case nil: data.healthPaused ? "live_health_paused" : "live_not_available"
                }
                DirectionSettingsRow(stream.title, value: status, accessory: .readout)
                    .directionProfileDivider(after: profile.resources != nil || index < data.streams.count - 1)
            }
            if profile.resources != nil {
                DirectionSettingsRow("nutrition", value: "off", accessory: .readout)
            }
        }
        if let resources = profile.resources {
            group("ryft_writes") {
                DirectionSettingsRow("strength_workouts", accessory: .toggle(resources.saveWorkouts))
                    .accessibilityIdentifier("direction.appleHealth.strengthWorkouts")
                    .disabled(resources.workoutToggleDisabled)
                if let hint = resources.workoutWriteHint {
                    Text(String(hint))
                        .directionText(.caption)
                        .foregroundStyle(DirectionColor.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(metrics.textInset)
                        .accessibilityIdentifier("direction.appleHealth.writeAccessHint")
                }
            }.padding(.top, metrics.detailSectionGap)
        }
        note("change_what_ryft_can_read_in_the_health_app_")
    }

    var iconDivider: CGFloat { DirectionSpacing.cardPadding + DirectionSurfaceMetrics.settingsTile + DirectionSurfaceMetrics.tileGap }

    func iconRow(_ title: LocalizedStringKey, icon: DirectionIcon, detail: String? = nil,
                 formattedValue: String? = nil, tint: Color? = nil,
                 accessory: DirectionSettingsRow.DirectionAccessory = .readout) -> some View {
        DirectionSettingsRow(title, icon: icon, subtitle: detail.map { DirectionDetailFormat.text($0, locale: locale) }, formattedValue: formattedValue,
                             tint: tint ?? DirectionColor.carbon, tile: tint?.opacity(DirectionSurfaceMetrics.factorTileOpacity) ?? DirectionColor.cloud,
                             accessory: accessory)
    }

    private func sectionNote(_ title: LocalizedStringKey) -> some View {
        note(title)
            .padding(.bottom, metrics.detailSectionGap - metrics.textInset)
            .frame(minHeight: metrics.sectionNoteHeight, alignment: .topLeading)
    }

    @ViewBuilder var advanced: some View {
        let resources = profile.resources
        group("profile_sync") {
            let time = values.syncTime.map { DirectionDetailFormat.clock(minutes: $0) }
            let lastSync = if let resources, !resources.syncIsToday, let date = resources.syncDate, let time {
                DirectionDetailFormat.text("profile_sync_date_and_time", locale: locale, date.formatted(.dateTime.month(.abbreviated).day().locale(locale)), time)
            } else {
                time.map { DirectionDetailFormat.text("today_time", locale: locale, $0) }
            }
            DirectionSettingsRow("last_sync", formattedValue: lastSync ?? "—", accessory: .readout)
                .accessibilityIdentifier("direction.profile.lastSync")
                .directionProfileDivider()
            DirectionSettingsRow("sync_details", accessory: resourceAccessory(.syncDetails))
                .accessibilityIdentifier("direction.profile.syncDetails")
                .directionProfileDivider()
            DirectionSettingsRow("device_id", formattedValue: resources?.deviceID ?? values.prototype?.deviceID ?? "—", accessory: .readout)
                .accessibilityIdentifier("direction.profile.deviceID")
        }
        group("profile_scores") {
            DirectionSettingsRow("recalculate_scores", subtitle: DirectionDetailFormat.text("asks_the_platform_to_rescore_your_history", locale: locale),
                                 accessory: .chevron { recalculateScores(resources) })
                .accessibilityIdentifier("direction.profile.rescore")
                .disabled(isRescoring || resources?.canRescore == false)
        }.padding(.top, metrics.detailSectionGap)
        sectionNote("use_this_after_changing_your_birth_year_or_m")
        if let resources, let status = resources.rescoreStatus {
            if resources.rescoreFailed {
                profileError(status, details: resources.rescoreErrorDetails)
            } else {
                Text(String(status)).directionText(.caption).padding(metrics.textInset)
            }
        }
        #if DEBUG
        group("debug_builds_only") {
            if let ritualSwitch {
                DirectionSettingsRow("rit_menu", subtitle: DirectionDetailFormat.text("rit_local", locale: locale),
                                     accessory: .toggle(ritualSwitch))
                    .accessibilityIdentifier("direction.profile.rituals")
                    .directionProfileDivider()
            }
            if resources == nil {
                toggle("demo_data", \.demoData).directionProfileDivider()
            } else {
                DirectionSettingsRow("demo_data", value: settings.demoData ? "on" : "off", accessory: .readout)
                    .directionProfileDivider()
            }
            DirectionSettingsRow("profile_feature_flags", accessory: .chevron(profile.live?.developerFlags ?? {}))
                .accessibilityIdentifier("direction.profile.developerFlags")
                .directionProfileDivider()
            DirectionSettingsRow("catalogues", accessory: .chevron(resources?.refreshCatalogues ?? {}))
                .accessibilityIdentifier("direction.profile.catalogues")
        }
        note("this_group_is_not_part_of_release_builds")
        #endif
    }

    private func recalculateScores(_ resources: DirectionProfileResources?) {
        guard let resources, resources.canRescore, !isRescoring else { return }
        isRescoring = true
        Task {
            defer { isRescoring = false }
            await resources.rescore()
        }
    }

    @ViewBuilder var appleHealth: some View {
        let reads = values.prototype?.healthReads ?? []
        group("ryft_reads") {
            ForEach(reads, id: \.key) { read in
                DirectionSettingsRow(.init(read.key), value: read.enabled ? "live_data_arriving" : "live_nothing_yet",
                                     stateDot: read.enabled ? DirectionColor.recovery : DirectionColor.inactive, accessory: .readout)
                    .directionProfileDivider(after: read.key != reads.last?.key)
            }
        }
        group("ryft_writes") {
            toggle("strength_workouts", \.saveWorkouts)
        }.padding(.top, metrics.detailSectionGap)
        note("change_what_ryft_can_read_in_the_health_app_")
    }

    @ViewBuilder var privacy: some View {
        group("consent") {
            DirectionSettingsRow("health_data_processing", value: "granted", stateDot: DirectionColor.recovery, accessory: .readout)
                .directionProfileDivider()
            toggle("anonymous_usage_data", \.anonymousUsage)
        }
        sectionNote("withdrawing_consent_stops_all_syncing")
        group("your_data") {
            DirectionSettingsRow("export_my_data", subtitle: DirectionDetailFormat.text("a_copy_of_everything_ryft_stores", locale: locale), accessory: .readout)
                .directionProfileDivider()
            DirectionSettingsRow("delete_account", subtitle: DirectionDetailFormat.text("permanent_asks_you_to_confirm", locale: locale), accessory: .readout)
        }
    }
}

#if DEBUG
#Preview("Devices and sync") { DirectionProfilePage(.devices, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Advanced") { DirectionProfilePage(.advanced, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Apple Health") { DirectionProfilePage(.appleHealth, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Privacy and data") { DirectionProfilePage(.privacy, profile: DirectionProfileStore().input()).directionPresented() }
#endif
