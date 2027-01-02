import SwiftUI

/// A snapshot in reference coordinates. Only the scheduler applies the speed multiplier.
struct CrewFrame {
    let kind: CompanionKind
    let level: Int
    let pose: CompanionPose
    let phase: Double
    let gesture: String?
    let age: Double
    var panorama = false
    var attention = CrewAttention()
    #if DEBUG
    // Keep the existing jumping jacks and strength poses outside a lakeside lap.
    var lakesideLap = false
    #endif

    static func sample(_ kind: CompanionKind, _ level: Int, _ pose: CompanionPose, _ phase: Double) -> Self {
        let time = phase.isFinite ? max(0, phase) : 0
        return Self(kind: kind, level: level, pose: pose,
                    phase: pose == .idle ? time : time.truncatingRemainder(dividingBy: 6),
                    gesture: nil, age: 0)
    }

    /// The caller has already placed the origin at the ground contact.
    func drawGrounded(_ context: GraphicsContext) {
        var local = context
        local.translateBy(x: -80, y: -59 - 72)
        var sample = self
        sample.panorama = true
        sample.draw(local, size: CGSize(width: 160, height: 144))
    }

    var id: Int { CompanionKind.allCases.firstIndex(of: kind) ?? 0 }
    /// The unlabelled decorative portrait wears the full kit. Never used as account progress.
    static let signatureLevel = 10
    static let stages = [1, 5, 10, 20, 30]
    var q: Int { Self.stages.lastIndex { $0 <= level } ?? 0 }
    var t: Int { CompanionPose.day.firstIndex(of: pose) ?? -1 }
    var mode: Int {
        guard let gesture else { return -1 }
        return CrewScene(kind: kind, level: level, pose: pose).gestures.firstIndex { $0.key == gesture } ?? -1
    }

    func draw(_ context: GraphicsContext, size: CGSize) {
        let c = CrewPen(context)
        c.context.translateBy(x: size.width / 2, y: size.height / 2)
        let scale = min(size.width / 160, size.height / 144)
        c.context.scaleBy(x: scale, y: scale)
        if pose == .idle || pose == .celebrate {
            let cue = pose == .celebrate ? CrewAttention.reaction(kind, .celebrate, age: phase) : attention
            CrewInk(frame: self, cue: cue, pen: c).draw()
        } else if kind == .pli {
            drawPli(c)
        } else {
            drawEnsemble(c)
        }
    }

    /// Periodic cubic interpolation with zero velocity at direction changes.
    func sampleLeg(_ knots: [[Double]], _ j: Int, _ f: Double, _ i: Int) -> Double {
        let a = knots[j], b = knots[j + 1]
        let before = knots[j == 0 ? 7 : j - 1], after = knots[j == 7 ? 1 : j + 2]
        let dt = b[0] - a[0], x = (f - a[0]) / dt
        func slope(_ l: Double, _ m: Double, _ r: Double, _ dl: Double, _ dr: Double) -> Double {
            let left = (m - l) / dl, right = (r - m) / dr
            return left * right <= 0 ? 0 : 2 * left * right / (left + right)
        }
        let va = slope(before[i], a[i], b[i], a[0] - before[0] + (j == 0 ? 1 : 0), dt)
        let vb = slope(a[i], b[i], after[i], dt, after[0] - b[0] + (j == 7 ? 1 : 0))
        return a[i] + (b[i] - a[i]) * x * x * (3 - 2 * x) + dt * x * (1 - x) * ((1 - x) * va - x * vb)
    }
}
