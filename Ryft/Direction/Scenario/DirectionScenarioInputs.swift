// The Debug host as a producer: the scenario store turned into the screens' inputs (values, bindings and closures). The
// screens never see the store. A method that writes the defaults is passed by reference (`store.finishOnboarding`),
// so it still runs only from the button that calls it (T4's write rule).
#if DEBUG
import SwiftUI

extension DirectionScenarioStore {
    /// Which screens still load in this run, and how a screen's appearance starts its wait.
    var loading: DirectionLoading {
        let timing = timing
        return DirectionLoading(run: timingRun, pending: scenario == .loading ? timing.pending : [],
                                animatesPlaceholders: timing.clock.animatesPlaceholders, appear: { await timing.appear($0) })
    }

    var shellState: DirectionShellState {
        DirectionShellState(screen: scenario.screenState, loading: loading, busySecondsRemaining: timing.secondsRemaining,
                            showsAnnouncement: showsAnnouncement, showsWhatsNew: showsWhatsNew, generation: resetGeneration, comingSoon: comingSoon)
    }

    /// The values and the two things a page edits: the profile's preferences and the no-device entry.
    func content(_ data: DirectionAppData = .fixture) -> DirectionContent {
        DirectionContent(data: data, profile: profile.input(data.profile),
                         entry: Binding(get: { self.noDeviceEntry }, set: { self.noDeviceEntry = $0 }))
    }

    func shellActions() -> DirectionShellActions {
        DirectionShellActions(
            retry: { self.retryLoading($0) },
            countDown: { await self.countDownBusy() },
            settle: { self.scenario = .device },
            checkIn: { self.scenario = .noDeviceCheckedIn },
            finishEntry: { self.returnFromNoDeviceEntry(saved: $0) },
            dismissAnnouncement: dismissAnnouncement,
            logOut: { self.selectStart(.onboarding) })
    }

    /// Waits out the busy frame's countdown, then loads Today again, unless the run or the scenario changed meanwhile.
    func countDownBusy() async {
        let timing = timing
        await timing.countDown()
        if timing.secondsRemaining == 0, !Task.isCancelled, self.timing === timing, scenario == .busy {
            retryLoading(.today)
        }
    }

    var onboardingFlow: Binding<DirectionOnboardingFlow> {
        Binding(get: { self.onboarding }, set: { self.onboarding = $0 })
    }

    func onboardingActions() -> DirectionOnboardingActions {
        DirectionOnboardingActions(finish: finishOnboarding, clearSignInError: { self.scenario = .device })
    }
}

/// The shell as the Debug host renders it from a store, with its controls, for previews and tests that need no root.
struct DirectionScenarioShell: View {
    let store: DirectionScenarioStore
    @State private var sheet: DirectionShellSheet?

    var body: some View {
        DirectionAppShell(content: store.content(), state: store.shellState, sheet: $sheet, actions: store.shellActions())
            .environment(\.directionHostControls, .debug(store: store))
    }
}
#endif
