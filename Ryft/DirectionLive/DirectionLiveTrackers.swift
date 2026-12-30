import SwiftUI

/// "What do you wear?" for the signed-in account (design.md §E of docs/work/2026-12-23-direction-week).
///
/// - The rows and where each leads come from `DirectionWearRouting`, fed with the makers whose own connection this account is
///   offered now (`DirectionLiveWearDirect`). A maker that is not offered goes through Apple Health and says so.
/// - A tap stores what `DirectionWearRouting.claim` says, on this phone only. Nothing is sent and nothing counts as connected.
/// - Every way out is `finishDirectionWear`, so the crash-reports step, the Apple Health permission, notifications and the
///   activity-location page follow as they do after any answer.
struct DirectionLiveWear: View {
    @Environment(\.appEnvironment) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The answer whose own page is open (a maker's, or no watch); nil on the chooser.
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
        let onWear = { isCurrent() && owner.isCurrent(in: env) && model.flowStep == .wear }
        ZStack {
            if destination == .noDevice {
                noDevice(owner: owner)
                    .transition(.directionOnboarding(back: false, reduceMotion: reduceMotion))
            } else if let choice = destination {
                let current = { onWear() && destination == choice }
                DirectionLiveDirectTracker(choice: choice,
                                           connections: model.directionWearConnections, api: directAPI,
                                           browser: browser, isCurrent: current, canShare: { model.uploadGate(for: .healthKit) == nil },
                                           back: { if current() { destination = nil } },
                                           proceed: { if current() { model.finishDirectionWear(owner: owner) } })
                    .transition(.directionOnboarding(back: false, reduceMotion: reduceMotion))
            } else {
                let direct = DirectionLiveWearDirect(env: env, connections: model.directionWearConnections, api: directAPI,
                                                     isCurrent: onWear).offered
                DirectionWearGate(rows: DirectionWearRouting.rows(direct: direct), back: header.back,
                                  backDisabled: header.backDisabled, headingID: "direction.gate.heading") { choice in
                    choose(choice, direct: direct, owner: owner)
                }
                .transition(.directionOnboarding(back: true, reduceMotion: reduceMotion))
            }
        }
        .animation(reduceMotion ? nil : DirectionMotion.quick, value: destination)
    }

    /// Stores the answer, then goes where the routing says. Apple Health carries on at once; a maker's page and the no-watch
    /// page open first and finish from their own action.
    private func choose(_ choice: DirectionWearable, direct: Set<DirectionWearable>, owner: AccountBinding) {
        guard isCurrent(), destination == nil, save(choice, owner: owner) else { return }
        switch DirectionWearRouting.destination(for: choice, direct: direct) {
        case .appleHealth: model.finishDirectionWear(owner: owner)
        case .direct, .alternative, .noDevice: destination = choice
        }
    }

    private func save(_ choice: DirectionWearable, owner: AccountBinding) -> Bool {
        switch DirectionWearRouting.claim(for: choice) {
        case .device(let id): model.saveDirectionWear(id, owner: owner)
        case .phoneOnly: model.saveDirectionWear(TrackerSelectionStore.iPhone, owner: owner)
        case .nothing: model.saveDirectionWearAppleHealth(owner: owner)
        }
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
        let toChooser = { if isCurrent() { destination = nil } }
        return DirectionNoDevicePage(works: DirectionNoDeviceFeatures(env: env).rows, headingID: "direction.gate.heading",
                                     proceed: { if isCurrent(), destination == .noDevice { model.finishDirectionWear(owner: owner) } },
                                     chooseOther: toChooser, back: toChooser)
    }
}

