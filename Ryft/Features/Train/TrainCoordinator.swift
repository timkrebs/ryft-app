import AppIntents
import Foundation
import SwiftUI
import UIKit

/// Owns the live session so Today, Strain and the Live Activity's deep link can
/// all open (and resume) it. The session itself lives in SwiftData, so it
/// survives app kills; `resumeIfNeeded()` finds it again.
@MainActor
@Observable
final class TrainCoordinator {
    static let shared: TrainCoordinator = {
        let coordinator = TrainCoordinator()
        existing = coordinator
        return coordinator
    }()

    /// `shared`, once something has asked for it. A wipe at launch comes first and has no row to let go of
    /// (`releaseRows`), so it doesn't build one.
    private(set) static var existing: TrainCoordinator?

    /// Presented full screen while set.
    var live: SessionController?

    /// Presentation only. Never retain a controller (or its mutable rows) after its cover closes.
    struct WorkoutPosition {
        let binding: TrainSyncService.Binding
        let session: UUID
        let exercise: UUID?
        let offset: CGFloat
        let lastSet: UUID?
    }

    @ObservationIgnored private var position: WorkoutPosition?

    func remember(_ controller: SessionController, exercise: UUID?, offset: CGFloat, lastSet: UUID?) {
        guard live === controller, controller.isUnderway, controller.openedAs == sync.binding else { return }
        position = WorkoutPosition(binding: sync.binding, session: controller.id, exercise: exercise, offset: offset, lastSet: lastSet)
    }

    func position(for controller: SessionController) -> WorkoutPosition? {
        guard live === controller, controller.isUnderway, controller.openedAs == sync.binding,
              let position, position.binding == sync.binding, position.session == controller.id else { return nil }
        return position
    }
    /// A workout `open` presents once the start sheet has gone, not `live` yet. The wipe, the demo's discard and an
    /// account change let go of it as they do of `live`: it never appears over rows they deleted, or after its account.
    private(set) var opening: SessionController?
    @ObservationIgnored private(set) var presenting: Task<Void, Never>?
    /// Shown after Finish, over whatever screen the user returns to.
    var summary: FinishSummary?
    var showsStart = false
    // External launchers bypass the tab shell. The account-scoped presenter holds the recording itself.
    @ObservationIgnored var resumeRecording: (@MainActor () -> Bool)?
    @ObservationIgnored var recordingReturnID: (@MainActor () -> UUID?)?
    @ObservationIgnored var endRecording: (@MainActor () -> Void)?

    private func releaseRecording() {
        resumeRecording = nil
        recordingReturnID = nil
        endRecording?()
        endRecording = nil
    }

    let sync: TrainSyncService
    let library: TrainLibrary
    /// The in-progress session, presented or not ("Workout in progress · 23 min").
    private(set) var active: LocalSession? {
        didSet { if (oldValue == nil) != (active == nil) { onActiveChange?(active != nil) } }
    }
    /// The home-screen quick action says Start or Resume (`WorkoutLauncher`).
    @ObservationIgnored var onActiveChange: ((Bool) -> Void)?

    /// The workout's Live Activity; `nil` in tests, or their recorder.
    private let liveActivity: (any WorkoutLiveActivity)?
    /// The live session's "now" and waits (the undo window, the jump to the next exercise).
    private let clock: AppClock
    var now: Date { clock.now() }
    /// Profile → Training → Jump to next exercise, read when a jump is due; tests replace it.
    @ObservationIgnored var jumpToNext: @MainActor () -> Bool = { Settings.shared.jumpToNextExercise }
    /// List or Focused for a controller about to be built. Flag off or absent: List, whatever Profile says (L5). Tests
    /// replace it.
    @ObservationIgnored var sessionLayout: @MainActor () -> SessionLayout = {
        SessionLayout.effective(flagOn: AppEnvironment.live.flags.isOn(.focusedSession), stored: Settings.shared.sessionLayout)
    }
    /// Usage analytics' door (`Analytics.track`); RyftApp connects the live graph's, tests and previews send nothing.
    @ObservationIgnored var analytics: @MainActor (AnalyticsEvent) -> Void = { _ in }

