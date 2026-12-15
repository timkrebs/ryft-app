import SwiftUI

/// "What do you wear?" (ui.md §2): the first run's step after About you, before Apple Health. Continue saves the
/// choice for this account; Skip saves nothing and doesn't ask again. Profile → Devices & sync changes it later.
struct TrackerPickerView: View {
    let model: OnboardingCoordinator
    let progress: FirstRunProgress?
    let back: (() -> Void)?
    @Environment(\.appEnvironment) private var env
    private let picked: [String]?

    init(model: OnboardingCoordinator, picked: [String]? = nil, progress: FirstRunProgress? = nil, back: (() -> Void)? = nil) {
        self.model = model
        self.picked = picked
        self.progress = progress
        self.back = back
    }

    var body: some View {
        TrackerWearFlow(model: model, picked: picked, picker: picker) { connection in
            TrackerDirectConnectionStep(connections: connection.model, providers: connection.providers, account: connection.account,
                                        api: connection.api, browser: connection.browser, showsLockup: model.isFirstRun,
                                        progress: progress, back: connection.back, finish: connection.finish)
        }
    }

    private func picker(picked: Binding<[String]>, proceed: @escaping () -> Void) -> some View {
        OnboardingScreen(title: Text("What do you wear?"),
                         lead: Text("Pick your watch, tracker or ring to see the available ways to sync."),
                         showsLockup: model.isFirstRun, progress: progress, back: back) {
            TrackerPickerGrid(catalog: env.trackerCatalog, picked: picked)
            Text("You can manage your trackers and connected accounts in Profile → Devices & sync.")
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, OnboardingSpec.actionGap)
        }
        .pinnedBar {
            PillButton(Text("Continue"), action: proceed)
                .disabled(picked.wrappedValue.isEmpty)
                .accessibilityIdentifier("wear.continue")
            LaterButton(title: "Skip") { model.later(.wear) }
                .accessibilityIdentifier("wear.skip")
        }
    }
}

/// Account-scoped provider discovery and selection, shared by both tracker pickers.
struct TrackerWearFlow<Picker: View, Direct: View>: View {
    let model: OnboardingCoordinator
    private let slides: Bool
    let picker: (Binding<[String]>, @escaping () -> Void) -> Picker
    let direct: (TrackerWearConnection) -> Direct
    @State private var fixtureSelection: [String]?
    @State private var connections = DirectConnectionsModel()
    @State private var showsDirectConnection = false
    @Environment(\.appEnvironment) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if DEBUG && targetEnvironment(simulator)
    @State private var fixture = OnboardingConnectionsSimulatorFixture.requested()
    #endif

    /// Previews and debug screens can supply their own selection.
    init(model: OnboardingCoordinator, picked: [String]? = nil, slides: Bool = false,
         @ViewBuilder picker: @escaping (Binding<[String]>, @escaping () -> Void) -> Picker,
         @ViewBuilder direct: @escaping (TrackerWearConnection) -> Direct) {
        self.model = model
        self.slides = slides
        self.picker = picker
        self.direct = direct
        _fixtureSelection = State(initialValue: picked)
    }

    private var picked: [String] {
        get { fixtureSelection ?? model.wearSelection }
        nonmutating set {
            if fixtureSelection != nil { fixtureSelection = newValue } else { model.wearSelection = newValue }
        }
    }

    var body: some View {
        let owner = AccountBinding(env)
        Group {
            if showsDirectConnection, let api = directAPI, let account = directAccount {
                direct(TrackerWearConnection(model: connections, providers: directProviders, account: account,
                                             api: api, browser: browser, back: { showsDirectConnection = false },
                                             finish: {
                                                 showsDirectConnection = false
                                                 if owner.isCurrent(in: env) { model.answerWear(picked) }
                                             }))
                    .id(account)
                    .transition(slides && !reduceMotion ? .move(edge: .trailing) : .identity)
            } else {
                picker(Binding(get: { picked }, set: { if owner.isCurrent(in: env) { picked = $0 } })) {
                    guard owner.isCurrent(in: env) else { return }
                    if connections.offersStep(for: directProviders, account: directAccount) {
                        showsDirectConnection = true
                    } else {
                        model.answerWear(picked)
                    }
                }
                .task { await env.catalogStore.refreshIfDue() }
                .transition(slides && !reduceMotion ? .move(edge: .leading) : .identity)
            }
        }
        .animation(Theme.Motion.respecting(reduceMotion || !slides, Theme.Motion.quick), value: showsDirectConnection)
        .task(id: directAccount) {
            connections.setAccount(directAccount)
            if directAccount != nil, let api = directAPI { await connections.refresh(api) }
        }
        .onChange(of: directAccount) { _, _ in
            showsDirectConnection = false
        }
    }

