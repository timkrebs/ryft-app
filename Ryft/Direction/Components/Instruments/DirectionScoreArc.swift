import SwiftUI

/// The decorative semicircle in Today’s two score tiles. The tile owns the
/// reading, the spoken summary and the colour shared with its status badge.
struct DirectionScoreArc: View {
    let fraction: Double
    let tint: Color
    let animated: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    nonisolated private static let marks = 41
    nonisolated private static let reference = CGSize(width: 148, height: 90)

    nonisolated static func activeCount(_ fraction: Double) -> Int {
        guard fraction.isFinite else { return 0 }
        return Int((Double(marks) * min(1, max(0, fraction))).rounded(.toNearestOrAwayFromZero))
    }

    var body: some View {
        let progress = fraction.isFinite ? min(1, max(0, fraction)) : 0
        ZStack {
            Ticks(progress: 1).fill(DirectionColor.scoreTrack)
            // Animate just the mask. A simultaneous tint change retains the
            // badge’s transaction, even if the new reading crosses two bands.
            tint.mask {
                Ticks(progress: progress)
                    .animation(reduceMotion ? nil : (animated ? DirectionMotion.presentation : nil), value: progress)
            }
        }
        .aspectRatio(Self.reference, contentMode: .fit)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private struct Ticks: Shape {
        var progress: Double

        var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }

        func path(in rect: CGRect) -> Path {
            let reference = DirectionScoreArc.reference
            let scale = min(rect.width / reference.width, rect.height / reference.height)
            guard scale > 0 else { return Path() }
            let center = CGPoint(x: rect.midX, y: rect.midY + (77 - reference.height / 2) * scale)
            var path = Path()
            for index in 0..<DirectionScoreArc.activeCount(progress) {
                let angle = CGFloat(index) * .pi / CGFloat(DirectionScoreArc.marks - 1)
                let dx = -cos(angle) * scale
                let dy = -sin(angle) * scale
                let length: CGFloat = index.isMultiple(of: 5) ? 13 : 9
                path.move(to: CGPoint(x: center.x + 71 * dx, y: center.y + 71 * dy))
                path.addLine(to: CGPoint(x: center.x + (71 - length) * dx, y: center.y + (71 - length) * dy))
            }
            return path.strokedPath(StrokeStyle(lineWidth: 3.1 * scale, lineCap: .round))
        }
    }
}

#Preview {
    DirectionScoreArc(fraction: 0.82, tint: DirectionColor.scoreGreen, animated: false)
        .frame(width: 148)
        .padding(DirectionSpacing.cardPadding)
        .background(DirectionColor.scoreSurface)
        .directionPresented()
}
