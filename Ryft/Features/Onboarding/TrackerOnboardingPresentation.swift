import SwiftUI

/// The check belongs to the setup session. The alternate presentation reads the model without keeping a second copy.
struct TrackerSetupSession<Content: View>: View {
    @Environment(\.appEnvironment) private var env
    @State private var open: String?
    @State private var check: TrackerCheckModel?
    @State private var healthWasAsked: Bool?
    let model: OnboardingCoordinator
    @ViewBuilder let content: (TrackerSetupPresentation) -> Content

    var body: some View {
        let trackers = model.setupTrackers
        let account = AccountBinding(env)
        let syncRuns = model.canStartFirstSync ? healthWasAsked : false
        content(TrackerSetupPresentation(trackers: trackers, open: open ?? trackers.first?.id, check: check,
                                         syncRuns: syncRuns, toggle: { id in
                                             open = (open ?? trackers.first?.id) == id ? "" : id
                                         }, later: { id in
                                             guard account.isCurrent(in: env) else { return }
                                             model.devices.markLater(id)
                                             open = trackers.first { $0.id != id && !model.devices.isLater($0.id) }?.id ?? ""
                                         }, openCheck: {
                                             guard check == nil, account.isCurrent(in: env) else { return }
                                             check = model.setupCheck()
                                         }))
            .task(id: model.canStartFirstSync) {
                guard model.canStartFirstSync else {
                    healthWasAsked = nil
                    return
                }
                let access = await env.health.accessStatus()
                if !Task.isCancelled, account.isCurrent(in: env) { healthWasAsked = access == .asked }
            }
    }
}

struct TrackerSetupPresentation {
    let trackers: [Tracker]
    let open: String?
    let check: TrackerCheckModel?
    let syncRuns: Bool?
    let toggle: (String) -> Void
    let later: (String) -> Void
    let openCheck: () -> Void
}
