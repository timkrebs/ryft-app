// The process's one launch sequence (ADR 0017): `RyftApp` owns it for the life of the process, so a re-created scene
// or a second one reads the same, already terminal, sequence and nothing plays twice. It stores the pure
// `LaunchSequence`, records events at the clock's time, and refreshes `phase` on each event and at each deadline; it
// never writes per frame (the overlay renders `sequence` inside a `TimelineView`).
import Foundation
import Observation
import os
import SwiftUI
import UIKit
import UserNotifications

@MainActor
@Observable
final class LaunchSequenceModel {
    @ObservationIgnored let scorePlayback = DirectionScorePlayback()
    @ObservationIgnored let welcomePlayback = DirectionWelcomePlayback()
    private(set) var sequence: LaunchSequence
    /// `sequence.phase(at: clock.now())`, refreshed on each event and at each `nextChange`. Nothing else sets it.
    private(set) var phase: LaunchSequence.Phase
    /// `sequence.ending(at:)`, refreshed with `phase`: nil while armed or playing.
    private(set) var ending: LaunchSequence.Ending?

    /// Armed, playing and throughout the reveal fade: the root is hidden from VoiceOver, takes no taps, and counts as unseen (`launchCoversRoot`).
    var coversRoot: Bool { sequence.covers(phase) }
    /// The overlay is in the hierarchy.
    var isOnScreen: Bool { coversRoot || phase == .handingOff }
    /// The overlay's timeline runs.
    var isAnimating: Bool { phase == .playing || phase == .handingOff }

    // MARK: the matched move (design.md §P4-7, launch-design.md §7.5)

    /// Today's header lock-up in the window's space, as its targets report it (`launchHandOffTarget`) while the launch
    /// is on screen. During a move a target that goes keeps its last frame, so the lock-up still lands somewhere.
    private(set) var targets: [LaunchHandOffRole: CGRect] = [:]

    /// A target's frame, or `nil` when it left the hierarchy. Only while the launch is on screen; the sequence takes
    /// whether a mark is there until the hand-off starts.
    func register(_ role: LaunchHandOffRole, _ frame: CGRect?) {
        guard isOnScreen else { return }
        if sequence.isReveal {
            guard sequence.variant == .reveal, role == .wordmark else { return }
            registerWordmark(frame)
            return
        }
        if let frame {
            if targets[role] != frame { targets[role] = frame }
        } else if !(phase == .handingOff && movesMark), targets[role] != nil {
            targets[role] = nil
        }
        guard role == .mark else { return }
        let now = clock.now()
        let before = sequence
        sequence.setMarkTarget(targets[.mark] != nil, at: now)
        // The hand-off's length (and so the deadline after it) follows the decision.
        if sequence != before { refresh(at: now) }
    }

    /// The host checks window visibility. Only a finite, nonempty frame present before lift-off
    /// can be used. In flight, never retarget the art or restart a fade on repeated layout callbacks.
    private func registerWordmark(_ frame: CGRect?) {
        let target = frame.flatMap { rect -> CGRect? in
            guard rect.origin.x.isFinite, rect.origin.y.isFinite, rect.size.width.isFinite, rect.size.height.isFinite,
                  rect.size.width > 0, rect.size.height > 0, rect.maxX.isFinite, rect.maxY.isFinite else { return nil }
            return rect
        }
        guard target != targets[.wordmark] else { return }
        let now = clock.now()
        let before = sequence
        switch sequence.phase(at: now) {
        case .armed, .playing:
            targets[.wordmark] = target
            sequence.setMarkTarget(target != nil, at: now)
        case .handingOff:
            guard sequence.movesMark, sequence.landingLostAt == nil else { return }
            sequence.setMarkTarget(false, at: now)
        case .done, .skipped:
            return
        }
        if sequence != before { refresh(at: now) }
    }

    /// The mark flies into the header instead of fading (`LaunchSequence.movesMark`, decided at the hand-off).
    var movesMark: Bool { sequence.movesMark }
    /// `launchRevealsRoot`: Today is not revealed yet, covered or with the lock-up still in flight. Equal to `coversRoot`
    /// without a move; with one it holds until `done`. The gauge's entrance waits for it (L25).
    var revealsRoot: Bool { coversRoot || (phase == .handingOff && movesMark) }
    /// The overlay draws the lock-up in flight: the header's own stays at opacity 0 until `done`.
    var hidesHandOffTargets: Bool { phase == .handingOff && movesMark }

    /// What the model marks for performance-profiler (launch-design §9.2), as values: each goes to `Signposts.launch`
    /// when `signposts` is on, and to `marks` either way.
    enum Mark: Equatable, Sendable {
        /// `launch-decision`, with `LaunchDecision.signpostName`.
        case decision(String)
        /// The `launch-sequence` interval begins: the first `.active`, `armed -> playing`. It covers what the user waits
        /// through, the wait for the overlay's first frame included.
        case began
        /// `launch-first-frame`: the overlay's first frame and time origin for the selected artwork.
        case firstFrame
        /// `launch-handoff`: emitted once as playing ends. Direction stays modal throughout this transition,
        /// including when the deadline task wakes late. Background dismissal does not emit it.
        case handOff
        /// The `launch-sequence` interval ends, with `Ending.signpostName`.
        case ended(String)
    }

