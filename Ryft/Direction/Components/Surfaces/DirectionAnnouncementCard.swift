#if DEBUG
import SwiftUI

struct DirectionAnnouncementCard: View {
    private let title: LocalizedStringKey
    private let badge: LocalizedStringKey
    private let detail: LocalizedStringKey
    private let link: LocalizedStringKey
    private let icon: DirectionIcon
    private let closeLabel: LocalizedStringKey
    private let open: () -> Void
    private let close: () -> Void

    init(_ title: LocalizedStringKey, badge: LocalizedStringKey, detail: LocalizedStringKey, link: LocalizedStringKey,
         icon: DirectionIcon = .sparkle, closeLabel: LocalizedStringKey = "close", open: @escaping () -> Void, close: @escaping () -> Void) {
        self.title = title
        self.badge = badge
        self.detail = detail
        self.link = link
        self.icon = icon
        self.closeLabel = closeLabel
        self.open = open
        self.close = close
    }

    var body: some View {
        let outset = (DirectionHeight.hitArea - DirectionSurfaceMetrics.announcementClose) / 2
        ZStack(alignment: .topTrailing) {
            Button(action: open) {
                DirectionCard {
                    HStack(alignment: .top, spacing: DirectionSurfaceMetrics.tileGap) {
                        DirectionIconView(icon)
                            .frame(width: DirectionSurfaceMetrics.featureTile, height: DirectionSurfaceMetrics.featureTile)
                            .background(DirectionColor.volt, in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileLarge, style: .circular))
                            .accessibilityHidden(true)
                            .padding(.top, DirectionSpacing.cardPadding)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(badge, tableName: "Direction").directionText(.smallStrong).foregroundStyle(DirectionColor.muted)
                                .frame(minHeight: DirectionSurfaceMetrics.badgeSlot, alignment: .top)
                            Text(title, tableName: "Direction").directionText(.cardTitle)
                                .frame(minHeight: DirectionSurfaceMetrics.titleSlot, alignment: .top)
                                .padding(.trailing, DirectionHeight.hitArea)
                            Text(detail, tableName: "Direction").directionText(.labelParagraph).foregroundStyle(DirectionColor.muted)
                            HStack(spacing: DirectionSurfaceMetrics.linkChevronGap) {
                                Text(link, tableName: "Direction").directionText(.bodyMStrong)
                                DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
                            }
                            .padding(.top, DirectionSurfaceMetrics.announcementLinkGap)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, DirectionSurfaceMetrics.announcementTop)
                    }
                    .foregroundStyle(DirectionColor.carbon)
                    .padding(.leading, DirectionSpacing.cardPadding)
                    .padding(.trailing, DirectionSpacing.controlPadding)
                    .padding(.bottom, DirectionSpacing.cardPadding)
                    .frame(minHeight: DirectionHeight.announcementCard, alignment: .top)
                }
                .contentShape(Rectangle())
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("direction.announcement.open")

            DirectionCircleButton(closeLabel: closeLabel, diameter: DirectionSurfaceMetrics.announcementClose,
                                  iconSize: DirectionSurfaceMetrics.smallIcon, fill: DirectionColor.cloud, action: close)
                .accessibilityIdentifier("direction.announcement.close")
                .padding(.trailing, DirectionSpacing.cardPadding - outset)
                .padding(.top, DirectionSurfaceMetrics.closeTopInset - outset)
        }
    }
}

#Preview {
    DirectionComponentSpecimen.announcementCard.preview
}
#endif