    /// `liveActivity`: tests' recorder; nil means the system's, or none without `liveActivities`.
    init(sync: TrainSyncService? = nil, library: TrainLibrary? = nil, liveActivities: Bool = true,
         clock: AppClock = SystemClock(), liveActivity: (any WorkoutLiveActivity)? = nil) {
        self.sync = sync ?? .shared
        self.library = library ?? .shared
        self.clock = clock
        self.liveActivity = liveActivity ?? (liveActivities ? RestActivityController.shared : nil)
        active = self.sync.store.activeSession()
        // An activity left from a workout that's over (or an older version) goes. `self.`: the parameter of the same
        // name is nil in the app, where the stored property holds the system's controller.
        self.liveActivity?.endAll(except: active?.id)
    }

    // MARK: quick start

    /// What a start from outside the Train screens asks for.
    enum QuickStart: String, CaseIterable, Sendable {
        /// Today's plan day when there is one, else an empty session.
        case auto
        case empty
        /// The last completed workout again.
        case repeatLast
    }

    /// What `quickStart` did.
    enum QuickStartOutcome: Equatable {
        case resumed, plan, empty, repeated, accountChanged
    }

    /// Every "start a workout" entry point (Today, quick actions, App Intents, the control):
    /// a session in progress is resumed, never a second one started; otherwise today's plan
    /// day, an empty session, or the last workout again (empty when there's none).
    @discardableResult
    func quickStart(_ kind: QuickStart = .auto) async -> QuickStartOutcome {
        let binding = sync.binding
        if resumeRecording?() == true { return .resumed }
        refreshActive()
        if active != nil {
            resume()
            return .resumed
        }
        // The cached plan day has no date: one from another day is asked for again first.
        var planned = library.today != nil
        if planned, kind == .auto, library.todayIsStale() {
            planned = await library.refreshToday() && library.today != nil
            guard binding == sync.binding else { return .accountChanged }
            if resumeRecording?() == true { return .resumed }
            refreshActive()
            if active != nil {
                resume()
                return .resumed
            }
        }
        switch kind {
        case .auto where planned:
            startFromToday()
            return .plan
        case .repeatLast:
            let last = await library.lastSession()
            guard binding == sync.binding else { return .accountChanged }
            if resumeRecording?() == true { return .resumed }
            refreshActive()
            if active != nil {
                resume()
                return .resumed
            }
            if let last {
                repeatAvailableExercises(last)
                return .repeated
            }
            startEmpty()
            return .empty
        case .auto, .empty:
            startEmpty()
            return .empty
        }
    }

    private var store: TrainStore { sync.store }

    // MARK: starting

    /// Capture the owner with the new id. In the demo the id goes on the list before the factory saves the row
    /// (ADR 0019).
    private func newSessionIdentity() -> (UUID, String?) {
        let id = UUID()
        return (id, sync.sessionStarting(id))
    }

    private func start(_ s: LocalSession) {
        active = s
        open(s)
        analytics(.featureUsed(.trainSessionStarted))
    }

    func startFromToday() {
        guard let today = library.today else { return }
        let (id, owner) = newSessionIdentity()
        start(SessionFactory.fromPlan(day: today.day, today: today, library: library.exercises, id: id, owner: owner,
                                      in: store))
    }

    func start(day: PlanDay) {
        let today = library.today?.day.id == day.id ? library.today : nil
        let (id, owner) = newSessionIdentity()
        start(SessionFactory.fromPlan(day: day, today: today, library: library.exercises, id: id, owner: owner, in: store))
    }

    func startEmpty() {
        let (id, owner) = newSessionIdentity()
        start(SessionFactory.empty(id: id, owner: owner, in: store))
    }

