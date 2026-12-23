import SwiftUI

/// Both picker outcomes occupy the same presentation slot in the account-scoped shell.
@MainActor
@Observable
final class DirectionActivityPresentation {
    var manual: DirectionLiveActivity?
    var recording: DirectionLiveRecording?
    var isPresented: Bool { manual != nil || recording != nil }
}

/// Capture the grant as well as the login generation. A delayed picker callback or a re-grant
/// after withdrawal cannot adopt a recording. The activity gate uses cached policy offline.
@MainActor
struct DirectionRecordingAccess {
    let isCurrent: @MainActor () -> Bool
    let env: AppEnvironment
    let account: String
    let preview: Bool

    init?(env: AppEnvironment, train: TrainCoordinator, onboarding: OnboardingCoordinator,
          arguments: [String] = ProcessInfo.processInfo.arguments) {
        #if DEBUG
        let key = "-RyftRecordingPreview"
        let preview = arguments.firstIndex(of: key).map { index in
            index == arguments.lastIndex(of: key) && arguments.dropFirst(index + 1).first == "1"
        } ?? false
        #else
        let preview = false
        #endif
        @MainActor func enabled() -> Bool {
            preview || (env.flags.isOn(.activitiesRecording) && env.flags.newest(.activitiesRecording))
        }
        guard enabled(), !env.isDemo, let account = env.auth.accountID, !account.isEmpty,
              let grant = env.confirmedConsent() else { return nil }
        let owner = AccountBinding(env)
        let withdrawal = env.consent.withdrawalRevision
        let current: @MainActor () -> Bool = {
            enabled() && owner.isCurrent(in: env) && env.auth.isSignedIn && !env.auth.isRestoring
                && !env.auth.isLeaving && !env.auth.isDeletingAccount && env.reads.ownsRecord
                && env.activities.account == account && !env.consentWithdrawn
                && env.consent.withdrawalRevision == withdrawal && env.confirmedConsent() == grant
                && env.consent.consentIsCurrent(grant) && onboarding.uploadGate(for: .activities) == nil
                && train.active == nil && train.live == nil && train.opening == nil
                && train.summary == nil && !train.showsStart
        }
        guard current() else { return nil }
        self.isCurrent = current
        self.env = env
        self.account = account
        self.preview = preview
    }

    /// The picker has separate Start and Log intents. Strength always has its own coordinator.
    static func sports(log: Bool, manual: Bool, strength: Bool, recording: Bool) -> [Sport] {
        if log { return manual ? Sport.allCases : [] }
        if recording { return Sport.allCases.filter { $0 != .strength || strength } }
        if manual { return Sport.allCases }
        return strength ? [.strength] : []
    }
}

/// One full-screen presentation, from choosing the sport until dismissal. The page alone
/// starts and finishes the recorder. Only its frozen totals go through the local store.
@MainActor
@Observable
final class DirectionLiveRecording: Identifiable {
    let id = UUID()
    let sport: Sport
    let recorder: ActivityRouteRecorder
    private let access: DirectionRecordingAccess
    private var store: ActivityStore?
    var preview: Bool { access.preview }
    @ObservationIgnored private var liveActivity: OutdoorActivityCoordinator?
    private(set) var canShowLiveActivity = false
    var showsLiveActivity = false {
        didSet {
            if !showsLiveActivity { liveActivity?.disable() }
        }
    }

    init?(sport: Sport, access: DirectionRecordingAccess) {
        guard sport != .strength, access.isCurrent() else { return nil }
        self.sport = sport
        self.access = access
        let env = access.env
        let location = RecordingLocation()
        recorder = ActivityRouteRecorder(source: location)
        #if DEBUG
        // Even a rollout during the test cannot expose a preview row to the account outbox.
        // This store has its own in-memory container and no uploader. Drop it on close.
        if access.preview {
            store = ActivityStore(store: TrainStore(inMemory: true), clock: env.clock, account: { access.account })
        } else {
            store = env.activities
        }
        #else
        store = env.activities
        #endif
        guard env.isLive, !AppLauncher.isUnitTestHost else { return }
        location.session = self
        guard let registry = OutdoorActivityRegistry.live(in: env) else { return }
        liveActivity = OutdoorActivityCoordinator(recorder: recorder, clock: env.clock, registry: registry, permitted: { [weak self] in
            guard let self else { return false }
            return self.showsLiveActivity && self.canShowLiveActivity && self.isCurrent && !self.access.env.isDemo
        }, availability: { [weak self] enabled in
            self?.canShowLiveActivity = enabled
            if !enabled { self?.showsLiveActivity = false }
        })
        recorder.onRecordingChange = { [weak self] date in
            self?.liveActivity?.recordingChanged(at: date)
        }
    }

