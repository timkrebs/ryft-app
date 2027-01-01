// The launch sequence's rules and timing as plain values (ADR 0017; docs/work/2026-11-16-nocturne/launch-design.md
// §5 and §6): whether a launch plays it (`LaunchPolicy`), and where a playing sequence is at any moment
// (`LaunchSequence`). Pure: the phase, the progress and the hand-off are functions of a date, so every rule is a row in
// a test. `LaunchSequenceModel` keeps one for the process and refreshes on events and deadlines; `LaunchOverlay` draws
// it. Foundation, plus SwiftUI only for `ScenePhase`.
import Foundation
import SwiftUI
import UIKit

/// Why a launch shows no sequence: decided at init (`LaunchPolicy`), or an event while it was still armed.
enum LaunchSkip: String, Sendable {
    /// The Ryft light system omits the animated mark (ADR 0031 §5).
    case designRyft
    /// Historical signpost value. Direction and a pending choice now use the reveal.
    case designDirection
    /// A HealthKit delivery, a background task, a silent push: nobody is looking.
    case backgroundLaunch
    /// A UI test, a screenshot run, `-RyftScreen`: any launch argument, or `-RyftLaunchSequence skip`.
    case harness
    /// A workout is open: its banner and cover come at once.
    case workoutActive
    /// The app went to the background less than 10 minutes ago (L9): an evicted app reopened feels like a return.
    case recentlyUsed
    /// The scene's first `.active` came more than `coldStartWindow` after init: a background launch opened later.
    case lateActivation
    /// Backgrounded before it played.
    case backgrounded
    /// A link, a notification, a quick action or Handoff opened the app (`UIScene.ConnectionOptions.carriesPurpose`).
    case purposeLaunch
    /// A root sheet or cover is presenting (`RootView.presentsSomething`).
    case presentation
}

/// What ends the sequence early from outside the scene's phase.
enum LaunchInterruption: String, Sendable {
    case purposeLaunch, presentation

    var skip: LaunchSkip {
        switch self {
        case .purposeLaunch: return .purposeLaunch
        case .presentation: return .presentation
        }
    }
}

enum LaunchDecision: Equatable, Sendable {
    case play(LaunchSequence.Variant)
    case skip(LaunchSkip)

    /// The `launch-decision` signpost's message: `play-full`, `play-reduced` or `skip-<reason>`.
    var signpostName: String {
        switch self {
        case .play(let variant): return "play-\(variant.rawValue)"
        case .skip(let reason): return "skip-\(reason.rawValue)"
        }
    }
}

/// What `LaunchPolicy` decides from: read once in `RyftApp.init`, plain values in tests.
struct LaunchContext: Equatable, Sendable {
    /// `-RyftLaunchSequence play | skip`.
    enum Override: String, Sendable { case play, skip }

    /// `UIApplication.shared.applicationState == .background` at init.
    var launchedInBackground: Bool
    var designRyft: Bool
    var designDirection: Bool
    var designDirectionResolved: Bool
    var usesReveal: Bool { designDirection || !designDirectionResolved }
    /// `ProcessInfo.arguments.count > 1`: no launch from the Home Screen, the App Store or TestFlight carries one.
    var hasLaunchArguments: Bool
    var override: Override?
    var reduceMotion: Bool
    var lowPower: Bool
    var voiceOver: Bool
    /// A workout is open (`TrainCoordinator.shared.active != nil`).
    var workoutActive: Bool
    /// Since the scene last went to the background (`launch.lastBackgroundAt`), in seconds; nil if it never did.
    var secondsSinceLastBackground: TimeInterval?

