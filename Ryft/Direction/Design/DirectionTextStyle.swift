// The Direction prototype's text styles (handover §2, figma/type.md): every `Direction/*` style of the Figma file,
// set in the system face or, through the typeface switch, in the bundled Inter 4 variable font (D-A9). Each
// style scales with Dynamic Type relative to the `Font.TextStyle` whose default size is nearest to its own. The
// wordmark (Unbounded Bold 17) is a vector (`DirectionWordmark`), not a style.
#if DEBUG
import SwiftUI
import UIKit

enum DirectionTextStyle: String, CaseIterable {
    case scoreXL, scoreL, scoreM, scoreS, titleScreen, titleLarge, titleSheet, titleSection, headline, button, cardTitle,
         bodyL, bodyLMedium, bodyLParagraph, bodyM, bodyMMedium, bodyMStrong,
         label, labelMedium, labelStrong, labelParagraph, caption, captionMedium, captionStrong,
         small, smallMedium, smallStrong, micro, microMedium, microStrong, tiny

    /// The Figma style's name. Body uses a space before its variant, Label, Caption, Small and Micro a slash (figma/type.md).
    var figmaName: String {
        switch self {
        case .scoreXL: "Direction/Score/XL"
        case .scoreL: "Direction/Score/L"
        case .scoreM: "Direction/Score/M"
        case .scoreS: "Direction/Score/S"
        case .titleScreen: "Direction/Title/Screen"
        case .titleLarge: "Direction/Title/Large"
        case .titleSheet: "Direction/Title/Sheet"
        case .titleSection: "Direction/Title/Section"
        case .headline: "Direction/Headline"
        case .button: "Direction/Button"
        case .cardTitle: "Direction/Card title"
        case .bodyL: "Direction/Body/L"
        case .bodyLMedium: "Direction/Body/L medium"
        case .bodyLParagraph: "Direction/Body/L paragraph"
        case .bodyM: "Direction/Body/M"
        case .bodyMMedium: "Direction/Body/M medium"
        case .bodyMStrong: "Direction/Body/M strong"
        case .label: "Direction/Label"
        case .labelMedium: "Direction/Label/medium"
        case .labelStrong: "Direction/Label/strong"
        case .labelParagraph: "Direction/Label/paragraph"
        case .caption: "Direction/Caption"
        case .captionMedium: "Direction/Caption/medium"
        case .captionStrong: "Direction/Caption/strong"
        case .small: "Direction/Small"
        case .smallMedium: "Direction/Small/medium"
        case .smallStrong: "Direction/Small/strong"
        case .micro: "Direction/Micro"
        case .microMedium: "Direction/Micro/medium"
        case .microStrong: "Direction/Micro/strong"
        case .tiny: "Direction/Tiny"
        }
    }

    /// The default size in points (Dynamic Type Large).
    var size: CGFloat {
        switch self {
        case .scoreXL: 52
        case .scoreL: 44
        case .scoreM: 36
        case .titleScreen: 32
        case .scoreS: 30
        case .titleLarge: 28
        case .titleSheet: 24
        case .titleSection: 20
        case .headline: 18
        case .button: 16
        case .cardTitle, .bodyL, .bodyLMedium, .bodyLParagraph: 15
        case .bodyM, .bodyMMedium, .bodyMStrong: 14
        case .label, .labelMedium, .labelStrong, .labelParagraph: 13
        case .caption, .captionMedium, .captionStrong: 12
        case .small, .smallMedium, .smallStrong: 11
        case .micro, .microMedium, .microStrong: 10
        case .tiny: 9
        }
    }

    var weight: Font.Weight {
        switch self {
        case .bodyL, .bodyLParagraph, .bodyM, .label, .labelParagraph, .caption, .small, .micro, .tiny: .regular
        case .bodyLMedium, .bodyMMedium, .labelMedium, .captionMedium, .smallMedium, .microMedium: .medium
        case .scoreXL, .scoreL, .scoreM, .scoreS, .titleScreen, .titleLarge, .titleSheet, .titleSection, .headline, .button,
             .cardTitle, .bodyMStrong, .labelStrong, .captionStrong, .smallStrong, .microStrong: .semibold
        }
    }

