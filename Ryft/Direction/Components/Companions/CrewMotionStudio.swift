#if DEBUG
import SwiftUI

/// The review surface has no route to accounts, progress, purchases, or activity writers.
struct CrewMotionStudio: View {
    @State private var kind = CompanionKind.pli
    @State private var pose = CompanionPose.training
    @State private var level = 12
    @State private var playing = true
    @State private var still = false
    @State private var clock = CrewClock()
    @State private var scheduler = CrewScheduler(kind: .pli, level: 12, pose: .training, mode: .preview)
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var lifecycle
    @Environment(\.directionPageVisible) private var pageVisible
    @State private var onScreen = true
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { still || motion.reduceMotion }
    private var running: Bool { lifecycle == .active && pageVisible && onScreen && playing && !reduceMotion }
    private var selected: CrewScene { CrewScene(kind: kind, level: level, pose: pose) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("crew_studio", tableName: "Direction").directionText(.titleScreen).accessibilityAddTraits(.isHeader)
                transport
                grid(CompanionKind.allCases, selection: $kind, label: { $0.name })
                grid(CompanionPose.day, selection: $pose, label: title)
                Stepper(value: $level, in: 1...30) {
                    Text("companion_level", tableName: "Direction").directionText(.button)
                    Text(String(level)).monospacedDigit()
                }
                grid([1, 5, 12, 20, 30], selection: $level, label: { String($0) })
                reactions
                Toggle(isOn: $scheduler.automatic) { Text("crew_auto", tableName: "Direction") }
                    .disabled(scheduler.gestures.isEmpty || reduceMotion)
                Toggle(isOn: $scheduler.halfSpeed) { Text("crew_half", tableName: "Direction") }
                    .disabled(reduceMotion)
                Toggle(isOn: $still) { Text("crew_still", tableName: "Direction") }
            }
            .padding(DirectionSpacing.cardPadding)
        }
        .safeAreaInset(edge: .top) {
            stage.padding(.horizontal, DirectionSpacing.cardPadding)
                .background(DirectionColor.cloud)
        }
        .background(DirectionColor.cloud)
        .foregroundStyle(DirectionColor.carbon)
        .onChange(of: selected) { restart() }
        .onChange(of: running) { clock.pause() }
        .onChange(of: lifecycle) { if lifecycle != .active { scheduler.suspend() } }
        .onChange(of: reduceMotion) { if reduceMotion { scheduler.suspend() } }
        .onAppear { onScreen = true }
        .onDisappear {
            onScreen = false
            clock.pause()
            scheduler.suspend()
        }
    }

    private func title(_ item: CompanionPose) -> String {
        DirectionDetailFormat.text("crew_scene_" + kind.rawValue + "_" + item.rawValue, locale: locale)
    }

    private var stage: some View {
        let sample = reduceMotion ? CrewFrame(kind: kind, level: level, pose: pose, phase: 0, gesture: nil, age: 0) : scheduler.frame
        let caption = DirectionDetailFormat.text("crew_description", locale: locale, kind.name, level, title(pose))
        return VStack(spacing: 5) {
            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: reduceMotion || !running)) { tick in
                Canvas { context, size in sample.draw(context, size: size) }
                    .aspectRatio(160.0 / 144, contentMode: .fit)
                    .frame(maxHeight: 196)
                    .onChange(of: tick.date) {
                        guard running else { return }
                        scheduler.advance(by: clock.sample(CrewClock.now))
                    }
            }
            Text(String(caption)).directionText(.bodyMStrong).lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 22))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(caption)))
    }

    private var transport: some View {
        VStack {
            HStack {
                Button {
                    playing.toggle()
                } label: {
                    Text(playing ? "companion_pause" : "panorama_play", tableName: "Direction").frame(minHeight: 44)
                }
                Spacer()
                Text(String(DirectionDetailFormat.text("crew_seconds", locale: locale, scheduler.phase / scheduler.speed)))
                    .monospacedDigit()
                Spacer()
                Button { restart() } label: { Text("crew_restart", tableName: "Direction").frame(minHeight: 44) }
            }
            .font(.subheadline.bold())
            Slider(value: Binding(get: { scheduler.phase }, set: {
                playing = false
                scheduler.seek($0)
            }), in: 0...6) {
                Text("crew_time", tableName: "Direction")
            }
            .tint(DirectionColor.carbon)
            .accessibilityValue(Text(String(DirectionDetailFormat.text("crew_seconds", locale: locale, scheduler.phase / scheduler.speed))))
        }
        .disabled(reduceMotion)
    }

    @ViewBuilder private var reactions: some View {
        if scheduler.gestures.isEmpty {
            Text("crew_original", tableName: "Direction").font(.footnote)
        } else {
            ForEach(scheduler.gestures) { gesture in
                Button {
                    playing = true
                    scheduler.trigger(gesture.key)
                } label: {
                    chip(DirectionDetailFormat.text("crew_gesture_" + gesture.key, locale: locale),
                         selected: scheduler.gesture == gesture || scheduler.pending == gesture)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("crew.gesture." + gesture.key)
            }
            .disabled(reduceMotion)
            ProgressView(value: scheduler.age, total: scheduler.gesture?.duration ?? 1)
                .tint(DirectionColor.carbon).accessibilityHidden(true)
        }
    }

    private func grid<T: Hashable>(_ values: [T], selection: Binding<T>, label: @escaping (T) -> String) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92))]) {
            ForEach(values, id: \.self) { value in
                let selected = selection.wrappedValue == value
                Button { selection.wrappedValue = value } label: {
                    chip(label(value), selected: selected)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private func chip(_ value: String, selected: Bool) -> some View {
        Text(String(value)).font(.footnote.bold()).multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(6).frame(maxWidth: .infinity, minHeight: 44)
            .background(selected ? DirectionColor.volt : DirectionColor.pure, in: RoundedRectangle(cornerRadius: 15))
    }

    private func restart() {
        clock.pause()
        var next = CrewScheduler(kind: kind, level: level, pose: pose, mode: .preview)
        next.halfSpeed = scheduler.halfSpeed
        next.automatic = scheduler.automatic
        scheduler = next
        playing = true
    }
}

#Preview {
    CrewMotionStudio().directionPresented().preferredColorScheme(.light)
}
#endif