    init(launchedInBackground: Bool = false, hasLaunchArguments: Bool = false, override: Override? = nil,
         reduceMotion: Bool = false, lowPower: Bool = false, voiceOver: Bool = false, workoutActive: Bool = false,
         secondsSinceLastBackground: TimeInterval? = nil, designRyft: Bool = false, designDirection: Bool = false,
         designDirectionResolved: Bool = true) {
        self.designRyft = designRyft
        self.designDirection = designDirection
        self.designDirectionResolved = designDirectionResolved
        self.launchedInBackground = launchedInBackground
        self.hasLaunchArguments = hasLaunchArguments
        self.override = override
        self.reduceMotion = reduceMotion
        self.lowPower = lowPower
        self.voiceOver = voiceOver
        self.workoutActive = workoutActive
        self.secondsSinceLastBackground = secondsSinceLastBackground
    }

    /// The `UserDefaults` key of the last time the scene went to the background (L9).
    static let lastBackgroundKey = "launch.lastBackgroundAt"
    /// The launch argument (`-RyftLaunchSequence play | skip`), read from the argument domain.
    static let overrideKey = "RyftLaunchSequence"

    /// The scene went to the background now (`RyftApp`'s `.background` branch).
    static func recordBackground(at date: Date, in defaults: UserDefaults = .standard) {
        defaults.set(date, forKey: lastBackgroundKey)
    }

    /// The only reader of process state. `RyftApp.init` passes the launch and scope values it has already read.
    @MainActor
    static func current(launchedInBackground: Bool, workoutActive: Bool, designRyft: Bool = false,
                        designDirection: Bool = false, designDirectionResolved: Bool = true, now: Date = Date(),
                        defaults: UserDefaults = .standard) -> LaunchContext {
        let last = defaults.object(forKey: lastBackgroundKey) as? Date
        return LaunchContext(launchedInBackground: launchedInBackground,
                             hasLaunchArguments: ProcessInfo.processInfo.arguments.count > 1,
                             override: defaults.string(forKey: overrideKey).flatMap(Override.init(rawValue:)),
                             reduceMotion: UIAccessibility.isReduceMotionEnabled,
                             lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled,
                             voiceOver: UIAccessibility.isVoiceOverRunning,
                             workoutActive: workoutActive,
                             secondsSinceLastBackground: last.map { now.timeIntervalSince($0) }, designRyft: designRyft,
                             designDirection: designDirection, designDirectionResolved: designDirectionResolved)
    }
}

/// Whether this launch plays the sequence (launch-design.md §6.2, rows 1–6, and L9), checked from the top.
enum LaunchPolicy {
    /// Back within this long after going to the background: no sequence (L9).
    static let recentWindow: TimeInterval = 10 * 60

    static func decide(_ context: LaunchContext) -> LaunchDecision {
        // 1. Forced.
        if context.override == .skip { return .skip(.harness) }
        // 2. Nobody is looking; `play` never overrides it.
        if context.launchedInBackground { return .skip(.backgroundLaunch) }
        let reveal = context.usesReveal
        if !reveal && context.designRyft { return .skip(.designRyft) }
        // 3. UI tests, screenshot runs, `-RyftScreen`: any argument, unless `play` asks for it.
        if context.hasLaunchArguments, context.override != .play { return .skip(.harness) }
        // 4. An open workout comes first; `play` never overrides it either.
        if context.workoutActive { return .skip(.workoutActive) }
        // L9. A reopen that feels like a return. `play` overrides it, so a harness that plays it is deterministic.
        if context.override != .play, let since = context.secondsSinceLastBackground, since >= 0, since < recentWindow {
            return .skip(.recentlyUsed)
        }
        // 5. The static frame and a cross-fade.
        let reduced = context.reduceMotion || context.lowPower || context.voiceOver
        if reveal { return .play(reduced ? .revealReduced : .reveal) }
        // 6. Demo mode included.
        return .play(reduced ? .reduced : .full)
    }
}

/// One launch's sequence: the decision, when it was created and started, and how it ended. Phase, progress and hand-off
/// are functions of a date; `send` records an event at its date. `done` and `skipped` are terminal.
struct LaunchSequence: Equatable, Sendable {
    enum Variant: String, Sendable {
        /// The 5.2 s timeline (`LaunchFrame`).
        case full
        /// Reduce Motion, Low Power Mode, VoiceOver: the last frame (L11), faded in, held, cross-faded out.
        case reduced
        case reveal, revealReduced

