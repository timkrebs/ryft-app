#if DEBUG
import SwiftUI

/// Profile → Developer → Feature flags (Debug builds only): every flag, its value
/// and where that value comes from (compiled default, the platform, or a local
/// override), an override per flag, and a reload of `GET /v1/config`; the tracker catalog and its reload.
struct FeatureFlagsDebugView: View {
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens
    @State private var reloading = false
    @State private var reloadResult: String?
    @State private var reloadingCatalog = false
    @AppStorage(AppEnvironment.demoNoNightKey, store: .standard) private var demoWithoutWearable = false

    private var store: FlagStore? { env.flags as? FlagStore }

    private var displayedFlags: [FeatureFlag] {
        FeatureFlag.allCases.filter { store?.directionOnly != true || ($0 != .designDirection && $0 != .designRyft) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
                if store?.directionOnly != true { designRyftCard }
                Card {
                    VStack(alignment: .leading, spacing: 6) {
                        // Demo data on a morning without a night: the demo platform reads the key at the next launch.
                        Toggle(isOn: Binding(get: { demoWithoutWearable && env.isDemo }, set: { on in
                            demoWithoutWearable = on
                            Task { await screens.profile.setDemoMode(on) }
                        })) {
                            Text(verbatim: "Demo data: a morning without a night (relaunch)")
                        }
                        // By design (2026-12-18): demo data writes nothing to the account's store
                        // (`AppEnvironment.accountDocuments`, `ActivityStore`'s in-memory demo store).
                        Text(verbatim: "Demo data lives in memory: a relaunch forgets a skipped check-in and a night added "
                            + "with Add sleep. Signed in, both stay on this iPhone. The check-in offer needs recovery.checkin "
                            + "as a Local override (tap its switch twice, or launch with -RyftFlags recovery.checkin).")
                            .font(.ryft(.caption))
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                remote
                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(displayedFlags) { flag in
                            row(flag)
                            if flag != displayedFlags.last { Divider().overlay(Theme.separator) }
                        }
                    }
                }
                if store?.overrides.isEmpty == false {
                    PillButton(Text("Clear all overrides"), style: .secondary) { store?.clearOverrides() }
                }
                catalog
                whatsNew
            }
            .padding(Theme.Metrics.screenPadding)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Feature flags")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }

    private var remote: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                StatRow(title: "Fetched", value: store?.fetchedAt?.formatted(.relative(presentation: .named))
                        ?? String(localized: "Never"))
                StatRow(title: "Evaluated", value: store?.evaluatedAt?.formatted(date: .abbreviated, time: .shortened)
                        ?? Fmt.placeholder)
                StatRow(title: "Refreshes every", value: Fmt.duration(minutes: Int((store?.ttl ?? FlagStore.defaultTTL) / 60)))
                PillButton(Text("Reload from the platform"), style: .secondary, busy: reloading) {
                    reloading = true
                    let applied = await screens.featureFlags?.refresh(force: true) ?? false
                    reloading = false
                    reloadResult = applied ? String(localized: "Updated.") : String(localized: "Couldn't load; keeping the cached flags.")
                }
                .disabled(screens.featureFlags == nil)
                if let reloadResult {
                    Text(reloadResult)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    /// The tracker catalog (`devices.setup`): which copy shows, when ryftlab.de was asked, why it was refused.
    private var catalog: some View {
        let store = env.catalogStore
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: "Tracker catalog")
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                Text(verbatim: store.diagnosticLine)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(Theme.textSecondary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                PillButton(Text("Reload tracker catalog"), style: .secondary, busy: reloadingCatalog) {
                    reloadingCatalog = true
                    await store.refreshIfDue(force: true)
                    reloadingCatalog = false
                }
                .accessibilityIdentifier("dev.reloadCatalog")
            }
        }
    }

    /// Direction's What's new on Today: forget the seen build, as after an update. It opens on Today once Profile is
    /// closed, if this version has release notes.
    private var whatsNew: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: "What's new")
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                Text(verbatim: "Seen build: \(env.settings.directionWhatsNewSeenBuild ?? "none") · this build: \(AppInfo.build)")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(Theme.textSecondary)
                PillButton(Text(verbatim: "Show What's new again"), style: .secondary) {
                    env.settings.directionWhatsNewSeenBuild = nil
                }
                .accessibilityIdentifier("dev.whatsNew.reset")
            }
        }
    }

    private func row(_ flag: FeatureFlag) -> some View {
        let source = env.flags.source(of: flag)
        return VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: Binding(get: { env.flags.isOn(flag) }, set: { store?.setOverride(flag, $0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: flag.rawValue)
                        .font(.ryft(.body).monospaced())
                        .foregroundStyle(Theme.textPrimary)
                    Text(Self.sourceTitle(source))
                        .font(.ryft(.caption))
                        .foregroundStyle(source == .override ? Theme.warning : Theme.textTertiary)
                    if flag == .designRyft {
                        Text(verbatim: Self.designRyftStatus(switchOn: env.flags.isOn(flag), effective: env.flags.designRyftLatched))
                            .font(.ryft(.caption))
                            .foregroundStyle(Theme.textSecondary)
                    } else if flag == .designDirection {
                        Text(verbatim: Self.designRyftStatus(switchOn: env.flags.isOn(flag), effective: env.flags.designDirectionLatched))
                            .font(.ryft(.caption))
                            .foregroundStyle(Theme.textSecondary)
                            .accessibilityIdentifier("dev.designDirection.status")
                    }
                }
            }
            .disabled(store == nil)
            if source == .override {
                Button("Use the platform's value") { store?.setOverride(flag, nil) }
                    .ryftLink()
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The Ryft light design (ADR 0031): the switch below and what this launch latched, at the top of the list, with the
    /// way to the only screen PR 2 draws in it. Until the tab PRs, the flag alone changes little on the Nocturne screens.
    private var designRyftCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: "Ryft light design")
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                Text(verbatim: Self.designRyftStatus(switchOn: env.flags.isOn(.designRyft), effective: env.flags.designRyftLatched))
                    .font(.ryft(.body))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("dev.designRyft.status")
                NavigationLink(value: ProfileRoute.ryftLight) {
                    Text(verbatim: "Open the Ryft light preview")
                        .font(.ryft(.body))
                        .foregroundStyle(Theme.textPrimary)
                        .underline()
                        .frame(minHeight: Theme.Metrics.minHitTarget)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("dev.designRyft.preview")
            }
        }
    }

    /// "Override on · effective this launch: on", and how to apply a switch this launch hasn't latched.
    static func designRyftStatus(switchOn: Bool, effective: Bool) -> String {
        let status = "Switch \(switchOn ? "on" : "off") · effective this launch: \(effective ? "on" : "off")"
        guard switchOn != effective else { return status }
        return status + ". Quit RYFT completely and open it again to apply."
    }

    static func sourceTitle(_ source: FlagSource) -> String {
        switch source {
        case .compiled: return String(localized: "Compiled default")
        case .remote: return String(localized: "From the platform")
        case .override: return String(localized: "Local override")
        }
    }
}

#Preview("Feature flags · dark") {
    NavigationStack { FeatureFlagsDebugView() }
        .previewEnvironment(.preview(flags: [.todayRedesign: true]))
}

#Preview("Feature flags · AX3") {
    NavigationStack { FeatureFlagsDebugView() }
        .previewEnvironment(.preview(flags: [.todayRedesign: true]))
        .dynamicTypeSize(.accessibility3)
}
#endif
