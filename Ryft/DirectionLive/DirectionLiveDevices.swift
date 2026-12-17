import SwiftUI

@MainActor
struct DirectionLiveDevices {
    let state: AppState
    let model: ProfileViewModel
    let locale: Locale

    func input(openHealth: @escaping () -> Void) -> DirectionDevicesData {
        let env = state.env
        let owner = AccountBinding(env)
        let active = env.reads.ownsRecord && (env.isDemo || (env.auth.isSignedIn && !env.auth.isLeaving && !env.auth.isDeletingAccount))
        let user = active ? state.user : nil
        let status = active ? model.devices.sourcesFreshness : .loading
        let note: String? = switch status {
        case .fresh: nil
        case .loading: DirectionUnwiredNotice.localized("live_loading", locale: locale)
        case .notLoaded: DirectionUnwiredNotice.localized("live_sources_unloaded", locale: locale)
        case .stale(let date): model.devices.lastLoadedText(date)
        }
        let kinds = user.map { user in Set(user.sources.filter { $0.origin == .healthkit }.flatMap(\.kinds)) }
        let healthStreams: [SourceKind] = [.sleep, .hr, .hrv, .workout, .steps, .resp, .spo2, .energy]
        let streams = healthStreams.map { kind in
            DirectionHealthStream(title: streamTitle(kind), arriving: kinds?.contains(kind))
        }
        let syncError: String?
        let syncDetails: String?
        switch active ? model.syncNotice : nil {
        case .failed(let message, let details): (syncError, syncDetails) = (message, details)
        case .retrying(let message): (syncError, syncDetails) = (message, nil)
        case nil: (syncError, syncDetails) = (nil, nil)
        }
        return DirectionDevicesData(
            sources: user.map { sources($0.sources) }, streams: streams, sourceStatus: note,
            lastSync: active ? model.lastSyncText : nil, syncing: active && model.isSyncing,
            canSync: active && model.canSync, syncError: syncError, syncDetails: syncDetails, sync: {
                guard owner.isCurrent(in: env), env.reads.ownsRecord, !env.auth.isLeaving, !env.auth.isDeletingAccount, model.canSync else { return }
                await model.syncNowFromProfile()
            }, openHealth: openHealth)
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
            return DirectionDeviceSource(name: catalog.displayName(ref), origin: DirectionUnwiredNotice.localized(origin, locale: locale),
                                         lastSeen: source.lastSeen,
                                         samples: source.samples7D.map { $0.values.reduce(0, +) }, icon: Self.icon(for: source))
        }
    }

    static func icon(for source: UserSource) -> DirectionIcon {
        let name = source.name.lowercased()
        if source.origin != .direct, name.contains("iphone") { return .phone }
        return .watch
    }

    private func streamTitle(_ kind: SourceKind) -> LocalizedStringKey {
        switch kind {
        case .energy: "active_energy"
        case .hr: "heart_rate"
        case .hrv: "heart_rate_variability"
        case .resp: "resp_rate"
        case .sleep: "sleep"
        case .spo2: "spo2"
        case .steps: "steps"
        case .workout: "live_workouts"
        }
    }
}