        var isReveal: Bool { self == .reveal || self == .revealReduced }
    }

    enum Phase: String, CaseIterable, Sendable {
        /// Waiting for the scene's first `.active`; the overlay is only the launch screen's colour.
        case armed
        /// From the first `.active`: the overlay covers the root and takes every tap; the timeline runs from the first
        /// frame it draws (`startedAt`).
        case playing
        /// The overlay fades out. The reveal stays modal until removal. Legacy hands off at the start of the fade.
        case handingOff
        /// Over; the overlay is gone.
        case done
        /// It never played (or only the armed fill was ever drawn); the overlay is gone.
        case skipped
    }

    enum Event: Equatable, Sendable {
        case scene(ScenePhase)
        /// A tap anywhere, or VoiceOver's activate or "Skip" action.
        case tap
        case interrupted(LaunchInterruption)
        /// The overlay put the timeline on screen (`LaunchOverlay`'s `onAppear`): t = 0 is now, not at the scene's
        /// `.active`, which can come 0.15 s earlier in Debug (review PR 3 row 18).
        case firstFrame
        /// The first committed frame of the lasting root, even when it has no cached data.
        case contentReady
    }

    enum Ending: Equatable, Sendable {
        case finished, tapped, systemUI, backgrounded
        case interrupted(LaunchInterruption)
        case skipped(LaunchSkip)

        /// The `launch-sequence` interval's end message.
        var signpostName: String {
            switch self {
            case .finished: return "finished"
            case .tapped: return "tapped"
            case .systemUI: return "system-ui"
            case .backgrounded: return "backgrounded"
            case .interrupted(let reason): return "interrupted-\(reason.rawValue)"
            case .skipped(let reason): return "skipped-\(reason.rawValue)"
            }
        }

        /// VoiceOver moves to the root once it is uncovered (`ScreenChanged`), unless what ended the sequence owns the
        /// focus: a sheet, system UI, the background.
        var movesFocusToRoot: Bool {
            switch self {
            case .finished, .tapped, .interrupted(.purposeLaunch), .skipped(.purposeLaunch), .skipped(.lateActivation):
                return true
            case .systemUI, .backgrounded, .interrupted(.presentation), .skipped:
                return false
            }
        }
    }

    struct Timing: Equatable, Sendable {
        /// How long `playing` lasts when nothing ends it.
        var duration: TimeInterval
        /// The fade into the root at the natural end.
        var handOff: TimeInterval
        /// The fade after a tap, system UI or an interruption.
        var quickHandOff: TimeInterval
        /// The frame's own fade-in at the start (the reduced variant; the full timeline fades its group itself).
        var fadeIn: TimeInterval

        /// 5.2 s (`LaunchFrame.duration`), then `Theme.Motion.standard`'s 0.4 s.
        static let full = Timing(duration: LaunchFrame.duration, handOff: 0.4, quickHandOff: 0.25, fadeIn: 0)
        /// The last frame fades in over `Theme.Motion.quick`'s 0.25 s and holds until 1.0 s, then 0.25 s out.
        static let reduced = Timing(duration: 1.0, handOff: 0.25, quickHandOff: 0.25, fadeIn: 0.25)

        /// The hand-off at the natural end when the mark flies into Today's header (L25): the launch's brand-moment
        /// exception to the 250 ms motion rule. A tap keeps `quickHandOff`.
        static let moveHandOff: TimeInterval = 0.5
        /// During the move the background and the tagline fade over this long, so Today shows while the lock-up travels.
        static let moveFade: TimeInterval = 0.25
        static let fallbackFade: TimeInterval = 0.20

