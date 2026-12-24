import SwiftUI

enum DirectionSelectKind {
    case radio, check, navigate
}

struct DirectionSelectRow: View {
    private let title: Text
    private let subtitle: Text?
    private let kind: DirectionSelectKind
    private let preview: Image?
    private let selected: Bool
    private let action: () -> Void

    init(_ title: LocalizedStringKey, subtitle: LocalizedStringKey? = nil,
         kind: DirectionSelectKind, selected: Bool = false, preview: Image? = nil, action: @escaping () -> Void) {
        self.init(text: Text(title, tableName: "Direction"), detail: subtitle.map { Text($0, tableName: "Direction") },
                  kind: kind, selected: selected, preview: preview, action: action)
    }

    init(text: Text, detail: Text? = nil,
         kind: DirectionSelectKind, selected: Bool = false, preview: Image? = nil, action: @escaping () -> Void) {
        title = text
        subtitle = detail
        self.preview = preview
        self.kind = kind
        self.selected = kind != .navigate && selected
        self.action = action
    }

    var body: some View {
        let row = RoundedRectangle(cornerRadius: DirectionRadius.selectRow, style: .circular)
        Button(action: action) {
            HStack(spacing: DirectionSpacing.controlPadding) {
                if let preview {
                    preview.resizable().scaledToFit()
                        .frame(width: DirectionSurfaceMetrics.featureTile, height: DirectionSurfaceMetrics.featureTile)
                        .clipShape(RoundedRectangle(cornerRadius: DirectionSurfaceMetrics.notificationIconRadius, style: .circular))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: DirectionControlMetrics.supportingGap) {
                    title.directionText(.button)
                        .foregroundStyle(DirectionColor.carbon)
                    if let subtitle {
                        subtitle.directionText(.label)
                            .foregroundStyle(DirectionColor.muted)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .offset(y: subtitle == nil ? DirectionControlMetrics.singleLineInkOffset : 0)
                .frame(maxWidth: .infinity, alignment: .leading)
                // On the mark and the outline themselves, as the choice card has it: the row's text and place are not animated.
                indicator.directionSelectionStep(selected).accessibilityHidden(true)
            }
            .padding(.horizontal, DirectionControlMetrics.textInset)
            .frame(minHeight: subtitle == nil ? DirectionControlMetrics.selectHeight : DirectionControlMetrics.selectTwoLinesHeight)
            .background(DirectionColor.pure, in: row)
            .overlay {
                row.strokeBorder(selected ? DirectionColor.carbon : DirectionColor.hairline,
                                 lineWidth: selected ? DirectionStroke.selected : DirectionStroke.hairline)
                    .directionSelectionStep(selected)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title, isEnabled: kind == .navigate)
        .accessibilityValue(subtitle ?? title, isEnabled: kind == .navigate && subtitle != nil)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder private var indicator: some View {
        if kind == .navigate {
            DirectionIconView(.right, size: DirectionControlMetrics.navigateIcon).foregroundStyle(DirectionColor.muted)
        } else {
            let radius = kind == .radio ? DirectionControlMetrics.mark / 2 : DirectionControlMetrics.checkRadius
            let mark = RoundedRectangle(cornerRadius: radius, style: .circular)
            mark.fill(selected ? DirectionColor.carbon : .clear)
                .overlay {
                    if selected {
                        DirectionIconView(.check, size: DirectionControlMetrics.checkIcon).foregroundStyle(DirectionColor.pure)
                    } else {
                        mark.strokeBorder(DirectionColor.inactive, lineWidth: DirectionStroke.selected)
                    }
                }
                .frame(width: DirectionControlMetrics.mark, height: DirectionControlMetrics.mark)
        }
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.selectRow.preview
}

#Preview("Navigate rows") {
    VStack(spacing: DirectionSpacing.cardGap) {
        DirectionSelectRow("profile_apple_watch", kind: .navigate) {}
        DirectionSelectRow("profile_garmin", subtitle: "direct_connection_available", kind: .navigate) {}
    }
    .frame(width: DirectionControlMetrics.rowWidth)
    .directionPresented()
}
#endif