    @discardableResult
    func repeatSession(_ last: TrainSession, skipping: Set<UUID> = []) -> SessionFactory.RepeatResult {
        let result = SessionFactory.repeating(last, resolve: library.exercise(id:), skipping: skipping,
                                              identity: newSessionIdentity, in: store)
        if case .session(let session) = result { start(session) }
        return result
    }

    func repeatSession(resolution: SessionFactory.RepeatResolution) {
        start(SessionFactory.repeating(resolution: resolution, identity: newSessionIdentity, in: store))
    }

    /// Quick starts and the original Train sheet have no missing-exercise prompt.
    func repeatAvailableExercises(_ last: TrainSession) {
        if case .missing(let missing) = repeatSession(last) {
            repeatSession(last, skipping: Set(missing.map(\.id)))
        }
    }

    // MARK: presenting

    /// Opens the workout in progress (Today/Strain banner, Live Activity "Done").
    func resume() {
        refreshActive()
        guard let s = active else { return }
        open(s)
    }

    private func open(_ s: LocalSession) {
        if position?.session != s.id { position = nil }
        dropOpening(releasing: false)
        let controller = (live?.session.id == s.id ? live : nil)
            ?? SessionController(session: s, sync: sync, liveActivity: liveActivity, clock: clock, library: library,
                                 layout: sessionLayout())
        controller.jumpToNext = jumpToNext
        if live !== controller { live?.stop() }
        // The start sheet must be gone before the full-screen session can appear.
        guard showsStart else {
            live = controller
            return
        }
        showsStart = false
        opening = controller
        presenting = Task { [weak self, clock] in
            try? await clock.sleep(for: .milliseconds(450))
            // Still its turn: a wipe, the demo's discard, an account change or another workout drops it (`dropOpening`).
            guard let self, opening === controller else { return }
            opening = nil
            presenting = nil
            live = controller
        }
    }

    /// Lets go of the workout `open` hasn't presented yet: released when its rows go (it reads them on its ticker),
    /// stopped otherwise. One that is `live` as well is left to `live`'s own handling.
    private func dropOpening(releasing: Bool) {
        presenting?.cancel()
        presenting = nil
        guard let controller = opening else { return }
        opening = nil
        guard controller !== live else { return }
        if releasing { controller.release() } else { controller.stop() }
    }

    /// Minimise: back to the app, the session keeps running.
    func close() {
        live = nil
    }

    func refreshActive() {
        active = Self.activeSession(in: sync)
    }

    private static func activeSession(in sync: TrainSyncService) -> LocalSession? {
        sync.store.activeSession { mayShow($0, in: sync) }
    }

    /// The one owner rule for resuming a workout and for Direction's cover (`DirectionLiveWorkout.admits`), beside the
    /// store's read scope. Auth publishes a new owner separately from the account-change hook: a known old owner stays
    /// out even while its rows are still present. Unbound legacy rows retain the store's read policy, and so does Demo
    /// data: it is no account switch, so the account's workout that went on during the demo stays (AC9).
    static func mayShow(_ session: LocalSession, in sync: TrainSyncService) -> Bool {
        let current = sync.binding.owner
        let owner = sync.owner(of: session)
        return owner == nil || owner == current || current == TrainSyncService.demoOwner
    }

    /// `ryft://train/session` from the Live Activity (`ryft://train/session/<id>`
    /// is a deep link to a logged session, for `DeepLinkRouter`). Only resumes: a link (any app
    /// can open one) never starts a workout.
    func handle(_ url: URL) -> Bool {
        if url.scheme == "ryft", url.host == "recording" {
            // Consume stale taps without falling through to strength or opening a newer recording.
            if let id = OutdoorActivityAttributes.returnID(for: url), recordingReturnID?() == id {
                _ = resumeRecording?()
            }
            return true
        }
        guard url.scheme == "ryft", url.host == "train", url.path == "/session" || url.path.isEmpty else { return false }
        WorkoutLauncher.resume(coordinator: self)
        return true
    }