    private var directProviders: [String] { picked.filter { $0 == "garmin" || $0 == "suunto" } }

    private var directAccount: String? {
        #if DEBUG && targetEnvironment(simulator)
        if fixture != nil { return "onboarding-connections-fixture" }
        #endif
        return env.isDemo ? nil : env.auth.accountID
    }

    private var directAPI: (any DirectConnectionsAPI)? {
        #if DEBUG && targetEnvironment(simulator)
        if let fixture { return fixture }
        #endif
        return env.api as? any DirectConnectionsAPI
    }

    private func browser() -> any DirectConnectionBrowser {
        #if DEBUG && targetEnvironment(simulator)
        if let fixture { return fixture }
        #endif
        return DirectConnectionWebSession()
    }

}

struct TrackerWearConnection {
    let model: DirectConnectionsModel
    let providers: [String]
    let account: String
    let api: any DirectConnectionsAPI
    let browser: () -> any DirectConnectionBrowser
    let back: () -> Void
    let finish: () -> Void
}

enum TrackerSetupLead {
    static func choose(syncRuns: Bool) -> LocalizedStringResource {
        if syncRuns {
            return "Your first sync is already running. These steps make sure your tracker's data reaches Apple Health."
        }
        return "These steps make sure your tracker's data reaches Apple Health, so RYFT has something to read."
    }
}

/// The chosen trackers' setup cards, with a sync check in the open card. Done and "Show me again later" both lead to Today.
struct TrackerSetupStepView: View {
    let model: OnboardingCoordinator
    let progress: FirstRunProgress?
    let back: (() -> Void)?
    /// The open card in a list of several.
    @State private var open: String?
    /// Check sync was tapped: its model, made once on the tap; the result opens below the cards.
    @State private var check: TrackerCheckModel?
    @State private var healthWasAsked: Bool?
    private let previewSyncRuns: Bool?
    /// Open from the start (previews, and a `-RyftSyncCheck` run's screenshots).
    private let checkOpen: Bool
    @Environment(\.appEnvironment) private var env

    init(model: OnboardingCoordinator, checkOpen: Bool = SyncCheckScenario.requested != nil,
         progress: FirstRunProgress? = nil, back: (() -> Void)? = nil, previewSyncRuns: Bool? = nil) {
        self.previewSyncRuns = previewSyncRuns
        self.model = model
        self.progress = progress
        self.back = back
        self.checkOpen = checkOpen
    }

    private var syncRuns: Bool? {
        if let previewSyncRuns { return previewSyncRuns }
        if !model.canStartFirstSync { return false }
        return healthWasAsked
    }

