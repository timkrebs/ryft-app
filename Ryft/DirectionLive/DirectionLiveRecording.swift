import SwiftUI

/// Both picker outcomes occupy the same presentation slot in the account-scoped shell.
@MainActor
@Observable
final class DirectionActivityPresentation {
    /// Invalidate the open picker without keeping a second copy of this account's preferences.
    var favoriteRevision = 0
    var manual: DirectionLiveActivity?
    var recording: DirectionLiveRecording?
    var isPresented: Bool { manual != nil || recording != nil }
    private(set) var minimized: DirectionLiveRecording?
    @ObservationIgnored private var accessWatch: ObservationWatch?
    @ObservationIgnored private var afterManual: UUID?

    func recoverIfNeeded(access: DirectionRecordingAccess, train: TrainCoordinator) {
        guard !isPresented, minimized == nil, let saved = access.interrupted,
              let session = DirectionLiveRecording(sport: saved.sport, access: access, restoring: saved) else { return }
        present(session, train: train)
    }

    func present(_ session: DirectionLiveRecording, train: TrainCoordinator) {
        guard !isPresented, minimized == nil, session.isCurrent else { return }
        recording = session
        train.recordingReturnID = { [weak session] in session?.activeReturnID }
        train.resumeRecording = { [weak self, weak session] in
            guard let self, let session, session.isCurrent else { return false }
            if self.recording === session { return true }
            guard self.minimized === session else { return false }
            self.restoreAfterManual(session.id)
            return true
        }
        train.endRecording = { [weak self, weak session] in
            guard let session else { return }
            if self?.minimized === session {
                self?.dropMinimized()
            } else {
                session.close()
                if self?.recording === session { self?.recording = nil }
            }
        }
    }

    /// Transfer the recorder, including its GPS subscription and Live Activity. No new start or resume event.
    func minimize(_ session: DirectionLiveRecording) -> Bool {
        guard recording === session, minimized == nil, session.isCurrent, session.recorder.startedAt != nil,
              let snapshot = session.recorder.snapshot(at: session.now), snapshot.state != .finished else { return false }
        session.checkpointNow()
        minimized = session
        recording = nil
        // The cover no longer observes consent and account changes. Watch even while another sheet is above the tabs.
        accessWatch = ObservationWatch(read: { [weak session] in
            _ = session?.isCurrent
        }, changed: { [weak self, weak session] in
            guard let self, let session, self.minimized === session, !session.isCurrent else { return }
            self.dropMinimized()
        })
        return true
    }

    private func dropMinimized() {
        accessWatch = nil
        afterManual = nil
        minimized?.close()
        minimized = nil
    }

    func restore(_ id: UUID) {
        guard let session = minimized, session.id == id, !isPresented else { return }
        guard session.isCurrent else {
            dropMinimized()
            return
        }
        accessWatch = nil
        afterManual = nil
        minimized = nil
        recording = session
    }

    func restoreAfterManual(_ id: UUID) {
        guard minimized?.id == id else { return }
        if manual != nil { afterManual = id } else { restore(id) }
    }

    func manualDismissed() {
        guard let id = afterManual else { return }
        afterManual = nil
        restore(id)
    }

    func pill(locale: Locale, now: @escaping () -> Date = { .now }) -> DirectionWorkoutPill.Input? {
        guard let session = minimized, session.isCurrent, let start = session.recorder.startedAt else { return nil }
        let name = DirectionLiveTrain.activity(session.sport, locale: locale, changingSport: true).formattedTitle ?? session.sport.name
        let title = session.recorder.paused ? DirectionDetailFormat.text("workout_paused", locale: locale) + " · " + name : name
        let id = session.id
        // The existing pill subtracts startedAt. Project active seconds onto that origin to exclude every pause.
        return .init(title: title, startedAt: start, now: { [weak session] in
            guard let session, session.isCurrent else { return start }
            return start.addingTimeInterval(session.recorder.snapshot(at: now())?.movingSec ?? 0)
        }, resume: { [weak self] in self?.restore(id) })
    }
}

