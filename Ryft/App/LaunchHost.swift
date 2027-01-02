import SwiftUI

/// The `WindowGroup`'s view: the root beneath, the launch sequence over it while it is on screen (ADR 0017). The root
/// is built, and its lifecycle hooks fire, exactly as without the sequence; while it is covered (armed or playing) it is
/// hidden from VoiceOver, takes no taps and reads `launchCoversRoot`. It forwards the scene's phase to the model, and
/// moves VoiceOver to the root when the sequence hands off. Today's header reports its lock-up here
/// (`launchHandOffRegistrar`), so the hand-off can fly the mark into it (design.md §P4-7): the lock-up hides while the
/// overlay draws it in flight, and `launchRevealsRoot` holds Today's gauge entrance until it lands.
struct LaunchHost<Root: View>: View {
    let model: LaunchSequenceModel
    @ViewBuilder var root: () -> Root

    @Environment(\.scenePhase) private var scenePhase

    @Environment(\.launchOverlayMoment) private var pinnedMoment
    @State private var window = CGRect.zero
    // A skeleton can disappear after its replacement has already registered the same bounds.
    @State private var inkOwner: UUID?
    @State private var reportedInk: CGRect?

    private func reportInk(_ owner: UUID, _ rect: CGRect?) {
        guard rect != nil || owner == inkOwner else { return }
        inkOwner = rect == nil ? nil : owner
        reportedInk = rect
    }

    static func landing(_ rect: CGRect?, inside window: CGRect) -> CGRect? {
        guard let rect, rect.width > 0, rect.height > 0,
              [rect.minX, rect.minY, rect.maxX, rect.maxY].allSatisfy(\.isFinite),
              window.contains(rect) else { return nil }
        return rect
    }

    var body: some View {
        // Build and wire the root once per model change, never once per animation frame.
        let page = preparedRoot(root())
        if model.sequence.variant == .reveal {
            let collecting = model.isOnScreen
            let landing = D3Landing(report: { reportInk($0, $1) }, hidden: model.hidesHandOffTargets)
            let flying = model.hidesHandOffTargets
            let entrance = flying ? model.sequence.handOffStart.map {
                D3Entrance(start: $0, stop: model.sequence.landingLostAt, pinned: pinnedMoment, scale: D3Timeline.scale(in: window.size))
            } : nil
            let home = page.environment(\.d3Entrance, entrance)
            // While the curtain is opaque only the foreground needs a clock. During flight both
            // layers sample the same tick, and the environment stays constant throughout the move.
            TimelineView(.animation(paused: !flying || pinnedMoment != nil)) { tick in
                let date = pinnedMoment ?? tick.date
                let frame = D3Timeline(ms: model.sequence.d3Elapsed(at: date) * 1000)
                let fade = model.sequence.d3Opacity(at: date)
                stage(home, at: flying ? date : nil, opacity: flying ? 1 - (1 - frame.homeOpacity) * fade : 1)
            }
            .background { if model.hidesHandOffTargets { D3LogoCanvas.warmWhite.ignoresSafeArea() } }
            .environment(\.d3Landing, collecting ? landing : nil)
            .onGeometryChange(for: CGRect?.self) { collecting ? $0.frame(in: .global) : nil } action: { rect in
                if let rect {
                    if window != .zero, window != rect, model.hidesHandOffTargets { model.register(.wordmark, nil) }
                    window = rect
                }
            }
            .onChange(of: Self.landing(reportedInk, inside: window)) { _, target in
                model.register(.wordmark, target)
            }
        } else {
            stage(page)
        }
    }