    /// In the wipe's own turn (`AuthService.wipeSharedLocalData`), before anything draws again: the workout's screen
    /// and the in-progress banner let go of the rows the store just deleted. On iOS 18 and 26 reading a deleted row's
    /// exercises or sets is a fatal error, whatever was read before the delete, and the rest timer reads them twice a
    /// second. `accountChanged()` still follows, from the app's account-change handler a runloop later.
    func releaseRows() {
        releaseRecording()
        position = nil
        dropOpening(releasing: true)
        live?.release()
        live = nil
        active = nil
    }

    /// Signed out or another account: the previous account's workout closes (it stays stored
    /// for that account) and leaves the lock screen.
    func accountChanged() {
        releaseRecording()
        position = nil
        // The upload queue's replay first: nothing of the previous account's may land after this.
        sync.accountChanged()
        dropOpening(releasing: false)
        live?.stop()
        live = nil
        summary = nil
        showsStart = false
        liveActivity?.end()
        refreshActive()
    }

    // MARK: the demo's workouts (ADR 0019)

    /// What ending the demo would discard: the sessions started in it that the store still has, in progress or
    /// finished. Nil: nothing (no confirmation). Throws when the list names sessions and the store can't be read: then
    /// nothing is known, and the exit mustn't run (review R12). Computed each time, never stored.
    func demoWorkouts() throws -> DemoWorkouts? {
        let sessions = try sync.fetchDemoSessions()
        return sessions.isEmpty ? nil : DemoWorkouts(count: sessions.count)
    }

    /// Whether the demo's list names a session: Profile's VoiceOver hint. Observable, and no fetch.
    var hasDemoWorkouts: Bool { sync.hasDemoSessions }

    /// The demo ends (`ProfileViewModel.endDemo`, the launch sweep): its live workout stops and leaves the lock
    /// screen, then every session started in it goes, with its ops and from the library's caches (the session list,
    /// exercise histories). Nothing is sent. An account's workout, even one that went on during the demo, isn't on the
    /// list and stays. Nothing is fetched while the list is empty. What's
    /// open is checked against the list itself, not against what the store found. `false`: the store couldn't be read,
    /// and nothing changed (the exit leaves Demo data on).
    @discardableResult
    func discardDemoWorkouts() -> Bool {
        guard sync.hasDemoSessions else { return true }
        let ids = Set(sync.demoSessionIDs)
        guard let sessions = try? sync.fetchDemoSessions() else { return false }
        if let id = position?.session, ids.contains(id) { position = nil }
        if let opening, ids.contains(opening.id) { dropOpening(releasing: true) }
        if let live, ids.contains(live.session.id) {
            // Tickers, the advance and the undo first: nothing of it runs on a deleted row. Released, as by the wipe
            // (`releaseRows`): the cover may still be on its way out, and its screen draws none of the rows that go.
            live.release()
            self.live = nil
        }
        if let active, ids.contains(active.id) {
            liveActivity?.end()
            self.active = nil
        }
        if let summary, ids.contains(summary.sessionID) { self.summary = nil }
        sync.discardDemoSessions(sessions)
        library.forgetSessions(ids)
        refreshActive()
        return true
    }

    /// RyftApp at launch: the list's one-time seed (`TrainSyncService.seedDemoSessions`, never without protected data),
    /// then the sweep. With Demo data off the demo ended outside its switch (Debug launch arguments, `defaults write`),
    /// or the seed just listed what a demo before the list left, so its workouts go without asking. A kill inside the
    /// switch's exit leaves Demo data on, so that launch is still in the demo.
    func demoAtLaunch(demoMode: Bool, signedIn: Bool, protectedDataAvailable: Bool) {
        sync.seedDemoSessions(signedIn: signedIn, protectedDataAvailable: protectedDataAvailable)
        if !demoMode { discardDemoWorkouts() }
        sync.requeueOrphans()
    }

