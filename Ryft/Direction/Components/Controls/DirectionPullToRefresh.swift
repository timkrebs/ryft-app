import SwiftUI

enum DirectionRefreshTarget: Equatable {
    case today, recovery, sleep, effort, health, train, fuel, profile, profileBody, devices, appleHealth
}

enum DirectionRefreshSource: Equatable {
    case pull, accessibility
}

/// The live adapter calls `started` only when it admits the refresh.
typealias DirectionRefreshAction = @MainActor (DirectionRefreshTarget, DirectionRefreshSource, @MainActor () -> Void) async -> Void

/// One instance per scroll view. Only the wordmark stroke observes the changing fraction.
@MainActor
@Observable
final class DirectionPullProgress {
    var fraction: CGFloat = 0
}

extension EnvironmentValues {
    @Entry var directionPullProgress: DirectionPullProgress?
    @Entry var directionRefresh: DirectionRefreshAction?
    /// The pull that owns this page's system spinner: set by `directionPullToRefresh` for the scroll's content, and by a
    /// page whose banner sits beside its scroll view. The banner hides its routine "Updating" only on that page.
    @Entry var directionPullTarget: DirectionRefreshTarget?
    #if DEBUG
    typealias DirectionRefreshHapticProbe = @MainActor (Int) -> Void
    @Entry var directionRefreshHapticProbe: DirectionRefreshHapticProbe?
    #endif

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
    #if DEBUG
    @Environment(\.directionRefreshHapticProbe) private var hapticProbe
    #endif
    @State private var gate = DirectionPullGate()
    @State private var requesting = false
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragging = false
    @State private var progress = DirectionPullProgress()
    @State private var haptic = 0
    let target: DirectionRefreshTarget?

    func body(content: Content) -> some View {
        if let refresh, let target {
            let showsStroke = !quiet && !reduceMotion && (target == .today || target == .health || target == .train)
            content
                .environment(\.directionPullTarget, target)
                .environment(\.directionRefreshNow, DirectionRefreshNow {
                    guard !requesting else { return }
                    Task { await request(refresh, target: target, source: .accessibility) }
                })
                .scrollBounceBehavior(.always, axes: .vertical)
                .environment(\.directionPullProgress, showsStroke ? progress : nil)
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    guard showsStroke else { return 0 }
                    return Self.fraction(offset: geometry.contentOffset.y, top: geometry.contentInsets.top)
                } action: { _, fraction in
                    if dragging { progress.fraction = fraction }
                }
                .onScrollPhaseChange { _, phase in
                    gate.update(phase)
                    dragging = phase == .interacting
                    if !dragging, progress.fraction > 0 {
                        withAnimation(reduceMotion ? nil : DirectionMotion.banner) { progress.fraction = 0 }
                    }
                }
                .refreshable { await request(refresh, target: target, source: .pull) }
                .sensoryFeedback(.impact(weight: .light), trigger: haptic)
        } else {
            content
        }
    }

    static func fraction(offset: CGFloat, top: CGFloat) -> CGFloat {
        min(1, max(0, (-offset - top).rounded() / 76))
    }

    private func request(_ refresh: DirectionRefreshAction, target: DirectionRefreshTarget, source: DirectionRefreshSource) async {
        guard !requesting else { return }
        requesting = true
        defer { requesting = false }
        if source == .pull {
            await gate.waitForRelease()
            guard !Task.isCancelled else { return }
        }
        var signalled = false
        await refresh(target, source) {
            // A repeated control event can cancel its waiter. Admission still belongs to the original pull.
            guard source == .pull, !signalled, !quiet, !reduceMotion else { return }
            signalled = true
            haptic += 1
            #if DEBUG
            hapticProbe?(haptic)
            #endif
        }
    }
}

/// A system refresh can trigger during the drag. Only the coalesced request waits here.
@MainActor
final class DirectionPullGate {
    private var interacting = false
    private var waiter: (id: UUID, continuation: CheckedContinuation<Void, Never>)?

    func update(_ phase: ScrollPhase) {
        interacting = phase == .interacting
        if !interacting { resume() }
    }

    func waitForRelease() async {
        while interacting && !Task.isCancelled {
            let id = UUID()
            await withTaskCancellationHandler {
                await withCheckedContinuation { continuation in
                    waiter = (id, continuation)
                }
            } onCancel: {
                Task { @MainActor in
                    if self.waiter?.id == id { self.resume() }
                }
            }
        }
    }

    private func resume() {
        waiter?.continuation.resume()
        waiter = nil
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
    .environment(\.directionRefresh) { _, _, started in
        started()
        try? await Task.sleep(for: .seconds(1))
    }
    .background(DirectionColor.cloud)
    .directionPresented()
}
