import SwiftUI

/// A local animation preview. Choosing a character here never replaces the user's companion.
struct CrewLakeside: View {
    private static let lineup: [CompanionKind] = [.pli, .zip, .loop, .bloc, .moa, .pip]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.scenePhase) private var scene
    @State private var power = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var paused = false
    @State private var visible = false
    @State private var elapsed = 0.0
    @State private var resumed: Double?
    @State private var greeting: CrewGreeting
    private var motion = DirectionInteractionMotion()
    private var reduced: Bool { motion.shouldReduce(lowPower: power) }
    private var active: Bool { visible && scene == .active && !paused && !reduced }
    private var time: Double { elapsed + (resumed.map { max(0, CrewClock.now - $0) } ?? 0) }

    init(kind: CompanionKind) {
        _greeting = State(initialValue: CrewGreeting(kind, at: 0, x: -0.75, y: -0.5))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    stage
                        .aspectRatio(1, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
                        .onScrollVisibilityChange(threshold: 0.05) { visible = $0 }
                    roster
                    actions
                    if !reduced {
                        Text("lakeside_hint", tableName: "Direction").directionText(.captionMedium)
                            .foregroundStyle(DirectionColor.muted)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: 470).padding(DirectionSpacing.cardPadding)
                .frame(maxWidth: .infinity)
            }
            .background(DirectionColor.cloud)
            .foregroundStyle(DirectionColor.carbon)
            .navigationTitle(Text("lakeside_title", tableName: "Direction"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Text("lakeside_close", tableName: "Direction").frame(minHeight: 44) }
                        .accessibilityIdentifier("crew.done")
                }
            }
        }
        .onChange(of: active, initial: true) { _, running in
            elapsed = time
            resumed = running ? CrewClock.now : nil
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            power = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }

    private func select(_ kind: CompanionKind, _ action: CrewAction) {
        let now = time
        let previous = kind == greeting.kind && active ? greeting.sample(at: now) : nil
        let peak = action == .celebrate ? 0.55 : 0.82
        let start = paused ? now - peak / kind.tempo : now
        greeting = CrewGreeting(kind, at: start, x: action == .greet ? -0.75 : 0, y: -0.35, previous: previous, action: action)
    }

    private func sample(_ seconds: Double) -> CrewFrame {
        let kind = greeting.kind
        var frame = CrewFrame.sample(kind, CrewFrame.signatureLevel, .idle, seconds)
        if reduced {
            let peak = greeting.action == .celebrate ? 0.55 : 0.82
            frame.attention = .reaction(kind, greeting.action, age: peak / kind.tempo)
        } else {
            frame.attention = greeting.sample(at: seconds)
        }
        return frame
    }

    private var stage: some View {
        ZStack {
            Canvas { context, size in CrewLakeArt.draw(context, size) }
            TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 60, paused: !active)) { _ in
                let frame = sample(time)
                Canvas { context, size in CrewLakeArt.portrait(context, size, frame: frame) }
            }
            GeometryReader { area in
                Color.clear.contentShape(Rectangle())
                    .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { touch in
                        guard active else { return }
                        let point = CGPoint(x: 2 * touch.location.x / max(1, area.size.width) - 1,
                                            y: 2 * touch.location.y / max(1, area.size.height) - 1)
                        greeting.follow(point, at: time)
                    })
            }
            .accessibilityHidden(true)
        }
        .overlay(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 1) {
                Text(String(greeting.kind.name)).directionText(.titleSection)
                Text("lakeside_location", tableName: "Direction").directionText(.captionMedium)
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .padding(DirectionSpacing.cardPadding).allowsHitTesting(false)
        }
        .overlay(alignment: .bottomTrailing) {
            if !reduced {
                Button { paused.toggle() } label: {
                    Path { p in
                        if paused {
                            p.addLines([CGPoint(x: 3, y: 1), CGPoint(x: 15, y: 8), CGPoint(x: 3, y: 15)])
                            p.closeSubpath()
                        } else {
                            for x in [3, 10] { p.addRect(CGRect(x: x, y: 2, width: 3, height: 12)) }
                        }
                    }
                    .frame(width: 16, height: 16).frame(width: 44, height: 44)
                    .background(DirectionColor.pure.opacity(0.9), in: Circle())
                }
                .buttonStyle(DirectionPressStyle())
                .accessibilityLabel(Text(paused ? "lakeside_play" : "lakeside_pause", tableName: "Direction"))
                .accessibilityIdentifier("crew.pause")
                .padding(12)
            }
        }
    }

    private var roster: some View {
        let count = type.isAccessibilitySize ? 2 : (type > .large ? 3 : 6)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: count), spacing: 2) {
            ForEach(Self.lineup) { kind in
                let chosen = greeting.kind == kind
                Button { select(kind, greeting.action) } label: {
                    Text(String(kind.name)).directionText(.labelStrong)
                        .foregroundStyle(chosen ? DirectionColor.pure : DirectionColor.carbon)
                        .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                        .background(chosen ? DirectionColor.carbon : .clear, in: Capsule())
                }
                .buttonStyle(DirectionPressStyle())
                .accessibilityAddTraits(chosen ? .isSelected : [])
                .accessibilityIdentifier("crew.kind." + kind.rawValue)
            }
        }
    }

    private var actions: some View {
        let layout = type > .large ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
        return layout {
            choice(.greet, "lakeside_greet")
            choice(.listen, "lakeside_listen")
            choice(.celebrate, "lakeside_celebrate")
        }
    }

    private func choice(_ action: CrewAction, _ title: LocalizedStringKey) -> some View {
        let chosen = greeting.action == action
        return Button { select(greeting.kind, action) } label: {
            Text(title, tableName: "Direction").directionText(.labelStrong)
                .multilineTextAlignment(.center).padding(.horizontal, 5).padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(chosen ? DirectionColor.volt : DirectionColor.pure, in: Capsule())
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityAddTraits(chosen ? .isSelected : [])
        .accessibilityIdentifier("crew.action." + action.rawValue)
    }
}

#if DEBUG
#Preview("Companions by the lake") {
    CrewLakeside(kind: .pli).directionPresented()
}
#endif
