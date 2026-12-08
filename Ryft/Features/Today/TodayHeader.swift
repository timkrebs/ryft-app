// Today's compact header: the lock-up is the launch's hand-off target.
import SwiftUI

struct TodayHeader: View {
    @Environment(ScreenModels.self) private var screens
    @Environment(\.appEnvironment) private var env
    var body: some View {
        let sync = screens.homeSync
        ScreenHeader(handOff: true) {
            if env.flags.isOn(.structureV2) {
                HeaderActions()
            } else {
                let nextChange = sync.nextStateChange
                SyncStatusButton(state: sync.state, sources: sync.sources, now: sync.now,
                                 scoresTakingLonger: sync.scoresTakingLonger, enabled: sync.canSync) {
                    await sync.sync(trigger: .homescreenTopRight) == .success
                }
                .task(id: nextChange) { await sync.updateState(at: nextChange) }
            }
        }
    }
}

#Preview("Today header · Quick log and Profile, Sync") {
    DarkPreview {
        NavigationStack {
            VStack(spacing: 24) {
                TodayHeader()
                    .previewEnvironment(.preview(flags: [.structureV2: true]))
                TodayHeader()
                    .previewEnvironment()
                Spacer()
            }
            .background(Theme.background)
        }
    }
}
