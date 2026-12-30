import SwiftUI

struct HealthBreathSheet: View {
    private let close: () -> Void
    private let frozen: Bool
    #if DEBUG
    private var eveningFinished: (() -> Void)?

    init(eveningFinished: @escaping () -> Void, close: @escaping () -> Void) {
        self.init(close: close)
        self.eveningFinished = eveningFinished
    }
    #endif
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scene
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var type
    @AccessibilityFocusState private var headerFocused: Bool
    @State private var session = HealthBreathSession()
    @State private var closing = false
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    private var interaction = DirectionInteractionMotion()

    init(close: @escaping () -> Void) {
        self.close = close
        frozen = false
    }

    private struct Playback: Equatable {
        let start: ContinuousClock.Instant?
        let still: Bool
    }

    private var foreground: Bool { visible && scene == .active }
    private var reduceMotion: Bool { interaction.shouldReduce(lowPower: lowPower) || !foreground }
    private var playback: Playback { Playback(start: foreground && !frozen && !closing ? session.segment : nil, still: reduceMotion) }
    private var finished: Bool { session.status == .complete }
    private var paused: Bool { session.status == .paused }
    private var action: LocalizedStringKey {
        if finished { return "health_breath_done" }
        return paused ? "health_breath_resume" : "health_breath_pause"
    }