    private func preparedRoot(_ page: Root) -> some View {
        page
            .environment(\.directionLaunchCovered, model.coversRoot)
            .environment(\.directionScorePlayback, model.scorePlayback)
            .environment(\.directionScoreHandoff, model.phase == .handingOff && model.sequence.variant == .reveal && model.ending == .finished)
            .environment(\.launchContentReady, model.readyAction)
            .environment(\.directionWelcomePlayback, model.welcomePlayback)
            .environment(\.launchCoversRoot, model.coversRoot)
            .environment(\.launchRevealsRoot, model.revealsRoot)
            .environment(\.launchHidesHandOffTargets, model.hidesHandOffTargets)
            // Today's header reports its lock-up only while the launch is on screen; after it, nothing (CR3).
            .environment(\.launchHandOffRegistrar,
                         model.isOnScreen && !model.sequence.isReveal ? LaunchHandOffRegistrar { [model] in model.register($0, $1) } : LaunchHandOffRegistrar())
            .environment(\.launchInterrupt, model.interruptAction)
            .allowsHitTesting(!model.coversRoot)
            .accessibilityHidden(model.coversRoot)
    }

    private func stage(_ page: some View, at date: Date? = nil, opacity: Double = 1) -> some View {
        page.opacity(opacity)
            .overlay {
                if model.isOnScreen { LaunchOverlay(model: model, sample: date) }
            }
            // A re-created scene sends an `.active` the terminal sequence ignores: nothing plays twice.
            .onChange(of: scenePhase, initial: true) { _, phase in model.send(.scene(phase)) }
            .onChange(of: model.coversRoot) { covered, covers in
                guard covered, !covers, model.movesFocusToRoot else { return }
                // On the next turn, once the root is back in the accessibility tree: focus lands on its first element
                // (Today's lock-up).
                Task { AccessibilityNotification.ScreenChanged(nil).post() }
            }
    }
}

/// The process-latched choice under LaunchHost. A Debug capture selects a fixture only inside the Direction branch.
struct AppLaunchRoot: View {
    @Environment(\.launchContentReady) private var launchContentReady
    private let flags: any FeatureFlagProvider

    init(flags: any FeatureFlagProvider) {
        self.flags = flags
    }

    var body: some View {
        if !flags.designDirectionResolved {
            Color(.launchCloud)
                .ignoresSafeArea()
                .accessibilityHidden(true)
        } else if flags.designDirectionLatched {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-TodayChoiceStudio") {
                TodayChoiceStudio(manualOnly: ProcessInfo.processInfo.arguments.contains("-ManualEvening"))
            } else if ProcessInfo.processInfo.arguments.contains("-EveningStudio") {
                EveningStudio()
            } else if ProcessInfo.processInfo.arguments.contains("-WeekStudio") {
                FocusStudio()
            } else if ProcessInfo.processInfo.arguments.contains("-ReviewCast") {
                ReviewCast()
            } else if ProcessInfo.processInfo.arguments.contains("-ReviewJourney") {
                ReviewJourney(data: .fixture())
            } else if ProcessInfo.processInfo.arguments.contains("-ReviewStudio") {
                ReviewStudio(data: .fixture(partial: ProcessInfo.processInfo.arguments.contains("-ReviewPartial")),
                             simulateError: ProcessInfo.processInfo.arguments.contains("-ReviewError"))
            } else if ProcessInfo.processInfo.arguments.contains("-TrailReplay") {
                TrailReplay(interrupt: ProcessInfo.processInfo.arguments.contains("-TrailInterrupt"))
            } else if ProcessInfo.processInfo.arguments.contains("-TrailStudio") {
                TrailStudio(controls: !ProcessInfo.processInfo.arguments.contains("-TrailStill"))
            } else if ProcessInfo.processInfo.arguments.contains("-SyncPulseReplay") {
                SyncPulseReplay(interrupt: ProcessInfo.processInfo.arguments.contains("-SyncInterrupt"),
                                companion: ProcessInfo.processInfo.arguments.contains("-SyncNewValues") ? .pli : nil)
            } else if ProcessInfo.processInfo.arguments.contains("-SyncPulseStudio") {
                SyncPulseStudio()
            } else if ProcessInfo.processInfo.arguments.contains("-DirectionPlanStudio") {
                WeekStudio(inputs: .fixture(plus: ProcessInfo.processInfo.arguments.contains("-PlanPlus")))
            } else if ProcessInfo.processInfo.arguments.contains("-DirectionAscentStudio") {
                AscentStudio().directionPresented()
            } else if ProcessInfo.processInfo.arguments.contains("-DirectionCrewStudio") {
                CrewMotionStudio().directionPresented()
            } else if DirectionSwitch.requestsFixtures(ProcessInfo.processInfo.arguments) {
                DirectionRoot()
                    .environment(\.directionOnboardingRecordingAvailable, DirectionRecordingAccess.previewOptions(ProcessInfo.processInfo.arguments).gps)
                    .onAppear { LaunchSignpost.firstScreen.screenAppeared(ready: launchContentReady) }
            } else {
                DirectionLiveRoot()
            }
            #else
            DirectionLiveRoot()
            #endif
        } else {
            #if DEBUG
            RootView()
            #else
            DirectionLiveRoot()
            #endif
        }
    }
}

