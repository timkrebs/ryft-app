import SwiftUI

enum FiligreeScene: String, CaseIterable {
    case today = "FiligreeToday"
    case training = "FiligreeTraining"
    case nutrition = "FiligreeNutrition"
    case health = "FiligreeHealth"

    // The prototype places its paths in a 1010-unit-wide drawing over each original.
    var height: Double {
        switch self {
        case .today: 463
        case .training: 482
        case .nutrition: 356
        case .health: 449
        }
    }

    func cover(_ size: CGSize) -> CGRect {
        let scale = max(size.width / 1010, size.height / height)
        let width = 1010 * scale
        let scaledHeight = height * scale
        // Keep the tree trunks inside narrow cards. The left sky has room to crop.
        let overflow = max(0, width - size.width)
        let right = self == .training ? overflow / 2 : min(overflow / 2, width * 0.02)
        return CGRect(x: right - overflow, y: (size.height - scaledHeight) / 2, width: width, height: scaledHeight)
    }
}

/// A single crop keeps the glints registered to the sun, running lane and water on every device.
/// Pass seconds when another foreground element already supplies the scene's animation clock.
struct FiligreeLandscape: View {
    let scene: FiligreeScene
    var paused = false
    var seconds: Double?

    var body: some View {
        GeometryReader { proxy in
            let crop = scene.cover(proxy.size)
            Image(decorative: scene.rawValue)
                .resizable()
                .interpolation(.high)
                .overlay {
                    if let seconds {
                        highlights(at: seconds)
                    } else {
                        DirectionSceneClock(stopped: paused) { elapsed, _ in
                            highlights(at: elapsed)
                        }
                    }
                }
                .frame(width: crop.width, height: crop.height)
                .position(x: crop.midX, y: crop.midY)
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func highlights(at seconds: Double) -> some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 1010, y: size.height / scene.height)
            let painter = FiligreePainter(context: context, seconds: seconds)
            switch scene {
            case .today: painter.today()
            case .training: painter.training()
            case .nutrition: painter.nutrition()
            case .health: painter.health()
            }
        }
    }
}

#if DEBUG
#Preview("Filigree · four landscapes") {
    ScrollView {
        VStack(spacing: DirectionSpacing.cardGap) {
            ForEach(FiligreeScene.allCases, id: \.self) { scene in
                FiligreeLandscape(scene: scene)
                    .aspectRatio(1010 / scene.height, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
            }
        }
        .padding(DirectionSpacing.cardPadding)
    }
    .environment(\.directionPageVisible, true)
    .directionPresented()
}
#endif