    // MARK: ending

    func finish(_ controller: SessionController, bodyweightKg: Double? = nil, export: WorkoutHealthExport? = nil,
                ifCurrent: @MainActor () -> Bool = { true }) async {
        // A second tap while the first one finishes changes nothing.
        guard controller.phase != .finishing, controller.phase != .completed else { return }
        let sessionID = controller.id
        let binding = sync.binding
        let result = await controller.finish(bodyweightKg: bodyweightKg)
        guard controller.phase == .completed else { return }
        guard sync.binding == binding, ifCurrent(), let s = sync.store.session(id: sessionID) else { return }
        refreshActive()
        // Shown over the session; Done closes both (`summaryDone`).
        summary = FinishSummary(sessionID: sessionID, completed: result)
        // To Apple Health, if you turned that on, once it is complete here.
        if s.status == .completed, let end = s.endedAt {
            await (export ?? .shared).save(sessionID: sessionID, start: s.startedAt, end: end) {
                sync.binding == binding && ifCurrent() && sync.store.session(id: sessionID) != nil
            }
        }
        guard sync.binding == binding, ifCurrent() else { return }
        await library.sessionCompleted()
    }

    func summaryDone() {
        summary = nil
        live = nil
    }

    /// Anything but `discarded` (`TrainSyncService.discard`: blocked, or not saved): the workout stays open, and the
    /// screen says why.
    @discardableResult
    func discard(_ controller: SessionController) -> TrainSyncService.DiscardOutcome {
        guard !controller.isFinishing else { return .blocked }
        let outcome = controller.discard()
        guard outcome == .discarded else { return outcome }
        live = nil
        active = nil
        return outcome
    }
}

/// The workouts ending the demo would discard (`TrainCoordinator.demoWorkouts`): what the confirmation counts.
struct DemoWorkouts: Equatable, Sendable {
    /// Started in the demo and still stored, in progress or finished.
    let count: Int
}

/// What the summary sheet shows: the server's answer, or "will sync".
struct FinishSummary: Identifiable {
    let sessionID: UUID
    var completed: TrainSession?
    var id: UUID { sessionID }
}

/// Keeps the screen awake while a workout is open.
struct KeepsScreenAwake: ViewModifier {
    func body(content: Content) -> some View {
        content
            .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}

// MARK: - previews

/// In-memory Train objects shared by previews (no SwiftData on disk, no server).
@MainActor
enum TrainPreview {
    static let store = TrainStore(inMemory: true)
    /// Demo data's binding and an open gate: previews upload to the mock as demo data does.
    static let sync: TrainSyncService = {
        let sync = TrainSyncService(store: store, remote: { MockTrainSource.shared }, owner: { TrainSyncService.demoOwner },
                                    monitorsNetwork: false)
        sync.gate = { _ in nil }
        return sync
    }()
    static let library = TrainLibrary.preview(store: store, outbox: sync)
    static let coordinator = TrainCoordinator(sync: sync, library: library)

    /// The live session preview's controller (no Live Activity from previews).
    static func liveController() -> SessionController {
        let s = store.activeSession() ?? MockTrain.liveSession(in: store)
        coordinator.refreshActive()
        return SessionController(session: s, sync: sync, liveActivity: nil, library: library)
    }
}

// MARK: - starting from outside the app's screens

/// Quick actions, App Intents (Siri, Shortcuts, Spotlight, the Action Button) and the Control
/// Center control: each lands in `TrainCoordinator.quickStart`, but only once the tabs are on
/// screen for an account (or demo data). Asked for earlier (the session being restored on a cold
/// launch, onboarding or the Health explanation still showing), it waits for the tabs; signing
/// out or another account drops it.
@MainActor
enum WorkoutLauncher {
    /// Set by `RyftApp`: a signed-in account or demo data; the session still being restored.
    static var hasAccount: () -> Bool = { false }
    static var isRestoring: () -> Bool = { false }
    /// The tabs are on screen (`RootView`), not onboarding or the Health explanation.
    private(set) static var tabsVisible = false
    private static var pending: TrainCoordinator.QuickStart?