/// Capture the grant as well as the login generation. A delayed picker callback or a re-grant
/// after withdrawal cannot adopt a recording. The activity gate uses cached policy offline.
@MainActor
struct DirectionRecordingAccess {
    let isCurrent: @MainActor () -> Bool
    let env: AppEnvironment
    let account: String
    let preview: Bool
    let grantID: String
    private let previewGPS: Set<Sport>

    var gpsSports: Set<Sport> {
        let candidates: Set<Sport> = preview ? previewGPS : [.walking, .running]
        return candidates.filter { permitsGPS($0) }
    }

    func permitsGPS(_ sport: Sport, continuing: Bool = false) -> Bool {
        guard isCurrent() else { return false }
        if preview { return previewGPS.contains(sport) }
        return env.flags.permitsRecordingGPS(sport, account: account, startingAt: continuing ? nil : env.clock.now())
    }

    var interrupted: RecordingCheckpoint? {
        guard !preview, isCurrent(), env.activities.isDurable else { return nil }
        return env.activities.interruptedRecording(owner: account, grant: grantID)
    }

    #if DEBUG
    struct PreviewOptions {
        let recording: Bool
        let sports: Set<Sport>
        var gps: Bool { !sports.isEmpty }
    }

    /// The optional profile narrows the in-memory rehearsal to one sport. Never expand the release pilot.
    static func previewOptions(_ arguments: [String]) -> PreviewOptions {
        func value(_ key: String) -> String? {
            guard let index = arguments.firstIndex(of: key), index == arguments.lastIndex(of: key) else { return nil }
            return arguments.dropFirst(index + 1).first
        }
        let preview = value("-RyftRecordingPreview") == "1"
        let timer = PreviewOptions(recording: preview, sports: [])
        guard preview, value("-RyftGPSPreview") == "1" else { return timer }
        let key = "-RyftGPSProfile"
        guard arguments.contains(key) else { return PreviewOptions(recording: true, sports: [.walking, .running]) }
        guard let raw = value(key), let sport = Sport(rawValue: raw) else { return timer }
        switch sport {
        case .walking, .running, .cycling, .mountainBiking, .gravel, .trailRunning, .hiking:
            return PreviewOptions(recording: true, sports: [sport])
        default: return timer
        }
    }
    #endif

    init?(env: AppEnvironment, train: TrainCoordinator, onboarding: OnboardingCoordinator,
          arguments: [String] = ProcessInfo.processInfo.arguments) {
        #if DEBUG
        let options = Self.previewOptions(arguments)
        let preview = options.recording
        previewGPS = options.sports
        #else
        let preview = false
        previewGPS = []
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
        grantID = "\(withdrawal)|\(grant.policyVersion)|\(grant.grant)"
    }

    /// The picker has separate Start and Log intents. Strength always has its own coordinator.
    static func sports(log: Bool, manual: Bool, strength: Bool, recording: Bool) -> [Sport] {
        if log { return manual ? Sport.allCases : [] }
        if recording { return Sport.allCases.filter { $0 != .strength || strength } }
        return strength ? [.strength] : []
    }
}

/// One recording across full-screen and minimized presentations. The page alone
/// starts and finishes the recorder. Only its frozen totals go through the local store.
@MainActor
@Observable
final class DirectionLiveRecording: Identifiable {
    let id: UUID
    private(set) var recovery: RecordingCheckpoint?
    private(set) var checkpointFailed = false
    @ObservationIgnored private var checkpointLapCount = 0
    @ObservationIgnored private var lastSaved: RecordingCheckpoint?
    @ObservationIgnored private var timer: Task<Void, Never>?
    var localOnly: Bool { !preview && !access.env.api.publishesActivities }
    var durable: Bool { store?.isDurable == true }
    var now: Date { access.env.clock.now() }
    let sport: Sport
    let recorder: ActivityRouteRecorder
    private let access: DirectionRecordingAccess
    private var store: ActivityStore?
    var preview: Bool { access.preview }
    @ObservationIgnored private var gpsWatch: ObservationWatch?
    var allowsGPS: Bool { store != nil && access.permitsGPS(sport) }
    var canResumeRecovery: Bool {
        guard let recovery, isCurrent, recorder.paused, recovery.canResume(at: now) else { return false }
        return !recovery.gps || allowsGPS
    }
    @ObservationIgnored private var liveActivity: OutdoorActivityCoordinator?
    var activeReturnID: UUID? { liveActivity?.activeReturnID }
    private(set) var canShowLiveActivity = false
    var showsLiveActivity = false {
        didSet {
            if !showsLiveActivity { liveActivity?.disable() }
        }
    }

