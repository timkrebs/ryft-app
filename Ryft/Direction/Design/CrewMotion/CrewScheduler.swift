import Foundation

/// A pulse delivered by a caller after a confirmed action. The same pulse never replays on redraw.
struct CrewReaction: Equatable {
    let id = UUID()
    let gesture: String?

    init(_ gesture: String? = nil) { self.gesture = gesture }
}

/// All state belongs to one presentation. The renderer reads a sample and never chooses gestures.
struct CrewScheduler {
    enum Mode { case preview, home }

    let scene: CrewScene
    let speed: Double
    let gestures: [CrewGesture]
    let mode: Mode
    private var random: Generator
    private(set) var phase = 0.0
    private(set) var age = 0.0
    private(set) var gesture: CrewGesture?
    private(set) var pending: CrewGesture?
    private(set) var previous: String?
    private(set) var delay = 0.0
    private var remainder = 0.0
    var halfSpeed = false
    var automatic = true {
        didSet {
            if automatic && !oldValue { delay = mode == .preview ? 1 : interval(first: true) }
        }
    }

    init(kind: CompanionKind, level: Int, pose: CompanionPose, mode: Mode = .home, seed: UInt64 = 1) {
        let scene = CrewScene(kind: kind, level: min(30, max(1, level)), pose: pose)
        self.scene = scene
        self.mode = mode
        speed = scene.speed
        gestures = scene.gestures
        random = Generator(state: seed)
        delay = interval(first: true)
    }

    var frame: CrewFrame {
        CrewFrame(kind: scene.kind, level: scene.level, pose: scene.pose, phase: phase, gesture: gesture?.key, age: age)
    }

    var ready: Bool {
        switch scene.pose {
        case .morning, .water: phase < 0.26 || phase > 5.33
        case .review: phase > 0.55 && phase < 3.7
        default: true
        }
    }

    var rate: Double {
        guard let gesture else { return 1 }
        let u = max(0, min(1, age / 0.57, (gesture.duration - age) / 0.62))
        let mix = (1 - cos(.pi * u)) / 2
        let target: Double
        switch (scene.kind, scene.pose) {
        case (.pli, .training), (.pli, .review): target = 0.04
        case (.pli, _), (_, .night): target = 1
        case (.zip, _) where gesture.key == "g011" || gesture.key == "g031": target = 1.32
        case (_, .morning), (_, .water), (_, .review): target = 0.14
        case (.zip, _): target = 0.88
        case (.loop, _): target = 0.97
        case (.bloc, _): target = 0.57
        case (.moa, _): target = 0.68
        case (.pip, _): target = 0.82
        }
        return 1 + (target - 1) * mix
    }

    /// The reference limits large gaps to 70 ms. Fixed integration steps keep 30, 60 and 120 Hz in phase.
    mutating func advance(by elapsed: Double) {
        guard elapsed.isFinite, elapsed > 0 else { return }
        let step = 1.0 / 600
        remainder += min(0.07, elapsed) * (halfSpeed ? 0.5 : 1)
        while remainder + 1e-12 >= step {
            remainder -= step
            tick(step)
        }
    }

    private mutating func tick(_ dt: Double) {
        if let current = gesture {
            age += dt * (pending != nil && mode == .preview ? 3 : 1)
            phase += dt * speed * rate
            if age + 1e-12 >= current.duration {
                gesture = pending
                pending = nil
                age = 0
                if let gesture { previous = gesture.key } else { delay = interval(first: false) }
            }
        } else {
            if automatic && !gestures.isEmpty {
                delay = max(0, delay - dt)
                if delay <= 1e-12 && ready { trigger() }
            }
            phase += dt * speed
        }
        if phase >= 6 - 1e-12 { phase = max(0, phase - 6) }
    }

    mutating func trigger(_ key: String? = nil) {
        guard let first = gestures.first else { return }
        let next: CrewGesture
        if let key {
            guard let choice = gestures.first(where: { $0.key == key }) else { return }
            next = choice
        } else if let previous, gestures.count > 1 {
            let alternatives = gestures.filter { $0.key != previous }
            next = alternatives[Int.random(in: alternatives.indices, using: &random)]
        } else {
            next = first
        }
        if gesture != nil {
            pending = next
        } else {
            gesture = next
            previous = next.key
            age = 0
        }
    }

    mutating func seek(_ newPhase: Double) {
        guard newPhase.isFinite else { return }
        phase = min(6.0.nextDown, max(0, newPhase))
        suspend()
    }

    /// Resume at the same point in the base loop without replaying unseen reactions.
    mutating func suspend() {
        gesture = nil
        pending = nil
        age = 0
        remainder = 0
        delay = interval(first: false)
    }

    private mutating func interval(first: Bool) -> Double {
        guard !gestures.isEmpty else { return .infinity }
        if mode == .home {
            return Double.random(in: first ? 8...15 : 25...50, using: &random) * (scene.pose == .night ? 2 : 1)
        }
        if !first { return Double.random(in: 3.7...7.7, using: &random) }
        switch scene.pose {
        case .morning: return 2.45
        case .water: return 2
        default: return 1.35
        }
    }

    private struct Generator: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }
}

/// Injectable monotonic samples. Pausing severs the link to the last timestamp.
struct CrewClock {
    private static let origin = ContinuousClock.now
    static var now: TimeInterval { origin.duration(to: .now) / .seconds(1) }

    private var previous: TimeInterval?

    mutating func sample(_ now: TimeInterval) -> TimeInterval {
        guard now.isFinite else { return 0 }
        defer { previous = now }
        return max(0, now - (previous ?? now))
    }

    mutating func pause() { previous = nil }
}
