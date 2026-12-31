#if DEBUG
import SwiftUI

struct JourneyLake: View {
    let input: JourneyInput
    @State private var visit = UUID()
    @State private var selection: LakeChoice?
    @State private var start: Date?
    @State private var onScreen = false
    private var motion = DirectionLoadingMotion()

    private var prompt: LocalizedStringKey {
        if selection == .waves { return "journey_listen" }
        if selection == .stone { return "journey_skip_stone" }
        if input.lakePending { return "journey_pending" }
        switch input.lastVisit {
        case .stone: return "journey_last_stone"
        case .waves: return "journey_last_waves"
        case nil: return "journey_invite"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("journey_lake", tableName: "Direction").directionText(.titleSection)
            scene.frame(height: 166).clipShape(RoundedRectangle(cornerRadius: DirectionRadius.field))
                .accessibilityHidden(true)
                .onScrollVisibilityChange { onScreen = $0 }
            Text(prompt, tableName: "Direction").directionText(.bodyLMedium)
            if let selection {
                if input.lakePending { Text("journey_pending", tableName: "Direction").directionText(.labelStrong) }
                DirectionSecondaryButton("journey_repeat") { play(selection, replay: true) }
            } else if !input.lakePending {
                DirectionPrimaryButton("journey_stone") { play(.stone) }.accessibilityIdentifier("journey.stone")
                DirectionSecondaryButton("journey_waves") { play(.waves) }.accessibilityIdentifier("journey.waves")
            }
        }
        .journeyCard()
        .task(id: start) {
            guard start != nil else { return }
            try? await Task.sleep(for: .seconds(selection == .waves ? 4.7 : 2.4))
            if !Task.isCancelled { start = nil }
        }
        .onChange(of: motion.paused) { if motion.paused { start = nil } }
    }

    private func play(_ choice: LakeChoice, replay: Bool = false) {
        selection = choice
        if !motion.paused { start = .now }
        if !replay { input.send(.visit(visit, choice)) }
    }

    private var scene: some View {
        let still = motion.paused || !onScreen || start == nil
        return TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 30, paused: still)) { tick in
            let time = still ? 0 : max(0, tick.date.timeIntervalSince(start ?? tick.date))
            ZStack(alignment: .bottomTrailing) {
                HealthLakeScene(seconds: time)
                if time > 0 {
                    Canvas { context, size in
                        let stone = selection == .stone
                        let flight = min(1, time / 0.72)
                        let x = size.width * (0.69 - flight * 0.38)
                        let y = size.height * (0.59 + flight * 0.2 - 1.5 * flight * (1 - flight))
                        if stone && flight < 1 {
                            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 7, height: 5)), with: .color(DirectionColor.carbon))
                        }
                        for index in 0..<3 {
                            let t = (time - (stone ? 0.72 : 0) - Double(index) * 0.23) / 1.25
                            guard (0...1).contains(t) else { continue }
                            let r = 5 + t * 65
                            let box = CGRect(x: size.width * 0.31 - r, y: size.height * 0.79 - r / 4, width: 2 * r, height: r / 2)
                            context.stroke(Path(ellipseIn: box), with: .color(DirectionColor.pure.opacity(1 - t)), lineWidth: 2)
                        }
                    }
                }
                CompanionFigure(kind: .pli, level: input.level, seconds: time,
                                attention: .reaction(.pli, selection == .stone ? .celebrate : .listen, age: time))
                    .frame(width: 132, height: 126)
                    .padding(.bottom, 6)
            }
        }
    }
}

#Preview("Pli remembers") {
    ScrollView { JourneyLake(input: JourneyInput(kind: .pli, mode: .illustrated, lastVisit: .waves)).padding() }
        .background(DirectionColor.cloud).directionPresented()
}
#endif