    init?(sport: Sport, access: DirectionRecordingAccess, restoring saved: RecordingCheckpoint? = nil) {
        guard sport != .strength, access.isCurrent(), access.interrupted == saved else { return nil }
        id = saved?.id ?? UUID()
        self.sport = sport
        self.access = access
        let env = access.env
        let location = RecordingLocation()
        recorder = ActivityRouteRecorder(source: location) { requested in
            requested == sport && access.permitsGPS(requested)
        }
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
        if let saved {
            guard saved.sport == sport, recorder.restore(saved) else { return nil }
            recovery = saved
            lastSaved = saved
        }
        recorder.onRecordingChange = { [weak self] date in
            guard let self else { return }
            if self.showsLiveActivity, self.recorder.gpsRevoked || self.recorder.locationState.accessLost {
                self.showsLiveActivity = false
            }
            self.recordingChanged(at: date)
            self.liveActivity?.recordingChanged(at: date)
        }
        // A minimized session can receive a rollback even while the location source is silent.
        gpsWatch = ObservationWatch(read: { [weak self] in
            _ = self?.mayContinueGPS
        }, changed: { [weak self] in self?.checkGPSAccess() })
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
    }

    deinit { timer?.cancel() }

    // Fixes also notify this host. Only phase changes write immediately. The timer belongs to the
    // session, so minimizing the cover does not stop or duplicate the periodic writes.
    private func recordingChanged(at date: Date) {
        guard durable, isCurrent, recorder.sport == sport else { return }
        guard recorder.snapshot(at: date)?.state != .finished else {
            timer?.cancel()
            timer = nil
            return
        }
        if recorder.paused {
            timer?.cancel()
            timer = nil
            writeCheckpoint(at: date)
        } else if timer != nil {
            if recorder.laps.count > checkpointLapCount { writeCheckpoint(at: date) }
        } else {
            writeCheckpoint(at: date)
            let clock = access.env.clock
            let first = clock.uptime() + .seconds(30)
            timer = Task { [weak self] in
                var deadline = first
                while !Task.isCancelled {
                    do { try await clock.sleep(untilUptime: deadline) } catch { return }
                    guard !Task.isCancelled, self?.isCurrent == true else { return }
                    self?.checkpointNow()
                    deadline = clock.uptime() + .seconds(30)
                }
            }
        }
    }

    func checkpointNow() {
        guard recovery == nil, !recorder.paused || checkpointFailed else { return }
        writeCheckpoint(at: now)
    }

    private func writeCheckpoint(at date: Date) {
        guard isCurrent, let store, store.isDurable, recorder.sport == sport,
              let next = recorder.checkpoint(id: id, grant: access.grantID, at: date) else { return }
        checkpointLapCount = recorder.laps.count
        checkpointFailed = !store.checkpointRecording(next, owner: access.account, replacing: lastSaved)
        if !checkpointFailed { lastSaved = next }
    }

    func resumeRecovered() {
        guard canResumeRecovery else { return }
        self.recovery = nil
        recorder.resume(at: now)
    }

    func saveRecovered() -> Bool {
        guard isCurrent, let recovery, recovery.time <= now,
              let partial = recorder.snapshot(at: recovery.time), partial.movingSec > 0 else { return false }
        if partial.state != .finished { recorder.finish(at: recovery.time) }
        guard let frozen = recorder.snapshot(at: recovery.time) else { return false }
        return save(endedAt: recovery.time, snapshot: frozen, gps: recovery.gps)
    }

