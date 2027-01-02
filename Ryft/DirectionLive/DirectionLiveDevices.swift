import SwiftUI

@MainActor
struct DirectionLiveDevices {
    let state: AppState
    let model: ProfileViewModel
    let locale: Locale

    var active: Bool {
        let env = state.env
        return env.reads.ownsRecord && (env.isDemo || (env.auth.isSignedIn && !env.auth.isLeaving && !env.auth.isDeletingAccount))
    }

    // A prior source on the account and a past system request are both independent
    // of the current choice on this iPhone.
    var healthPaused: Bool {
        let env = state.env
        return active && !env.isDemo && env.health.isAvailable && !HealthBootstrap.isEligible(in: env)
    }

    var healthStatus: String? {
        guard active, !state.env.isDemo else { return nil }
        return healthPaused ? DirectionUnwiredNotice.localized("live_health_paused", locale: locale) : model.devices.healthStatusText
    }

    func user() -> User? { active ? state.user : nil }
    // Use Today's Apple Health clock. A completed pass can be newer than the last upload.
    // A direct Garmin receipt is a separate clock.
    var lastSyncAt: Date? { user() == nil ? nil : state.appleHealthLastSync }

    /// `directGate`: what a new direct connection waits for (consent, the invite). Without it the page offers none.
    func input(openHealth: @escaping () -> Void, syncLine: DirectionSyncLine? = nil,
               directGate: (() -> UploadGate?)? = nil) -> DirectionDevicesData {
        let env = state.env
        let owner = AccountBinding(env)
        let user = user()
        let status = active ? model.devices.sourcesFreshness : .loading
        let note: String? = switch status {
        case .fresh: nil
        case .loading: DirectionUnwiredNotice.localized("live_loading", locale: locale)
        case .notLoaded: DirectionUnwiredNotice.localized("live_sources_unloaded", locale: locale)
        case .stale(let date): model.devices.lastLoadedText(date)
        }
        let kinds = healthPaused ? nil : user.map { user in Set(user.sources.filter { $0.origin == .healthkit }.flatMap(\.kinds)) }
        let healthStreams: [(SourceKind, LocalizedStringKey)] = [
            (.sleep, "sleep"), (.hr, "heart_rate"), (.hrv, "heart_rate_variability"), (.workout, "live_workouts"), (.steps, "steps"),
        ]
        let streams = healthStreams.map { kind, title in
            DirectionHealthStream(title: title, arriving: kinds?.contains(kind))
        }
        let syncError: String?
        let syncDetails: String?
        switch active ? model.syncNotice : nil {
        case .failed(let message, let details): (syncError, syncDetails) = (message, details)
        case .retrying(let message): (syncError, syncDetails) = (message, nil)
        case nil: (syncError, syncDetails) = (nil, nil)
        }
        let sourcesStatus = active && !env.isDemo ? state.syncStatus?.sources : nil
        let garmin = sourcesStatus?.first { $0.source == "garmin" }
        let headline: String = switch DirectionLiveSyncLine.includingGarmin(syncLine, sources: sourcesStatus) {
        case .garmin(let notice, _): notice.rawValue
        case .synced: garmin == nil ? "all_synced" : "garmin_sync_received"
        case .upToDate: "sync_up_to_date"
        case .scoresPending: "sync_banner_scores_late"
        case .stale(nil): "sync_banner_not_synced"
        case .stale: "profile_sync"
        case .offline: "live_offline"
        case .error: "live_sync_error"
        case .updating: "sync_updating"
        case .catchingUp: "data_catching_up"
        case nil:
            if active, !env.connectivity.isOnline {
                "live_offline"
            } else if syncError != nil {
                "live_sync_error"
            } else if active, model.isSyncing {
                "sync_updating"
            } else if env.settings.healthIntroDeclined, let garmin {
                // In a direct-only setup the Apple Health indicator can be intentionally absent.
                // Receipt does not imply scoring and must not set the Apple Health upload clock.
                switch garmin.status {
                case .ok: garmin.lastSyncAt == nil ? "garmin_sync_waiting" : "garmin_sync_received"
                case .pending: "garmin_sync_processing"
                case .error: garmin.reason == "needs_reauth" ? "garmin_sync_reconnect" : "garmin_sync_problem"
                }
            } else {
                "last_sync"
            }
        }
        let addDevice: (() -> AnyView)? = active ? {
            AnyView(TrackerPickerSheet(model: model.devices, isCurrentAccount: { owner.isCurrent(in: env) }).presentedRoot())
        } : nil
        // Garmin's own account, for the account that owns this render only.
        var direct: ((Bool) -> AnyView)?
        if active, !env.isDemo, let directGate {
            direct = { comingSoon in
                AnyView(DirectionLiveDirectConnection(comingSoon: comingSoon, isCurrent: {
                    owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
                }, shareGate: directGate, syncSource: garmin))
            }
        }
        return DirectionDevicesData(
            sources: user.map { sources($0.sources) }, streams: streams, sourceStatus: note,
            lastSync: lastSyncAt.map { SyncDetailsModel.lastSyncWords($0, now: env.clock.now()) },
            syncHeadline: DirectionUnwiredNotice.localized(headline, locale: locale), allSynced: headline == "all_synced",
            syncing: active && model.isSyncing,
            canSync: active && model.canSync, syncError: syncError, syncDetails: syncDetails, sync: {
                guard owner.isCurrent(in: env), env.reads.ownsRecord, !env.auth.isLeaving, !env.auth.isDeletingAccount, model.canSync else { return }
                await model.syncNowFromProfile()
            }, addDevice: addDevice, directConnection: direct, openHealth: openHealth, healthPaused: healthPaused,
            connectHealth: connection(owner: owner, gate: directGate))
    }

