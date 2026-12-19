import SwiftUI

struct DirectionHydrationPortion: View {
    let title: String
    let detail: String
    let half: String
    let full: String
    let halfVolume: String
    let fullVolume: String
    let choose: (Bool) -> Void
    let close: () -> Void

    var body: some View {
        DirectionPromptSheet(title: title, close: close, namespace: "hydration") {
            DirectionPromptLabel(detail, .label).foregroundStyle(DirectionColor.muted)
            VStack(spacing: 0) {
                option(half, volume: halfVolume, isHalf: true)
                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                option(full, volume: fullVolume, isHalf: false)
            }
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
            // 255:3855 leaves 63 pt below the list, including the 34 pt home-indicator inset.
            .padding(.bottom, 29)
        }
    }

    private func option(_ label: String, volume: String, isHalf: Bool) -> some View {
        Button { choose(isHalf) } label: {
            DirectionHydrationRow(label: label, value: volume, navigates: true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(DirectionPromptCopy.label(label))
        .accessibilityValue(DirectionPromptCopy.label(volume))
        .accessibilityIdentifier(isHalf ? "hydration.half" : "hydration.full")
    }
}

struct DirectionHydrationRow: View {
    let label: String
    let value: String
    var navigates = false
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.directionSheetHitArea) private var hitArea

    var body: some View {
        let gap = DirectionSurfaceMetrics.tileGap
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: gap)) : AnyLayout(HStackLayout(spacing: gap))
        HStack(spacing: gap) {
            layout {
                DirectionPromptLabel(label).frame(maxWidth: .infinity, alignment: .leading)
                DirectionPromptLabel(value, .bodyM).foregroundStyle(DirectionColor.muted)
            }
            if navigates {
                DirectionIconView(.right, size: DirectionSurfaceMetrics.settingsIcon).foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
            }
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.vertical, 15)
        .frame(minHeight: hitArea)
        .contentShape(Rectangle())
    }
}

struct DirectionHydrationDuplicate: View {
    let title: String
    let detail: String
    let again: DirectionPromptAction
    var change: DirectionPromptAction?
    let delete: DirectionPromptAction
    let close: () -> Void

    var body: some View {
        DirectionPromptSheet(title: title, close: close, namespace: "hydration") {
            DirectionPromptLabel(detail, .label).foregroundStyle(DirectionColor.muted)
            button(again, fill: DirectionColor.volt)
            if let change { button(change, fill: DirectionColor.pure, bordered: true) }
            button(delete, fill: DirectionConfirmPrompt.danger)
        }
    }

    private func button(_ action: DirectionPromptAction, fill: Color, bordered: Bool = false) -> some View {
        DirectionActionButton(text: DirectionPromptCopy.label(action.title), fill: fill, ink: DirectionColor.carbon,
                              bordered: bordered, action: action.perform)
            .accessibilityIdentifier(action.identifier)
    }
}

#if DEBUG
#Preview("Portion") {
    DirectionHydrationPortion(title: "How much did you drink?", detail: "Desk bottle · Water", half: "50 %", full: "100 %",
                              halfVolume: "250 ml", fullVolume: "500 ml", choose: { _ in }, close: {})
        .directionPresented()
}

#Preview("Duplicate") {
    DirectionHydrationDuplicate(title: "Already logged just now", detail: "Desk bottle · Water · 500 ml",
                                again: .init(title: "Log again", identifier: "again", perform: {}),
                                change: .init(title: "Change the last one to 50 %", identifier: "change", perform: {}),
                                delete: .init(title: "Delete the last one", identifier: "delete", perform: {}), close: {})
        .directionPresented()
}
#endif
