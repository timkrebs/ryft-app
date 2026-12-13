#if DEBUG
import SwiftUI

struct DirectionSheetHeader: View {
    private let title: LocalizedStringKey
    private let subtitle: LocalizedStringKey?
    private let closeLabel: LocalizedStringKey
    private let close: () -> Void

    init(_ title: LocalizedStringKey, subtitle: LocalizedStringKey? = nil, closeLabel: LocalizedStringKey = "close", close: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.closeLabel = closeLabel
        self.close = close
    }

    var body: some View {
        let hitOutset = (DirectionHeight.hitArea - DirectionControlMetrics.closeDiameter) / 2
        HStack(alignment: .top, spacing: DirectionSpacing.controlPadding) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title, tableName: "Direction").directionText(.titleSheet)
                    .foregroundStyle(DirectionColor.carbon)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: subtitle == nil ? nil : DirectionQuickAddMetrics.subtitleSlot, alignment: .topLeading)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle, tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
                }
            }
            .padding(.top, hitOutset)
            DirectionCircleButton(closeLabel: closeLabel, action: close)
        }
        .padding(.leading, DirectionSpacing.titlePadding)
        .padding(.trailing, DirectionSpacing.titlePadding - hitOutset)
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

#Preview {
    DirectionComponentSpecimen.sheetHeader.preview
}
#endif