    func discard() -> Bool {
        guard isCurrent, let store else { return false }
        guard let lastSaved else { return true }
        guard store.discardRecording(lastSaved, owner: access.account) else { return false }
        self.lastSaved = nil
        return true
    }

    var isCurrent: Bool {
        store != nil && access.isCurrent()
    }

    func save(endedAt: Date, snapshot: TrackSnapshot, gps: Bool, treadmillMetres: Double? = nil) -> Bool {
        guard let store, isCurrent, recorder.sport == sport, let start = recorder.startedAt,
              snapshot.state == .finished, snapshot == recorder.snapshot(at: endedAt),
              store.saveRecording(id: id, owner: access.account, sport: sport, startedAt: start,
                                  endedAt: endedAt, snapshot: snapshot, gps: gps && sport.hasGPS,
                                  treadmillMetres: treadmillMetres, replacing: lastSaved) != nil else { return false }
        if !preview { ActivityPreferences(env: access.env).noteUsed(sport) }
        return true
    }

    private var mayContinueGPS: Bool { access.permitsGPS(sport, continuing: true) }

    private func checkGPSAccess() {
        guard isCurrent, recovery == nil, !mayContinueGPS, recorder.trackingGPS else { return }
        recorder.revokeGPS(at: now)
        checkpointNow()
    }

    func close() {
        gpsWatch = nil
        timer?.cancel()
        timer = nil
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
            guard let session, session.allowsGPS else {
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
                guard session.mayContinueGPS else {
                    session.checkGPSAccess()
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
    private let minimize: (() -> Bool)?
    @State private var transferred = false

    init(session: DirectionLiveRecording, presented: Binding<DirectionLiveRecording?>, minimize: (() -> Bool)? = nil) {
        self.minimize = minimize
        self.session = session
        _presented = presented
    }

    var body: some View {
        let current = canControl()
        ZStack {
            if current {
                Group {
                    if let saved = session.recovery, let snapshot = session.recorder.snapshot(at: saved.time) {
                        DirectionRecordingRecovery(
                            title: DirectionLiveTrain.activity(session.sport, locale: locale, changingSport: true).formattedTitle ?? session.sport.name,
                            seconds: snapshot.movingSec, savedAt: saved.time, gps: saved.gps, now: { session.now },
                            canResume: { session.canResumeRecovery }, gpsBlocked: saved.gps && !session.allowsGPS,
                            resume: { if canControl() { session.resumeRecovered() } },
                            save: { complete(session.saveRecovered) }, discard: { complete(session.discard) }
                        )
                    } else {
                        DirectionRecordingPage(recorder: session.recorder, sport: session.sport,
                                               showsLiveActivity: session.canShowLiveActivity ? Bindable(session).showsLiveActivity : nil,
                                               minimize: minimize == nil ? nil : minimizeRecording, canControl: canControl,
                                               localOnly: session.localOnly, durable: session.durable || session.preview,
                                               checkpointFailed: session.checkpointFailed,
                                               discard: session.discard, now: { session.now }, preview: session.preview,
                                               save: { end, snapshot, gps, metres in
                            guard presented === session else { return false }
                            return session.save(endedAt: end, snapshot: snapshot, gps: gps, treadmillMetres: metres)
                        }, close: close)
                    }
                }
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
        .onDisappear { if !transferred { session.close() } }
    }

    private func complete(_ action: () -> Bool) -> Bool {
        guard canControl(), action() else { return false }
        close()
        return true
    }

    private func canControl() -> Bool {
        !transferred && presented === session && session.isCurrent
    }

    private func minimizeRecording() {
        guard canControl(), let minimize else { return }
        withTransaction(\.disablesAnimations, motion.reduceMotion) {
            transferred = true
            if !minimize() { transferred = false }
        }
    }

    private func close() {
        guard !transferred else { return }
        session.close()
        guard presented === session else { return }
        withTransaction(\.disablesAnimations, motion.reduceMotion) { presented = nil }
    }
}
