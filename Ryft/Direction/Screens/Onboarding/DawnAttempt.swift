import Foundation

/// Only choices, never points, permissions or account data.
enum DirectionSignInRoute: Hashable, CaseIterable { case goal, lesson, forms, signup, existing }

struct DawnAttempt {
    typealias Step = DirectionSignInRoute
    let id = UUID()
    var path: [Step] = []
    var kind: CompanionKind?
    var goal = DawnGoal.fit
    var deferred = false
    var provider: UUID?

    var answer: DirectionPreviewChoice {
        if deferred { return .init(skippedGoal: true) }
        let choice: DirectionProfileGoal = switch goal {
        case .strength: .strength
        case .fit: .fitter
        case .sleep, .recovery: .sleep
        }
        return .init(goal: choice)
    }

    var busy: Bool { provider != nil }

    mutating func begin(_ kind: CompanionKind?) {
        guard path.isEmpty, !busy else { return }
        self.kind = kind
        deferred = false
        path = [.goal]
    }

    mutating func advance(from step: Step, skip: Bool = false) {
        guard path.last == step, !busy else { return }
        switch step {
        case .goal:
            deferred = skip
            path.append(kind == nil || skip ? .signup : .lesson)
        case .lesson: path.append(skip ? .signup : .forms)
        case .forms: path.append(.signup)
        case .signup, .existing: break
        }
    }

    mutating func switchEntry(existing: Bool) {
        guard !busy else { return }
        self = DawnAttempt(path: existing ? [.existing] : [])
    }
}
