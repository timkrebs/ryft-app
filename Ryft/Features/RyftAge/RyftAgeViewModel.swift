import Foundation
import Observation

/// An answer that can be shown on both Insights and the pushed page.
struct RyftAgePresentation: Equatable {
    struct Reading: Equatable {
        let age: Double
        let calendarAge: Int
        let delta: Double
        let interval: RyftAgeInterval
        let confidence: RyftAgeConfidence
        let window: RyftAgeWindow
    }

    enum Content: Equatable {
        case reading(Reading)
        case collecting(RyftAgeProgress)
        case birthYear
    }

    static let weeksForPreliminary = 2
    static let weeksForFull = 5

    let answer: RyftAge
    let content: Content
    let updatedAt: Date
    var isStale = false

    init?(_ answer: RyftAge, at updatedAt: Date, isStale: Bool = false) {
        switch answer.status {
        case .ok, .preliminary:
            guard let age = answer.age, let calendarAge = answer.chronologicalAge, let delta = answer.delta,
                  let interval = answer.interval, let confidence = answer.confidence, let window = answer.window else {
                return nil
            }
            content = .reading(.init(age: age, calendarAge: calendarAge, delta: delta,
                                     interval: interval, confidence: confidence, window: window))
        case .locked:
            switch answer.locked?.reason {
            case .birthYearMissing?: content = .birthYear
            case .notEnoughData?:
                if let progress = answer.locked?.progress {
                    content = .collecting(progress)
                } else if let window = answer.window {
                    content = .collecting(.init(validWeeks: window.validWeeks, weeksForPreliminary: Self.weeksForPreliminary,
                                                weeksForFull: Self.weeksForFull))
                } else {
                    return nil
                }
            default: return nil
            }
        default: return nil
        }
        self.answer = answer
        self.updatedAt = updatedAt
        self.isStale = isStale
    }

    var isPreliminary: Bool { answer.status == .preliminary }

    var history: ArraySlice<RyftAgeWeek> {
        if case .birthYear = content { return [] }
        return answer.history.prefix(12)
    }

    static func visibleOptions(_ answer: RyftAge) -> [RyftAgeOption] {
        guard !answer.floorApplied else { return [] }
        return answer.options.filter { [.steps, .sleepDuration, .heartZoneMinutes].contains($0.input) }
    }
}

@MainActor
@Observable
final class RyftAgeViewModel {
    private let env: AppEnvironment
    private var lastAnswer: RyftAgePresentation?
    private var binding: AccountBinding?
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var retryNotBefore: Date?

    init(env: AppEnvironment) {
        self.env = env
    }

    var presentation: RyftAgePresentation? {
        guard env.ageEnabled, binding?.isCurrent(in: env) == true else { return nil }
        return lastAnswer
    }

    func forget() {
        generation += 1
        lastAnswer = nil
        binding = nil
        retryNotBefore = nil
    }

    func load() async {
        guard !Task.isCancelled else { return }
        guard env.ageEnabled else {
            forget()
            return
        }
        let currentBinding = AccountBinding(env)
        if binding != currentBinding {
            forget()
            binding = currentBinding
        }
        generation += 1
        let request = generation
        guard env.isDemo || env.connectivity.isOnline else {
            lastAnswer?.isStale = true
            return
        }
        if let retryNotBefore, env.clock.now() < retryNotBefore { return }

        do {
            // The route suppresses gate reporting. Let this model handle backoff without the app-wide retry banner.
            let answer = try await APIClient.$singleAttempt.withValue(true) { try await env.api.age() }
            guard request == generation, currentBinding.isCurrent(in: env), env.ageEnabled, !Task.isCancelled else { return }
            lastAnswer = RyftAgePresentation(answer, at: env.clock.now())
            retryNotBefore = nil
        } catch {
            guard request == generation, currentBinding.isCurrent(in: env), env.ageEnabled,
                  !Task.isCancelled, FailureKind.of(error) != .cancelled else { return }
            let apiError = error as? APIError
            switch apiError?.status {
            case 429?, 503?:
                let seconds = RetryPolicy.retryAfter(error) ?? 5
                retryNotBefore = env.clock.now().addingTimeInterval(TimeInterval(seconds))
                lastAnswer?.isStale = true
            default:
                if Self.isOffline(error) {
                    lastAnswer?.isStale = true
                } else {
                    lastAnswer = nil
                    retryNotBefore = nil
                }
            }
        }
    }

    private static func isOffline(_ error: Error) -> Bool {
        let underlying: Error
        if case .transport(let wrapped)? = error as? APIError {
            underlying = wrapped
        } else {
            underlying = error
        }
        guard let urlError = underlying as? URLError else { return false }
        return [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff]
            .contains(urlError.code)
    }
}
