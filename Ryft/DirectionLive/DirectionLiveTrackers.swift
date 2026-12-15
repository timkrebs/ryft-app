import SwiftUI

struct DirectionLiveWear: View {
    @Environment(\.appEnvironment) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsNoDevice = false
    let model: OnboardingCoordinator
    let header: DirectionGateHeader
    let isCurrent: () -> Bool

    var body: some View {
        ZStack {
            if showsNoDevice {
                noDevice
                    .transition(reduceMotion ? .identity : .move(edge: .trailing))
            } else {
                picker
            }
        }
        .animation(Theme.Motion.respecting(reduceMotion, Theme.Motion.quick), value: showsNoDevice)
    }

    private var picker: some View {
        TrackerWearFlow(model: model, slides: true) { picked, proceed in
            let catalog = env.trackerCatalog
            let trailing = ["other", TrackerSelectionStore.iPhone]
            let trackers = catalog.trackers.filter { !trailing.contains($0.id) } + trailing.compactMap(catalog.tracker)
            DirectionWearGate(header: header, title: Text("what_do_you_wear", tableName: "Direction"),
                              lead: Text("choose_everything_you_use_you_can_change_it_", tableName: "Direction"),
                              options: trackers.map { .init(id: $0.id, label: Text(verbatim: $0.title)) }, selected: picked.wrappedValue,
                              phoneID: TrackerSelectionStore.iPhone, phoneHint: Text("Clears your other choices"),
                              choicesHint: Text("Choose all that apply"),
                              note: Text("You can manage your trackers and connected accounts in Profile → Devices & sync."),
                              continueTitle: DirectionGateCopy.continueTitle, skipTitle: Text("i_don_t_have_a_device", tableName: "Direction"),
                              toggle: { id in
                                  guard isCurrent() else { return }
                                  let next = TrackerSelectionStore.toggled(id, in: picked.wrappedValue)
                                  picked.wrappedValue = next.picked
                                  if next.cleared { AccessibilityNotification.Announcement(String(localized: "Other choices cleared")).post() }
                              }, proceed: {
                                  guard isCurrent() else { return }
                                  if picked.wrappedValue == [TrackerSelectionStore.iPhone] { showsNoDevice = true } else { proceed() }
                              }, skip: { if isCurrent() { showsNoDevice = true } })
        } direct: { connection in
            DirectionLiveDirectTracker(connection: connection, isCurrent: isCurrent, canShare: {
                model.uploadGate(for: .healthKit) == nil
            })
        }
    }

    private var noDevice: some View {
        DirectionOnboardingFrame(route: .noDevice, lead: Text("You can add a device later in Profile."), back: {
            if isCurrent() { showsNoDevice = false }
        }) {
            DirectionOnboardingRows(items: [
                .init("train", .dumbbell, subtitle: DirectionDetailFormat.text("log_workouts_and_track_your_strength"), tint: DirectionColor.strain),
                .init("fuel", .bowl, subtitle: DirectionDetailFormat.text("coming_soon")),
                .init("journal_tile", .note, subtitle: DirectionDetailFormat.text("coming_soon"), tint: DirectionColor.sleep),
            ] + (env.recoveryCheckinEnabled ? [
                .init("morning_check_in", .sun, subtitle: DirectionDetailFormat.text("a_readiness_estimate_from_three_questions"),
                      tint: DirectionColor.recovery),
            ] : []))
        } actions: {
            DirectionPrimaryButton("continue") {
                if isCurrent() { model.finishDirectionWithoutDevice(owner: AccountBinding(env)) }
            }
            .accessibilityIdentifier("wear.noDevice.continue")
        }
    }
}

struct DirectionLiveDirectTracker: View {
    @Environment(\.appEnvironment) private var env
    let connection: TrackerWearConnection
    let isCurrent: () -> Bool
    var canShare: () -> Bool = { true }

    private var connections: DirectConnectionsModel { connection.model }
    private var isOnline: Bool { env.connectivity.isOnline }
    private var canAct: Bool { isCurrent() && connections.account == connection.account }

