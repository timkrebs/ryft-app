import SwiftUI

struct DawnRotation: Equatable {
    private(set) var current: CompanionKind
    private(set) var paused: Bool
    private(set) var interval = 0

    init(initial: CompanionKind?) {
        current = initial ?? .pli
        paused = initial != nil
    }

    mutating func pause() {
        paused = true
        interval += 1
    }

    mutating func resume() {
        paused = false
        interval += 1
    }

    mutating func select(_ kind: CompanionKind) {
        pause()
        current = kind
    }

    mutating func advance(ifCurrent token: Int) {
        guard token == interval, !paused else { return }
        let order = CompanionKind.allCases
        let index = order.firstIndex(of: current) ?? 0
        current = order[(index + 1) % order.count]
        interval += 1
    }
}

extension CompanionKind {
    var dawnSpeed: Double { CrewScene(kind: self, level: 1, pose: dawnPose).speed }

    var dawnPose: CompanionPose {
        switch self {
        case .zip: .movement
        case .pli: .water
        case .loop, .bloc: .training
        case .moa: .morning
        case .pip: .review
        }
    }
}

struct DawnWelcome: View {
    private let choose: (CompanionKind?) -> Void
    private let login: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scene
    @Environment(\.directionWelcomePlayback) private var playback
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.directionLaunchCovered) private var covered
    @Environment(\.dynamicTypeSize) private var type
    @AccessibilityFocusState private var focused: Bool
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var rotation: DawnRotation
    @State private var previous: CompanionKind?
    @State private var previousAge = 0.0
    @State private var entry: ContinuousClock.Instant?
    @State private var change: ContinuousClock.Instant?
    @State private var countdown: ContinuousClock.Instant?
    private var motion = DirectionInteractionMotion()

    init(initial: CompanionKind?, choose: @escaping (CompanionKind?) -> Void, login: @escaping () -> Void) {
        _rotation = State(initialValue: DawnRotation(initial: initial))
        self.choose = choose
        self.login = login
    }

    private var reduceMotion: Bool { motion.shouldReduce(lowPower: lowPower) }
    private var active: Bool { visible && !covered && scene == .active }
    private var ticker: Int? { active && !reduceMotion && !rotation.paused ? rotation.interval : nil }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { area in
                ScrollView {
                    VStack(spacing: 0) {
                        hero(top: area.safeAreaInsets.top)
                        choicePanel(width: area.size.width)
                        if type.isAccessibilitySize { actions }
                    }
                    .frame(minHeight: area.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollClipDisabled()
            }
            if !type.isAccessibilitySize { actions }
        }
        .background {
            DirectionColor.pure.ignoresSafeArea()
            DawnPalette.sky.stops[0].color.frame(height: 110)
                .frame(maxHeight: .infinity, alignment: .top).ignoresSafeArea(edges: .top)
        }
        .foregroundStyle(DirectionColor.scoreSurface)
        .onChange(of: active, initial: true) { _, flag in
            if flag && entry == nil {
                let animate = playback?.claim(reduced: reduceMotion) ?? !reduceMotion
                entry = animate ? .now : ContinuousClock.now.advanced(by: .seconds(-2))
            }
            focused = flag
            if !flag { previous = nil; countdown = nil }
        }
        .onChange(of: visible) { _, shown in if !shown { pause() } }
        .onDisappear { pause() }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .task(id: ticker) {
            guard let token = ticker else { countdown = nil; return }
            countdown = .now
            do { try await Task.sleep(for: .seconds(6)) } catch { return }
            guard !Task.isCancelled, ticker == token else { return }
            let old = rotation.current
            rotation.advance(ifCurrent: token)
            switched(from: old)
        }
    }

    private func pause() { rotation.pause() }

    private func switched(from old: CompanionKind) {
        guard old != rotation.current else { return }
        previousAge = (change ?? entry).map { $0.duration(to: .now) / .seconds(1) } ?? 0
        previous = reduceMotion ? nil : old
        change = .now
    }

    private func hero(top: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                DirectionWordmarkView(width: 65).accessibilityHidden(true)
                Spacer()
                Button { pause(); login() } label: {
                    Text("dawn_login", tableName: "Direction").directionText(.bodyMStrong)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(DawnPress(began: pause))
                .accessibilityIdentifier("direction.welcome.existingAccount")
            }
            Text("dawn_welcome", tableName: "Direction").dawnHeading()
                .accessibilityFocused($focused).accessibilityIdentifier("direction.onboarding.welcome")
            Spacer(minLength: 255)
            HStack {
                segments
                Spacer()
                if !reduceMotion {
                    Button {
                        if rotation.paused { rotation.resume() } else { pause() }
                    } label: {
                        Path { path in
                            if rotation.paused {
                                path.addLines([CGPoint(x: 2, y: 1), CGPoint(x: 12, y: 6), CGPoint(x: 2, y: 11)])
                                path.closeSubpath()
                            } else {
                                for x in [2, 8] { path.addRect(CGRect(x: x, y: 1, width: 3, height: 10)) }
                            }
                        }
                            .frame(width: 12, height: 12).frame(width: 44, height: 44)
                            .background(DirectionColor.pure.opacity(0.9), in: Circle())
                    }
                    .buttonStyle(DawnPress())
                    .accessibilityLabel(Text(rotation.paused ? "dawn_resume" : "dawn_pause", tableName: "Direction"))
                    .accessibilityIdentifier("direction.welcome.pause")
                }
            }.frame(height: 44)
        }
        .padding(.horizontal, 19).padding(.bottom, 25).padding(.top, 5)
        .background {
            GeometryReader { proxy in
                let h = min(proxy.size.height + top + 30, 550)
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || !active)) { _ in
                    let now = ContinuousClock.now
                    let seconds = entry.map { $0.duration(to: now) / .seconds(1) } ?? 0
                    let elapsed = (change ?? entry).map { $0.duration(to: now) / .seconds(1) } ?? 0
                    ZStack {
                        DawnPanorama(seconds: seconds, quiet: reduceMotion)
                        actors(seconds: seconds, elapsed: elapsed)
                            .frame(width: min(proxy.size.width * 0.57, 204))
                            .offset(y: h * 0.29 - 57)
                    }
                }
                .frame(height: h)
                .offset(y: proxy.size.height + 30 - h)
            }
            .background(DawnPalette.sky.stops[0].color.ignoresSafeArea(edges: .top))
        }
    }

    private func actors(seconds: Double, elapsed: Double) -> some View {
        let arriving = reduceMotion || previous == nil ? 1 : 1 - pow(max(0, 1 - elapsed / 0.46), 3)
        return ZStack {
            if let previous, elapsed < 0.28, !reduceMotion {
                actor(previous, seconds: max(0, seconds - elapsed), elapsed: previousAge)
                    .offset(x: -54 * elapsed / 0.28).opacity(1 - elapsed / 0.28)
            }
            actor(rotation.current, seconds: seconds, elapsed: elapsed)
                .offset(x: 58 * (1 - arriving)).opacity(arriving)
        }
    }

    private func actor(_ kind: CompanionKind, seconds: Double, elapsed: Double) -> some View {
        let blend = reduceMotion ? 1 : CrewAttention.smooth((elapsed - 1.92 / kind.tempo) / 0.26)
        return ZStack {
            if blend < 1 {
                CompanionFigure(kind: kind, seconds: seconds, attention: .reaction(kind, .greet, age: elapsed))
                    .opacity(1 - blend)
            }
            if blend > 0 {
                CompanionFigure(kind: kind, pose: kind.dawnPose, seconds: reduceMotion ? 1.1 : seconds * kind.dawnSpeed)
                    .opacity(blend)
            }
        }
    }

    private var segments: some View {
        TimelineView(.animation(minimumInterval: 1 / 15, paused: reduceMotion || ticker == nil)) { _ in
            let progress = countdown.map { min(1, max(0, $0.duration(to: .now) / .seconds(6))) } ?? 0
            HStack(spacing: 3) {
                ForEach(CompanionKind.allCases) { kind in
                    let selected = kind == rotation.current
                    Capsule().fill(DirectionColor.pure.opacity(0.52))
                        .frame(width: selected ? 32 : 12, height: 5)
                        .overlay(alignment: .leading) {
                            if selected {
                                Capsule().fill(DirectionColor.pure).frame(width: ticker == nil ? 32 : 32 * progress)
                            }
                        }
                }
            }
        }
        .frame(width: 107, height: 5).accessibilityHidden(true)
    }

    private func choicePanel(width: CGFloat) -> some View {
        let kind = rotation.current
        let columns = type.isAccessibilitySize ? 2 : (type > .xLarge || width < 336 ? 3 : 6)
        let layout = type > .xLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5)) : AnyLayout(HStackLayout())
        return VStack(alignment: .leading, spacing: 0) {
            layout {
                Text(String(kind.name)).directionText(.titleSheet).frame(maxWidth: .infinity, alignment: .leading)
                Text(.init("dawn_" + kind.rawValue), tableName: "Direction")
                    .directionText(.captionStrong).padding(.horizontal, 10).padding(.vertical, 6)
                    .background(DirectionColor.nightDuration, in: RoundedRectangle(cornerRadius: 16))
            }
            .accessibilityElement(children: .combine)
            Text(.init("dawn_quote_" + kind.rawValue), tableName: "Direction")
                .directionText(.bodyLParagraph).foregroundStyle(DirectionColor.muted)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true).frame(minHeight: 41, alignment: .topLeading)
                .padding(.top, 6).padding(.bottom, 14)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: columns), spacing: 6) {
                ForEach(CompanionKind.allCases) { option in thumbnail(option) }
            }
            .padding(.bottom, 14)
        }
        .padding(.horizontal, 19).padding(.top, 19)
        .background(DirectionColor.pure, in: UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30))
    }

    private var actions: some View {
        VStack(spacing: 0) {
            DawnCTA(title: DirectionDetailFormat.text("dawn_start", locale: locale, rotation.current.name),
                    action: { pause(); choose(rotation.current) }, began: pause)
                .accessibilityIdentifier("direction.welcome.getStarted")
            Button { pause(); choose(nil) } label: {
                Text("dawn_skip", tableName: "Direction").directionText(.labelStrong)
                    .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(DawnPress(began: pause))
            .accessibilityIdentifier("direction.welcome.skip")
        }
        .padding(.horizontal, 19)
        .background(DirectionColor.pure)
        // Freeze before ScrollView delivers its delayed button press.
        .simultaneousGesture(LongPressGesture(minimumDuration: 0).onEnded { _ in pause() })
    }

    private func thumbnail(_ kind: CompanionKind) -> some View {
        let selected = rotation.current == kind
        return Button {
            let old = rotation.current
            rotation.select(kind)
            switched(from: old)
        } label: {
            VStack(spacing: 1) {
                CompanionFigure(kind: kind)
                    .frame(maxWidth: 58).frame(height: 46)
                Text(String(kind.name)).directionText(.captionStrong).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 78)
            .background(selected ? DirectionColor.volt.opacity(0.35) : DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                if selected { RoundedRectangle(cornerRadius: 16).strokeBorder(DirectionColor.scoreSurface, lineWidth: 2) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(DawnPress(began: pause))
        .simultaneousGesture(LongPressGesture(minimumDuration: 0).onEnded { _ in pause() })
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("direction.welcome." + kind.rawValue)
    }
}

#if DEBUG
#Preview {
    DawnWelcome(initial: nil, choose: { _ in }, login: {}).directionPresented()
}
#endif