extension DirectionNoDeviceFeatures {
    /// What the live shell offers this account without a watch, each read as the shell reads it (`DirectionLiveRoot.tabs`):
    /// strength sessions with `train.enabled` known and on (`DirectionLiveTrainEntries.showsSessions`); logging an activity with
    /// `today.my_day` and `activities.manual` (`MyDayViewModel.isEnabled`, `addsManually`); the morning check-in with
    /// `recovery.checkin`. The journal and entering a night by hand have no flag in the shell: its no-device Today always opens them.
    @MainActor
    init(env: AppEnvironment) {
        let flags = env.flags
        self.init(strength: flags.isOn(.trainEnabled) && flags.known(.trainEnabled) == true,
                  activities: flags.isOn(.todayMyDay) && flags.newest(.activitiesManual),
                  journal: true, sleep: true, checkIn: env.recoveryCheckinEnabled)
    }
}

/// Whether a maker's own connection is open to this account, from the rollout and the server's last answer. It decides the
/// chooser's path line and which page a maker's row opens, so the two never disagree.
@MainActor
struct DirectionLiveWearDirect {
    let env: AppEnvironment
    let connections: DirectConnectionsModel
    let api: (any DirectConnectionsAPI)?
    let isCurrent: () -> Bool

    /// The rollout for this account: the newest answer of `connect.garmin` or `connect.suunto`, never demo data's or another
    /// account's, with a connector and a route the server has not refused.
    func enabled(_ choice: DirectionWearable) -> Bool {
        guard isCurrent(), let account = env.auth.accountID, !env.isDemo, !env.auth.isLeaving, !env.auth.isDeletingAccount,
              api != nil, connections.canDiscoverForWear(choice.rawValue, account: account) else { return false }
        if let flags = env.flags as? FlagStore, flags.account != account || flags.demo { return false }
        switch choice {
        case .garmin: return env.flags.newest(.connectGarmin)
        case .suunto: return env.flags.newest(.connectSuunto)
        default: return false
        }
    }

    func hasOffer(_ choice: DirectionWearable) -> Bool {
        enabled(choice) && connections.account == env.auth.accountID
            && connections.current?.available.contains { $0.provider == choice.rawValue && $0.accepting } == true
    }

    static func readings(_ provides: [String]) -> Set<DirectionWearReading> {
        Set(provides.compactMap(reading))
    }

    static func reading(_ kind: String) -> DirectionWearReading? {
        switch SourceKind(rawValue: kind) {
        case .sleep: .sleep
        case .hrv: .hrv
        case .hr: .heartRate
        case .workout: .workouts
        case .steps: .steps
        case .resp: .respiration
        case .spo2: .oxygen
        case .energy: .energy
        case nil: nil
        }
    }

    func stage(_ choice: DirectionWearable, failure: DirectConnectionFailure? = nil) -> DirectionWearConnection {
        guard enabled(choice) else { return .unavailable }
        let owns = connections.account == env.auth.accountID
        return Self.stage(for: choice, response: owns ? connections.current : nil, online: env.connectivity.isOnline,
                          loadFailure: owns ? connections.loadFailure : nil, actionFailure: owns ? failure : nil)
    }

    /// The list of connectable rows omits full offers. Read the actual answer, including a revoked grant at capacity.
    static func stage(for choice: DirectionWearable, response: DirectConnectionsResponse?, online: Bool,
                      loadFailure: DirectConnectionFailure? = nil, actionFailure: DirectConnectionFailure? = nil) -> DirectionWearConnection {
        let id = choice.rawValue
        let status = response?.connections.first { $0.provider == id }?.status
        if status == "connected" { return .connected }
        let offer = response?.available.first { $0.provider == id }
        if offer?.accepting == false || actionFailure == .capacity
            || (offer == nil && response?.providers.contains { $0.provider == id && $0.availability == "full" } == true) {
            return .full
        }
        if loadFailure != nil { return .retry }
        guard offer?.accepting == true else {
            if actionFailure != nil || status == "needs_reauth" || status == "revoked" { return .retry }
            return response == nil && online ? .checking : .unavailable
        }
        switch status {
        case "needs_reauth": return .reconnect
        case "revoked": return .revoked
        case nil: return .offered
        default: return .unavailable
        }
    }

