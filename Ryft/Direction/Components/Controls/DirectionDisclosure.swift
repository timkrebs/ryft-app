import SwiftUI

/// The row stays in place while the caller's content is built only when open.
struct DirectionDisclosure<Content: View>: View {
    private let title: LocalizedStringKey
    private let identifier: String
    private let scroll: ScrollViewProxy?
    private var motion = DirectionInteractionMotion()
    private let content: () -> Content
    @Environment(\.directionDetailBackdrop) private var isBackdrop
    @State private var localExpanded = false
    @State private var revealRequested = false
    private let shared: Binding<Bool>?
    private var expanded: Binding<Bool> { shared ?? $localExpanded }

    init(_ title: LocalizedStringKey, identifier: String, scroll: ScrollViewProxy? = nil,
         isExpanded: Binding<Bool>? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.identifier = identifier
        self.scroll = scroll
        shared = isExpanded
        self.content = content
    }

    var body: some View {
        let open = expanded.wrappedValue
        VStack(spacing: DirectionSpacing.cardGap) {
            Button {
                guard !isBackdrop else { return }
                let reduceMotion = motion.reduceMotion
                let opening = !expanded.wrappedValue
                revealRequested = opening && scroll != nil
                withAnimation(reduceMotion ? nil : DirectionMotion.Week.followUp(reduceMotion: false)) { expanded.wrappedValue = opening }
            } label: {
                DirectionCard {
                    HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                        Text(title, tableName: "Direction")
                            .directionText(.labelStrong)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        DirectionIconView(open ? .up : .down, size: DirectionSurfaceMetrics.smallIcon)
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(DirectionColor.carbon)
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                    .padding(.vertical, DirectionSurfaceMetrics.iconGap)
                    .frame(minHeight: DirectionHeight.hitArea)
                    .contentShape(Rectangle())
                }
            }
            .buttonStyle(.plain)
            .accessibilityValue(Text(open ? "disclosure_expanded" : "disclosure_collapsed", tableName: "Direction"))
            .accessibilityIdentifier(identifier)
            if open { content() }
        }
        .id(identifier)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            // The binding changes before the scroll view knows the expanded group's bounds.
            guard height > 0, revealRequested, expanded.wrappedValue, !isBackdrop, let scroll else { return }
            DispatchQueue.main.async {
                guard revealRequested, expanded.wrappedValue, !isBackdrop else { return }
                revealRequested = false
                // No anchor: move only enough to reveal the group, keeping the row in view.
                let reduceMotion = motion.reduceMotion
                withAnimation(reduceMotion ? nil : DirectionMotion.Week.followUp(reduceMotion: false)) { scroll.scrollTo(identifier) }
            }
        }
        .onDisappear { revealRequested = false }
    }
}

#if DEBUG
#Preview {
    DirectionDisclosure("sleep_biometrics", identifier: "direction.preview.disclosure") {
        DirectionMetricTile(.respiration(14, locale: .current))
    }.directionPresented()
}
#endif
