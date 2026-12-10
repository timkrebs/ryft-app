import SwiftUI

struct RyftChip: View {
    let label: Text
    var selected = false
    var fillsWidth = false
    var periodChip = false

    static let hitTarget = Theme.Ryft.space(11)

    var body: some View {
        label.ryftType(periodChip ? .button : .bodySmall)
            .foregroundStyle(selected ? Theme.Ryft.paper : Theme.Ryft.ink)
            .fixedSize(horizontal: false, vertical: true)
            // Chip 96:800 / 96:802. The standard chip includes its border outside its 16 pt padding.
            .padding(.horizontal, Theme.Ryft.space(4) + (periodChip || selected ? 0 : Theme.Ryft.lineWidth))
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: Theme.Ryft.chipMinHeight)
            .background(selected ? Theme.Ryft.ink : Theme.Ryft.panel)
            .overlay {
                if !selected { Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth) }
            }
            .frame(minWidth: Self.hitTarget, minHeight: Self.hitTarget)
            .contentShape(Rectangle())
    }
}

#if DEBUG
#Preview("Chip states") {
    HStack {
        RyftChip(label: Text(verbatim: "Choice"))
        RyftChip(label: Text(verbatim: "Choice"), selected: true)
    }.ryftDesignPreview()
}
#endif
