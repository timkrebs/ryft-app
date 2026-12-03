import SwiftUI

/// "What do you wear?" (ui.md §2): the first run's step after About you, before Apple Health. Continue saves the
/// choice for this account; Skip saves nothing and doesn't ask again. Profile → Devices & sync changes it later.
struct TrackerPickerView: View {
    let model: OnboardingCoordinator
    let progress: FirstRunProgress?
    @State private var picked: [String]
    @State private var showsDirectConnection = false
    @Environment(\.appEnvironment) private var env
    #if DEBUG && targetEnvironment(simulator)
    @State private var fixture = OnboardingConnectionsSimulatorFixture.requested()
    #endif

    /// `picked`: previews start with a choice.
    init(model: OnboardingCoordinator, picked: [String] = [], progress: FirstRunProgress? = nil) {
        self.model = model
        self.progress = progress
        _picked = State(initialValue: picked)
    }

    var body: some View {
        Group {
            if showsDirectConnection, let api = directAPI, let account = directAccount {
                TrackerDirectConnectionStep(providers: directProviders, account: account, api: api, browser: browser,
                                            showsLockup: model.isFirstRun, progress: progress, back: { showsDirectConnection = false }) {
                    showsDirectConnection = false
                    model.answerWear(picked)
                }
                .id(account)
            } else {
                picker
            }
        }
        .onChange(of: directAccount) { _, _ in
            showsDirectConnection = false
            picked = []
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

    private var picker: some View {
        OnboardingScreen(title: Text("What do you wear?"),
                         lead: Text("Pick your watch, tracker or ring to see the available ways to sync."),
                         showsLockup: model.isFirstRun, progress: progress) {
            TrackerPickerGrid(catalog: env.trackerCatalog, picked: $picked)
            Text("You can manage your trackers and connected accounts in Profile → Devices & sync.")
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, OnboardingSpec.actionGap)
        }
        .pinnedBar {
            PillButton(Text("Continue")) {
                if !directProviders.isEmpty, directAccount != nil, directAPI != nil {
                    showsDirectConnection = true
                } else {
                    model.answerWear(picked)
                }
            }
                .disabled(picked.isEmpty)
                .accessibilityIdentifier("wear.continue")
            LaterButton(title: "Skip") { model.later(.wear) }
                .accessibilityIdentifier("wear.skip")
        }
        .task { await env.catalogStore.refreshIfDue() }
    }
}

/// After Apple Health access (ui.md §3.5): the chosen trackers' setup cards, the first open and the others
/// collapsed. Done and "Show me again later" both lead to the tabs; nothing here is mandatory, and the first
/// sync already runs.
struct TrackerSetupStepView: View {
    let model: OnboardingCoordinator
    let progress: FirstRunProgress?
    /// The open card in a list of several.
    @State private var open: String?
    /// Check sync was tapped: its model, made once on the tap; the result opens below the cards.
    @State private var check: TrackerCheckModel?
    /// Open from the start (previews, and a `-RyftSyncCheck` run's screenshots).
    private let checkOpen: Bool

    init(model: OnboardingCoordinator, checkOpen: Bool = SyncCheckScenario.requested != nil,
         progress: FirstRunProgress? = nil) {
        self.model = model
        self.progress = progress
        self.checkOpen = checkOpen
    }

    var body: some View {
        let trackers = model.setupTrackers
        OnboardingScreen(title: trackers.count > 1 ? Text("Set up your trackers") : Text("Set up your tracker"),
                         lead: Text("A few minutes now saves a silent week of missing data."),
                         showsLockup: true, progress: progress) {
            VStack(spacing: OnboardingSpec.actionGap) {
                ForEach(trackers) { tracker in
                    if trackers.count == 1 {
                        TrackerSetupCard(tracker: tracker)
                    } else {
                        // `open` nil: the first card; "": none.
                        TrackerSetupCard(tracker: tracker,
                                         expanded: Binding(get: { (open ?? trackers.first?.id) == tracker.id },
                                                           set: { open = $0 ? tracker.id : "" }),
                                         later: {
                                             // Put off: this card closes, the next one still to set up opens.
                                             model.devices.markLater(tracker.id)
                                             open = trackers.first { $0.id != tracker.id && !model.devices.isLater($0.id) }?.id ?? ""
                                         })
                    }
                }
            }
            // The inline Check sync (design.md §8, ui.md §3.5): its button under the cards, the result opening
            // below them, with its own Check again.
            if let check {
                TrackerCheckView(model: check, embedded: true)
                    .padding(.top, OnboardingSpec.actionGap)
            } else {
                PillButton(Text("Check sync"), style: .secondary) { openCheck() }
                    .padding(.top, OnboardingSpec.actionGap)
                    .accessibilityIdentifier("trackerSetup.checkSync")
            }
        }
        .pinnedBar {
            PillButton(Text("Done"), systemImage: PillButton.Icon.confirm) { model.finishTrackerSetup(later: false) }
                .accessibilityIdentifier("trackerSetup.done")
            LaterButton(title: "Show me again later") { model.finishTrackerSetup(later: true) }
                .accessibilityIdentifier("trackerSetup.later")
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
                                checkOpen: Bool = false, healthDeclined: Bool = false) -> some View {
    // "Not now" on Apple Health is an install's record outside demo data: its own defaults, so nothing else sees it.
    let state = healthDeclined
        ? AppState.preview(defaults: UserDefaults(suiteName: "preview.trackerSetup.healthDeclined"), demo: false)
        : AppState.preview()
    if healthDeclined { state.env.settings.healthIntroDeclined = true }
    let model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
    model.devices.stage(picked)
    return Group {
        if setup {
            TrackerSetupStepView(model: model, checkOpen: checkOpen, progress: FirstRunProgress(step: 7, count: 7))
        } else {
            TrackerPickerView(model: model, picked: picked, progress: FirstRunProgress(step: 4, count: 6))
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
#Preview("Tracker setup · Garmin and Oura") { trackerStepPreview(setup: true, picked: ["garmin", "oura"]) }
#Preview("Tracker setup · AX3") { trackerStepPreview(setup: true, picked: ["fitbit"], size: .accessibility3) }
#Preview("Tracker setup · check open") { trackerStepPreview(setup: true, picked: ["garmin"], checkOpen: true) }
#Preview("Tracker setup · check after Not now on Apple Health") {
    trackerStepPreview(setup: true, picked: ["garmin"], checkOpen: true, healthDeclined: true)
}