        /// The first `.active` must come within this long after init, or it is a background launch opened later.
        static let coldStartWindow: TimeInterval = 5
        /// The timeline waits this long after the first `.active` for the overlay's first frame, then starts anyway, so
        /// the overlay can never hold the root; a first frame after it changes nothing.
        static let firstFrameWindow: TimeInterval = 1
    }

    let decision: LaunchDecision
    let createdAt: Date
    let processStart: Date
    private(set) var contentReadyAt: Date?
    private let tapTestWindow: TimeInterval?
    /// The first `.active`: `playing` starts here.
    private(set) var activatedAt: Date?
    /// The first frame. Only the legacy variants synthesize a start after `firstFrameWindow`.
    private(set) var firstFrameAt: Date?
    /// An event's hand-off (tap, system UI, interruption): when it started, and its fade.
    private(set) var handOffAt: Date?
    private(set) var handOffFade: TimeInterval?
    /// Backgrounded while playing or handing off: over at once.
    private(set) var endedAt: Date?
    /// Set by an event; nil for the natural end.
    private(set) var recordedEnding: Ending?
    /// Armed and then skipped by an event.
    private(set) var skippedBy: LaunchSkip?
    /// Today reported the destination before hand-off. Direction uses the wordmark and legacy uses the mark.
    private(set) var hasMarkTarget = false
    /// The original destination remains fixed. A lost or displaced destination ends the flight with one short fade.
    private(set) var landingLostAt: Date?

    init(decision: LaunchDecision, createdAt: Date, holdForTapTest: Bool = false, processStart: Date? = nil) {
        self.decision = decision
        self.createdAt = createdAt
        self.processStart = processStart ?? createdAt
        tapTestWindow = holdForTapTest ? 60 : nil
    }

    var variant: Variant? {
        if case .play(let variant) = decision { return variant }
        return nil
    }

    var timing: Timing {
        if variant == .reveal {
            return Timing(duration: D3Timeline.flightStartMS / 1000, handOff: D3Timeline.flightMS / 1000,
                          quickHandOff: Timing.full.quickHandOff, fadeIn: 0)
        }
        if variant == .revealReduced {
            let total = Reveal.reducedMinimum + Reveal.reducedFade
            if let firstFrameAt, firstFrameAt > budgetStart.addingTimeInterval(Reveal.reducedLimit - total) {
                let fade = min(Reveal.reducedFade, removalDeadline.timeIntervalSince(firstFrameAt) / 3)
                return Timing(duration: fade + min(fade, Reveal.shortHold), handOff: fade, quickHandOff: fade, fadeIn: fade)
            }
            return Timing(duration: Reveal.reducedMinimum, handOff: Reveal.reducedFade,
                          quickHandOff: Reveal.reducedFade, fadeIn: Reveal.reducedFade)
        }
        var timing: Timing = variant == .reduced ? .reduced : .full
        if let tapTestWindow { timing.duration = tapTestWindow }
        return timing
    }

    /// The timeline's t = 0: the overlay's first frame, or the end of `firstFrameWindow` if none came by then; nil before
    /// the first `.active`. Until then every frame is t = 0, so the first one drawn fades in from nothing.
    var startedAt: Date? {
        if isReveal { return firstFrameAt }
        return firstFrameAt ?? activatedAt.map { $0.addingTimeInterval(Timing.firstFrameWindow) }
    }

    // MARK: events

