import SwiftUI

struct DirectionBannerRow<Icon: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.directionDetailBackdrop) private var isBackdrop
    private let icon: Icon
    private let tint: Color
    private let tile: Color
    private let showsChevron: Bool
    private let stateDot: Color?
    private let title: String
    private let subtitle: String
    private let action: (() -> Void)?
    private let identifier: String?

    init(_ title: String, subtitle: String, icon: DirectionIcon, tint: Color, tile: Color,
         showsChevron: Bool = true, stateDot: Color? = nil, identifier: String? = nil, action: (() -> Void)?) where Icon == DirectionIconView {
        self.init(title, subtitle: subtitle, tint: tint, tile: tile, showsChevron: showsChevron, stateDot: stateDot, identifier: identifier, action: action) {
            DirectionIconView(icon)
        }
    }

    init(_ title: String, subtitle: String, tint: Color, tile: Color, showsChevron: Bool = true,
         stateDot: Color? = nil, identifier: String? = nil, action: (() -> Void)?, @ViewBuilder icon: () -> Icon) {
        self.stateDot = stateDot
        self.showsChevron = showsChevron
        self.icon = icon()
        self.tint = tint
        self.tile = tile
        self.title = title
        self.subtitle = subtitle
        self.action = action
        self.identifier = identifier
    }

    var body: some View {
        if isBackdrop {
            row
        } else if let action {
            Button(action: action) { row }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(title)))
                .accessibilityValue(Text(String(subtitle)))
                .accessibilityIdentifier(identifier ?? "", isEnabled: identifier != nil)
        } else {
            row.accessibilityElement(children: .combine)
                .accessibilityIdentifier(identifier ?? "", isEnabled: identifier != nil)
        }
    }

    private var row: some View {
        DirectionBannerSurface(tint: tint, tile: tile) { icon } content: {
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                if let stateDot {
                    HStack(alignment: typeSize.isAccessibilitySize ? .firstTextBaseline : .center, spacing: DirectionControlMetrics.dotGap) {
                        DirectionStateDot(stateDot, alignedTo: .bodyMStrong)
                        Text(String(title)).directionText(.bodyMStrong)
                    }
                } else {
                    Text(String(title)).directionText(.bodyMStrong)
                }
                if !subtitle.isEmpty {
                    Text(String(subtitle)).directionText(.small).foregroundStyle(DirectionColor.muted)
                }
            }
            .padding(.top, DirectionSurfaceMetrics.bannerTextInset)
            .frame(maxWidth: .infinity, minHeight: DirectionSurfaceMetrics.bannerTile, alignment: subtitle.isEmpty ? .leading : .topLeading)
            if showsChevron { DirectionIconView(.right).accessibilityHidden(true) }
        }
    }
}

struct DirectionBannerSurface<Icon: View, Content: View>: View {
    private let tint: Color
    private let tile: Color
    private let icon: Icon
    private let content: Content
    private let stacked: Bool

    init(tint: Color, tile: Color, stacked: Bool = false, @ViewBuilder icon: () -> Icon, @ViewBuilder content: () -> Content) {
        self.tint = tint
        self.tile = tile
        self.stacked = stacked
        self.icon = icon()
        self.content = content()
    }

    var body: some View {
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.tileGap))
            : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.tileGap))
        layout {
            icon
                .foregroundStyle(tint)
                .frame(width: DirectionSurfaceMetrics.bannerTile, height: DirectionSurfaceMetrics.bannerTile)
                .background(tile, in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileLarge, style: .circular))
                .accessibilityHidden(true)
            content
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(DirectionSpacing.cardGap)
        .frame(minHeight: DirectionSurfaceMetrics.bannerHeight)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.banner, style: .circular))
        .contentShape(Rectangle())
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.banner.preview
}
#endif
