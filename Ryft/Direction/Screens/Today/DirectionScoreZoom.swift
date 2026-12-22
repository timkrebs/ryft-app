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
    @Environment(\.directionRefresh) private var refresh
    let route: DirectionRoute
    @ViewBuilder let content: (@escaping () -> Void) -> Content

    var body: some View {
        // Keep vertical pulls for the native refresh control without replacing UIKit delegates.
        if let zoom, route != .addSleep, route == .trainLoad || refresh == nil {
            content { zoom.activate(route) }
                .matchedTransitionSource(id: route, in: zoom.namespace)
        } else {
            content { open(route) }
        }
    }
}

private struct DirectionScorePress: ButtonStyle {
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.88 : 1)
            .scaleEffect(configuration.isPressed && !quiet && !reduceMotion ? 0.985 : 1)
            .animation(reduceMotion ? nil : (quiet ? nil : DirectionMotion.select), value: configuration.isPressed)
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
                    .buttonStyle(DirectionScorePress())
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