    /// Letter spacing in % of the size: −3, −2, −1.5, −1 or 0.
    var trackingPercent: CGFloat {
        switch self {
        case .scoreXL, .scoreL, .scoreM, .scoreS: -3
        case .titleScreen, .titleLarge: -2
        case .titleSheet: -1.5
        case .titleSection: -1
        default: 0
        }
    }

    /// The fixed line height at the default size; nil = the face's own (Figma's auto).
    var lineHeight: CGFloat? {
        switch self {
        case .titleLarge: 34
        case .bodyLParagraph: 22
        case .labelParagraph: 18
        default: nil
        }
    }

    /// The Dynamic Type style this one scales with: the one whose default size is nearest (largeTitle 34, title 28,
    /// title2 22, title3 20, headline and body 17, callout 16, subheadline 15, footnote 13, caption 12, caption2 11).
    /// Ties: 18 → headline (17, the semibold one of the two 17s); 14 → subheadline (15 and 13 are equally near, the
    /// larger wins).
    var relativeTo: Font.TextStyle {
        switch self {
        case .scoreXL, .scoreL, .scoreM, .titleScreen: .largeTitle
        case .scoreS, .titleLarge: .title
        case .titleSheet: .title2
        case .titleSection: .title3
        case .headline: .headline
        case .button: .callout
        case .cardTitle, .bodyL, .bodyLMedium, .bodyLParagraph, .bodyM, .bodyMMedium, .bodyMStrong: .subheadline
        case .label, .labelMedium, .labelStrong, .labelParagraph: .footnote
        case .caption, .captionMedium, .captionStrong: .caption
        case .small, .smallMedium, .smallStrong, .micro, .microMedium, .microStrong, .tiny: .caption2
        }
    }

    /// The 18 pt optical cut registered through `UIAppFonts` for fallback (D-L16).
    var interPostScriptName: String {
        switch weight {
        case .medium: "Inter18pt-Medium"
        case .semibold: "Inter18pt-SemiBold"
        default: "Inter18pt-Regular"
        }
    }

    /// Low level: the font alone, at the app's current Dynamic Type size. It sets no tracking and no line height, and it
    /// ignores a view-local `dynamicTypeSize`. Views use `directionText(_:)`, which does all three. Kept for the type
    /// table's tests and for a place that needs a `Font` value only.
    func font(_ typeface: DirectionTypeface) -> Font {
        if typeface == .inter, DirectionInterVariable.bundled == nil, Self.isInterAvailable {
            return .custom(interPostScriptName, size: size, relativeTo: relativeTo)
        }
        return font(typeface, scaledSize: metrics.scaledValue(for: size))
    }

    // MARK: scaling

    /// The size at `dynamicTypeSize`, scaled by UIFontMetrics for `relativeTo`.
    func scaledSize(for dynamicTypeSize: DynamicTypeSize) -> CGFloat {
        metrics.scaledValue(for: size, compatibleWith: UITraitCollection(preferredContentSizeCategory: dynamicTypeSize.directionCategory))
    }

    /// Tracking in points at a (scaled) size.
    func tracking(atSize scaledSize: CGFloat) -> CGFloat {
        scaledSize * trackingPercent / 100
    }

    /// The fixed line height at a (scaled) size, in proportion to the default one.
    func lineHeight(atSize scaledSize: CGFloat) -> CGFloat? {
        lineHeight.map { $0 * scaledSize / size }
    }

    /// A fixed-size font at an already scaled size: what `directionText(_:)` sets.
    func font(_ typeface: DirectionTypeface, scaledSize: CGFloat) -> Font {
        if typeface == .inter {
            return Font(uiFont(typeface, scaledSize: scaledSize))
        }
        return .system(size: scaledSize, weight: weight)
    }

