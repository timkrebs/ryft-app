import Foundation

enum CrewAction: String, CaseIterable {
    case greet, listen, celebrate
}

extension CompanionKind {
    // The prototype starts with Pli. Do not index by the legacy CSV order (Zip first).
    var tempo: Double {
        switch self {
        case .pli: 1
        case .zip: 1.26
        case .loop: 1.09
        case .bloc: 0.92
        case .moa: 0.78
        case .pip: 1.14
        }
    }

    var leap: Double {
        switch self {
        case .pli, .moa: 0.71
        case .zip: 0.9
        case .loop: 1.28
        case .bloc: 0.6
        case .pip: 1.23
        }
    }
}

/// A finite pose, sampled in seconds. No display-link state or dependency on the render rate.
struct CrewAttention: Equatable {
    var eyeX = 0.0, eyeY = 0.0, shift = 0.0, pitch = 0.0
    var hand = 0.0, listen = 0.0, nod = 0.0, wave = 0.0, wink = 0.0
    var joy = 0.0, jump = 0.0, down = 0.0, lift = 0.0, roll = 0.0
    var confetti: Double?

    static func smooth(_ x: Double) -> Double {
        let f = max(0, min(1, x))
        return f * f * (3 - 2 * f)
    }

    static func reaction(_ kind: CompanionKind, _ action: CrewAction, age: Double) -> Self {
        let s = age * kind.tempo
        guard s.isFinite, s > 0, s < 4.7 else { return Self() }
        func beat(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
            smooth((s - a) / (b - a)) - smooth((s - c) / (d - c))
        }
        func parabola(_ peak: Double, _ half: Double) -> Double {
            max(0, 1 - pow((s - peak) / half, 2))
        }
        var cue = Self()
        switch action {
        case .greet:
            let arm = beat(0.06, 0.47, 1.42, 2.1)
            cue.hand = arm
            cue.roll = -0.105 * arm
            cue.wave = sin((s - 0.38) * (kind == .pip ? 17 : 12)) * arm
            switch kind {
            case .pli: break
            case .zip:
                cue.roll -= 0.12 * arm
                cue.lift = 0.092 * arm
            case .loop: cue.lift = 0.155 * arm * sin(9 * s)
            case .bloc: cue.lift = -0.105 * arm * beat(0.41, 0.72, 0.84, 1.22)
            case .moa: break
            case .pip:
                cue.roll -= 0.18 * arm
                cue.lift = 0.065 * arm * sin(10 * s)
                cue.wink = beat(0.55, 0.63, 0.94, 1.02)
            }
        case .listen:
            cue.listen = beat(0, 0.52, 3.8, 4.7)
            cue.roll = (kind == .bloc ? 0.115 : 0.2) * cue.listen
            cue.nod = cue.listen * (beat(0.6, 0.81, 0.88, 1.2) + 0.7 * beat(1.21, 1.44, 1.49, 1.88)
                + 0.74 * beat(2.5, 2.76, 2.86, 3.25))
        case .celebrate:
            cue.joy = beat(0.06, 0.47, 1.38, 2.1)
            cue.jump = (0.51 * parabola(0.55, 0.29) + 0.15 * parabola(1.11, 0.17)) * kind.leap
            cue.down = 0.095 * beat(0, 0.16, 0.17, 0.3) + 0.08 * beat(0.81, 0.88, 0.89, 1.03)
                + 0.035 * beat(1.27, 1.34, 1.38, 1.56)
            cue.roll = 0.1 * cue.joy * sin(s * 7)
            if s > 0.26 && s < 1.98 { cue.confetti = s }
        }
        return cue
    }

    mutating func blend(from old: Self, age: Double) {
        let follow = Self.smooth(age / 0.28)
        for key in [\Self.hand, \.listen, \.nod, \.wave, \.wink, \.joy, \.jump, \.down, \.lift, \.roll] {
            self[keyPath: key] += (old[keyPath: key] - self[keyPath: key]) * (1 - follow)
        }
    }
}

/// Retarget only the gaze while dragging. The body and the current gesture keep their own clocks.
struct CrewGreeting {
    let kind: CompanionKind
    let start: Double
    let action: CrewAction
    private let previous: CrewAttention
    private var origin: CrewAttention
    private var touched: Double
    private var x, y: Double

    init(_ kind: CompanionKind, at start: Double, x: Double, y: Double, previous: CrewAttention? = nil, action: CrewAction = .greet) {
        self.kind = kind
        self.start = start
        self.action = action
        self.previous = previous ?? CrewAttention()
        origin = self.previous
        touched = start
        self.x = x
        self.y = y
    }

    mutating func follow(_ point: CGPoint, at now: Double) {
        origin = sample(at: now)
        x = point.x
        y = point.y
        touched = now
    }

    func sample(at now: Double) -> CrewAttention {
        let age = now - start
        guard age.isFinite, age >= 0, x.isFinite, y.isFinite else { return CrewAttention() }
        if age == 0 { return previous }
        var pose = CrewAttention.reaction(kind, action, age: age)
        if age < 0.28 { pose.blend(from: previous, age: age) }
        let dt = max(0, now - touched)
        func track(_ from: Double, _ target: Double, _ speed: Double, delay: Double = 0) -> Double {
            let time = max(0, dt - delay)
            let value = from + (max(-1, min(1, target)) - from) * (1 - exp(-speed * time))
            return value * (1 - CrewAttention.smooth((time - 1.5) / 0.53))
        }
        pose.eyeX = track(origin.eyeX, x, 23)
        pose.eyeY = track(origin.eyeY, y, 23)
        pose.shift = track(origin.shift, x, 6.6, delay: touched == start ? 0.08 : 0)
        pose.pitch = track(origin.pitch, y, 5.4)
        return pose
    }
}
