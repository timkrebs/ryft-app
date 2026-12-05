// When the coach brief is read (RFT-171, design note §3 and steps 3–5 §5): one trigger for Today and every tab that
// shows a coach row (Fitness, Nutrition, Sleep), so a user who opens a tab first (a deep link, `-RyftTab`) gets the brief
// too. `.task` runs only for the view on screen; overlapping triggers join the one flight (`ReadKey(.coachBrief, id:
// generation)`, `ReadMode.changed(since:)`), so there is still one request; one after another (a tab switch), the brief
// already read with nothing newer answers it (`CoachBriefModel.load`). The rules about the gate, consent and the grant
// stay `CoachBriefModel.load`'s.
import SwiftUI

/// What re-runs the read: the view appears, the binding or the gate changes, midnight (the account's day), today's score
/// written by its detail or a history read (`AppState.scoresUpdatedAt`, Codex r2, 5), coming back online. `active`: the
/// tab shows a row at all (`app.structure_v2` for the tabs; always for Today), so a tab without one asks nothing.
struct CoachBriefLoadKey: Equatable {
    let owner: CoachBriefModel.Owner
    let enabled: Bool
    let accountDay: String
    let scoresUpdatedAt: Date?
    let online: Bool
    let reconnects: Int
    let active: Bool

    @MainActor
    init(model: CoachBriefModel, scoresUpdatedAt: Date?, online: Bool, active: Bool = true) {
        owner = model.owner
        enabled = model.enabled
        accountDay = model.accountToday
        self.scoresUpdatedAt = scoresUpdatedAt
        self.online = online
        reconnects = model.reconnects
        self.active = active
    }
}

extension View {
    /// Reads `model`'s brief while this view is on screen, on `CoachBriefLoadKey`'s triggers. Nothing is sent while the gate
    /// is off (`CoachBriefModel.load`). A read out from before today's data last changed doesn't answer a trigger: it gets
    /// a read of its own after it.
    func coachBriefLoad(_ model: CoachBriefModel, state: AppState, active: Bool = true) -> some View {
        modifier(CoachBriefLoading(model: model, state: state, active: active))
    }
}

private struct CoachBriefLoading: ViewModifier {
    let model: CoachBriefModel
    let state: AppState
    let active: Bool

    @Environment(\.appEnvironment) private var env

    func body(content: Content) -> some View {
        let key = CoachBriefLoadKey(model: model, scoresUpdatedAt: state.scoresUpdatedAt, online: env.connectivity.isOnline,
                                    active: active)
        content.task(id: key) {
            guard key.active else { return }
            await model.load(scoresUpdatedAt: state.scoresUpdatedAt)
        }
    }
}
