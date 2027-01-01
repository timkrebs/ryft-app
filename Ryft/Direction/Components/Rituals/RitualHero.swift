#if DEBUG
import SwiftUI

struct RitualHero: View {
    let input: RitualInput
    let scene: FiligreeScene
    var name: String?
    var detail: (() -> Void)?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @State private var reaction: Date?
    @State private var taps = 0
    private var motion = DirectionLoadingMotion()
    private var reduceMotion: Bool { motion.paused || input.paused }

    private var part: RitualPart {
        switch scene {
        case .today: input.period
        case .training: .run
        case .nutrition: .water
        case .health: .breath
        }
    }

    private var heading: String {
        if scene != .today { return text("rit_\(part.rawValue)_heading") }
        let greeting = text("rit_\(part.rawValue)_hello")
        guard let name, !name.isEmpty else { return greeting }
        return DirectionDetailFormat.text("rit_greet", locale: locale, greeting, name)
    }

    private func text(_ key: String) -> String { DirectionDetailFormat.text(key, locale: locale) }

    private var line: String {
        if reaction != nil {
            let response = taps.isMultiple(of: 2) ? "again" : "hello"
            return text("rit_\(input.kind.id)_tap_\(response)")
        }
        if let memory = input.today[part] { return text(memory.title) }
        if part == .morning, let stretch = input.preferences[.morning] {
            return text(stretch ? "rit_again_stretch" : "rit_again_coffee")
        }
        return text("rit_\(input.kind.id)_\(part.rawValue)")
    }

    private var stacked: Bool { size >= .xxLarge }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Button { input.present(.menu) } label: {
                        HStack(spacing: 4) {
                            Text(String(DirectionDetailFormat.text("rit_badge", locale: locale, input.kind.name, input.level)))
                                .directionText(.captionStrong)
                            DirectionIconView(.down, size: 12)
                        }
                        .frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("ritual.menu")
                    if let detail {
                        Button(action: detail) {
                            Text(String(heading)).directionText(.titleSheet).frame(minHeight: 44, alignment: .leading)
                        }.accessibilityHint(Text("morning_briefing", tableName: "Direction"))
                            .accessibilityIdentifier("direction.today.briefing")
                    } else {
                        Text(String(heading)).directionText(.titleSheet)
                    }
                    Text(String(line)).directionText(.bodyM).fixedSize(horizontal: false, vertical: true)
                        .contentTransition(reduceMotion ? .identity : .opacity).frame(minHeight: 42, alignment: .topLeading)
                    Button { input.present(.play(part)) } label: {
                        HStack(spacing: 4) {
                            Text(String(text("rit_\(part.rawValue)_label"))).directionText(.labelStrong)
                            DirectionIconView(.right, size: 14)
                        }
                        .padding(.horizontal, 12).frame(minHeight: 44)
                        .foregroundStyle(DirectionColor.carbon).background(DirectionColor.pure, in: Capsule())
                    }
                    .accessibilityIdentifier("ritual.begin")
                    .padding(.top, 6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 17).padding(.bottom, 14)
                Color.clear.frame(maxWidth: stacked ? 56 : .infinity).frame(height: 1)
            }
            if stacked { sceneBody.frame(height: 216) }
        }
        .background { if !stacked { sceneBody } }
        .overlay(alignment: .topTrailing) { albumButton.padding(6) }
        .overlay { if !stacked { hotspots } }
        .foregroundStyle(input.period == .stars ? DirectionColor.pure : DirectionColor.carbon)
        .background(input.period == .stars ? RitualPalette.midnight : DirectionColor.nightDuration)
        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
        .multilineTextAlignment(.leading)
        .buttonStyle(DirectionPressStyle())
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: reaction)
        .task(id: reaction) {
            guard reaction != nil else { return }
            do { try await Task.sleep(for: .milliseconds(2600)) } catch { return }
            reaction = nil
        }
        .onChange(of: input.kind) { _, _ in reaction = nil; taps = 0 }
    }

    private var sceneBody: some View {
        RitualArtwork(kind: input.kind, level: input.level, part: part, period: input.period, scene: scene,
                      framing: .card, named: input.discovery != nil, stars: input.constellation,
                      second: input.today[part]?.second == true, paused: input.paused || input.covered, reaction: reaction)
            .overlay { if stacked { hotspots } }
    }

    private var hotspots: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            Button { taps += 1; reaction = .now } label: {
                Color.clear.frame(width: w * 0.37, height: h * 0.62).contentShape(Rectangle())
            }
            .position(x: w * 0.795, y: h * 0.6)
            .accessibilityLabel(Text(String(DirectionDetailFormat.text("rit_tap", locale: locale, input.kind.name))))
            .accessibilityValue(Text(String(line)))
            .accessibilityIdentifier("ritual.react")
            if scene == .today {
                Button { input.present(.play(.discovery)) } label: {
                    Color.clear.frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .position(x: w * 0.55, y: h * 0.80)
                .accessibilityLabel(Text("rit_discovery_label", tableName: "Direction"))
                .accessibilityIdentifier("ritual.find")
            }
        }
    }

    private var albumButton: some View {
        Button { input.present(.album) } label: {
            HStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4).fill(DirectionColor.lakeSky[0]).rotationEffect(.degrees(-14))
                    DirectionIconView(.mountain, size: 16).background(DirectionColor.pure).rotationEffect(.degrees(9))
                }.frame(width: 19, height: 18)
                if !stacked { Text("rit_album", tableName: "Direction").directionText(.captionStrong) }
                if input.unread { Circle().fill(DirectionColor.recovery).frame(width: 7, height: 7) }
            }
            .padding(.horizontal, 10).frame(minWidth: 44, minHeight: 36)
            .background(DirectionColor.pure, in: Capsule()).foregroundStyle(DirectionColor.carbon)
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .accessibilityLabel(Text("rit_album", tableName: "Direction"))
        .accessibilityIdentifier("ritual.album")
    }
}

#Preview {
    RitualHero(input: .example, scene: .today, name: "Tim").padding().directionPresented()
}
#endif