    mutating func send(_ event: Event, at date: Date) {
        if event == .contentReady {
            if contentReadyAt == nil { contentReadyAt = date }
            return
        }
        switch (phase(at: date), event) {
        case (.armed, .scene(.active)):
            if date.timeIntervalSince(createdAt) > (tapTestWindow ?? Timing.coldStartWindow) {
                skippedBy = .lateActivation
            } else {
                activatedAt = date
            }
        case (.playing, .firstFrame):
            // The first one only, and only while the timeline still waits for it.
            if firstFrameAt == nil, let activatedAt, isReveal || date.timeIntervalSince(activatedAt) <= Timing.firstFrameWindow {
                firstFrameAt = max(date, activatedAt)
            }
        case (.armed, .scene(.background)):
            skippedBy = .backgrounded
        case (.armed, .interrupted(let reason)):
            skippedBy = reason.skip
        case (.playing, .scene(.inactive)):
            handOff(at: date, ending: .systemUI)
        case (.playing, .tap):
            handOff(at: date, ending: .tapped)
        case (.playing, .interrupted(let reason)):
            handOff(at: date, ending: .interrupted(reason))
        case (.playing, .scene(.background)):
            recordedEnding = .backgrounded
            endedAt = date
        case (.handingOff, _):
            // Only the reveal still owns taps and accessibility during the exit. Never restart its fade.
            switch event {
            case .scene(.background): recordedEnding = recordedEnding ?? .finished
            case .tap where isReveal: recordedEnding = .tapped
            case .scene(.inactive) where isReveal: recordedEnding = .systemUI
            case .interrupted(let reason) where isReveal: recordedEnding = .interrupted(reason)
            default: return
            }
            endedAt = date
        default:
            // Armed: a cold launch passes through `.inactive`; taps do nothing yet. Done and skipped ignore everything.
            break
        }
    }

    /// A target can be acquired only before hand-off. Losing it mid-flight shortens the remaining D3 budget.
    mutating func setMarkTarget(_ present: Bool, at date: Date) {
        let phase = phase(at: date)
        if phase == .handingOff, variant == .reveal, movesMark, !present, landingLostAt == nil {
            landingLostAt = date
        } else if phase == .armed || phase == .playing {
            hasMarkTarget = present
        }
    }

    private mutating func handOff(at date: Date, ending: Ending) {
        handOffAt = date
        if isReveal, firstFrameAt == nil { endedAt = date }
        handOffFade = timing.quickHandOff
        recordedEnding = ending
    }

    // MARK: time

    private typealias Reveal = DirectionMotion.Reveal
    var isReveal: Bool { variant?.isReveal == true }

    #if DEBUG
    var previewsFromFirstFrame = false
    #endif

    private var budgetStart: Date {
        #if DEBUG
        if previewsFromFirstFrame { return firstFrameAt ?? createdAt }
        #endif
        return processStart
    }

    private var removalDeadline: Date {
        #if DEBUG
        // Before the preview has a frame, its only deadline is the cold-start timeout.
        if previewsFromFirstFrame, firstFrameAt == nil { return createdAt.addingTimeInterval(Timing.coldStartWindow) }
        #endif
        return budgetStart.addingTimeInterval(Reveal.reducedLimit)
    }

    /// A slow process start never consumes the animated reveal. Allow a finite wait for the
    /// first frame after activation, even if the scene itself took time to become active.
    private var frameDeadline: Date {
        if variant == .reveal { return (activatedAt ?? createdAt).addingTimeInterval(Timing.coldStartWindow) }
        #if DEBUG
        if previewsFromFirstFrame { return removalDeadline }
        #endif
        return processStart.addingTimeInterval(Reveal.reducedLimit - Reveal.shortestLockup)
    }

    /// When the fade into the root starts (an event's, or the timeline's end); nil before the start.
    var handOffStart: Date? {
        if let handOffAt { return handOffAt }
        if isReveal {
            guard let firstFrameAt else { return frameDeadline }
            #if DEBUG && targetEnvironment(simulator)
            // Give XCUITest time to locate and tap the formed mark even on a busy runner.
            if variant == .reveal, let tapTestWindow { return firstFrameAt.addingTimeInterval(tapTestWindow) }
            #endif
            let start = firstFrameAt.addingTimeInterval(timing.duration)
            // Readiness is still measured underneath. Only the reduced lockup waits for it.
            if variant == .reveal { return start }
            let latestExit = budgetStart.addingTimeInterval(max(Reveal.readinessTarget, Reveal.reducedLimit - timing.handOff))
            guard let contentReadyAt else { return latestExit }
            return min(latestExit, max(start, contentReadyAt))
        }
        return startedAt.map { $0.addingTimeInterval(timing.duration) }
    }