    var body: some View {
        DirectionDirectTrackerGate(
            title: connection.providers == ["garmin"] ? Text("connect_garmin_directly", tableName: "Direction") : Text("Connect your tracker"),
            lead: connection.providers == ["garmin"] ? Text("sleep_and_hrv_arrive_straight_from_garmin_co", tableName: "Direction")
                : Text("Sign in with your tracker service to choose what data to share with RYFT."),
            providers: providers, disabled: !isOnline || connections.loading || connections.activeProvider != nil || !canShare(),
            error: DirectionGateError(message: (connections.actionFailure ?? connections.loadFailure)?.message),
            note: Text("You can continue setup and connect later in Profile → Devices & sync."),
            offline: isOnline ? nil : Text("Connect to the internet to update the connection."),
            retry: isOnline && !connections.loading && connections.loadFailure != nil
                ? DirectionGateLink(title: Text("Try again"), action: { Task { await refresh() } }) : nil,
            continueTitle: providers.contains(where: { !$0.canSignIn }) ? DirectionGateCopy.continueTitle
                : Text("use_apple_health_instead", tableName: "Direction"), signIn: { provider in
                let owner = AccountBinding(env)
                Task {
                    guard canAct, isOnline, canShare(), owner.isCurrent(in: env) else { return }
                    try? await env.auth.withBoundAccount(owner) {
                        await connections.link(provider, api: connection.api, browser: connection.browser(), now: { env.clock.now() },
                                               isCurrent: { canAct && canShare() && owner.isCurrent(in: env) })
                    }
                }
            }, proceed: {
                guard isCurrent() else { return }
                connection.finish()
            }, back: {
                guard isCurrent() else { return }
                connection.back()
            })
            .task {
                guard isCurrent() else { return }
                if connections.current == nil { await refresh() }
            }
            .onChange(of: isOnline) { _, online in if online { Task { await refresh() } } }
            .onDisappear {
                // Invalidate a pending OAuth callback as soon as the account-keyed page is removed.
                if !isCurrent() { connections.setAccount(nil) }
            }

    }

    private var providers: [DirectionDirectTrackerGate.Provider] {
        guard canAct else { return [] }
        return connections.providers.filter { connection.providers.contains($0.id) }.map { row in
            let garmin = row.id == "garmin"
            return .init(id: row.id, title: garmin ? Text("Garmin Connect") : Text("Suunto"), status: row.status.title,
                         signIn: garmin ? Text("Sign in to Garmin Connect") : Text("Sign in to Suunto"),
                         canSignIn: row.canConnect, busy: connections.activeProvider == row.id)
        }
    }

    private func refresh() async {
        let owner = AccountBinding(env)
        guard canAct, isOnline else { return }
        try? await env.auth.withBoundAccount(owner) {
            await connections.refresh(connection.api)
        }
    }
}

struct DirectionLiveTrackerSetup: View {
    let model: OnboardingCoordinator
    let header: DirectionGateHeader
    let isCurrent: () -> Bool

    var body: some View {
        TrackerSetupSession(model: model) { session in
            DirectionTrackerSetupGate(
                header: header, title: session.trackers.count > 1 ? Text("Set up your trackers") : Text("Set up your tracker"),
                lead: session.syncRuns.map { Text(TrackerSetupLead.choose(syncRuns: $0)) },
                doneTitle: Text("Done"), laterTitle: Text("Show me again later"), finish: { later in
                    if isCurrent() { model.finishTrackerSetup(later: later) }
                }) {
                    ForEach(session.trackers) { tracker in
                        let multiple = session.trackers.count > 1
                        DirectionTrackerSetupCard(id: tracker.id, title: Text(verbatim: tracker.cardTitle),
                                                  verdict: Text(verbatim: RyftFeatures.verdict(for: tracker)),
                                                  isOpen: !multiple || session.open == tracker.id,
                                                  toggle: multiple ? { if isCurrent() { session.toggle(tracker.id) } } : nil) {
                            DirectionLiveTrackerGuide(tracker: tracker, check: session.check == nil ? { if isCurrent() { session.openCheck() } } : nil,
                                                      later: multiple ? { if isCurrent() { session.later(tracker.id) } } : nil)
                        }
                    }
                } check: {
                    if let check = session.check { TrackerCheckView(model: check, embedded: true) }
                }
        }
    }
}

private struct DirectionLiveTrackerGuide: View {
    private struct Guide: Identifiable {
        let url: URL
        var id: URL { url }
    }

    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL
    @State private var guide: Guide?
    let tracker: Tracker
    let check: (() -> Void)?
    let later: (() -> Void)?

    var body: some View {
        DirectionTrackerGuide(summary: summary, sections: sections, guideDate: checkedText,
                              guide: tracker.help.map { url in
                                  .init(id: "tracker.guide", title: guideTitle, run: { guide = Guide(url: url) })
                              }, openVendor: vendorAction,
                              deferTracker: later.map { .init(id: "tracker.later", title: Text("Set up \(tracker.cardTitle) later"), run: $0) },
                              checkSync: check.map { .init(id: "trackerSetup.checkSync", title: Text("Check sync"), run: $0) })
            .sheet(item: $guide) {
                SafariView(url: $0.url).ignoresSafeArea().presentedRoot()
            }
    }

