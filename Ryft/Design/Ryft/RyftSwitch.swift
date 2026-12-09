import SwiftUI

struct RyftSwitch: View {
    let isOn: Bool

    // Switch 96:804 / 96:807. The off thumb clears the leading outline as well.
    private static let inset: CGFloat = 3, thumb: CGFloat = 22
    static let hitTarget = Theme.Ryft.space(11)

    var body: some View {
        let size = Theme.Ryft.switchSize
        Rectangle()
            .fill(isOn ? Theme.Ryft.ink : Theme.Ryft.panel)
            .overlay {
                if !isOn { Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth) }
            }
            .overlay(alignment: isOn ? .trailing : .leading) {
                Rectangle().fill(isOn ? Theme.Ryft.paper : Theme.Ryft.muted)
                    .frame(width: Self.thumb, height: Self.thumb)
                    .padding(.horizontal, Self.inset + (isOn ? 0 : Theme.Ryft.lineWidth))
            }
            .frame(width: size.width, height: size.height)
            .frame(minHeight: Self.hitTarget)
            .contentShape(Rectangle())
            .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Switch states") {
    VStack {
        Toggle(isOn: .constant(true)) { Text(verbatim: "Reminder") }
        Toggle(isOn: .constant(false)) { Text(verbatim: "Alarm") }
    }.toggleStyle(.ryft).ryftDesignPreview()
}
#endif
