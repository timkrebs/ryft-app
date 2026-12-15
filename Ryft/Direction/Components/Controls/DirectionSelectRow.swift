import SwiftUI

enum DirectionSelectKind: CaseIterable {
    case radio, check
}

struct DirectionSelectRow: View {
    private let title: Text
    private let subtitle: Text?
    private let subtitleDot: Color?
    private let subtitleComingSoon: Bool
    private let kind: DirectionSelectKind
    private let preview: Image?
    private let selected: Bool
    private let action: () -> Void

    init(_ title: LocalizedStringKey, subtitle: LocalizedStringKey? = nil, subtitleDot: Color? = nil, subtitleComingSoon: Bool = false,
         kind: DirectionSelectKind, selected: Bool, preview: Image? = nil, action: @escaping () -> Void) {
        self.init(text: Text(title, tableName: "Direction"), detail: subtitle.map { Text($0, tableName: "Direction") },
                  subtitleDot: subtitleDot, subtitleComingSoon: subtitleComingSoon, kind: kind, selected: selected, preview: preview, action: action)
    }

    init(text: Text, detail: Text? = nil, subtitleDot: Color? = nil, subtitleComingSoon: Bool = false,
         kind: DirectionSelectKind, selected: Bool, preview: Image? = nil, action: @escaping () -> Void) {
        title = text
        subtitle = detail
        self.subtitleDot = subtitleDot
        self.subtitleComingSoon = subtitleComingSoon
        self.preview = preview
        self.kind = kind
        self.selected = selected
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
                        HStack(spacing: DirectionControlMetrics.dotGap) {
                            if let subtitleDot { DirectionStateDot(subtitleDot, alignedTo: .label) }
                            subtitle.directionText(.label)
                                .foregroundStyle(subtitleDot == nil ? DirectionColor.muted : DirectionColor.carbon)
                        }
                        if subtitleComingSoon { DirectionComingSoonTag() }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .offset(y: subtitle == nil ? DirectionControlMetrics.singleLineInkOffset : 0)
                .frame(maxWidth: .infinity, alignment: .leading)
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
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, DirectionControlMetrics.textInset)
            .frame(minHeight: subtitle == nil ? DirectionControlMetrics.selectHeight : DirectionControlMetrics.selectTwoLinesHeight)
            .background(DirectionColor.pure, in: row)
            .overlay {
                row.strokeBorder(selected ? DirectionColor.carbon : DirectionColor.hairline,
                                 lineWidth: selected ? DirectionStroke.selected : DirectionStroke.hairline)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.selectRow.preview
}
#endif