    static func start(_ kind: TrainCoordinator.QuickStart, coordinator: TrainCoordinator? = nil) async {
        if hasAccount(), tabsVisible {
            pending = nil
            await (coordinator ?? .shared).quickStart(kind)
        } else if hasAccount() || isRestoring() {
            pending = kind
        }
    }

    /// Opens the workout in progress (the Live Activity, Siri's "resume"); `false` without one.
    @discardableResult
    static func resume(coordinator: TrainCoordinator? = nil) -> Bool {
        let c = coordinator ?? .shared
        guard hasAccount(), tabsVisible else { return false }
        if c.resumeRecording?() == true { return true }
        c.refreshActive()
        guard c.active != nil else { return false }
        c.resume()
        return true
    }

    /// The tabs appeared: a start that waited for them runs now.
    static func tabsAppeared(coordinator: TrainCoordinator? = nil) async {
        tabsVisible = true
        guard let kind = pending else { return }
        pending = nil
        await start(kind, coordinator: coordinator)
    }

    static func tabsDisappeared() {
        tabsVisible = false
    }

    /// Signed out (also a restore that ended signed out), or another account: nothing carries over.
    static func discardPending() {
        pending = nil
    }

    // MARK: home-screen quick actions

    static let startType = "dev.timkrebs.ryft.workout.start"
    static let resumeType = "dev.timkrebs.ryft.workout.resume"

    /// "Start workout", or "Resume workout" while one runs.
    static func updateShortcutItems(resume: Bool) {
        let item = resume
            ? UIApplicationShortcutItem(type: resumeType, localizedTitle: String(localized: "Resume workout"),
                                        localizedSubtitle: nil, icon: UIApplicationShortcutIcon(systemImageName: "play.fill"))
            : UIApplicationShortcutItem(type: startType, localizedTitle: String(localized: "Start workout"),
                                        localizedSubtitle: nil, icon: UIApplicationShortcutIcon(systemImageName: "dumbbell.fill"))
        UIApplication.shared.shortcutItems = [item]
    }

    /// `true` when the item was ours.
    static func handle(_ item: UIApplicationShortcutItem, coordinator: TrainCoordinator? = nil) -> Bool {
        guard item.type == startType || item.type == resumeType else { return false }
        // Resume or start: `quickStart` resumes whatever is running either way.
        Task { await start(.auto, coordinator: coordinator) }
        return true
    }
}

/// UIKit's half of the quick actions: the one that launched the app, and later ones.
@MainActor
final class QuickActionSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // A link, a notification, a quick action or Handoff opened the app: what it opens comes at once, without the
        // launch sequence (ADR 0017). Routing is unchanged.
        if connectionOptions.carriesPurpose { LaunchInterruptions.post(.purposeLaunch) }
        guard let item = connectionOptions.shortcutItem else { return }
        _ = WorkoutLauncher.handle(item)
    }

    func windowScene(_ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem,
                     completionHandler: @escaping (Bool) -> Void) {
        completionHandler(WorkoutLauncher.handle(shortcutItem))
    }
}

// MARK: - App Intents (Siri, Shortcuts, Spotlight, the Action Button)

/// Which workout an intent starts.
enum WorkoutChoice: String, AppEnum {
    case today, empty, repeatLast

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Workout")
    static let caseDisplayRepresentations: [WorkoutChoice: DisplayRepresentation] = [
        .today: DisplayRepresentation(title: "Today's plan"),
        .empty: DisplayRepresentation(title: "Empty workout"),
        .repeatLast: DisplayRepresentation(title: "Repeat last workout"),
    ]

