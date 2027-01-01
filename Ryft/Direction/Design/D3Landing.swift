import SwiftUI

/// The shell opts in only for the frontmost Today page. Backdrops and duplicate tabs never register.
struct D3Landing: Sendable {
    let report: @MainActor @Sendable (UUID, CGRect?) -> Void
    let hidden: Bool
}

struct D3Entrance: Equatable {
    let start: Date
    let stop: Date?
    let pinned: Date?
    let scale: CGFloat

    func frame(at date: Date) -> D3Timeline {
        let moment = pinned ?? date
        let elapsed = min(moment, stop ?? moment).timeIntervalSince(start)
        return D3Timeline(ms: D3Timeline.flightStartMS + elapsed * 1000)
    }
}

extension EnvironmentValues {
    @Entry var d3Landing: D3Landing?
    @Entry var d3TodayVisible = false
    @Entry var d3Entrance: D3Entrance?
}

struct D3HeaderInk: ViewModifier {
    let today: Bool
    @State private var identity = UUID()
    @Environment(\.d3Landing) private var landing
    @Environment(\.d3TodayVisible) private var visible
    @Environment(\.directionDetailBackdrop) private var backdrop

    func body(content: Content) -> some View {
        let active = today && visible && !backdrop && landing != nil
        content
            .opacity(active && landing?.hidden == true ? 0 : 1)
            .transaction(value: landing?.hidden) { $0.animation = nil }
            .onGeometryChange(for: CGRect?.self) { active ? $0.frame(in: .global) : nil } action: { previous, current in
                if current != nil || previous != nil { landing?.report(identity, current) }
            }
            .onDisappear { if active { landing?.report(identity, nil) } }
    }
}

private struct D3Group: ViewModifier {
    let index: Int
    @Environment(\.d3Entrance) private var entrance

    func body(content: Content) -> some View {
        // Only these four groups need the time-dependent offset. Retain the content's identity
        // across the landing and keep its descendants out of the frame update.
        TimelineView(.animation(paused: entrance == nil || entrance?.pinned != nil || entrance?.stop != nil)) { tick in
            let stage = entrance?.frame(at: tick.date).group(index)
            content.opacity(stage?.opacity ?? 1)
                .offset(y: (stage?.dy ?? 0) * (entrance?.scale ?? 1))
        }
    }
}

extension View {
    func d3Group(_ index: Int) -> some View { modifier(D3Group(index: index)) }
}
