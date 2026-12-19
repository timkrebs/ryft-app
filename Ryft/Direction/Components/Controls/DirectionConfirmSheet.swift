import SwiftUI

/// The caller owns the presentation. Its sheet binding handles an interactive dismissal as cancel.
struct DirectionConfirmSheet: View {
    struct Copy {
        let title: LocalizedStringKey
        var message: LocalizedStringKey?
        let actionTitle: LocalizedStringKey
        var cancelTitle: LocalizedStringKey = "cancel"

        static let logOut = Copy(title: "log_out_title", actionTitle: "log_out")
        static let discard = Copy(title: "journal_discard_title", actionTitle: "journal_discard", cancelTitle: "journal_keep_editing")
        static let turnOff = Copy(title: "bedtime_turn_off_title", message: "bedtime_turn_off_message", actionTitle: "bedtime_turn_off")
    }

    let copy: Copy
    let action: () -> Void
    let cancel: () -> Void

    @State private var resolved = false
    @State private var height: CGFloat = 0

    private var minimumHeight: CGFloat {
        copy.message == nil ? DirectionControlMetrics.confirmDetent : DirectionControlMetrics.confirmMessageDetent
    }

    var body: some View {
        GeometryReader { proxy in
            let inset: CGFloat = if #available(iOS 26, *) { DirectionQuickAddMetrics.floatingInset } else { 0 }
            let scale = proxy.size.width > 2 * inset ? (proxy.size.width - 2 * inset) / proxy.size.width : 1
            let scroll = ScrollView {
                contents
                    .environment(\.directionSheetHitArea, ceil(DirectionHeight.hitArea / scale))
                    .onGeometryChange(for: CGFloat.self) { ceil($0.size.height) } action: { height = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            // The grabber and title scroll with the actions at accessibility sizes.
            if #available(iOS 26, *) {
                scroll.scrollEdgeEffectHidden(true, for: .top)
            } else {
                scroll
            }
        }
        .presentationDetents([.height(max(minimumHeight, height))])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(DirectionQuickAddMetrics.corner)
        .presentationBackground { Color.clear.directionDimmedSheet(in: Rectangle()) }
        .accessibilityAction(.escape) { resolve(cancel) }
    }

    private var contents: some View {
        VStack(spacing: 0) {
            DirectionSheetHeader(copy.title, confirmation: true) { resolve(cancel) }
            VStack(alignment: .leading, spacing: DirectionControlMetrics.confirmGap) {
                if let message = copy.message {
                    Text(message, tableName: "Direction")
                        .directionText(.bodyLParagraph)
                        .foregroundStyle(DirectionColor.carbon)
                        .fixedSize(horizontal: false, vertical: true)
                }
                DirectionActionButton(title: copy.actionTitle, fill: DirectionControlMetrics.dangerFill, ink: DirectionColor.carbon) {
                    resolve(action)
                }
                .accessibilityIdentifier("direction.confirm.action")
                DirectionQuietButton(copy.cancelTitle) { resolve(cancel) }
                    .accessibilityIdentifier("direction.confirm.cancel")
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
        }
    }

    private func resolve(_ choice: () -> Void) {
        guard !resolved else { return }
        resolved = true
        choice()
    }
}

#if DEBUG
#Preview("Turn off Bedtime and wake") {
    DirectionConfirmSheet(copy: .turnOff, action: {}, cancel: {})
        .background(DirectionColor.cloud)
        .directionPresented()
}
#endif
