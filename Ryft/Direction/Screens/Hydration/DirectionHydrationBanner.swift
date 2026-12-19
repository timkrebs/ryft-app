import SwiftUI

struct DirectionHydrationBanner: View {
    let title: String
    let detail: String
    var adjust: DirectionPromptAction?
    let undo: DirectionPromptAction
    let dismiss: () -> Void

    var body: some View {
        DirectionHydrationToast(icon: .drop, tint: DirectionColor.sleep, title: title, message: detail,
                                action: adjust ?? undo, undo: adjust == nil ? nil : undo, dismiss: dismiss)
            .contextMenu { Button(action: undo.perform) { DirectionPromptCopy.label(undo.title) } }
    }
}

struct DirectionHydrationNotice: View {
    let message: String
    let retry: DirectionPromptAction
    let dismiss: () -> Void

    var body: some View {
        DirectionHydrationToast(icon: .info, tint: DirectionColor.strain, message: message, action: retry, dismiss: dismiss)
    }
}

private struct DirectionHydrationToast: View {
    let icon: DirectionIcon
    let tint: Color
    var title: String?
    let message: String
    let action: DirectionPromptAction
    var undo: DirectionPromptAction?
    let dismiss: () -> Void
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let gap = DirectionSurfaceMetrics.tileGap
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: gap)) : AnyLayout(HStackLayout(spacing: gap))
        let shadow = DirectionShadow.searchPill
        layout {
            DirectionIconView(icon, size: DirectionControlMetrics.circleIcon)
                .frame(width: DirectionSurfaceMetrics.bannerTile, height: DirectionSurfaceMetrics.bannerTile)
                .background(tint.opacity(DirectionSurfaceMetrics.syncTileOpacity),
                            in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileLarge, style: .circular))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                if let title { DirectionPromptLabel(title, .bodyMMedium) }
                DirectionPromptLabel(message, title == nil ? .labelMedium : .small)
                    .foregroundStyle(title == nil ? DirectionColor.carbon : DirectionColor.muted)
            }
            .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture(perform: dismiss)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("hydration.scan.message")
            .accessibilityActions {
                if let undo { Button(action: undo.perform) { DirectionPromptCopy.label(undo.title) } }
            }
            Button(action: action.perform) {
                DirectionPromptCopy.label(action.title).directionText(.labelStrong)
                    .fixedSize(horizontal: !size.isAccessibilitySize, vertical: true)
                    .padding(.horizontal, DirectionControlMetrics.chipInset)
                    .frame(minHeight: DirectionControlMetrics.closeDiameter)
                    .overlay { Capsule().strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
                    .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(action.identifier)
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.horizontal, gap)
        .padding(.vertical, gap - (DirectionHeight.hitArea - DirectionSurfaceMetrics.bannerTile) / 2)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .circular).fill(DirectionColor.pure)
                .shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
        }
        .accessibilityAction(.escape, dismiss)
    }
}

#if DEBUG
#Preview("Drink logged") {
    DirectionHydrationBanner(title: "Drink logged", detail: "Water · 500 ml · Today 1,500 of 2,600 ml",
                             adjust: .init(title: "Adjust to 50 %", identifier: "adjust", perform: {}),
                             undo: .init(title: "Undo", identifier: "undo", perform: {}), dismiss: {})
        .padding(DirectionSpacing.cardPadding).directionPresented()
}

#Preview("Scan notice") {
    DirectionHydrationNotice(message: "Couldn’t read the sticker yet. Scan it again.",
                             retry: .init(title: "Try again", identifier: "retry", perform: {}), dismiss: {})
        .padding(DirectionSpacing.cardPadding).directionPresented()
}
#endif
