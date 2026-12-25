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

    func user() -> User? { active ? state.user : nil }
    var lastSyncAt: Date? { user() == nil ? nil : state.syncStatus?.lastSyncAt }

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
        let kinds = user.map { user in Set(user.sources.filter { $0.origin == .healthkit }.flatMap(\.kinds)) }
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
        case .stale: "last_sync"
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
            }, addDevice: addDevice, directConnection: direct, openHealth: openHealth)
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
            if source.origin == .direct, let count = source.samples7D?["hrv_rmssd"], count > 0 {
                let key = DirectionUnwiredNotice.localized("direct_hrv_week", locale: locale)
                subtitle += "\n" + String(format: key, locale: locale, count)
            }
            return DirectionDeviceSource(name: catalog.displayName(ref), origin: subtitle,
                                         lastSeen: source.lastSeen,
                                         samples: source.samples7D.map { $0.values.reduce(0, +) }, icon: Self.icon(for: source))
        }
    }

    static func icon(for source: UserSource) -> DirectionIcon {
        let name = source.name.lowercased()
        if source.origin != .direct, name.contains("iphone") { return .phone }
        return .watch
    }
}
