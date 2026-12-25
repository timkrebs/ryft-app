import SwiftUI

struct DirectionScoreZoom {
    let namespace: Namespace.ID
    let activate: (DirectionRoute) -> Void
}

extension EnvironmentValues {
    @Entry var directionScoreZoom: DirectionScoreZoom?
}

/// Only direct Today links register a source. Secondary actions, Add Sleep and
/// glass backdrop use the existing route without a matched transition.
struct DirectionScoreSource<Content: View>: View {
    @Environment(\.directionScoreZoom) private var zoom
    @Environment(\.directionOpen) private var open
    @Environment(\.directionDetailBackdrop) private var backdrop
    @AccessibilityFocusState private var focused: Bool
    @State private var returning = false
    let route: DirectionRoute
    var trainingSource = false
    var fallback: (() -> Void)? = nil
    @ViewBuilder let content: (@escaping () -> Void) -> Content

    var body: some View {
        if let zoom, !backdrop, route.panoramaSource || (trainingSource && route == .trainLoad) {
            content { returning = true; zoom.activate(route) }
                .matchedTransitionSource(id: route, in: zoom.namespace)
                .accessibilityFocused($focused)
                .onAppear {
                    if returning { focused = true; returning = false }
                }
        } else {
            content { if let fallback { fallback() } else { open(route) } }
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
            gesture(DirectionDetailPullPriority()).navigationTransition(.zoom(sourceID: route, in: namespace))
        } else {
            self
        }
    }
}

/// Refreshable details reserve a vertical pull for their scroll view. The native
/// zoom's dismissal pan can still begin horizontally, including at the leading edge.
struct DirectionDetailPullPriority: UIGestureRecognizerRepresentable {
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.maximumNumberOfTouches = 1
        recognizer.cancelsTouchesInView = false
        recognizer.delegate = context.coordinator
        return recognizer
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return velocity.y > abs(velocity.x)
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            guard other is UIPanGestureRecognizer, !(other.view is UIScrollView),
                  let parent = other.view, let view = gestureRecognizer.view else { return false }
            return view !== parent && view.isDescendant(of: parent)
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            other.view is UIScrollView
        }
    }
}