    private func connection(owner: AccountBinding, gate: (() -> UploadGate?)?) -> (() async -> Bool)? {
        guard let gate else { return nil }
        let allowed = {
            owner.isCurrent(in: state.env) && healthPaused && user() != nil && gate() == nil
        }
        guard allowed() else { return nil }
        return {
            guard allowed() else { return false }
            let env = state.env
            await HealthBootstrap.requestAccess(in: env, using: env.health, allowed: allowed)
            guard owner.isCurrent(in: env), active, HealthBootstrap.isEligible(in: env) else { return false }
            await model.devices.refreshHealthStatus()
            return owner.isCurrent(in: env) && active && HealthBootstrap.isEligible(in: env)
        }
    }

    private func sources(_ reads: [UserSource]) -> [DirectionDeviceSource] {
        let catalog = model.devices.catalog
        return reads.sorted { $0.lastSeen > $1.lastSeen }.map { source in
            let origin: String = switch source.origin {
            case .healthkit: "via_apple_health"
            case .direct: "live_direct_source"
            case nil: "live_source_unknown"
            }
            let ref = SourceRef(name: source.name, bundleID: source.bundleId, deviceModel: nil)
            var subtitle = DirectionUnwiredNotice.localized(origin, locale: locale)
            if source.origin == .direct { subtitle += directReadings(source) }
            return DirectionDeviceSource(name: catalog.displayName(ref), origin: subtitle,
                                         lastSeen: source.lastSeen,
                                         samples: source.samples7D.flatMap { Self.totalSamples($0) },
                                         icon: Self.icon(for: source))
        }
    }

    private func directReadings(_ source: UserSource) -> String {
        func text(_ key: String) -> String { DirectionUnwiredNotice.localized(key, locale: locale) }
        guard let counts = source.samples7D else {
            // Kinds describe the source, without a seven-day count or any particular night's provenance.
            let labels = source.kinds.compactMap { DirectionLiveWearDirect.reading($0.rawValue) }.map { text($0.rawValue) }
            return labels.isEmpty ? "" : "\n" + labels.formatted(.list(type: .and).locale(locale))
        }
        let fields = [("hrv_rmssd", "RMSSD"), ("hrv_sdnn", "SDNN"),
                      ("respiratory_rate", text("intro_respiratory")), ("spo2", text("spo2"))]
        return fields.compactMap { type, label -> String? in
            guard let count = counts[type], count > 0 else { return nil }
            if count == 1 { return "\n" + String(format: text("direct_metric_week_one"), locale: locale, label) }
            return "\n" + String(format: text("direct_metric_week"), locale: locale, label, Int64(count))
        }.joined()
    }

    // samples_7d has open keys. Future types are ignored, and malformed totals stay unavailable.
    private static func totalSamples(_ counts: [String: Int]) -> Int? {
        var total = 0
        for (type, count) in counts where SampleType(rawValue: type) != nil ||
            ["hrv_rmssd", "basal_energy", "heart_rate_recovery"].contains(type) {
            guard count >= 0, count <= Int.max - total else { return nil }
            total += count
        }
        return total
    }

    static func icon(for source: UserSource) -> DirectionIcon {
        let name = source.name.lowercased()
        if source.origin != .direct, name.contains("iphone") { return .phone }
        return .watch
    }
}
