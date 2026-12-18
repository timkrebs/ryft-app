import SwiftUI

struct DirectionSheetHeader: View {
    @Environment(\.directionSheetHitArea) private var hitArea
    @Environment(\.dynamicTypeSize) private var typeSize
    private let confirmation: Bool
    private let title: LocalizedStringKey
    private let subtitle: Text?
    private let closeLabel: LocalizedStringKey
    private let close: (() -> Void)?

    init(_ title: LocalizedStringKey, subtitle: Text? = nil, closeLabel: LocalizedStringKey = "close",
         confirmation: Bool = false, close: (() -> Void)? = nil) {
        self.confirmation = confirmation
        self.title = title
        self.subtitle = subtitle
        self.closeLabel = closeLabel
        self.close = close
    }

    var body: some View {
        let hitOutset = (hitArea - DirectionControlMetrics.closeDiameter) / 2
        // At accessibility sizes the confirmation title gets a full line below the close circle.
        let stacked = confirmation && typeSize.isAccessibilitySize
        let inset = stacked ? DirectionSpacing.cardPadding : DirectionSpacing.titlePadding
        // Keep the 16 pt visual gap to the circle even when its hit area extends into the gap.
        let gap = DirectionSpacing.controlPadding - (confirmation ? hitOutset : 0)
        HStack(alignment: .top, spacing: gap) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title, tableName: "Direction").directionText(.titleSheet)
                    .foregroundStyle(DirectionColor.carbon)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: subtitle == nil ? nil : DirectionQuickAddMetrics.subtitleSlot, alignment: .topLeading)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    subtitle.directionText(.label).foregroundStyle(DirectionColor.muted)
                }
            }
            .padding(.top, stacked ? hitArea : hitOutset)
            .padding(.bottom, confirmation ? DirectionControlMetrics.confirmTitleBottom : 0)
            if !stacked, let close { DirectionCircleButton(closeLabel: closeLabel, action: close) }
        }
        .overlay(alignment: .topTrailing) {
            if stacked, let close { DirectionCircleButton(closeLabel: closeLabel, action: close) }
        }
        .padding(.leading, inset)
        .padding(.trailing, inset - hitOutset)
        .padding(.top, DirectionControlMetrics.headerTitleTop - hitOutset)
        .frame(minHeight: DirectionControlMetrics.headerHeight, alignment: .top)
        .overlay(alignment: .top) {
            Capsule(style: .circular).fill(DirectionColor.carbon.opacity(DirectionControlMetrics.grabberOpacity))
                .frame(width: DirectionControlMetrics.grabberWidth, height: DirectionControlMetrics.grabberHeight)
                .padding(.top, DirectionControlMetrics.grabberTop)
                .accessibilityHidden(true)
        }
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.sheetHeader.preview
}
#endif
