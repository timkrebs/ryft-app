// The Direction Debug specimen: tokens, type, effects, icons and the wordmark, opened from the controls.
// Verbatim text only (no catalog strings). The colour strip comes first, directly under the safe area:
// `scripts/direction-compare.py` finds it and checks each square's centre against `DirectionColorToken.hex`.
// The capture shows the first 393 × 852 pt only, so the first screen is dense: the strip, the wordmark with the title,
// the 61 icons and the Glass, Sheet and Float samples. The type rows and the metric bars follow below it.
#if DEBUG
import SwiftUI

struct DirectionSpecimen: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                DirectionSpecimenColorStrip()
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        DirectionWordmarkView()
                            .foregroundStyle(DirectionColor.carbon)
                            .accessibilityLabel(Text(verbatim: "RYFT"))
                        Text(verbatim: "Specimen · System")
                            .directionText(.titleSection)
                            .accessibilityAddTraits(.isHeader)
                    }
                    section("Icons · 20 pt", spacing: 6) {
                        DirectionSpecimenIcons(icons: DirectionIcon.allCases.prefix(DirectionSpecimenIcons.originalCount))
                    }
                    section("Effects", spacing: 6) { DirectionSpecimenEffects() }
                }
                .padding(.horizontal, DirectionSpacing.titlePadding)
                .padding(.top, 12)
                VStack(alignment: .leading, spacing: 32) {
                    section("More icons · 20 pt", spacing: 6) {
                        DirectionSpecimenIcons(icons: DirectionIcon.allCases.dropFirst(DirectionSpecimenIcons.originalCount))
                    }
                    section("Type") { DirectionSpecimenType() }
                    section("Spacing") { DirectionSpecimenBars(rows: DirectionSpecimenBars.spacing, thickness: 8) }
                    section("Radius") { DirectionSpecimenBars(rows: DirectionSpecimenBars.radius, thickness: 8) }
                    section("Height") { DirectionSpecimenBars(rows: DirectionSpecimenBars.height, thickness: 8) }
                    section("Stroke") { DirectionSpecimenStrokes() }
                }
                .padding(.horizontal, DirectionSpacing.titlePadding)
                .padding(.top, 32)
                .padding(.bottom, 48)
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .background(DirectionColor.cloud.ignoresSafeArea())
    }

    private func section(_ title: String, spacing: CGFloat = 12, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(verbatim: title)
                .directionText(.captionStrong)
                .foregroundStyle(DirectionColor.muted)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }
}

/// The ten tokens in binding order: 30 × 30 pt squares, 4 pt apart, the first at x = 22, on cloud.
private struct DirectionSpecimenColorStrip: View {
    static let side: CGFloat = 30
    static let gap: CGFloat = 4
    static let leading: CGFloat = 22

    var body: some View {
        HStack(spacing: Self.gap) {
            ForEach(DirectionColorToken.allCases, id: \.self) { token in
                Rectangle()
                    .fill(token.color)
                    .frame(width: Self.side, height: Self.side)
            }
        }
        .padding(.leading, Self.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DirectionColor.cloud)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Colour tokens: " + DirectionColorToken.allCases.map(\.rawValue).joined(separator: ", ")))
    }
}

private struct DirectionSpecimenType: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(DirectionTextStyle.allCases, id: \.self) { style in
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: style.figmaName)
                        .directionText(style)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(verbatim: Self.facts(style))
                        .directionText(.caption)
                        .foregroundStyle(DirectionColor.muted)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// "52 · Semibold · −3 % · line auto · largeTitle", with a minus sign (U+2212) for negative tracking.
    static func facts(_ style: DirectionTextStyle) -> String {
        let weight = switch style.weight {
        case .medium: "Medium"
        case .semibold: "Semibold"
        default: "Regular"
        }
        let line = style.lineHeight.map { "line \(number($0))" } ?? "line auto"
        return "\(number(style.size)) · \(weight) · \(number(style.trackingPercent)) % · \(line) · \(textStyleName(style.relativeTo))"
    }

    /// A whole number without decimals; a negative one with the minus sign U+2212, not a hyphen-minus.
    private static func number(_ value: CGFloat) -> String {
        if value < 0 { return "\u{2212}" + number(-value) }
        return value.rounded() == value ? String(Int(value)) : String(Double(value))
    }

    private static func textStyleName(_ style: Font.TextStyle) -> String {
        switch style {
        case .largeTitle: "largeTitle"
        case .title: "title"
        case .title2: "title2"
        case .title3: "title3"
        case .headline: "headline"
        case .subheadline: "subheadline"
        case .callout: "callout"
        case .footnote: "footnote"
        case .caption: "caption"
        case .caption2: "caption2"
        default: "body"
        }
    }
}

/// Tokens drawn as bars of their length, each with its name and value.
private struct DirectionSpecimenBars: View {
    let rows: [(name: String, value: CGFloat)]
    let thickness: CGFloat

