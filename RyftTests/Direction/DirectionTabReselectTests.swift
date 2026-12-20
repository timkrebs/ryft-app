#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Tries its closure in each layout pass of the window until it returns true. It sits after the hosted content in the window,
/// so its pass comes in the same Core Animation commit as the content's, after SwiftUI has applied that commit's state changes
/// to UIKit.
@MainActor
private final class DirectionLayoutHook: UIView {
    var attempt: (() -> Bool)?
    var tapped = false

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let attempt else { return }
        if attempt() {
            self.attempt = nil
        } else {
            Task { @MainActor in setNeedsLayout() }
        }
    }
}

extension DirectionStateFlowTests {
    /// The hang of `loadingVisits` for `.recoveryDetail` and `.ryftAge` came from the test, not the shell. A pop written into the
    /// commit that applies the pushed page's loading-to-content swap, after the stack has handled it, is dropped by
    /// NavigationStack: `paths[.today]` reads `[]` and the navigation controller keeps both view controllers. Only a write in
    /// the middle of a commit gets there; the old `selectTab` did that by tapping in the same turn as the accessibility read
    /// that applied the swap. A touch is an event of its own turn: SwiftUI flushes it together with a pending swap or in a later
    /// commit. This taps Today in the turn right after the commit that applied the page, the earliest a touch can land.
    @Test("Re-selecting Today in the turn after a pushed page finishes loading returns to Today's root")
    func reselectTodayRightAfterLoading() async throws {
        let screen = DirectionLoadingScreen.recoveryDetail
        let shot = try #require(DirectionShot.Screen.allCases.first { $0.loadingScreen == screen })
        let clock = DirectionTestClock()
        try await withState(.loading, clock: clock.clock, loadingOnly: screen) { store, window in
            try await shot.open(in: window)
            try await window.wait("the pushed page's deadline") { clock.deadline != nil }
            try await window.waitForTransitions()
            let stack = try #require(pushedStack(in: window.host))
            let today = try #require(window.nodes().first { $0.identifier == "direction.tab.today" })
            let hook = DirectionLayoutHook(frame: .zero)
            window.window.addSubview(hook)
            defer { hook.removeFromSuperview() }
            // The first layout pass that finds the page loaded is the commit that applied it; the tap follows that commit.
            hook.attempt = { [weak hook] in
                guard !store.timing.isLoading(screen) else { return false }
                Task { @MainActor in hook?.tapped = today.activate() }
                return true
            }
            hook.setNeedsLayout()
            clock.advance(by: .milliseconds(1600))
            let returned: Void? = try? await window.wait("Today's root page after re-selecting Today") {
                stack.viewControllers.count == 1 && window.nodes().contains { $0.identifier == "direction.today.briefing" }
            }
            #expect(hook.tapped, "The Today tab was not tapped after the commit that applied the page")
            #expect(returned != nil, "Today kept the pushed page: \(stack.viewControllers.count) view controllers after re-selecting Today")
        }
    }

    private func pushedStack(in controller: UIViewController) -> UINavigationController? {
        if let stack = controller as? UINavigationController, stack.viewControllers.count > 1 { return stack }
        return controller.children.lazy.compactMap { pushedStack(in: $0) }.first
    }
}
#endif