    @ObservationIgnored private let clock: AppClock
    @ObservationIgnored private let signposts: Bool
    /// Every mark, whether or not `signposts` sends it to the system: the tests' window on the signposts.
    @ObservationIgnored private let marks: ((Mark) -> Void)?
    /// The one wait for the next deadline; a new event replaces it, a terminal phase leaves none.
    @ObservationIgnored private var deadline: Task<Void, Never>?
    /// `began` was marked and `ended` not yet.
    @ObservationIgnored private var intervalOpen = false
    @ObservationIgnored private var interval: OSSignpostIntervalState?

    @ObservationIgnored private var report: ((LaunchMeasurement) -> Void)?
    @ObservationIgnored private var removedAt: Date?
    @ObservationIgnored private var reportDeadline: Date?

    // Stable environment values for the process. A skipped reveal can still be waiting for its content sample.
    @ObservationIgnored private(set) lazy var readyAction = LaunchReadyAction(isPending: { [weak self] in
        self?.needsReadiness == true
    }) { [weak self] in self?.send(.contentReady) }
    @ObservationIgnored private(set) lazy var interruptAction = LaunchInterruptAction { [weak self] in self?.send(.interrupted($0)) }

    private var needsReadiness: Bool {
        sequence.contentReadyAt == nil && ((sequence.isReveal && isOnScreen) || report != nil)
    }

    convenience init(context: LaunchContext, clock: AppClock, signposts: Bool = true, holdForTapTest: Bool = false,
                     processStart: Date, arguments: [String]? = nil,
                     report: @escaping (LaunchMeasurement) -> Void) {
        let decision = LaunchPolicy.decide(context)
        #if DEBUG
        // Explicit playback previews the reveal even after a slow debugger launch. Never publish preview timings.
        let args = arguments ?? ProcessInfo.processInfo.arguments
        if case .play(let variant) = decision, variant.isReveal, context.override == .play,
           zip(args, args.dropFirst()).contains(where: { $0 == "-\(LaunchContext.overrideKey)" && $1 == "play" }) {
            let playback: LaunchSequence.Variant = args.contains("-RyftPreviewReducedLaunch") ? .revealReduced : variant
            self.init(decision: .play(playback), clock: clock, signposts: false,
                      holdForTapTest: playback == .reveal && holdForTapTest, processStart: playback == .reveal ? processStart : nil)
            if playback == .revealReduced {
                sequence.previewsFromFirstFrame = true
                refresh(at: clock.now())
            }
            return
        }
        #endif
        self.init(decision: decision, clock: clock, signposts: signposts, holdForTapTest: holdForTapTest,
                  processStart: processStart, report: context.usesReveal && !context.launchedInBackground ? report : nil)
    }

    init(decision: LaunchDecision, clock: AppClock, signposts: Bool = true, holdForTapTest: Bool = false,
         processStart: Date? = nil, report: ((LaunchMeasurement) -> Void)? = nil, marks: ((Mark) -> Void)? = nil) {
        self.clock = clock
        self.signposts = signposts
        self.marks = marks
        // A process launched into the background (HealthKit delivery, BG task) measures nothing, now or once it is foregrounded.
        self.report = decision == .skip(.backgroundLaunch) ? nil : report
        let now = clock.now()
        let sequence = LaunchSequence(decision: decision, createdAt: now, holdForTapTest: holdForTapTest, processStart: processStart)
        self.sequence = sequence
        phase = sequence.phase(at: now)
        ending = sequence.ending(at: now)
        mark(.decision(decision.signpostName))
        Self.log.debug("launch: \(decision.signpostName, privacy: .public)")
        refresh(at: now)
    }

    func send(_ event: LaunchSequence.Event) {
        let now = clock.now()
        if event == .contentReady {
            // A delayed deadline task may still be queued when the first screen finally appears.
            if let reportDeadline, now >= reportDeadline { refresh(at: now) }
            guard needsReadiness else { return }
        }
        let waitedForFirstFrame = sequence.firstFrameAt == nil
        sequence.send(event, at: now)
        if waitedForFirstFrame, sequence.firstFrameAt != nil { mark(.firstFrame) }
        refresh(at: now, background: event == .scene(.background))
    }

    /// Skips have no removal value. Waiting for the other sample never keeps the cover in the hierarchy.
    private func measure(at now: Date, background: Bool) {
        guard let report else { return }
        if !isOnScreen, reportDeadline == nil {
            if phase == .done { removedAt = now }
            reportDeadline = now.addingTimeInterval(10)
        }
        guard background || (reportDeadline.map { now >= $0 || sequence.contentReadyAt != nil } ?? false) else { return }
        self.report = nil
        reportDeadline = nil
        func milliseconds(_ date: Date?) -> Int {
            date.map { Int(($0.timeIntervalSince(sequence.processStart) * 1000).rounded()) } ?? -1
        }
        report(LaunchMeasurement(content: milliseconds(sequence.contentReadyAt), removal: milliseconds(removedAt)))
    }