    static let spacing: [(name: String, value: CGFloat)] = [
        ("cardPadding", DirectionSpacing.cardPadding),
        ("controlPadding", DirectionSpacing.controlPadding),
        ("titlePadding", DirectionSpacing.titlePadding),
        ("cardGap", DirectionSpacing.cardGap),
    ]
    static let radius: [(name: String, value: CGFloat)] = [
        ("card", DirectionRadius.card),
        ("banner", DirectionRadius.banner),
        ("selectRow", DirectionRadius.selectRow),
        ("field", DirectionRadius.field),
        ("iconTileSmall", DirectionRadius.iconTileSmall),
        ("iconTileLarge", DirectionRadius.iconTileLarge),
        ("pill(height: 56)", DirectionRadius.pill(height: DirectionHeight.primaryButton)),
    ]
    static let height: [(name: String, value: CGFloat)] = [
        ("primaryButton", DirectionHeight.primaryButton),
        ("secondaryButton", DirectionHeight.secondaryButton),
        ("quietButton", DirectionHeight.quietButton),
        ("actionPill", DirectionHeight.actionPill),
        ("circleButton", DirectionHeight.circleButton),
        ("listRow", DirectionHeight.listRow),
        ("listRowTwoLines", DirectionHeight.listRowTwoLines),
        ("chip", DirectionHeight.chip),
        ("tabBar", DirectionHeight.tabBar),
        ("quickAdd", DirectionHeight.quickAdd),
        ("announcementCard", DirectionHeight.announcementCard),
        ("featureRow", DirectionHeight.featureRow),
        ("hitArea", DirectionHeight.hitArea),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                HStack(spacing: 10) {
                    Rectangle()
                        .fill(DirectionColor.carbon)
                        .frame(width: row.value, height: thickness)
                    Text(verbatim: "\(row.name) \(Self.number(row.value))")
                        .directionText(.caption)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    static func number(_ value: CGFloat) -> String {
        value.rounded() == value ? String(Int(value)) : String(Double(value))
    }
}

/// Stroke widths drawn as lines of that thickness.
private struct DirectionSpecimenStrokes: View {
    private static let rows: [(name: String, value: CGFloat)] = [
        ("hairline", DirectionStroke.hairline),
        ("selected", DirectionStroke.selected),
        ("glassEdge", DirectionStroke.glassEdge),
        ("icon (20 pt)", DirectionStroke.icon),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Self.rows.indices, id: \.self) { index in
                let row = Self.rows[index]
                HStack(spacing: 10) {
                    Rectangle()
                        .fill(DirectionColor.carbon)
                        .frame(width: 60, height: row.value)
                    Text(verbatim: "\(row.name) \(DirectionSpecimenBars.number(row.value))")
                        .directionText(.caption)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Glass over diagonal stripes (the tab bar's 296 × 62 pill), the sheet look over the same stripes, and the Float.
/// Each backdrop is drawn from `backdropFrame(around:)`, so the blur near every edge samples the stripes outside it.
private struct DirectionSpecimenEffects: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            sample(height: 86) { size in
                let glass = CGRect(x: (size.width - 296) / 2, y: (size.height - DirectionHeight.tabBar) / 2,
                                   width: 296, height: DirectionHeight.tabBar)
                Text(verbatim: "Direction/Glass")
                    .directionText(.labelMedium)
                    .frame(width: glass.width, height: glass.height)
                    .directionGlass(backdrop: DirectionBackdropStripes(origin: DirectionEffect.glass.backdropFrame(around: glass).origin),
                                    in: Capsule())
                    .offset(x: glass.minX, y: glass.minY)
            }
            sample(height: 80) { size in
                let sheet = CGRect(x: 0, y: 16, width: size.width, height: size.height - 16)
                Text(verbatim: "Direction/Sheet")
                    .directionText(.titleSheet)
                    .frame(width: sheet.width, height: sheet.height)
                    .directionEffect(.sheet, backdrop: DirectionBackdropStripes(origin: DirectionEffect.sheet.backdropFrame(around: sheet).origin),
                                     in: UnevenRoundedRectangle(topLeadingRadius: DirectionRadius.card,
                                                                topTrailingRadius: DirectionRadius.card,
                                                                style: .continuous))
                    .offset(x: sheet.minX, y: sheet.minY)
            }
            sample(height: 84) { size in
                let float = CGRect(x: 16, y: 10, width: size.width - 32, height: 64)
                Text(verbatim: "Notification float")
                    .directionText(.cardTitle)
                    .frame(width: float.width, height: float.height)
                    .directionEffect(.notificationFloat,
                                     in: RoundedRectangle(cornerRadius: DirectionRadius.banner, style: .continuous))
                    .offset(x: float.minX, y: float.minY)
            }
        }
    }

    private func sample(height: CGFloat, @ViewBuilder content: @escaping (CGSize) -> some View) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                DirectionBackdropStripes()
                content(proxy.size)
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card, style: .continuous))
    }
}

/// The icons at 20 pt in a dense grid of ten columns, in `DirectionIcon.allCases` order. Not controls, so no hit
/// area; each reads its key to VoiceOver.
private struct DirectionSpecimenIcons: View {
    // Keep the original colour, icon and effect samples together in the first screenshot.
    static let originalCount = 61
    let icons: ArraySlice<DirectionIcon>
    static let columns = 10
    static let rowHeight: CGFloat = 28

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: Self.columns), alignment: .leading, spacing: 0) {
            ForEach(icons, id: \.self) { icon in
                DirectionIconView(icon, size: 20)
                    .foregroundStyle(DirectionColor.carbon)
                    .frame(maxWidth: .infinity, minHeight: Self.rowHeight)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: icon.rawValue))
            }
        }
    }
}

#Preview("Direction specimen") {
    DirectionSpecimen()
        .directionPresented()
}

#Preview("Direction specimen · AX3") {
    DirectionSpecimen()
        .dynamicTypeSize(.accessibility3)
        .directionPresented()
}
#endif
