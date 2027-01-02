/// The install's Apple Health intro is separate from the account's consent upload gate.
enum HealthBootstrap {
    static func shouldRequest(introDone: Bool, declined: Bool, available: Bool) -> Bool {
        introDone && !declined && available
    }

    @MainActor
    static func isEligible(in env: AppEnvironment) -> Bool {
        shouldRequest(introDone: env.settings.healthIntroDone, declined: env.settings.healthIntroDeclined,
                      available: env.health.isAvailable)
    }

    @MainActor
    static func needsIntro(in env: AppEnvironment) -> Bool {
        env.health.isAvailable && !env.settings.healthIntroDone
    }

    /// An explicit request from Today or Profile can reopen a deferred intro.
    @MainActor
    static func requestAccess(in env: AppEnvironment, using health: HealthStore, allowed: () -> Bool = { true }) async {
        let owner = AccountBinding(env)
        guard !owner.demo, owner.account != nil, !env.auth.isLeaving, !Task.isCancelled, allowed() else { return }
        do {
            try await health.requestAuthorization()
            guard owner.isCurrent(in: env), !Task.isCancelled, !env.auth.isLeaving,
                  await health.accessStatus() == .asked,
                  owner.isCurrent(in: env), !Task.isCancelled, !env.auth.isLeaving, allowed() else { return }
            // Only this session's explicit reconnect can lift its own deferral.
            env.settings.healthIntroDone = true
            env.settings.healthIntroDeclined = false
        } catch {
            // Keep the way back available if iOS could not complete the request.
        }
    }

    @MainActor
    static func requestIfNeeded(in env: AppEnvironment) async {
        guard isEligible(in: env) else { return }
        let binding = AccountBinding(env)
        // The intro, Today or Profile may have just asked. HealthKit reports whether a request is still needed.
        guard await env.health.accessStatus() == .notAsked, !Task.isCancelled,
              binding.isCurrent(in: env), isEligible(in: env) else { return }
        try? await env.health.requestAuthorization()
    }
}