    var quickStart: TrainCoordinator.QuickStart {
        switch self {
        case .today: return .auto
        case .empty: return .empty
        case .repeatLast: return .repeatLast
        }
    }
}

struct StartStrengthWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "Start strength workout"
    static let description = IntentDescription("Starts a strength workout in RYFT: today's plan, an empty workout or your last one again. A workout in progress is resumed.")
    static let openAppWhenRun = true
    static let authenticationPolicy = IntentAuthenticationPolicy.requiresAuthentication

    @Parameter(title: "Workout")
    var workout: WorkoutChoice?

    init() {}

    init(workout: WorkoutChoice?) {
        self.workout = workout
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        await WorkoutLauncher.start(workout?.quickStart ?? .auto)
        return .result()
    }
}

struct ResumeWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "Resume workout"
    static let description = IntentDescription("Opens the strength workout in progress in RYFT.")
    static let openAppWhenRun = true
    static let authenticationPolicy = IntentAuthenticationPolicy.requiresAuthentication

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        if WorkoutLauncher.resume() { return .result(dialog: "Here's your workout.") }
        return .result(dialog: "No workout is running. Say “Start a RYFT workout” to start one.")
    }
}

/// The Control Center / Lock Screen control's action. Keep identical to
/// `RyftWidgets/OpenWorkoutIntent.swift`: the control (in the widget extension) runs it, and
/// with `openAppWhenRun` the system performs it here, in the app, by its type name.
struct OpenWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "Start or resume workout"
    static let openAppWhenRun = true
    static let isDiscoverable = false
    static let authenticationPolicy = IntentAuthenticationPolicy.requiresAuthentication

    @MainActor
    func perform() async throws -> some IntentResult {
        await WorkoutLauncher.start(.auto)
        return .result()
    }
}

/// "Start a RYFT workout", "Resume my RYFT workout".
struct RyftShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartStrengthWorkoutIntent(),
                    phrases: ["Start a \(.applicationName) workout",
                              "Start a strength workout in \(.applicationName)"],
                    shortTitle: "Start workout", systemImageName: "dumbbell.fill")
        AppShortcut(intent: ResumeWorkoutIntent(),
                    phrases: ["Resume my \(.applicationName) workout"],
                    shortTitle: "Resume workout", systemImageName: "play.fill")
    }
}

// MARK: - Apple Health (opt-in)

/// "Save strength workouts to Apple Health": off until you say so. Asked once at the end of
/// the first completed workout, and in Profile → Data. Turning it on asks iOS for write access
/// to workouts only; RYFT then writes one `HKWorkout` per completed session and nothing else,
/// not when the watch recorded the session itself, and never in demo mode.
@MainActor
@Observable
final class WorkoutHealthExport {
    static let shared = WorkoutHealthExport(health: HealthKitManager.shared, defaults: .standard)
    static let keyPrefix = "health.saveWorkouts."
    /// How far back a later watch workout still replaces RYFT's.
    static let tidyWindow: TimeInterval = 3 * 24 * 3_600

    enum Choice: String {
        case on, off
    }

    private let health: HealthStore
    private let defaults: UserDefaults
    private let account: () -> String?
    private let isDemo: () -> Bool
    /// Profile binds the preference write to the account and edit that asked for permission.
    private let canWriteChoice: @MainActor () -> Bool
    /// Bumped on every change and when the app comes back (iOS may have changed the access
    /// meanwhile), so readers of `choice` and `canWrite` update.
    private var revision = 0
    @ObservationIgnored private var choiceRevision = 0
    /// Turning it on was refused by iOS (now, or earlier, so it showed no sheet).
    private(set) var refused = false
    @ObservationIgnored private var saving: Set<UUID> = []