    /// The UIKit face at a scaled size, for its natural line height.
    func uiFont(_ typeface: DirectionTypeface, scaledSize: CGFloat) -> UIFont {
        if typeface == .inter, let face = interFont(scaledSize: scaledSize, variable: DirectionInterVariable.bundled) {
            return face
        }
        let uiWeight: UIFont.Weight = switch weight {
        case .medium: .medium
        case .semibold: .semibold
        default: .regular
        }
        return .systemFont(ofSize: scaledSize, weight: uiWeight)
    }

    func interFont(scaledSize: CGFloat, variable: DirectionInterVariable?) -> UIFont? {
        guard let variable else { return UIFont(name: interPostScriptName, size: scaledSize) }
        let axisWeight: Int = switch weight {
        case .medium: 500
        case .semibold: 600
        case .bold: 700
        default: 400
        }
        return variable.font(weight: axisWeight, scaledSize: scaledSize) as UIFont
    }

    private var metrics: UIFontMetrics {
        UIFontMetrics(forTextStyle: relativeTo.directionUIKitStyle)
    }

    /// False if the Inter files are not registered; Inter then falls back to the system face at the same size.
    static let isInterAvailable = UIFont(name: "Inter18pt-Regular", size: 12) != nil
}

private struct DirectionTextModifier: ViewModifier {
    let style: DirectionTextStyle
    let frameLineHeight: CGFloat?
    @Environment(\.directionTypeface) private var typeface
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        let size = style.scaledSize(for: dynamicTypeSize)
        let styled = content
            .font(style.font(typeface, scaledSize: size))
            .tracking(style.tracking(atSize: size))
        if let line = frameLineHeight.map({ $0 * size / style.size }) ?? style.lineHeight(atSize: size) {
            if #available(iOS 26.0, *) {
                styled.lineHeight(.exact(points: line))
            } else {
                // Before iOS 26: the extra leading between lines, and half of it above the first and below the last
                // line, so every line box is `line` high, as in Figma. Padding, not a frame: the height still grows.
                let extra = max(0, line - style.uiFont(typeface, scaledSize: size).lineHeight)
                styled.lineSpacing(extra).padding(.vertical, extra / 2)
            }
        } else {
            styled
        }
    }
}

extension View {
    /// A Direction text style: its font in the environment's typeface, its tracking and its fixed line height, all
    /// scaled with Dynamic Type.
    func directionText(_ style: DirectionTextStyle, lineHeight: CGFloat? = nil) -> some View {
        modifier(DirectionTextModifier(style: style, frameLineHeight: lineHeight))
    }
}

extension Font.TextStyle {
    fileprivate var directionUIKitStyle: UIFont.TextStyle {
        switch self {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        default: .body
        }
    }
}

extension DynamicTypeSize {
    fileprivate var directionCategory: UIContentSizeCategory {
        switch self {
        case .xSmall: .extraSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .extraLarge
        case .xxLarge: .extraExtraLarge
        case .xxxLarge: .extraExtraExtraLarge
        case .accessibility1: .accessibilityMedium
        case .accessibility2: .accessibilityLarge
        case .accessibility3: .accessibilityExtraLarge
        case .accessibility4: .accessibilityExtraExtraLarge
        case .accessibility5: .accessibilityExtraExtraExtraLarge
        @unknown default: .large
        }
    }
}

#Preview("Direction type") {
    ScrollView {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(DirectionTextStyle.allCases, id: \.self) { style in
                Text(verbatim: style.figmaName).directionText(style)
            }
        }
        .padding(.horizontal, DirectionSpacing.titlePadding)
    }
    .foregroundStyle(DirectionColor.carbon)
    .background(DirectionColor.cloud)
    .directionPresented()
}

#Preview("Direction type · Inter · AX3") {
    VStack(alignment: .leading, spacing: 6) {
        Text(verbatim: "Direction/Title/Large wraps onto a second line at 34").directionText(.titleLarge)
        Text(verbatim: "Direction/Body/L paragraph keeps its 22 pt line when it wraps over several lines.")
            .directionText(.bodyLParagraph)
    }
    .padding(.horizontal, DirectionSpacing.titlePadding)
    .foregroundStyle(DirectionColor.carbon)
    .environment(\.directionTypeface, .inter)
    .dynamicTypeSize(.accessibility3)
    .directionPresented()
}
#endif
