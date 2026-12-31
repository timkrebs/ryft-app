import SwiftUI

/// The landscape supplies the ground shadow and the sky. A single clock drives both layers.
struct CompanionPanoramaFigure: View {
    let kind: CompanionKind
    let level: Int
    let pose: CompanionPose
    let seconds: Double
    var attention = CrewAttention()

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 122, size.height / 112)
            context.translateBy(x: size.width / 2, y: size.height - 14 * scale)
            context.scaleBy(x: scale * 122 / 160, y: scale * 122 / 160)
            let phase = seconds.isFinite ? max(0, seconds) : 0
            var frame = CrewFrame.sample(kind, level, pose, phase)
            frame.attention = attention
            frame.drawGrounded(context)
        }
        .accessibilityHidden(true)
    }
}

extension CompanionDrawing {
    /// Secondary motion follows the same clock as the planted feet and hand-held props.
    func panoramaTransform(x: Double, y: Double, lean: Double, width: Double, height: Double) -> CGAffineTransform {
        var x = x, y = y, lean = lean
        if kind == .pli {
            let calm = sin(angle*2)
            switch pose {
            case .morning, .water:
                x = pose == .morning ? -4 : -5 + 3*sip
                y = 1.55*calm - 2*yawn + 0.8*pow(sip, 3)*(0.5 - 0.5*cos(6*angle))
                lean = pose == .morning ? 0.14 - 0.27*yawn - 0.31*sip + 0.02*calm : -0.24*sip + 0.05*toast + 0.04*calm
            case .review:
                x = -4
                lean = 0.05 + 0.16*(1 - cue(0.74, 0.825, 0.888, 0.997)) + 0.016*sin(6*angle)
            case .night:
                x = -12
                lean = -0.47 + 0.022*wave
            case .training:
                lean = 0.12 + 0.05*sin(step)
            default: break
            }
        } else {
            if drinking {
                y += 0.9*sip*sin(8*angle)
                if kind == .zip { lean += 0.1*sin(4*angle)*toast }
            }
            if pose == .night { lean += 0.034*wave }
            if pose == .training {
                switch kind {
                case .loop: lean = 0.05*sin(step)
                case .pip: lean = 0.084*sin(step)
                case .bloc: lean = 0.09*pow(0.5 - 0.5*cos(3*angle), 1.3)
                default: break
                }
            }
        }
        return CGAffineTransform(translationX: x, y: y).rotated(by: lean).scaledBy(x: width, y: height)
    }

    func panoramaAccents(_ g: GraphicsContext) {
        let pulse = sin(3*angle)
        if pose == .movement || pose == .training {
            if kind == .pip {
                draw(at(g, -60, -32, 0, 0.14 + 0.04*wave), Art.spark, lime, width: 9)
                draw(at(g, 42, -58, 0, 0.10 + 0.04*pulse), Art.spark, lime, width: 9)
            } else if kind == .moa {
                for d in [-1.0, 1] {
                    curve(g, 20*d, 46, 36*d, 44 - 2*cos(angle), 51*d, 47, width: 2)
                }
            }
        } else if pose == .night {
            for d in [-1.0, 1] {
                if kind == .zip {
                    curve(g, -60, -29+6*d, -46, -26+6*d+3*pulse, -34, -30+6*d, width: 1.9)
                } else if kind == .pip {
                    draw(at(g, -42+9*d, -45-4*d, 0, 0.1+0.04*pulse*d), Art.spark, lime, width: 9)
                }
            }
        }
    }

    /// The standalone sleep pose supplies its own moon unless Moa already wears the crescent.
    var showsSleepMoon: Bool { pose == .night && !panorama && (kind != .moa || stage != 4) }

    /// The reference scales about the soles, y = 58 in the figure's local drawing.
    var panoramaScale: Double {
        if kind == .pli {
            // Reserve room for the tip of the largest curl at the top of a jumping jack.
            let size = [0.71, 0.86, 0.89, 0.92, 0.94][stage]
            if pose == .movement { return min(size, 0.91) }
            return size * (pose == .night ? 0.87 : pose == .review ? 0.91 : 1)
        }
        let size = [0.75, 0.85, 0.88, 0.89, 0.91][stage]
        return size * (kind == .zip ? 0.91 : 1) * (resting ? 0.87 : 1)
    }
}

#if DEBUG
#Preview("Panorama figures") {
    VStack {
        ForEach(CompanionPose.day, id: \.rawValue) { pose in
            HStack(spacing: 0) {
                ForEach(CompanionKind.allCases) { kind in
                    CompanionPanoramaFigure(kind: kind, level: 10, pose: pose, seconds: 1.1)
                        .aspectRatio(122.0 / 112, contentMode: .fit)
                }
            }
        }
    }
    .directionPresented()
}
#endif
