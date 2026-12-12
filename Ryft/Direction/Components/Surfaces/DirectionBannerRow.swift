#if DEBUG
import SwiftUI

struct DirectionBannerRow: View {
    private let icon: DirectionIcon
    private let tint: Color
    private let tile: Color
    private let title: String
    private let subtitle: String
    private let action: () -> Void

    init(_ title: String, subtitle: String, icon: DirectionIcon, tint: Color, tile: Color, action: @escaping () -> Void) {
        self.icon = icon
        self.tint = tint
        self.tile = tile
        self.title = title
        self.subtitle = subtitle
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: DirectionSurfaceMetrics.tileGap) {
                DirectionIconView(icon)
                    .foregroundStyle(tint)
                    .frame(width: DirectionSurfaceMetrics.bannerTile, height: DirectionSurfaceMetrics.bannerTile)
                    .background(tile, in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileLarge, style: .circular))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                    Text(String(title)).directionText(.bodyMStrong)
                    Text(String(subtitle)).directionText(.small).foregroundStyle(DirectionColor.muted)
                }
                .padding(.top, DirectionSurfaceMetrics.bannerTextInset)
                .frame(maxWidth: .infinity, minHeight: DirectionSurfaceMetrics.bannerTile, alignment: .topLeading)
                DirectionIconView(.right).accessibilityHidden(true)
            }
            .foregroundStyle(DirectionColor.carbon)
            .padding(DirectionSpacing.cardGap)
            .frame(minHeight: DirectionSurfaceMetrics.bannerHeight)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.banner, style: .circular))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    DirectionComponentSpecimen.banner.preview
}
#endif
