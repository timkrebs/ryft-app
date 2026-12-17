import SwiftUI

struct DirectionFeatureRow: View {
    private let icon: DirectionIcon
    private let title: Text
    private let detail: Text

    private let compact: Bool
    private let leadingInset: CGFloat
    private let minHeight: CGFloat

    init(_ title: LocalizedStringKey, detail: LocalizedStringKey, icon: DirectionIcon, compact: Bool = false,
         leadingInset: CGFloat = DirectionSpacing.cardPadding, minHeight: CGFloat = DirectionHeight.featureRow) {
        self.init(title: Text(title, tableName: "Direction"), detail: Text(detail, tableName: "Direction"), icon: icon, compact: compact,
                  leadingInset: leadingInset, minHeight: minHeight)
    }

    init(title: Text, detail: Text, icon: DirectionIcon, compact: Bool = false,
         leadingInset: CGFloat = DirectionSpacing.cardPadding, minHeight: CGFloat = DirectionHeight.featureRow) {
        self.leadingInset = leadingInset
        self.minHeight = minHeight
        self.compact = compact
        self.title = title
        self.detail = detail
        self.icon = icon
    }

    var body: some View {
        HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            if compact {
                DirectionIconView(icon, size: DirectionSurfaceMetrics.settingsIcon).accessibilityHidden(true)
            } else {
                DirectionIconView(icon)
                    .frame(width: DirectionSurfaceMetrics.featureTile, height: DirectionSurfaceMetrics.featureTile)
                    .background(DirectionColor.cloud, in: Circle())
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                title.directionText(compact ? .bodyMStrong : .cardTitle)
                detail.directionText(compact ? .caption : .labelParagraph).foregroundStyle(DirectionColor.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.leading, leadingInset)
        .padding(.trailing, DirectionSpacing.controlPadding)
        .frame(minHeight: minHeight)
        .background(DirectionColor.pure)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.featureRow.preview
}
#endif