extension EnvironmentValues {
    /// Tests: `LaunchOverlay` draws this moment of the sequence instead of its timeline's frame dates, so a hosted window
    /// can hold the matched move at its landing (`LaunchLandingHostedTests`). Always nil in the app.
    @Entry var launchOverlayMoment: Date?
}

/// What covers the root. Armed: the launch screen's colour and nothing else (no timeline, canvas, text or font before
/// the first `.active`). Playing and handing off: the stage at the sequence's moment, in a `TimelineView` over the pure
/// `LaunchSequence` (nothing is written per frame), fading out over the root at the hand-off, or, when the mark moves,
/// the background and the tagline fading while the lock-up flies into Today's header. One VoiceOver element,
/// "Loading RYFT": its default action and "Skip" end it at once.
struct LaunchOverlay: View {
    let model: LaunchSequenceModel
    var sample: Date?
    @Environment(\.self) private var environment
    /// Tests: one moment of the sequence instead of the timeline's (nil in the app).
    @Environment(\.launchOverlayMoment) private var pinnedMoment

    /// The UI tests' handle (`LaunchSequenceUITests`).
    static let identifier = "launch.sequence"

    var body: some View {
        LaunchFullScreen { safeAreaBottom in
            content(safeAreaBottom: safeAreaBottom)
                .contentShape(Rectangle())
                .onTapGesture { model.send(.tap) }
                .allowsHitTesting(model.coversRoot)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Loading RYFT", comment: "VoiceOver status while the launch animation plays."))
                .accessibilityAddTraits(.isModal)
                .accessibilityIdentifier(Self.identifier)
                .accessibilityAction { model.send(.tap) }
                .accessibilityAction(named: Text("Skip")) { model.send(.tap) }
                .accessibilityHidden(!model.coversRoot)
        }
    }

    private func d3(at date: Date) -> some View {
        let sequence = model.sequence
        let reduced = sequence.variant == .revealReduced
        let timeline = D3Timeline(ms: reduced ? D3Timeline.flightStartMS : sequence.d3Elapsed(at: date) * 1000)
        let ink = model.hidesHandOffTargets ? model.targets[.wordmark] : nil
        let opacity = sequence.d3Opacity(at: date)
        // Without a matched target, clear the central ink before uncovering another logo.
        let cover = ink == nil ? min(1, 2 * opacity) : timeline.coverOpacity * opacity
        let mark = ink == nil ? max(0, 2 * opacity - 1) : opacity
        return GeometryReader { proxy in
            let screen = proxy.frame(in: .global)
            let local = ink.map { $0.offsetBy(dx: -screen.minX, dy: -screen.minY) }
            ZStack {
                D3LogoCanvas.warmWhite.opacity(cover)
                D3LogoCanvas(timeline: timeline, target: local)
                    .opacity(mark * (reduced ? sequence.contentOpacity(at: date) : 1))
                    .accessibilityHidden(true)
            }
            .transaction { $0.animation = nil }
        }
    }

