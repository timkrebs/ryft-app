import SwiftUI

struct DirectionLiveWear: View {
    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var destination: DirectionWearable?
    #if DEBUG && targetEnvironment(simulator)
    @State private var fixture = OnboardingConnectionsSimulatorFixture.requested()
    #endif
    let model: OnboardingCoordinator
    let header: DirectionGateHeader
    let isCurrent: () -> Bool
    var connectionsAPI: (any DirectConnectionsAPI)?

    var body: some View {
        let owner = AccountBinding(env)
        ZStack {
            if destination == .noDevice {
                noDevice(owner: owner)
                    .transition(.directionOnboarding(back: false, reduceMotion: reduceMotion))
            } else if let choice = destination {
                let current = { isCurrent() && owner.isCurrent(in: env) && model.flowStep == .wear && destination == choice }
                DirectionLiveDirectTracker(choice: choice,
                                           connections: model.directionWearConnections, api: directAPI,
                                           browser: browser, isCurrent: current, canShare: { model.uploadGate(for: .healthKit) == nil },
                                           back: { if current() { destination = nil } },
                                           proceed: { if current() { model.finishDirectionWear(owner: owner) } })
                    .transition(.directionOnboarding(back: false, reduceMotion: reduceMotion))
            } else {
                DirectionWearGate(back: header.back, backDisabled: header.backDisabled, headingID: "direction.gate.heading") { choice in
                    guard isCurrent(), destination == nil else { return }
                    let id = choice == .noDevice ? TrackerSelectionStore.iPhone : choice.rawValue
                    guard model.saveDirectionWear(id, owner: owner) else { return }
                    if choice == .noDevice || DirectionWearable.directProviders.contains(choice) {
                        destination = choice
                    } else {
                        model.finishDirectionWear(owner: owner)
                    }
                }
                .transition(.directionOnboarding(back: true, reduceMotion: reduceMotion))
            }
        }
        .animation(Theme.Motion.respecting(reduceMotion, Theme.Motion.quick), value: destination)
    }

    private var directAPI: (any DirectConnectionsAPI)? {
        if let connectionsAPI { return connectionsAPI }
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

    private func noDevice(owner: AccountBinding) -> some View {
        DirectionOnboardingFrame(route: .noDevice, back: {
            if isCurrent() { destination = nil }
        }) {
            DirectionOnboardingRows(items: DirectionOnboardingCopy.noDeviceRows(locale: locale, foodAndJournalAvailable: false,
                                                                               checkInAvailable: env.recoveryCheckinEnabled))
        } actions: {
            DirectionPrimaryButton("continue") {
                if isCurrent(), destination == .noDevice { model.finishDirectionWear(owner: owner) }
            }
            .accessibilityIdentifier("wear.noDevice.continue")
        }
    }
}

struct DirectionLiveDirectTracker: View {
    @Environment(\.appEnvironment) private var env
    let choice: DirectionWearable
    let connections: DirectConnectionsModel
    let api: (any DirectConnectionsAPI)?
    let browser: () -> any DirectConnectionBrowser
    let isCurrent: () -> Bool
    let canShare: () -> Bool
    let back: () -> Void
    let proceed: () -> Void

    private var providerEnabled: Bool {
        guard isCurrent(), let account = env.auth.accountID, !env.isDemo, !env.auth.isLeaving,
              api != nil, connections.canDiscoverForWear(choice.rawValue, account: account) else { return false }
        if let flags = env.flags as? FlagStore, flags.account != account || flags.demo { return false }
        switch choice {
        case .garmin: return env.flags.newest(.connectGarmin)
        case .suunto: return env.flags.newest(.connectSuunto)
        default: return false
        }
    }

    private var canDiscover: Bool { providerEnabled && env.connectivity.isOnline }

    private var hasOffer: Bool {
        providerEnabled && connections.account == env.auth.accountID
            && connections.current?.available.contains { $0.provider == choice.rawValue && $0.accepting } == true
    }

    private var canLink: Bool {
        hasOffer && env.connectivity.isOnline && canShare()
            && connections.detailRow(for: choice.rawValue, account: env.auth.accountID)?.canConnect == true
    }

    var body: some View {
        let busy = connections.activeProvider == choice.rawValue
        DirectionDirectTrackerGate(choice: choice, busy: busy,
                                   disabled: !canLink || connections.loading || connections.activeProvider != nil,
                                   // Offered (flag on, provider accepting) picks the page; offline, a withdrawn consent or an
                                   // existing link only disable its button.
                                   signIn: hasOffer || busy ? { Task { await link() } } : nil, headingID: "direction.gate.heading",
                                   proceed: proceed, back: back)
            .task(id: canDiscover) { await discover() }
    }

    private func discover() async {
        let owner = AccountBinding(env)
        guard canDiscover, let api else { return }
        try? await env.auth.withBoundAccount(owner) {
            guard owner.isCurrent(in: env), canDiscover else { return }
            connections.setAccount(owner.account)
            await connections.refresh(api)
        }
    }

    private func link() async {
        let owner = AccountBinding(env)
        guard canLink, let api else { return }
        try? await env.auth.withBoundAccount(owner) {
            await connections.link(choice.rawValue, api: api, browser: browser(), now: { env.clock.now() },
                                   isCurrent: { owner.isCurrent(in: env) && hasOffer && canShare() })
        }
    }
}
