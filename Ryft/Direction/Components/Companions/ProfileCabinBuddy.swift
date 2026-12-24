#if DEBUG
import SwiftUI

/// A pending selection changes the outline locally, never the active companion or its progress.
struct ProfileCabinChoice: Equatable {
    let kind: CompanionKind
    let original: CompanionSample

    func confirmed(current: CompanionSample) -> CompanionSample? {
        guard current == original else { return nil }
        var result = current
        result.choose(kind)
        return result
    }

    static func pose(_ kind: CompanionKind) -> CompanionPose {
        switch kind {
        case .zip, .bloc: .training
        case .pli: .review
        case .loop, .pip: .movement
        case .moa: .water
        }
    }
}

struct ProfileCabinBuddy: View {
    @Environment(\.companionSample) private var sample
    @Environment(\.companionDay) private var day
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.locale) private var locale
    @State private var choice: ProfileCabinChoice?
    @State private var clock = ProfileCabinClock()
    @State private var visible = false
    private var motion = DirectionLoadingMotion()

    var body: some View {
        if let sample {
            VStack(alignment: .leading, spacing: 10) {
                Text("cabin_choice", tableName: "Direction").directionText(.bodyM)
                    .foregroundStyle(DirectionColor.muted)
                if sample.wrappedValue.mode != .illustrated {
                    Text("cabin_enable", tableName: "Direction").directionText(.bodyMStrong)
                }
                grid(sample.wrappedValue)
                if sample.wrappedValue.kind != nil {
                    Text("cabin_mode", tableName: "Direction").directionText(.cardTitle)
                        .accessibilityAddTraits(.isHeader).padding(.top, 6)
                    CompanionModeControls(sample: sample)
                }
                reminders(off: sample.wrappedValue.mode == .off)
            }
            .foregroundStyle(DirectionColor.carbon)
            .padding(.bottom, 24)
            .onChange(of: sample.wrappedValue) { _, _ in choice = nil }
            .alert(Text(String(DirectionDetailFormat.text("cabin_select", locale: locale, choice?.kind.name ?? ""))),
                   isPresented: Binding(get: { choice != nil }, set: { if !$0 { choice = nil } }),
                   presenting: choice) { selection in
                Button(role: .cancel) { choice = nil } label: { Text("cabin_cancel", tableName: "Direction") }
                Button {
                    if let updated = selection.confirmed(current: sample.wrappedValue) { sample.wrappedValue = updated }
                    choice = nil
                } label: { Text("cabin_confirm", tableName: "Direction") }
            } message: { selection in
                Text(String(DirectionDetailFormat.text("cabin_select_hint", locale: locale, selection.kind.name)))
            }
        } else {
            DirectionUnwiredNotice(comingSoon: true)
        }
    }

    private func grid(_ sample: CompanionSample) -> some View {
        let count = type.isAccessibilitySize ? 1 : (type >= .xLarge ? 2 : 3)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: count)
        let running = visible && !motion.paused && sample.motion && sample.mode == .illustrated && choice == nil
        let current = sample.mode == .off ? nil : sample.kind
        let selected = choice?.kind ?? current
        let reduceMotion = motion.paused || !sample.motion
        return TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 24, paused: !running)) { _ in
            let seconds = reduceMotion || sample.mode != .illustrated ? 1.125 : clock.seconds(.now)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(CompanionKind.allCases) { kind in
                    Button {
                        guard sample.kind != kind || sample.mode != .illustrated else { return }
                        choice = ProfileCabinChoice(kind: kind, original: sample)
                    } label: {
                        option(kind, selected: kind == selected, level: day.previewLevel ?? sample.level, seconds: seconds)
                    }
                    .buttonStyle(DirectionPressStyle())
                    .accessibilityLabel(Text(String(kind.name)))
                    .accessibilityAddTraits(kind == selected ? .isSelected : [])
                    .accessibilityIdentifier("direction.profile.companion." + kind.rawValue)
                }
            }
            .animation(reduceMotion ? nil : DirectionMotion.cabinSwap, value: selected)
        }
        .onScrollVisibilityChange(threshold: 0.1) { visible = $0 }
        .onChange(of: running, initial: true) { _, active in clock.setVisible(active, now: .now) }
        .onDisappear {
            visible = false
            clock.setVisible(false, now: .now)
        }
    }

    private func option(_ kind: CompanionKind, selected: Bool, level: Int, seconds: Double) -> some View {
        let shape = RoundedRectangle(cornerRadius: 19)
        return VStack(spacing: 0) {
            CompanionFigure(kind: kind, level: level, pose: ProfileCabinChoice.pose(kind), seconds: seconds)
                .frame(height: 95)
            Text(String(kind.name)).directionText(.cardTitle)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(selected ? ProfileCabinPalette.selection : DirectionColor.pure, in: shape)
        .overlay {
            if selected { shape.strokeBorder(DirectionColor.carbon, lineWidth: 2) }
        }
        .contentShape(shape)
    }

    private func reminders(off: Bool) -> some View {
        DirectionCard(radius: 21) {
            VStack(alignment: .leading, spacing: 6) {
                Text("cabin_reminders", tableName: "Direction").directionText(.bodyMStrong)
                Text(off ? "cabin_silent" : "cabin_unavailable", tableName: "Direction")
                    .directionText(.label).foregroundStyle(DirectionColor.muted)
            }
            .padding(16)
        }
    }
}

#Preview("Companion preferences") {
    @Previewable @State var sample = CompanionSample(kind: .pli, mode: .illustrated)
    ScrollView { ProfileCabinBuddy().padding(14) }
        .background(DirectionColor.cloud)
        .environment(\.companionSample, $sample)
        .directionPresented()
}
#endif
