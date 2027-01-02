#if DEBUG
import SwiftUI

struct RitualStory: View {
    let input: RitualInput
    let part: RitualPart
    let moonlight: Bool
    let send: @MainActor (RitualAction) async -> Bool
    let open: (RitualPage) -> Void
    let close: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var phase
    @State private var active = false
    @State private var simulated = false
    @State private var elapsed = 0
    @State private var previousLevel: Int?
    @State private var replay = 0
    private var motion = DirectionLoadingMotion()
    private var reduceMotion: Bool { motion.paused || input.paused }

    private var memory: RitualMemory? { input.today[part] }
    private var done: Bool {
        switch part {
        case .stars: input.constellation
        case .discovery: input.discovery != nil
        case .run: input.confirmed
        default: memory != nil
        }
    }

    private var period: RitualPart {
        if moonlight { return .stars }
        switch part {
        case .morning, .stars, .reflection: return part
        case .discovery: return .water
        default: return input.period == .stars ? .reflection : input.period
        }
    }

    private var duration: Int { part == .breath ? 10 : 7 }
    private var ascent: CrewAscent? {
        if simulated { return CrewAscent(input.kind, from: input.level, to: input.level + 1) }
        return previousLevel.flatMap { CrewAscent(input.kind, from: $0, to: input.level) }
    }