    var body: some View {
        let trackers = model.setupTrackers
        OnboardingScreen(title: trackers.count > 1 ? Text("Set up your trackers") : Text("Set up your tracker"),
                         lead: syncRuns.map { Text(TrackerSetupLead.choose(syncRuns: $0)) },
                         showsLockup: true, progress: progress, leadIdentifier: "trackerSetup.lead", back: back) {
            VStack(spacing: OnboardingSpec.actionGap) {
                ForEach(trackers) { tracker in
                    if trackers.count == 1 {
                        TrackerSetupCard(tracker: tracker, checkSync: check == nil ? openCheck : nil)
                    } else {
                        // `open` nil: the first card; "": none.
                        TrackerSetupCard(tracker: tracker,
                                         expanded: Binding(get: { (open ?? trackers.first?.id) == tracker.id },
                                                           set: { open = $0 ? tracker.id : "" }),
                                         later: {
                                             // Put off: this card closes, the next one still to set up opens.
                                             model.devices.markLater(tracker.id)
                                             open = trackers.first { $0.id != tracker.id && !model.devices.isLater($0.id) }?.id ?? ""
                                         }, checkSync: check == nil ? openCheck : nil)
                    }
                }
            }
            if let check {
                TrackerCheckView(model: check, embedded: true)
                    .padding(.top, OnboardingSpec.actionGap)
            }
        }
        .pinnedBar {
            PillButton(Text("Done"), systemImage: PillButton.Icon.confirm) { model.finishTrackerSetup(later: false) }
                .accessibilityIdentifier("trackerSetup.done")
            LaterButton(title: "Show me again later") { model.finishTrackerSetup(later: true) }
                .accessibilityIdentifier("trackerSetup.later")
        }
        .task(id: model.canStartFirstSync) {
            guard model.canStartFirstSync, previewSyncRuns == nil else {
                healthWasAsked = nil
                return
            }
            let access = await env.health.accessStatus()
            if !Task.isCancelled { healthWasAsked = access == .asked }
        }
        .onAppear { if checkOpen { openCheck() } }
    }

    /// The check on the chosen trackers, made once.
    private func openCheck() {
        guard check == nil else { return }
        check = model.setupCheck()
    }
}

/// "What do you wear?" or the setup screen after Apple Health, on the bundled catalog. Dark only (NOCTURNE_STYLE §1).
@MainActor
private func trackerStepPreview(setup: Bool = false, picked: [String] = [], size: DynamicTypeSize = .large,
                                checkOpen: Bool = false, syncRuns: Bool = false,
                                healthDeclined: Bool = false) -> some View {
    // "Not now" on Apple Health is an install's record outside demo data: its own defaults, so nothing else sees it.
    let state = healthDeclined
        ? AppState.preview(defaults: UserDefaults(suiteName: "preview.trackerSetup.healthDeclined"), demo: false)
        : AppState.preview()
    if healthDeclined { state.env.settings.healthIntroDeclined = true }
    let model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
    model.devices.stage(picked)
    return Group {
        if setup {
            TrackerSetupStepView(model: model, checkOpen: checkOpen, progress: FirstRunProgress(step: 8, count: 8),
                                 back: {}, previewSyncRuns: syncRuns)
        } else {
            TrackerPickerView(model: model, picked: picked, progress: FirstRunProgress(step: 4, count: 7), back: {})
        }
    }
    .previewEnvironment(state)
    .dynamicTypeSize(size)
}

#Preview("Tracker picker · empty") { trackerStepPreview() }
#Preview("Tracker picker · Garmin and Oura") { trackerStepPreview(picked: ["garmin", "oura"]) }
#Preview("Tracker picker · just my iPhone") { trackerStepPreview(picked: ["iphone"]) }
#Preview("Tracker picker · AX3") { trackerStepPreview(picked: ["garmin"], size: .accessibility3) }
#Preview("Tracker picker · AX5") { trackerStepPreview(picked: ["garmin"], size: .accessibility5) }
#Preview("Tracker setup · Garmin") { trackerStepPreview(setup: true, picked: ["garmin"]) }
#Preview("Tracker setup · Garmin syncing") { trackerStepPreview(setup: true, picked: ["garmin"], syncRuns: true) }
#Preview("Tracker setup · Garmin and Oura") { trackerStepPreview(setup: true, picked: ["garmin", "oura"]) }
#Preview("Tracker setup · AX3") { trackerStepPreview(setup: true, picked: ["fitbit"], size: .accessibility3) }
#Preview("Tracker setup · check open") { trackerStepPreview(setup: true, picked: ["garmin"], checkOpen: true) }
#Preview("Tracker setup · check after Not now on Apple Health") {
    trackerStepPreview(setup: true, picked: ["garmin"], checkOpen: true, healthDeclined: true)
}
