#if DEBUG
import SwiftUI

/// A purely visual replay. The owner of a progress event decides whether to present it.
struct CrewEvolution: View {
    let kind: CompanionKind
    let from: Int
    let to: Int
    let elapsed: Double

    static func crossesStage(from: Int, to: Int) -> Bool {
        from >= 1 && to <= 30 && CrewFrame.stages.contains { from < $0 && $0 <= to }
    }

    private func ease(_ start: Double, _ end: Double) -> Double {
        let u = min(1, max(0, (elapsed - start) / (end - start)))
        return 0.5 - 0.5 * cos(.pi * u)
    }

    var body: some View {
        let mix = ease(0.48, 0.8)
        let cheer = ease(0.8, 0.92) * (1 - ease(1.6, 1.9))
        ZStack {
            if mix < 1 { CompanionFigure(kind: kind, level: from).opacity(1 - mix) }
            if mix > 0 && cheer < 1 {
                CompanionFigure(kind: kind, level: to).opacity(mix * (1 - cheer))
            }
            if cheer > 0 {
                CompanionFigure(kind: kind, level: to, pose: .celebrate, seconds: (elapsed - 0.8) * 1.66)
                    .opacity(cheer)
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    CrewEvolution(kind: .loop, from: 19, to: 20, elapsed: 1.2).directionPresented()
}
#endif