    var body: some View {
        GeometryReader { proxy in
            let height = max(270, proxy.size.height * 0.53)
            ScrollView {
                VStack(spacing: -28) {
                    RitualArtwork(kind: input.kind, level: input.level, part: part, period: period,
                                  scene: part.scene, framing: .story, named: input.discovery != nil,
                                  stars: part == .stars && input.constellation, second: memory?.second == true,
                                  finished: done || simulated, paused: input.paused, ascent: ascent, breathing: active && part == .breath)
                        .frame(height: height + proxy.safeAreaInsets.top)
                        .id("\(done)-\(active)-\(replay)")
                        .transition(.opacity)
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(kicker)).directionText(.captionStrong).foregroundStyle(DirectionColor.muted)
                        Text(String(title)).directionText(.titleSheet).accessibilityAddTraits(.isHeader)
                        Text(String(copy)).directionText(.bodyLParagraph).fixedSize(horizontal: false, vertical: true)
                        if !done, !active, !simulated, part == .water || part == .run {
                            Text(String(text("rit_\(part.rawValue)_notice"))).directionText(.captionMedium)
                                .foregroundStyle(DirectionColor.muted)
                        }
                        VStack(spacing: 8) { controls }.padding(.top, 6)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(22)
                    .frame(minHeight: proxy.size.height - height + 28, alignment: .top)
                    .background(DirectionColor.pure, in: UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30))
                    .id("\(done)-\(active)").transition(.opacity.combined(with: .offset(y: 12)))
                }
            }
            .background(DirectionColor.pure)
            .ignoresSafeArea(edges: .top)
            .overlay(alignment: .top) {
                if period == .stars {
                    LinearGradient(colors: [DirectionColor.nightDuration, DirectionColor.nightDuration.opacity(0.86), .clear],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: proxy.safeAreaInsets.top + 16)
                        .offset(y: -proxy.safeAreaInsets.top).allowsHitTesting(false)
                }
            }
        }
        .background(DirectionColor.pure.ignoresSafeArea())
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.36), value: done)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: active)
        .onChange(of: phase) { _, value in if value != .active { active = false } }
        .task(id: active) {
            guard active else { return }
            for step in 1...duration {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                guard !Task.isCancelled, active, phase == .active else { return }
                elapsed = step
            }
            if part == .breath { complete() } else { simulated = true }
            active = false
        }
    }

    private func text(_ key: String) -> String { DirectionDetailFormat.text(key, locale: locale) }
    private var prefix: String { "rit_\(input.kind.id)_" }
    private var label: String { "rit_\(part.rawValue)" }
    private var kicker: String {
        if let ascent {
            return DirectionDetailFormat.text(simulated ? "rit_preview_level" : "rit_levelup", locale: locale, ascent.to)
        }
        if active { return DirectionDetailFormat.text("rit_timer", locale: locale, duration - elapsed) }
        if moonlight { return text("rit_by_night") }
        if done, memory != nil { return text("rit_saved") }
        return text(label + "_place")
    }

    private var title: String {
        if moonlight { return text("rit_light") }
        if simulated { return text("rit_lap") }
        if active { return text(part == .run ? "rit_lap" : (elapsed < 5 ? "rit_in" : "rit_out")) }
        if done {
            if part == .discovery { return text(prefix + (input.discovery == true ? "b" : "a")) }
            if part == .run { return DirectionDetailFormat.text("rit_week", locale: locale, input.weekCount, input.goal) }
            return text(memory?.title ?? label + "_first")
        }
        return text(part == .discovery ? prefix + "find" : label + "_title")
    }

    private var copy: String {
        if moonlight {
            let name = text(prefix + (input.discovery == true ? "b" : "a"))
            return DirectionDetailFormat.text("rit_return", locale: locale, name)
        }
        if active || simulated { return text(part == .breath ? "rit_slow" : "rit_preview") }
        if done { return text(memory?.caption ?? prefix + part.rawValue + "_end") }
        if part == .reflection, let morning = input.today[.morning] {
            return text(morning.second ? "rit_long_day" : "rit_good_coffee")
        }
        if part == .morning, input.preferences[.morning] != nil { return text("rit_remember") }
        return text(prefix + part.rawValue)
    }

    private func complete(second: Bool = false) {
        let level = input.level
        Task { if await send(.complete(part, second: second)) { previousLevel = level } }
    }

    @ViewBuilder private var controls: some View {
        if active {
            ProgressView(value: Double(elapsed), total: Double(duration))
                .accessibilityLabel(Text(String(kicker))).tint(DirectionColor.carbon)
            secondary("rit_cancel") { active = false }
        } else if simulated {
            primary("rit_replay", .play) { simulated = false; elapsed = 0; active = true }
            secondary("rit_done", close)
        } else if moonlight {
            primary("rit_sky", .sparkle) { open(.play(.stars)) }
            secondary("rit_sleep", close)
        } else if done {
            if part == .discovery { primary("rit_jump", .moon) { open(.moonlight) } }
            if memory != nil {
                if part == .discovery {
                    secondary("rit_album") { open(.album) }
                } else { primary("rit_view", .book) { open(.album) } }
            }
            if part == .water, let memory { secondary("rit_undo") { Task { _ = await send(.undoWater(memory.id)) } } }
            if part == .stars || ascent != nil { secondary("rit_replay") { replay += 1 } }
            secondary("rit_done", close)
        } else {
            switch part {
            case .stars:
                primary("rit_connect", .star) { complete() }
            case .run, .breath:
                primary(part == .run ? "rit_simulate" : "rit_start", .play) { elapsed = 0; active = true }
                if part == .run { secondary("rit_confirm") { complete() } }
            case .morning, .reflection, .water, .discovery:
                choice(false)
                choice(true)
            }
        }
    }

    private func choice(_ second: Bool) -> some View {
        let base = part == .discovery ? "rit_" + input.kind.id : label
        let key = base + (second ? "_b" : "_a")
        let favorite = input.preferences[part] == second
        let hint = favorite ? "rit_favorite_choice" : label + (second ? "_hint_b" : "_hint_a")
        return Button { complete(second: second) } label: {
            HStack(spacing: 13) {
                DirectionIconView(second && part == .morning ? .rise : part.icon)
                    .frame(width: 42, height: 42)
                    .background((input.preferences[part] ?? false) == second ? DirectionColor.volt : DirectionColor.pure, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(text(key))).directionText(.bodyMStrong)
                    Text(String(text(hint))).directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
                }
                Spacer(minLength: 0)
                DirectionIconView(.right, size: 16)
            }
            .padding(13).background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: DirectionRadius.selectRow))
        }
        .multilineTextAlignment(.leading).accessibilityIdentifier(second ? "ritual.choice.b" : "ritual.choice.a")
    }

    private func primary(_ key: String, _ icon: DirectionIcon, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                DirectionIconView(icon)
                Text(String(text(key))).directionText(.button)
            }.padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 56)
                .background(DirectionColor.volt, in: Capsule())
        }.accessibilityIdentifier(key)
    }

    private func secondary(_ key: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(String(text(key))).directionText(.bodyMStrong).frame(maxWidth: .infinity, minHeight: 44)
        }.accessibilityIdentifier(key)
    }
}

#Preview {
    RitualStory(input: .example, part: .morning, moonlight: false, send: { _ in true }, open: { _ in }, close: {})
        .directionPresented()
}
#endif
