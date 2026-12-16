import SwiftUI

enum DirectionRefreshTarget: Equatable {
    case today, recovery, sleep, effort, health, train, profile, profileBody, devices, appleHealth
}

/// The live adapter calls `started` only when it admits the pull.
typealias DirectionRefreshAction = @MainActor (DirectionRefreshTarget, @MainActor () -> Void) async -> Void

extension EnvironmentValues {
    @Entry var directionRefresh: DirectionRefreshAction?
    /// The pull's refresh for VoiceOver, set by `directionPullToRefresh` for the page inside it: its title offers it as
    /// the "Refresh" action (a scroll view's own actions aren't reachable as an element).
    @Entry var directionRefreshNow: DirectionRefreshNow?
}

struct DirectionRefreshNow {
    let run: @MainActor () -> Void
}

extension View {
    func directionPullToRefresh(_ target: DirectionRefreshTarget?) -> some View {
        modifier(DirectionPullToRefresh(target: target))
    }

    /// On a page title: VoiceOver's "Refresh" action when the page can be pulled.
    func directionRefreshAccessibilityAction() -> some View {
        modifier(DirectionRefreshAccessibilityAction())
    }
}

private struct DirectionRefreshAccessibilityAction: ViewModifier {
    @Environment(\.directionRefreshNow) private var refreshNow

    func body(content: Content) -> some View {
        if let refreshNow {
            content.accessibilityAction(named: Text("sync_refresh", tableName: "Direction")) { refreshNow.run() }
        } else {
            content
        }
    }
}

struct DirectionPullToRefresh: ViewModifier {
    @Environment(\.directionRefresh) private var refresh
    @State private var pastThreshold = false
    @State private var requesting = false
    @State private var haptic = false
    let target: DirectionRefreshTarget?

    func body(content: Content) -> some View {
        if let refresh, let target {
            content
                .environment(\.directionRefreshNow, DirectionRefreshNow { start(refresh, target: target, haptic: false) })
                .scrollBounceBehavior(.always, axes: .vertical)
                .onScrollGeometryChange(for: Bool.self) { geometry in
                    Self.isPastThreshold(geometry)
                } action: { _, pastThreshold in
                    self.pastThreshold = pastThreshold
                }
                .onScrollPhaseChange { old, new, context in
                    guard pastThreshold, Self.isRelease(from: old, to: new, geometry: context.geometry) else { return }
                    start(refresh, target: target, haptic: true)
                }
                .sensoryFeedback(.impact(weight: .light), trigger: haptic)
        } else {
            content
        }
    }

    static func isRelease(from old: ScrollPhase, to new: ScrollPhase, geometry: ScrollGeometry) -> Bool {
        old == .interacting && (new == .idle || new == .decelerating) && isPastThreshold(geometry)
    }

    private static func isPastThreshold(_ geometry: ScrollGeometry) -> Bool {
        geometry.contentOffset.y + geometry.contentInsets.top <= -DirectionSpacing.refreshPull
    }

    private func start(_ refresh: @escaping DirectionRefreshAction, target: DirectionRefreshTarget, haptic: Bool) {
        guard !requesting else { return }
        requesting = true
        Task {
            defer { requesting = false }
            await refresh(target) { if haptic { self.haptic.toggle() } }
        }
    }
}

#Preview("Pull to refresh") {
    ScrollView {
        Text("sync_refresh", tableName: "Direction")
            .directionText(.labelStrong)
            .directionRefreshAccessibilityAction()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DirectionSpacing.cardPadding)
    }
    .directionPullToRefresh(.today)
    .environment(\.directionRefresh) { _, started in
        started()
        try? await Task.sleep(for: .seconds(1))
    }
    .background(DirectionColor.cloud)
    .directionPresented()
}
