import SwiftUI

struct ReviewPresentation {
    let data: ReviewData
    let revision: Int
    var retry: (ReviewMetric?) -> Void = { _ in }
    var checkSource: (() -> Void)?
}

struct ReviewLink {
    let ready: Bool
    let seen: Bool
    let present: () -> Void
}

extension EnvironmentValues {
    @Entry var reviewLink: ReviewLink?
}

/// Mounted inside the account identity boundary and over the existing Today stack.
struct ReviewHost: ViewModifier {
    let review: ReviewPresentation?
    let today: Bool
    @State private var session = ReviewSession()
    @State private var opened = false
    @State private var seen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let visible = today && opened && review != nil
        let link = review.map { input in
            ReviewLink(ready: input.data.highlight != nil, seen: seen) {
                guard today else { return }
                if seen {
                    session.page = .analysis
                } else if let choice = input.data.highlight { session.select(choice) }
                seen = true
                opened = true
            }
        }
        content
            .environment(\.reviewLink, link)
            .accessibilityHidden(true, isEnabled: visible)
            .allowsHitTesting(!visible)
            .opacity(visible ? 0 : 1)
            .overlay {
                if visible, let review {
                    ReviewScreen(data: review.data, session: $session, exit: { opened = false }, retry: review.retry,
                                 checkSource: review.checkSource)
                        .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.38), value: visible)
            .onChange(of: today) { _, active in if !active { opened = false } }
            .onChange(of: review?.revision) { _, revision in
                session.history.removeAll()
                if revision == nil { opened = false; seen = false; session = ReviewSession() }
            }
    }
}

struct ReviewInvitation: View {
    let link: ReviewLink
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: link.present) {
            HStack {
                let key = link.seen ? "recap_reread" : link.ready ? "recap_ready" : "recap_open"
                Text(String(DirectionUnwiredNotice.localized(key, locale: locale))).font(.subheadline.bold())
                Spacer()
                DirectionIconView(.right).foregroundStyle(DirectionColor.trailLime)
            }.foregroundStyle(DirectionColor.pure).padding(16).frame(minHeight: 52)
                .background(DirectionColor.trailPanel, in: RoundedRectangle(cornerRadius: 18))
        }.buttonStyle(.plain).accessibilityIdentifier("review.invitation")
    }
}

#if DEBUG
#Preview {
    ReviewInvitation(link: .init(ready: true, seen: false, present: {})).directionPresented()
}
#endif
