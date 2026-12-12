#if DEBUG
import SwiftUI

struct DirectionFeatureRow: View {
    private let icon: DirectionIcon
    private let title: LocalizedStringKey
    private let detail: LocalizedStringKey

    init(_ title: LocalizedStringKey, detail: LocalizedStringKey, icon: DirectionIcon) {
        self.title = title
        self.detail = detail
        self.icon = icon
    }

    var body: some View {
        HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            DirectionIconView(icon)
                .frame(width: DirectionSurfaceMetrics.featureTile, height: DirectionSurfaceMetrics.featureTile)
                .background(DirectionColor.cloud, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                Text(title, tableName: "Direction").directionText(.cardTitle)
                Text(detail, tableName: "Direction").directionText(.labelParagraph).foregroundStyle(DirectionColor.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.leading, DirectionSpacing.cardPadding)
        .padding(.trailing, DirectionSpacing.controlPadding)
        .frame(minHeight: DirectionHeight.featureRow)
        .background(DirectionColor.pure)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    DirectionComponentSpecimen.featureRow.preview
}
#endif
