import SwiftUI

enum DirectionPromptMetrics {
    static func sheetHitArea(width: CGFloat) -> CGFloat {
        let inset: CGFloat = if #available(iOS 26, *) { DirectionQuickAddMetrics.floatingInset } else { 0 }
        let scale = width > 2 * inset ? (width - 2 * inset) / width : 1
        return ceil(DirectionHeight.hitArea / scale)
    }
}

struct DirectionPromptAction {
    let title: String
    let identifier: String
    var enabled = true
    var busy = false
    var disclosure: String?
    let perform: () -> Void
}

/// Carries the source string into Text.Layout so hosted checks can inspect the actual line boundaries.
struct DirectionPromptCopy: TextAttribute {
    let value: String

    static func label(_ value: String) -> Text {
        Text(String(value)).customAttribute(Self(value: value))
    }
}

/// Keep each word intact at accessibility sizes. Only reduce the type of a label whose longest word would split.
struct DirectionPromptLabel: View {
    let copy: String
    let style: DirectionTextStyle
    @Environment(\.dynamicTypeSize) private var size

    init(_ copy: String, _ style: DirectionTextStyle = .bodyLMedium) {
        self.copy = copy
        self.style = style
    }

    var body: some View {
        let label = DirectionPromptCopy.label(copy)
        if size.isAccessibilitySize {
            let points = style.scaledSize(for: size)
            let step = (points - style.size) / 5
            ViewThatFits(in: .horizontal) {
                candidate(label, points)
                candidate(label, points - step)
                candidate(label, points - 2 * step)
                candidate(label, points - 3 * step)
                candidate(label, points - 4 * step)
                candidate(label, style.size)
            }
        } else {
            label.directionText(style).fixedSize(horizontal: false, vertical: true)
        }
    }

    // Fit the longest word synchronously, including on the very first layout pass.
    private func candidate(_ label: Text, _ points: CGFloat) -> some View {
        let font = style.uiFont(scaledSize: points)
        let longest = copy.split(whereSeparator: { $0 == " " || $0.isNewline })
            .map { (String($0) as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        return label.font(style.font(scaledSize: points))
            .fixedSize(horizontal: false, vertical: true)
            .frame(idealWidth: ceil(longest) + 3, maxWidth: .infinity, alignment: .leading)
    }
}

/// Import and sticker sheets share the same 28 pt title origin and grow with their content up to the available viewport.
struct DirectionPromptSheet<Content: View>: View {
    let title: String
    let close: () -> Void
    var namespace = "import"
    @ViewBuilder let content: () -> Content
    @State private var height: CGFloat = DirectionControlMetrics.headerHeight

    var body: some View {
        GeometryReader { proxy in
            let target = DirectionPromptMetrics.sheetHitArea(width: proxy.size.width)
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
            DirectionPromptLabel(title, .titleSheet)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, outset)
                .padding(.bottom, DirectionSurfaceMetrics.iconGap)
                .accessibilityAddTraits(.isHeader)
            DirectionCircleButton(closeLabel: "close", action: close)
                .accessibilityIdentifier("\(namespace).sheet.close")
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

struct DirectionConfirmPrompt: View {
    let title: String
    let message: String
    let destructive: DirectionPromptAction
    let cancelTitle: String
    let cancel: () -> Void
    var failure: String?
    var namespace = "import"

    static let danger = DirectionColor.strain.opacity(DirectionSurfaceMetrics.syncTileOpacity)

    var body: some View {
        DirectionPromptSheet(title: title, close: cancel, namespace: namespace) {
            DirectionPromptLabel(message, .bodyLParagraph)
            if let failure {
                DirectionPromptLabel(failure, .bodyLMedium)
                    .accessibilityIdentifier("\(namespace).confirm.failure")
            }
            DirectionActionButton(text: DirectionPromptCopy.label(destructive.title), fill: Self.danger, ink: DirectionColor.carbon,
                                  busy: destructive.busy, action: destructive.perform)
                .lineLimit(destructive.title.contains(" ") ? nil : 1)
                .minimumScaleFactor(0.75)
                .disabled(!destructive.enabled)
                .accessibilityIdentifier(destructive.identifier)
            DirectionActionButton(text: DirectionPromptCopy.label(cancelTitle), fill: .clear, ink: DirectionColor.muted, quiet: true, action: cancel)
                .accessibilityIdentifier("\(namespace).confirm.cancel")
        }
    }
}

#if DEBUG
#Preview("Overwrite") {
    DirectionConfirmPrompt(title: "Overwrite sticker?", message: "This sticker is set up as “Gym bottle”.",
                           destructive: .init(title: "Overwrite", identifier: "overwrite", perform: {}),
                           cancelTitle: "Cancel", cancel: {}, namespace: "hydration")
        .directionPresented()
}
#endif