    /// When the overlay is gone; nil before the start.
    var doneAt: Date? {
        if let endedAt { return endedAt }
        guard let start = handOffStart else { return nil }
        let end = start.addingTimeInterval(handOffDuration)
        return variant == .revealReduced ? min(end, removalDeadline) : end
    }

    /// Interruptions take precedence. D3 lands over 1.66 seconds or uses a short fallback if Today is absent.
    var handOffDuration: TimeInterval {
        if let handOffFade { return handOffFade }
        if variant == .revealReduced, let start = handOffStart {
            return min(timing.handOff, removalDeadline.timeIntervalSince(start))
        }
        if variant == .reveal {
            guard movesMark else { return Timing.fallbackFade }
            if let landingLostAt, let start = handOffStart {
                return min(timing.handOff, landingLostAt.timeIntervalSince(start) + Timing.fallbackFade)
            }
            return timing.handOff
        }
        return movesMark ? Timing.moveHandOff : timing.handOff
    }

    // MARK: the matched move (design.md §P4-7, launch-design.md §7.5)

    /// The mark has formed by this share of the timeline (the wordmark and the colour are done): a hand-off from here on
    /// may move it.
    static let markFormed = LaunchFrame.Key.wordmarkTo

    /// D3 flies only at the natural hand-off with a measured destination. Legacy can also move an
    /// already formed mark on tap. Both use a fixed target for the entire hand-off.
    var movesMark: Bool {
        if variant == .reveal { return hasMarkTarget && firstFrameAt != nil && recordedEnding == nil }
        guard variant == .full, hasMarkTarget, Self.endingMovesMark(recordedEnding), let start = handOffStart else { return false }
        return progress(at: start) >= Self.markFormed
    }

    /// The natural end (no event, or `.finished` once backgrounded in its hand-off) and a tap may move the mark; system
    /// UI, an interruption and the background don't (CR6).
    static func endingMovesMark(_ ending: Ending?) -> Bool {
        switch ending {
        case nil, .finished, .tapped: return true
        case .systemUI, .backgrounded, .interrupted, .skipped: return false
        }
    }

    /// 0...1 of the hand-off's duration, linear; 0 before it, 1 after.
    func moveTime(at date: Date) -> Double {
        guard let start = handOffStart else { return 0 }
        if let endedAt, date >= endedAt { return 1 }
        let duration = handOffDuration
        guard duration > 0 else { return date >= start ? 1 : 0 }
        return min(max(date.timeIntervalSince(start) / duration, 0), 1)
    }

    /// The mark's progress through the move: E1 of `moveTime(at:)`.
    func moveProgress(at date: Date) -> Double {
        LaunchFrame.markMoveProgress(moveTime(at: date))
    }

    /// The background's and the tagline's opacity during the move: `1 − easeOut(elapsed / 0.25)`, so they are gone 0.25
    /// s in while the lock-up still travels; 1 before the hand-off.
    func moveFade(at date: Date) -> Double {
        guard let start = handOffStart else { return 1 }
        if let endedAt, date >= endedAt { return 0 }
        return 1 - LaunchFrame.Easing.easeOut(date.timeIntervalSince(start) / Timing.moveFade)
    }

    func phase(at date: Date) -> Phase {
        guard case .play = decision, skippedBy == nil else { return .skipped }
        if isReveal, firstFrameAt == nil, endedAt == nil, date >= frameDeadline { return .skipped }
        guard let activatedAt, date >= activatedAt, let handOffStart, let doneAt else { return .armed }
        if date >= doneAt { return .done }
        if date >= handOffStart { return .handingOff }
        return .playing
    }

    /// 0...1 of the variant's timeline; 0 before the start. It keeps running through the hand-off, so a tap never
    /// freezes a frame mid-motion.
    func progress(at date: Date) -> Double {
        guard let startedAt else { return 0 }
        return min(max(date.timeIntervalSince(startedAt) / timing.duration, 0), 1)
    }