    /// Whether VoiceOver should move to the root now that it was uncovered (`LaunchHost` posts `ScreenChanged`): not
    /// when a sheet, system UI or the background ended the sequence, because that owns the focus.
    var movesFocusToRoot: Bool { !coversRoot && ending?.movesFocusToRoot == true }

    /// Takes the phase at `now`, marks the transitions, and waits for the next deadline (only one wait at a time).
    private func refresh(at now: Date, background: Bool = false) {
        let new = sequence.phase(at: now)
        let newEnding = sequence.ending(at: now)
        if newEnding != ending { ending = newEnding }
        if new != phase {
            let old = phase
            phase = new
            transition(from: old, to: new)
        }
        measure(at: now, background: background)
        deadline?.cancel()
        deadline = nil
        guard let next = sequence.nextChange(after: now) ?? reportDeadline else { return }
        deadline = Task { [weak self, clock] in
            // Measured here, not when scheduled: a clock that moved on meanwhile ends the wait at once.
            let wait = next.timeIntervalSince(clock.now())
            if wait > 0 {
                do { try await clock.sleep(for: .seconds(wait)) } catch { return }
            }
            guard !Task.isCancelled else { return }
            self?.refresh(at: clock.now())
        }
    }

    private func transition(from old: LaunchSequence.Phase, to new: LaunchSequence.Phase) {
        let what = "\(old.rawValue) -> \(new.rawValue)"
        Self.log.debug("launch: \(what, privacy: .public)")
        if new == .playing {
            intervalOpen = true
            mark(.began)
        }
        // A natural end whose wake-up runs 0.4 s late jumps `playing -> done`: the root was still handed over (review PR 3
        // row 15). Leaving `playing` happens once per run, so this marks once.
        if old == .playing, new == .handingOff || (new == .done && ending != .backgrounded) { mark(.handOff) }
        if new == .done || new == .skipped, intervalOpen {
            intervalOpen = false
            mark(.ended(ending?.signpostName ?? "none"))
        }
    }

    private func mark(_ mark: Mark) {
        if signposts {
            switch mark {
            case .decision(let name):
                Signposts.launch.emitEvent("launch-decision", "\(name, privacy: .public)")
            case .began:
                interval = Signposts.launch.beginInterval("launch-sequence", id: Signposts.launch.makeSignpostID())
            case .firstFrame:
                Signposts.launch.emitEvent("launch-first-frame")
            case .handOff:
                Signposts.launch.emitEvent("launch-handoff")
            case .ended(let name):
                if let interval { Signposts.launch.endInterval("launch-sequence", interval, "\(name, privacy: .public)") }
                interval = nil
            }
        }
        marks?(mark)
    }

    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "launch")
}

/// UIKit's way in (`QuickActionSceneDelegate`, which SwiftUI's environment never reaches). `RyftApp.init` points it at
/// the process's model; in the unit-test host it stays a no-op.
@MainActor
enum LaunchInterruptions {
    static var post: (LaunchInterruption) -> Void = { _ in }
}

extension UIScene.ConnectionOptions {
    /// The scene connects to show something specific: a URL or universal link, a user activity or Handoff, a quick
    /// action or a notification's response. The launch sequence yields to it (`.purposeLaunch`).
    var carriesPurpose: Bool {
        !urlContexts.isEmpty || !userActivities.isEmpty || handoffUserActivityType != nil
            || shortcutItem != nil || notificationResponse != nil
    }
}

/// Ends the launch sequence for a reason (`RootView`'s presentations). Wraps the closure because `@Entry` refuses a
/// bare one.
struct LaunchInterruptAction: Sendable {
    let action: @MainActor @Sendable (LaunchInterruption) -> Void

    init(_ action: @escaping @MainActor @Sendable (LaunchInterruption) -> Void = { _ in }) {
        self.action = action
    }

    @MainActor func callAsFunction(_ reason: LaunchInterruption) { action(reason) }
}

@MainActor
final class LaunchReadyAction {
    private let pending: () -> Bool
    private let deliver: () -> Void

    init(isPending: @escaping () -> Bool, signal: @escaping () -> Void) {
        pending = isPending
        deliver = signal
    }

    var isPending: Bool { pending() }

    func signal() {
        // Another screen may have supplied the sample between onAppear and the next display refresh.
        if isPending { deliver() }
    }
}

extension EnvironmentValues {
    @Entry var launchContentReady: LaunchReadyAction?

    /// The launch sequence covers the root until its hand-off: it takes no taps and is hidden from VoiceOver, and anything
    /// that plays once when first seen treats it like the background and plays at the hand-off (ADR 0017, 7).
    @Entry var launchCoversRoot = false
    /// The launch still reveals the root: `launchCoversRoot`, and while the mark flies into Today's header until the
    /// lock-up lands (`LaunchSequenceModel.revealsRoot`, design.md §P4-7). Today's gauge entrance waits for it.
    @Entry var launchRevealsRoot = false
    /// Ends the launch sequence early: a root sheet or cover is presenting.
    @Entry var launchInterrupt = LaunchInterruptAction()
}
