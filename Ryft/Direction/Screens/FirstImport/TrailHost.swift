import SwiftUI

struct TrailPresentation {
    let model: TrailSnapshot
    let automatic: Bool
    var syncing = false
    var received: () -> Void = {}
    var finish: () -> Void = {}
}

struct TrailLink {
    let model: TrailSnapshot
    var visible = true
    let show: () -> Void
}

extension EnvironmentValues {
    @Entry var trailLink: TrailLink?
}

/// Mounted above the retained tab hierarchy, so leaving the import never recreates Today or its tasks.
struct TrailHost: ViewModifier {
    let presentation: TrailPresentation?
    let today: Bool
    var retry: (() -> Void)?
    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    func body(content: Content) -> some View {
        let shown = expanded && today && presentation != nil
        let link = presentation.map { value in TrailLink(model: value.model, visible: !shown) { expanded = true } }
        content
            .environment(\.trailLink, link)
            .allowsHitTesting(!shown)
            .accessibilityHidden(true, isEnabled: shown)
            .opacity(shown ? 0 : 1)
            .overlay {
                if shown, let presentation {
                    TrailDetail(model: presentation.model, home: {
                        expanded = false
                    }, retry: retry)
                    .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.26), value: shown)
            .onChange(of: presentation?.model.phase, initial: true) { old, phase in
                guard let presentation, phase != nil else { expanded = false; return }
                if presentation.automatic && today { expanded = true }
                presentation.received()
                if !today && presentation.model.complete { presentation.finish() }
                if today && old != nil {
                    AccessibilityNotification.Announcement(presentation.model.text(presentation.model.title, locale)).post()
                }
            }
            .onChange(of: today) { _, visible in
                if !visible {
                    expanded = false
                    if let presentation, presentation.model.complete { presentation.finish() }
                }
            }
            .onChange(of: presentation?.syncing) { previous, current in
                // Keep the summary on Today only until the next regular run.
                if previous == false, current == true, let presentation, presentation.model.complete {
                    presentation.finish()
                }
            }
    }
}

struct TrailCompact: View {
    let link: TrailLink
    @AccessibilityFocusState private var focused: Bool
    var body: some View {
        VStack(spacing: 11) {
            Button(action: link.show) {
                TrailCalendar(model: link.model, compact: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("trail.open")
            .accessibilityFocused($focused)
            TrailPanorama(model: link.model)
        }.padding(.bottom, 12)
        .onChange(of: link.visible) { _, visible in
            if visible { focused = true }
        }
    }
}

#if DEBUG
#Preview {
    TrailCompact(link: TrailLink(model: .example(9), show: {})).directionPresented()
}
#endif