    init(health: HealthStore, defaults: UserDefaults, account: (() -> String?)? = nil, isDemo: (() -> Bool)? = nil,
         canWriteChoice: @escaping @MainActor () -> Bool = { true }) {
        self.health = health
        self.defaults = defaults
        self.account = account ?? { AccountScope.current(defaults) }
        self.isDemo = isDemo ?? { Settings.shared.demoMode }
        self.canWriteChoice = canWriteChoice
    }

    private var key: String { Self.keyPrefix + (account() ?? "signed-out") }

    /// `nil`: not asked yet. Per account.
    var choice: Choice? {
        _ = revision
        return defaults.string(forKey: key).flatMap(Choice.init(rawValue:))
    }

    var isOn: Bool { choice == .on }
    /// iOS allows it (Health → Sharing → Apps → RYFT → Workouts).
    var canWrite: Bool {
        _ = revision
        return health.canWriteWorkouts
    }
    /// What the switch shows: on, and still allowed in iOS.
    var isWriting: Bool { isOn && canWrite }
    /// Where to allow it: refused when turned on, or the access was taken away since.
    var needsAccess: Bool { refused || (isOn && !canWrite) }
    /// The first summary asks (Apple Health on this device, nothing chosen yet).
    var shouldAsk: Bool { choice == nil && health.isAvailable }

    private func set(_ choice: Choice) -> Bool {
        guard canWriteChoice() else { return false }
        defaults.set(choice.rawValue, forKey: key)
        revision += 1
        return true
    }

    /// Asks iOS for write access to workouts; on only when granted. `false` otherwise.
    @discardableResult
    func turnOn(ifCurrent: (() -> Bool)? = nil) async -> Bool {
        guard ifCurrent?() != false, canWriteChoice() else { return false }
        let originalKey = key
        choiceRevision += 1
        let originalRevision = choiceRevision
        let granted = (try? await health.requestWorkoutWriteAccess()) ?? false
        if let ifCurrent {
            guard ifCurrent(), key == originalKey, choiceRevision == originalRevision else { return false }
        }
        guard set(granted ? .on : .off) else { return false }
        refused = !granted
        return granted
    }

    /// Off, and the first summary's "Not now" (not asked again; Profile still has the switch).
    func turnOff() {
        guard canWriteChoice() else { return }
        choiceRevision += 1
        guard set(.off) else { return }
        refused = false
    }

    /// After a completed session: written when on and still allowed in iOS, once per session.
    func save(sessionID: UUID, start: Date, end: Date, ifCurrent: @MainActor () -> Bool = { true }) async {
        let originalAccount = account()
        let originalChoice = choice
        guard originalChoice == .on, !isDemo(), health.canWriteWorkouts, end > start, !saving.contains(sessionID), ifCurrent() else { return }
        saving.insert(sessionID)
        defer { saving.remove(sessionID) }
        do {
            let result = try await health.saveStrengthWorkout(sessionID: sessionID, start: start, end: end) {
                ifCurrent() && account() == originalAccount && choice == originalChoice && !isDemo() && health.canWriteWorkouts
            }
            if result != .saved { TrainStore.log.info("Workout not written to Apple Health again: \(String(describing: result), privacy: .public)") }
        } catch is CancellationError {
            return
        } catch {
            TrainStore.log.notice("Workout not saved to Apple Health: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// The app came back: the switch follows what iOS allows now, and a watch workout that
    /// arrived after the session replaces RYFT's in Fitness.
    func appBecameActive(now: Date) async {
        revision += 1
        guard isWriting, !isDemo() else { return }
        do {
            let removed = try await health.removeOwnWorkoutsRecordedElsewhere(since: now.addingTimeInterval(-Self.tidyWindow))
            if removed > 0 { TrainStore.log.info("Removed \(removed) RYFT workouts the watch recorded too") }
        } catch {
            TrainStore.log.notice("Apple Health tidy failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// The sign-out wipe: every account's choice on this phone.
    static func wipe(defaults: UserDefaults) {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(keyPrefix) {
            defaults.removeObject(forKey: key)
        }
    }
}