    private var phaseKey: String {
        switch session.cue {
        case .paused: "health_breath_paused"
        case .complete: "health_breath_finished"
        case .exhale: "health_breath_exhale"
        default: "health_breath_inhale"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                Group {
                    if finished {
                        HealthBreathFinish()
                    } else {
                        guidance
                    }
                }
                .frame(maxWidth: .infinity)
                .animation(reduceMotion ? nil : DirectionMotion.quick, value: finished)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .scrollBounceBehavior(.basedOnSize)
            DirectionPrimaryButton(action, action: performAction)
                .disabled(session.status == .waiting || closing)
                .accessibilityIdentifier("direction.health.breath.action")
                .animation(reduceMotion ? nil : DirectionMotion.select, value: paused)
                .padding(.top, 12).padding(.bottom, 4)
        }
        .padding(.horizontal, 22)
        .foregroundStyle(DirectionColor.carbon)
        .multilineTextAlignment(.center)
        .background(DirectionColor.pure.ignoresSafeArea())
        .presentationCornerRadius(32)
        .presentationDragIndicator(.hidden)
        .presentationDetents(type >= .xxLarge ? [.large] : [.height(466)])
        .directionEscape(dismiss)
        .onAppear { headerFocused = true }
        .onChange(of: foreground, initial: true) { _, active in
            guard !frozen, !closing else { return }
            if active { session.start(at: .now) } else { session.pause(at: .now) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onChange(of: foreground && voiceOver ? session.cue : nil) { _, cue in
            guard cue != nil, !frozen, !closing else { return }
            AccessibilityNotification.Announcement(DirectionDetailFormat.text(phaseKey, locale: locale)).post()
        }
        .task(id: playback) { [playback] in
            guard let start = playback.start else { return }
            while !Task.isCancelled, !closing, session.segment == start {
                let now = ContinuousClock.now
                session.tick(at: now)
                guard let next = session.nextUpdate(after: now, still: playback.still) else { return }
                do { try await ContinuousClock().sleep(until: next) } catch { return }
            }
        }
        #if DEBUG
        .onChange(of: finished) { _, complete in
            if complete && !closing { eveningFinished?() }
        }
        #endif
        .onDisappear { session.close() }
    }

    private var header: some View {
        Text("health_breath_title", tableName: "Direction")
            .directionText(.cardTitle)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused($headerFocused)
            .padding(.horizontal, type.isAccessibilitySize ? 0 : 46)
            .padding(.top, type.isAccessibilitySize ? 56 : 0)
            .frame(maxWidth: .infinity, minHeight: 64)
            .overlay(alignment: type.isAccessibilitySize ? .topLeading : .leading) {
                DirectionCircleButton(closeLabel: "close", action: dismiss)
            }
    }

    private var guidance: some View {
        VStack(spacing: 16) {
            VStack(spacing: 2) {
                Text(String(DirectionDetailFormat.text(phaseKey, locale: locale)))
                    .directionText(.titleLarge)
                    .contentTransition(.opacity)
                    .animation(reduceMotion ? nil : DirectionMotion.select, value: paused)
                Text(String(DirectionDetailFormat.text("health_breath_seconds", locale: locale, session.frame.remaining)))
                    .directionText(.bodyMStrong).monospacedDigit()
                    .accessibilityLabel(Text(String(Duration.seconds(session.frame.remaining)
                        .formatted(.units(allowed: [.seconds], width: .wide).locale(locale)))))
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 275)
            .background { HealthBreathCircle(scale: reduceMotion ? 1 : session.frame.scale) }
            Text(String(DirectionDetailFormat.text("health_breath_round", locale: locale, session.frame.round)))
                .directionText(.bodyL)
                .foregroundStyle(DirectionColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func performAction() {
        guard foreground, !frozen, !closing else { return }
        switch session.status {
        case .running: session.pause(at: .now)
        case .paused: session.resume(at: .now)
        case .complete: dismiss()
        case .waiting, .closed: break
        }
    }

    private func dismiss() {
        guard !closing, session.status != .closed else { return }
        closing = true
        close()
    }

    #if DEBUG
    init(preview seconds: Double, paused: Bool = false) {
        close = {}
        frozen = true
        let now = ContinuousClock.now
        var sample = HealthBreathSession()
        sample.start(at: now)
        sample.tick(at: now.advanced(by: .seconds(seconds)))
        if paused { sample.pause(at: now.advanced(by: .seconds(seconds))) }
        _session = State(initialValue: sample)
    }
    #endif
}

private struct HealthBreathCircle: View {
    let scale: Double

    var body: some View {
        GeometryReader { proxy in
            let factor = min(1, min(proxy.size.width, proxy.size.height) / (197 * 1.36)) * scale
            ZStack {
                Circle().fill(DirectionColor.breathOuter.opacity(0.20)).frame(width: 197 * factor)
                Circle().fill(DirectionColor.breathInner.opacity(1 / 3)).frame(width: 175 * factor)
                Circle().fill(RadialGradient(stops: [
                    .init(color: DirectionColor.breathLight, location: 0),
                    .init(color: DirectionColor.breathMint, location: 0.65),
                    .init(color: DirectionColor.breathEdge, location: 1)
                ], center: UnitPoint(x: 0.35, y: 0.30), startRadius: 0, endRadius: 148 * factor))
                .frame(width: 155 * factor)
            }
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

private struct HealthBreathFinish: View {
    #if DEBUG
    @Environment(\.companionSample) private var companion
    #endif

    var body: some View {
        VStack(spacing: 10) {
            #if DEBUG
            if let sample = companion?.wrappedValue, sample.mode == .illustrated, let kind = sample.kind {
                CompanionPanoramaFigure(kind: kind, level: sample.level, pose: .review, seconds: 1.1)
                    .frame(width: 262, height: 240)
            }
            #endif
            Text("health_breath_finish", tableName: "Direction").directionText(.titleLarge)
            Text("health_breath_finished", tableName: "Direction").directionText(.bodyL)
                .foregroundStyle(DirectionColor.muted)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

#if DEBUG
#Preview("Atempause") { HealthBreathSheet(close: {}).directionPresented() }
#Preview("Ausatmen") { HealthBreathSheet(preview: 4).directionPresented() }
#Preview("Pause") { HealthBreathSheet(preview: 7, paused: true).directionPresented() }
#Preview("Atempause · Rückblick") {
    HealthBreathSheet(preview: 30)
        .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
        .directionPresented()
}
#Preview("Breath · text only") {
    HealthBreathSheet(preview: 30).environment(\.locale, Locale(identifier: "en"))
        .dynamicTypeSize(.accessibility3).directionPresented()
}
#endif