    var isCurrent: Bool {
        store != nil && access.isCurrent()
    }

    func save(endedAt: Date, snapshot: TrackSnapshot, gps: Bool) -> Bool {
        guard let store, isCurrent, recorder.sport == sport, let start = recorder.startedAt,
              snapshot.state == .finished, snapshot == recorder.snapshot(at: endedAt),
              store.saveRecording(id: id, owner: access.account, sport: sport, startedAt: start,
                                  endedAt: endedAt, snapshot: snapshot, gps: gps && sport.hasGPS) != nil else { return false }
        if !preview { ActivityPreferences(env: access.env).noteUsed(sport) }
        return true
    }

    func close() {
        store = nil
        recorder.onRecordingChange = nil
        liveActivity?.end()
        liveActivity = nil
        showsLiveActivity = false
        canShowLiveActivity = false
        recorder.reset()
    }

    /// A tap can outlive the view that offered it. Recheck immediately before a GPS start
    /// or resume, and drop late updates even if the cover hasn't redrawn yet.
    @MainActor
    private final class RecordingLocation: ActivityRouteSource {
        weak var session: DirectionLiveRecording?
        private var source: ActivityCoreLocationSource?

        func start(_ receive: @escaping @MainActor (ActivityLocationEvent) -> Void) {
            guard let session, session.isCurrent else {
                receive(.unavailable)
                return
            }
            let source = ActivityCoreLocationSource()
            self.source = source
            source.start { [weak session] event in
                guard let session else { return }
                guard session.isCurrent else {
                    session.close()
                    return
                }
                receive(event)
            }
        }

        func stop() {
            source?.stop()
            source = nil
        }
    }
}

struct DirectionRecordingHost: View {
    let session: DirectionLiveRecording
    @Binding var presented: DirectionLiveRecording?
    @Environment(\.locale) private var locale
    private var motion = DirectionInteractionMotion()

    init(session: DirectionLiveRecording, presented: Binding<DirectionLiveRecording?>) {
        self.session = session
        _presented = presented
    }

    var body: some View {
        let current = presented === session && session.isCurrent
        ZStack {
            if current {
                DirectionRecordingPage(recorder: session.recorder, sport: session.sport,
                                       showsLiveActivity: session.canShowLiveActivity ? Bindable(session).showsLiveActivity : nil,
                                       save: { end, snapshot, gps in
                    guard presented === session else { return false }
                    return session.save(endedAt: end, snapshot: snapshot, gps: gps)
                }, close: close)
                #if DEBUG
                .safeAreaInset(edge: .top, spacing: 0) {
                    if session.preview {
                        Text(verbatim: DirectionUnwiredNotice.localized("recording_preview", locale: locale))
                            .directionText(.labelMedium)
                            .foregroundStyle(DirectionColor.carbon)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, DirectionSpacing.cardPadding)
                            .padding(.vertical, DirectionSpacing.cardGap)
                            .frame(maxWidth: .infinity)
                            .background(DirectionColor.cloud)
                            .accessibilityIdentifier("direction.recording.preview")
                    }
                }
                #endif
            }
        }
        .interactiveDismissDisabled()
        .onChange(of: current, initial: true) { _, valid in
            if !valid { close() }
        }
        .onDisappear { session.close() }
    }

    private func close() {
        session.close()
        guard presented === session else { return }
        withTransaction(\.disablesAnimations, motion.reduceMotion) { presented = nil }
    }
}