    /// 0 until the hand-off, then 0...1 over its fade, eased out (`Theme.Motion`). The overlay's opacity is 1 minus this
    /// (with the matched move, the overlay fades its background and tagline by `moveFade(at:)` instead).
    func handOff(at date: Date) -> Double {
        guard let handOffStart else { return 0 }
        if let endedAt, date >= endedAt { return 1 }
        let fade = handOffDuration
        guard fade > 0 else { return date >= handOffStart ? 1 : 0 }
        return LaunchFrame.Easing.easeOut(date.timeIntervalSince(handOffStart) / fade)
    }

    /// Seconds since the first visible frame. D3Timeline alone converts real time to design time.
    /// Freeze the last valid pose while fading to an unanchored root, including a rotation in flight.
    func d3Elapsed(at date: Date) -> TimeInterval {
        guard let firstFrameAt else { return 0 }
        let stop = landingLostAt ?? (movesMark ? nil : handOffStart)
        let elapsed = max(0, min(stop ?? date, date).timeIntervalSince(firstFrameAt))
        #if DEBUG && targetEnvironment(simulator)
        if variant == .reveal, let tapTestWindow {
            // Hold the final centred frame. If the test never taps, allow the normal flight after the timeout.
            return min(elapsed, timing.duration) + min(timing.handOff, max(0, elapsed - tapTestWindow))
        }
        #endif
        return min(D3Timeline.durationMS / 1000, elapsed)
    }

    /// During a matched landing only D3's background fades, leaving one opaque mark until the overlay is removed.
    func d3Opacity(at date: Date) -> Double {
        if let endedAt, date >= endedAt { return 0 }
        guard movesMark else { return 1 - handOff(at: date) }
        guard let landingLostAt, let doneAt, date >= landingLostAt else { return 1 }
        let duration = doneAt.timeIntervalSince(landingLostAt)
        guard duration > 0 else { return 0 }
        return 1 - LaunchFrame.Easing.easeOut(date.timeIntervalSince(landingLostAt) / duration)
    }

    /// The t `LaunchFrame` draws: the timeline's progress, or the last frame throughout in the reduced variant (L11).
    func frameProgress(at date: Date) -> Double {
        variant == .reduced ? 1 : progress(at: date)
    }

    /// The frame's own fade-in from the start (the reduced variant's 0.25 s); 1 when there is none.
    func contentOpacity(at date: Date) -> Double {
        guard let startedAt else { return 0 }
        if variant == .revealReduced {
            let t = min(1, max(0, date.timeIntervalSince(startedAt) / timing.fadeIn))
            return t * t * (3 - 2 * t)
        }
        guard timing.fadeIn > 0 else { return 1 }
        return LaunchFrame.Easing.easeOut(date.timeIntervalSince(startedAt) / timing.fadeIn)
    }

    /// The root stays hidden from VoiceOver until its variant hands off.
    func covers(at date: Date) -> Bool {
        covers(phase(at: date))
    }

    func covers(_ phase: Phase) -> Bool {
        phase == .armed || phase == .playing || (isReveal && phase == .handingOff)
    }

    /// nil while armed or playing.
    func ending(at date: Date) -> Ending? {
        switch phase(at: date) {
        case .armed, .playing: return nil
        case .skipped:
            if let skippedBy { return .skipped(skippedBy) }
            if case .skip(let reason) = decision { return .skipped(reason) }
            return .skipped(.lateActivation)
        case .handingOff, .done: return recordedEnding ?? .finished
        }
    }

    /// When `phase(at:)` next changes by itself; nil if only an event can change it (armed) or it is terminal.
    func nextChange(after date: Date) -> Date? {
        switch phase(at: date) {
        case .playing: return handOffStart
        case .handingOff: return doneAt
        case .armed: return isReveal ? frameDeadline : nil
        case .done, .skipped: return nil
        }
    }
}
