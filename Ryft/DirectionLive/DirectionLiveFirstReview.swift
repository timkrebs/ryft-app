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

    private struct CaptureKey: Equatable {
        let eligible: Bool
        let phase: TrailSnapshot.Phase?
    }

    struct LoadKey: Equatable {
        let eligible: Bool
        let online: Bool
        let hasWindow: Bool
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
        let key = LoadKey(eligible: allowed(owner), online: connectivity.isOnline, hasWindow: model.current(owner) != nil,
                          scoring: trail.map { !$0.complete } ?? false)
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
            .onChange(of: CaptureKey(eligible: key.eligible, phase: trail?.phase), initial: true) { _, change in
                guard change.eligible else { model.forget(); return }
                model.capture(owner, env: env, trail: trail, zone: state.pickerDayBoundary.phoneCalendar.timeZone)
            }
            // The import card can disappear while dated reads are in flight. Its lifetime does not own those reads.
            .task(id: key) {
                guard key.eligible, key.hasWindow else { return }
                await model.prepare(owner, env: env, online: key.online, scoring: key.scoring)
            }
    }
}
