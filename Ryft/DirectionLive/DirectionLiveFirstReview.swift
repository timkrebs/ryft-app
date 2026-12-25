import SwiftUI

struct DirectionLiveFirstReview: ViewModifier {
    let trail: TrailSnapshot?
    let firstName: String?
    let today: Bool
    let hasTracker: Bool
    let checkSource: () -> Void
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(ConnectivityMonitor.self) private var connectivity

    private struct Key: Equatable {
        let eligible: Bool
        let online: Bool
        let initial: Bool
        let scoring: Bool
    }

    private func allowed(_ owner: AccountBinding) -> Bool {
        let env = state.env
        let onboarding = screens.onboarding
        return owner.isCurrent(in: env) && !owner.demo && env.reads.ownsRecord && env.auth.isSignedIn &&
            !env.auth.isLeaving && !env.auth.isDeletingAccount && onboarding.ownsCurrentAccount && !onboarding.isFirstRun &&
            onboarding.pendingGate == nil && onboarding.uploadGate(for: .healthKit) == nil &&
            env.settings.healthIntroDone && !env.settings.healthIntroDeclined && hasTracker
    }

    func body(content: Content) -> some View {
        let env = state.env
        let owner = AccountBinding(env)
        let model = screens.firstReview
        let key = Key(eligible: allowed(owner), online: connectivity.isOnline, initial: trail?.complete == true,
                      scoring: trail?.phase == .analyzing)
        let review = model.current(owner).flatMap { snapshot -> ReviewPresentation? in
            guard key.eligible, !key.scoring else { return nil }
            var value = snapshot
            let name = firstName?.trimmingCharacters(in: .whitespacesAndNewlines)
            value.firstName = name?.isEmpty == false ? name : nil
            return ReviewPresentation(data: value, revision: model.revision, retry: { metric in
                Task { @MainActor in
                    guard allowed(owner) else { return }
                    await model.retry(metric, binding: owner, env: env)
                }
            }, checkSource: {
                if allowed(owner) { checkSource() }
            })
        }
        content.modifier(ReviewHost(review: review, today: today))
            .task(id: key) {
                guard key.eligible else { model.forget(); return }
                await model.prepare(owner, env: env, trail: trail, zone: state.pickerDayBoundary.phoneCalendar.timeZone, online: key.online)
            }
    }
}