    private var summary: Text? {
        switch tracker.integration {
        case .none:
            return Text("\(tracker.name) doesn't write to Apple Health, so nothing it records can reach RYFT. Your iPhone's own step count still does.")
        case .unknown:
            return Text("RYFT reads whatever your tracker saves to Apple Health. What arrives depends on the tracker, so the check shows exactly what it is.")
        case .appleBuiltin, .vendorApp:
            return RyftFeatures.line(for: tracker).map { Text(verbatim: $0.text).accessibilityLabel(Text(verbatim: $0.spoken)) }
        }
    }

    private var sections: [DirectionTrackerGuide.Section] {
        var sections: [DirectionTrackerGuide.Section] = []
        switch tracker.integration {
        case .none:
            let absent: [TrackerSignal] = [.heartRate, .hrv, .restingHR, .sleep, .respiratoryRate, .spo2]
            let lines = absent.map { capabilityLine($0, status: CapabilityState.notAvailable.word) }
                + [capabilityLine(.steps, status: String(localized: "From your iPhone"))]
            sections.append(.init(title: Text("What stays empty"), lines: lines))
        case .unknown: break
        case .appleBuiltin, .vendorApp:
            sections.append(.init(title: Text("What reaches RYFT"), lines: TrackerSignal.rows.map {
                capabilityLine($0, status: CapabilityState(tracker.capabilities[$0] ?? .unverified).word,
                               detail: capabilityDetail($0))
            }))
        }
        let steps = tracker.setup.value(in: locale)
        if tracker.integration != .none, !steps.isEmpty || tracker.help != nil {
            let context = tracker.integration == .vendorApp ? tracker.appName.map { Text("In \($0)") } : nil
            sections.append(.init(title: Text("Set it up"), context: context, lines: steps.map { Text(verbatim: $0) }, numbered: true))
        }
        let habits = tracker.habits.value(in: locale)
        if !habits.isEmpty { sections.append(.init(title: Text("Keep it flowing"), lines: habits.map { Text(verbatim: $0) })) }
        let limits = tracker.limits.value(in: locale).filter { tracker.integration != .none || !$0.contains("RYFT") }
        if !limits.isEmpty { sections.append(.init(title: Text("Good to know"), lines: limits.map { Text(verbatim: $0) })) }
        return sections
    }

    private func capabilityDetail(_ signal: TrackerSignal) -> String? {
        if let note = tracker.notes[signal] { return note.value(in: locale) }
        guard signal == .sleep, let sleep = tracker.capabilities[.sleep], sleep == .yes || sleep == .partial else { return nil }
        switch tracker.capabilities[.sleepStages] ?? .unverified {
        case .yes: return String(localized: "With sleep stages")
        case .partial: return String(localized: "Sleep stages in part")
        case .no: return String(localized: "No sleep stages")
        case .unverified: return String(localized: "Sleep stages not confirmed")
        }
    }

    private func capabilityLine(_ signal: TrackerSignal, status: String, detail: String? = nil) -> Text {
        let display = [signal.title, status, detail].compactMap { $0 }.joined(separator: " · ")
        let spoken = [signal.spoken, status, detail].compactMap { $0 }.joined(separator: ", ")
        return Text(verbatim: display).accessibilityLabel(Text(verbatim: spoken))
    }

    private var guideTitle: Text {
        switch tracker.integration {
        case .vendorApp, .none: Text("Vendor guide")
        case .appleBuiltin: Text("Apple's guide")
        case .unknown: Text("Guide")
        }
    }

    private var checkedText: String? {
        guard let day = DayFormat.date(from: tracker.checked) else { return nil }
        let date = day.formatted(.dateTime.day().month(.abbreviated).year().locale(locale))
        let age = env.clock.now().timeIntervalSince(day)
        return age > Double(TrackerSetupCard.staleAfterDays) * 86_400
            ? String(localized: "Checked \(date). Steps may have changed.")
            : String(localized: "Checked \(date)")
    }

    private var vendorAction: DirectionTrackerGuide.Action? {
        guard tracker.integration == .vendorApp, let store = tracker.appStoreURL else { return nil }
        return .init(id: "tracker.open", title: Text("\(tracker.appTitle) in the App Store"), run: { openURL(store) })
    }
}
