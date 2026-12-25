#if DEBUG
import SwiftUI

struct AscentStudio: View {
    @State private var kind = CompanionKind.pli
    @State private var target = 13
    @State private var clock = AscentClock()
    @State private var still = false
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        ScrollView {
            VStack(spacing: DirectionSpacing.cardGap) {
                Text("ascent_preview", tableName: "Direction").directionText(.titleSheet)
                if let change = CrewAscent(kind, from: target - 1, to: target) {
                    AscentPlayback(change: change, clock: $clock, quiet: still) { phase in
                        VStack {
                            Text(String(DirectionDetailFormat.text("dawn_xp_level", locale: locale, kind.name, change.level(at: phase))))
                                .directionText(.titleLarge)
                                .accessibilityIdentifier("ascent.level")
                            CrewEvolution(change: change, phase: phase).frame(maxHeight: 230)
                        }
                    }.id(change)
                    HStack {
                        Button { clock.seek(0) } label: { Text("ascent_before", tableName: "Direction").frame(minWidth: 44, minHeight: 44) }
                        Slider(value: Binding(get: { clock.phase }, set: { clock.seek($0) }), in: 0...1) {
                            Text("ascent_position", tableName: "Direction")
                        }
                        Button { clock.seek(1) } label: { Text("ascent_after", tableName: "Direction").frame(minWidth: 44, minHeight: 44) }
                    }
                    .frame(minHeight: 44)
                    .disabled(reduced || still)
                    HStack {
                        Button {
                            clock.seek(clock.phase == 1 ? 0 : clock.phase, play: !clock.playing)
                        } label: {
                            Text(clock.playing ? "ascent_pause" : "ascent_play", tableName: "Direction")
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        Button { clock.seek(0, play: true) } label: {
                            Text("ascent_again", tableName: "Direction").frame(minHeight: 44)
                        }.accessibilityIdentifier("ascent.restart")
                    }.disabled(reduced || still)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84))]) {
                    ForEach(CompanionKind.allCases) { choice in
                        Button {
                            kind = choice
                            clock.seek(0, play: true)
                        } label: { chip(choice.name, active: kind == choice) }
                        .accessibilityIdentifier("ascent." + choice.rawValue)
                    }
                    ForEach([13, 5, 10, 20, 30], id: \.self) { value in
                        Button {
                            target = value
                            clock.seek(0, play: true)
                        } label: { chip("\(value - 1) → \(value)", active: target == value) }
                        .accessibilityIdentifier("ascent.to.\(value)")
                    }
                }
                Toggle(isOn: $clock.half) { Text("crew_half", tableName: "Direction") }
                    .accessibilityIdentifier("ascent.half")
                Toggle(isOn: $still) { Text("crew_still", tableName: "Direction") }
                    .accessibilityIdentifier("ascent.still")
            }
            .padding(DirectionSpacing.cardPadding)
        }
        .background(DirectionColor.cloud)
        .foregroundStyle(DirectionColor.carbon)
        .tint(DirectionColor.carbon)
        .buttonStyle(.plain)
    }

    private func chip(_ value: String, active: Bool) -> some View {
        Text(String(value)).directionText(.labelStrong)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(active ? DirectionColor.volt : DirectionColor.pure, in: Capsule())
            .accessibilityAddTraits(active ? .isSelected : [])
    }
}

#Preview("Six companions") {
    AscentStudio().directionPresented()
}
#endif
