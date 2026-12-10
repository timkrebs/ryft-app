import SwiftUI

/// The caller supplies the action, its accessible name and its selection trait.
struct RyftCheckmark: View {
    let isChecked: Bool
    static let hitTarget = Theme.Ryft.space(11)
    private static let side = Theme.Ryft.space(5)

    var body: some View {
        Rectangle()
            .fill(isChecked ? Theme.Ryft.ink : Theme.Ryft.paper)
            .overlay { Rectangle().strokeBorder(Theme.Ryft.ink, lineWidth: Theme.Ryft.lineWidth) }
            .overlay {
                if isChecked {
                    Image(systemName: "checkmark").ryftType(.button).dynamicTypeSize(.medium)
                        .foregroundStyle(Theme.Ryft.paper)
                }
            }
            .frame(width: Self.side, height: Self.side)
            .frame(minWidth: Self.hitTarget, minHeight: Self.hitTarget)
            .contentShape(Rectangle())
            .accessibilityHidden(true)
    }
}

/// The adjacent label speaks the state. Brief status group 97:8964–8966.
struct RyftStatusMark: View {
    enum State { case measured, pending, missing }
    let state: State
    private static let side = Theme.Ryft.space(2)

    var body: some View {
        Group {
            if state == .measured {
                Rectangle().fill(Theme.Ryft.ink)
            } else {
                Rectangle().strokeBorder(state == .pending ? Theme.Ryft.ink : Theme.Ryft.muted, lineWidth: Theme.Ryft.lineWidth)
            }
        }
        .frame(width: Self.side, height: Self.side)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Checkmarks and status marks") {
    HStack {
        RyftCheckmark(isChecked: false)
        RyftCheckmark(isChecked: true)
        RyftStatusMark(state: .measured)
        RyftStatusMark(state: .pending)
        RyftStatusMark(state: .missing)
    }.ryftDesignPreview()
}
#endif