    @ViewBuilder
    private func content(safeAreaBottom: CGFloat) -> some View {
        if model.phase == .armed {
            // Match the system launch screen pixel for pixel with the same LaunchCloud asset.
            Color(.launchCloud)
        } else if model.sequence.isReveal {
            TimelineView(.animation(paused: !model.isAnimating || sample != nil || pinnedMoment != nil)) { context in
                d3(at: sample ?? pinnedMoment ?? context.date)
            }
            .onAppear { model.send(.firstFrame) }
        } else {
            let palette = LaunchFrame.Palette.resolved(in: environment)
            TimelineView(.animation(paused: !model.isAnimating)) { context in
                let date = pinnedMoment ?? context.date
                let sequence = model.sequence
                let frame = LaunchFrame(t: sequence.frameProgress(at: date), palette: palette)
                if let move = Self.move(sequence, targets: model.targets, at: date, frame: frame, palette: palette) {
                    // The matched move: the mark and the wordmark stay at full ink until `done`; the background and the
                    // tagline are gone 0.25 s in, so Today shows around the lock-up in flight.
                    let fade = sequence.moveFade(at: date)
                    ZStack {
                        Theme.background.opacity(fade)
                        LaunchStage(frame: frame, safeAreaBottom: safeAreaBottom, move: move)
                    }
                } else {
                    ZStack {
                        Theme.background
                        LaunchStage(frame: frame, safeAreaBottom: safeAreaBottom)
                            .opacity(sequence.contentOpacity(at: date))
                    }
                    .opacity(1 - sequence.handOff(at: date))
                }
            }
            // The timeline starts at its first frame on screen, not at the scene's `.active` (up to 0.15 s earlier in
            // Debug, when the first frame was t 0.03 at 77 % opacity): the mark fades in from nothing. Until the
            // sequence takes this, every frame is t = 0.
            .onAppear { model.send(.firstFrame) }
        }
    }
}

extension LaunchOverlay {
    /// The matched move at `date`, or nil for the cross-fade: only while handing off, when the sequence moves the mark
    /// and a mark target is known.
    static func move(_ sequence: LaunchSequence, targets: [LaunchHandOffRole: CGRect], at date: Date, frame: LaunchFrame,
                     palette: LaunchFrame.Palette) -> LaunchStage.Move? {
        guard sequence.movesMark, sequence.phase(at: date) == .handingOff, let mark = targets[.mark] else { return nil }
        return LaunchStage.Move(mark: mark, wordmark: targets[.wordmark], time: sequence.moveTime(at: date),
                                taglineOpacity: frame.taglineOpacity * sequence.moveFade(at: date), palette: palette)
    }
}

/// The whole screen for the launch overlay: `content` is laid out ignoring the safe areas and gets the bottom inset it
/// ignores, read here, outside `.ignoresSafeArea()`, where it is still the screen's (inside, a geometry reads 0).
struct LaunchFullScreen<Content: View>: View {
    @ViewBuilder var content: (_ safeAreaBottom: CGFloat) -> Content

    var body: some View {
        GeometryReader { proxy in
            content(proxy.safeAreaInsets.bottom)
                .ignoresSafeArea()
        }
    }
}

#if DEBUG
/// The real overlay over a stand-in root, on the system clock: it plays as the app does (tap to skip).
private struct LaunchHostPreview: View {
    @Environment(\.designRyft) private var designRyft
    @State private var model: LaunchSequenceModel

    init(variant: LaunchSequence.Variant) {
        _model = State(initialValue: LaunchSequenceModel(decision: .play(variant), clock: SystemClock(), signposts: false))
    }

    var body: some View {
        LaunchHost(model: model) {
            // Today's header lock-up, the move's target: the mark and "RYFT" fly into it at the natural end.
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(handOff: true) { EmptyView() }
                Text(verbatim: "Today")
                    .font(.ryft(.title))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
            }
            .padding(.horizontal, Theme.Metrics.screenPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
        }
        .preferredColorScheme(RyftDesign.colorScheme(designRyft))
    }
}

#Preview("Launch · plays, tap to skip") {
    LaunchHostPreview(variant: .full)
}

#Preview("Launch · Reduce Motion plays") {
    LaunchHostPreview(variant: .reduced)
}

#Preview("Direction · Reveal") {
    LaunchHostPreview(variant: .reveal).environment(\.colorScheme, .light)
}

#Preview("Direction · Reduced reveal") {
    LaunchHostPreview(variant: .revealReduced).environment(\.colorScheme, .light)
}
#endif