    /// The makers whose row says "Check connection" and opens their own page.
    var offered: Set<DirectionWearable> {
        Set(DirectionWearable.directProviders.filter { stage($0).checksConnection })
    }
}

/// A maker's row, opened: its own connection where the account is offered one, the way through Apple Health where it is not.
/// The server's answer decides, and it can change while the page is open (the route refused, the rollout ended).
struct DirectionLiveDirectTracker: View {
    @Environment(\.appEnvironment) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let choice: DirectionWearable
    let connections: DirectConnectionsModel
    let api: (any DirectConnectionsAPI)?
    let browser: () -> any DirectConnectionBrowser
    let isCurrent: () -> Bool
    let canShare: () -> Bool
    let back: () -> Void
    let proceed: () -> Void

    private var access: DirectionLiveWearDirect {
        DirectionLiveWearDirect(env: env, connections: connections, api: api, isCurrent: isCurrent)
    }

    private var canDiscover: Bool { access.enabled(choice) && env.connectivity.isOnline }

    private var hasOffer: Bool { access.hasOffer(choice) }

    private var canLink: Bool {
        hasOffer && env.connectivity.isOnline && canShare()
            && connections.detailRow(for: choice.rawValue, account: env.auth.accountID)?.canConnect == true
    }

    // The model is shared by the chooser. Keep authorization feedback on the page that started it.
    @State private var attempted = false
    private var failure: DirectConnectionFailure? { attempted ? connections.actionFailure : nil }

    var body: some View {
        let stage = access.stage(choice, failure: failure)
        ZStack {
            if stage == .unavailable {
                DirectionAppleHealthAlternativePage(headingID: "direction.gate.heading", proceed: proceed, chooseOther: back, back: back)
                    .transition(.opacity)
            } else {
                tracker(stage)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : DirectionMotion.stateSwap, value: stage == .unavailable)
        .task(id: canDiscover) { await discover(replacing: true) }
    }

    private func tracker(_ stage: DirectionWearConnection) -> some View {
        let owns = connections.account == env.auth.accountID
        let row = connections.detailRow(for: choice.rawValue, account: env.auth.accountID)
        let provides = stage == .connected ? row?.connection?.provides : row?.offer?.provides
        let retry = stage == .retry
        let enabled = retry ? canDiscover : canLink
        let issue = owns ? failure ?? connections.loadFailure : nil
        let message = issue?.message ?? (retry ? row?.status.title : nil)
        return DirectionDirectTrackerGate(choice: choice, busy: connections.activeProvider == choice.rawValue,
                                          disabled: !enabled || connections.loading || connections.activeProvider != nil,
                                          stage: stage, readings: DirectionLiveWearDirect.readings(provides ?? []),
                                          failure: message, signIn: {
                                              Task {
                                                  if retry { await discover() } else { await link() }
                                              }
                                          }, headingID: "direction.gate.heading", proceed: proceed, back: back)
    }

    private func discover(replacing: Bool = false) async {
        let owner = AccountBinding(env)
        guard canDiscover, let api else { return }
        try? await env.auth.withBoundAccount(owner) {
            guard owner.isCurrent(in: env), canDiscover else { return }
            attempted = false
            connections.setAccount(owner.account)
            await connections.refresh(api, replacing: replacing)
        }
    }

    private func link() async {
        let owner = AccountBinding(env)
        guard canLink, let api else { return }
        let consent = DirectConnectionConsent(env)
        try? await env.auth.withBoundAccount(owner) {
            guard owner.isCurrent(in: env), canLink, consent == DirectConnectionConsent(env),
                  !connections.loading, connections.activeProvider == nil else { return }
            attempted = true
            await connections.link(choice.rawValue, api: api, browser: browser(), now: { env.clock.now() },
                                   isCurrent: { owner.isCurrent(in: env) && hasOffer && canShare() && env.connectivity.isOnline
                                       && consent == DirectConnectionConsent(env) })
        }
    }
}
