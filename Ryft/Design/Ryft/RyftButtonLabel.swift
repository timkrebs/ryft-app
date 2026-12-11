import SwiftUI

struct RyftButtonLabel: View {
    let title: Text
    let style: PillButton.Style
    let size: PillButton.Size
    let glyph: String
    let busy: Bool
    let enabled: Bool

    @Environment(\.isRyftSheetCommit) private var isSheetCommit

    // Button 96:792–796. The trailing 40 pt box contains a 15 pt glyph.
    private static let leading: CGFloat = 22, trailing: CGFloat = 6, glyphSize: CGFloat = 15
    private static let boxSize = Theme.Ryft.space(10)
    private var primary: Bool { style == .primary }
    private var foreground: Color { enabled ? (primary ? Theme.Ryft.paper : Theme.Ryft.ink) : Theme.Ryft.muted }

    var body: some View {
        let renderedSize: PillButton.Size = isSheetCommit ? .regular : size
        Group {
            if primary && renderedSize == .regular {
                HStack(spacing: Theme.Ryft.space(2)) {
                    title.ryftType(.button)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Group {
                        if busy {
                            ProgressView().controlSize(.small).tint(Theme.Ryft.ink)
                        } else {
                            Image(systemName: isSheetCommit ? PillButton.Icon.forward : glyph).resizable().scaledToFit()
                                .frame(width: Self.glyphSize, height: Self.glyphSize)
                        }
                    }
                    .foregroundStyle(enabled ? Theme.Ryft.ink : Theme.Ryft.muted)
                    .frame(width: Self.boxSize, height: Self.boxSize)
                    .background(Theme.Ryft.paper)
                    .accessibilityHidden(true)
                }
                .padding(.leading, Self.leading)
                .padding(.trailing, Self.trailing)
            } else {
                title.ryftType(primary ? .button : .body)
                    .multilineTextAlignment(.center)
                    .opacity(busy ? 0 : 1)
                    .overlay { if busy { ProgressView().tint(foreground).accessibilityHidden(true) } }
                    .padding(.horizontal, renderedSize == .compact ? Theme.Ryft.space(4) : 0)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(foreground)
        .frame(minWidth: Theme.Ryft.space(11), maxWidth: renderedSize == .regular ? .infinity : nil, minHeight: Theme.Ryft.buttonMinHeight)
        .background(primary && enabled ? Theme.Ryft.ink : Theme.Ryft.panel)
        .overlay {
            if !primary || !enabled { Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth) }
        }
        .contentShape(Rectangle())
    }
}

/// Keep the designed disabled colours and let the pressed state show on enabled controls.
struct RyftButtonPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.brightness(configuration.isPressed ? -0.06 : 0)
    }
}

#if DEBUG
#Preview("Button") {
    PillButton(Text(verbatim: "Continue")) {}.ryftDesignPreview()
}
#endif
