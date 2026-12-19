import SwiftUI

/// The import sheets share the same 28 pt title origin and grow with their content up to the available viewport.
struct DirectionImportSheet<Content: View>: View {
    let title: String
    let close: () -> Void
    @ViewBuilder let content: () -> Content
    @State private var height: CGFloat = DirectionControlMetrics.headerHeight

    var body: some View {
        GeometryReader { proxy in
            let target = DirectionImportStyle.sheetHitArea(width: proxy.size.width)
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.tileGap) {
                    header(target)
                    content()
                }
                .padding(.horizontal, DirectionSpacing.controlPadding)
                .environment(\.directionSheetHitArea, target)
                .onGeometryChange(for: CGFloat.self) { ceil($0.size.height) } action: { height = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(DirectionQuickAddMetrics.corner)
        .presentationBackground { Color.clear.directionDimmedSheet(in: Rectangle()) }
        .accessibilityAction(.escape, close)
        .foregroundStyle(DirectionColor.carbon)
    }

    private func header(_ target: CGFloat) -> some View {
        let inset = DirectionSpacing.titlePadding - DirectionSpacing.controlPadding
        let outset = (target - DirectionControlMetrics.closeDiameter) / 2
        return HStack(alignment: .top, spacing: DirectionSpacing.controlPadding - outset) {
            DirectionImportLabel(title, .titleSheet)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, outset)
                .padding(.bottom, DirectionSurfaceMetrics.iconGap)
                .accessibilityAddTraits(.isHeader)
            DirectionCircleButton(closeLabel: "close", action: close)
                .accessibilityIdentifier("import.sheet.close")
        }
        .padding(.leading, inset)
        .padding(.trailing, inset - outset)
        .padding(.top, DirectionControlMetrics.headerTitleTop - outset)
        .overlay(alignment: .top) {
            Capsule().fill(DirectionColor.carbon.opacity(DirectionControlMetrics.grabberOpacity))
                .frame(width: DirectionControlMetrics.grabberWidth, height: DirectionControlMetrics.grabberHeight)
                .padding(.top, DirectionControlMetrics.grabberTop).accessibilityHidden(true)
        }
    }
}

struct DirectionImportConfirm: View {
    let title: String
    let message: String
    let destructive: DirectionImportAction
    let cancelTitle: String
    let cancel: () -> Void
    var failure: String?

    static let danger = DirectionColor.strain.opacity(DirectionSurfaceMetrics.syncTileOpacity)

    var body: some View {
        DirectionImportSheet(title: title, close: cancel) {
            DirectionImportLabel(message, .bodyLParagraph)
            if let failure {
                DirectionImportLabel(failure, .bodyLMedium)
                    .accessibilityIdentifier("import.confirm.failure")
            }
            DirectionActionButton(text: DirectionImportCopy.label(destructive.title), fill: Self.danger, ink: DirectionColor.carbon,
                                  busy: destructive.busy, action: destructive.perform)
                .disabled(!destructive.enabled)
                .accessibilityIdentifier(destructive.identifier)
            DirectionActionButton(text: DirectionImportCopy.label(cancelTitle), fill: .clear, ink: DirectionColor.muted, quiet: true, action: cancel)
                .accessibilityIdentifier("import.confirm.cancel")
        }
    }
}

#if DEBUG
#Preview("Discard setup") {
    DirectionImportConfirm(title: "Discard this import?",
                           message: "RYFT forgets what it read from the file and your choices here. The file itself is not changed.",
                           destructive: .init(title: "Discard", identifier: "discard", perform: {}), cancelTitle: "Keep going", cancel: {})
        .directionPresented()
}
#endif
