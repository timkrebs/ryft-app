import SwiftUI

struct DirectionScoreZoom {
    let namespace: Namespace.ID
    let activate: (DirectionRoute) -> Void
}

extension EnvironmentValues {
    @Entry var directionScoreZoom: DirectionScoreZoom?
}

/// Only real score links can register a source. The briefing, Add Sleep and
/// glass backdrop use the existing route without a matched transition.
struct DirectionScoreSource<Content: View>: View {
    @Environment(\.directionScoreZoom) private var zoom
    @Environment(\.directionOpen) private var open
    let route: DirectionRoute
    @ViewBuilder let content: (@escaping () -> Void) -> Content

    var body: some View {
        // Keep the same native pull gesture on refreshable routes in fixtures and in the app.
        if let zoom, route == .trainLoad {
            content { zoom.activate(route) }
                .matchedTransitionSource(id: route, in: zoom.namespace)
        } else {
            content { open(route) }
        }
    }
}

private struct DirectionScoreLink: ViewModifier {
    @Environment(\.directionDetailBackdrop) private var backdrop
    let route: DirectionRoute
    let id: String

    func body(content: Content) -> some View {
        if backdrop {
            content
        } else {
            DirectionScoreSource(route: route) { activate in
                Button(action: activate) { content.contentShape(Rectangle()) }
                    .buttonStyle(DirectionPressStyle())
                    .accessibilityIdentifier(id)
            }
        }
    }
}

extension View {
    func directionScoreRoute(_ route: DirectionRoute, id: String) -> some View {
        modifier(DirectionScoreLink(route: route, id: id))
    }

    @ViewBuilder func directionScoreDestination(_ matched: Bool, route: DirectionRoute, in namespace: Namespace.ID) -> some View {
        if matched {
            navigationTransition(.zoom(sourceID: route, in: namespace))
        } else {
            self
        }
    }
}
