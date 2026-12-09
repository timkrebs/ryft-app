// Satoshi for headlines and UI, SF Pro Rounded as automatic fallback when the
// font files are not bundled (see scripts/fetch-fonts.sh). Text styles scale
// with Dynamic Type; `display` sizes are fixed because they live inside rings
// that have a fixed geometry.
//
// The Nocturne scale (docs/work/2026-11-16-nocturne/design.md): titles and numbers Light, text Regular, buttons
// and emphasised row titles Medium, sentence case everywhere, tabular digits on every style.
import SwiftUI
import UIKit

enum RyftTextStyle {
    /// Ring numbers (Today readiness) when they are set in type, not as a dot grid: 52 Light.
    case display
    /// Large numbers (total sleep, strain ring): 34 Light, the top of the tile-value range.
    case numberLarge
    /// Screen titles: 26 Light.
    case title
    /// Row titles and emphasis: 17 Medium.
    case headline
    /// Tile values: 26 Light, the low end of the 26-34 range.
    case metric
    /// Running text: 16 Regular.
    case body
    /// Secondary running text: 15 Regular.
    case callout
    /// Meta and notes: 12 Regular.
    case caption
    /// Section and tile labels, sentence case: 13 Regular. Use with `.ryftLabelStyle()` (colours it `textSecondary`).
    case label
    /// Chart axis ticks and scale annotations: 11 Regular.
    case axis
    /// Tab bar labels: 11 Regular.
    case tab
    /// Button labels: 16 Medium.
    case button
    /// The RYFT wordmark: 15 Light, tracked 0.32 em (see `Wordmark`).
    case wordmark

    var size: CGFloat {
        switch self {
        case .display: return 52
        case .numberLarge: return 34
        case .title, .metric: return 26
        case .headline: return 17
        case .body, .button: return 16
        case .callout, .wordmark: return 15
        case .label: return 13
        case .caption: return 12
        case .axis, .tab: return 11
        }
    }

    var weight: Font.Weight {
        switch self {
        case .display, .numberLarge, .metric, .title, .wordmark: return .light
        case .headline, .button: return .medium
        case .body, .callout, .caption, .label, .axis, .tab: return .regular
        }
    }

    fileprivate var textStyle: Font.TextStyle? {
        switch self {
        case .display, .numberLarge: return nil
        case .title: return .title
        case .headline: return .headline
        case .metric: return .title2
        case .body, .button: return .body
        case .callout: return .callout
        case .caption: return .caption
        case .label: return .footnote
        case .axis, .tab: return .caption2
        case .wordmark: return .headline
        }
    }
}

enum RyftFonts {
    static func postScriptName(for weight: Font.Weight) -> String {
        switch weight {
        case .bold, .heavy, .black, .semibold: return "Satoshi-Bold"
        case .medium: return "Satoshi-Medium"
        case .light, .thin, .ultraLight: return "Satoshi-Light"
        default: return "Satoshi-Regular"
        }
    }

    private static var availability: [String: Bool] = [:]

    /// True once the Satoshi files are registered via Info.plist `UIAppFonts`.
    static func isAvailable(_ name: String) -> Bool {
        if let known = availability[name] { return known }
        let ok = UIFont(name: name, size: 12) != nil
        availability[name] = ok
        return ok
    }

    /// Below this size a number is set Regular, not Light: a Light stroke under 20 pt is too thin to read on a dark
    /// screen (design.md, PR 1).
    static let lightFloor: CGFloat = 20

    /// The weight of a number set at `size` when the caller names none.
    static func numberWeight(forSize size: CGFloat) -> Font.Weight {
        size >= lightFloor ? .light : .regular
    }
}

extension Font {
    static func ryft(_ style: RyftTextStyle) -> Font {
        let name = RyftFonts.postScriptName(for: style.weight)
        if RyftFonts.isAvailable(name) {
            if let textStyle = style.textStyle {
                return .custom(name, size: style.size, relativeTo: textStyle).monospacedDigit()
            }
            return .custom(name, fixedSize: style.size).monospacedDigit()
        }
        if let textStyle = style.textStyle {
            return .system(textStyle, design: .rounded).weight(style.weight).monospacedDigit()
        }
        return .system(size: style.size, weight: style.weight, design: .rounded).monospacedDigit()
    }

    /// Fixed-size variant for numbers inside rings of arbitrary size, with tabular digits. Without a `weight` it is
    /// Light from 20 pt up and Regular below (`RyftFonts.lightFloor`).
    static func ryftNumber(size: CGFloat, weight: Font.Weight? = nil) -> Font {
        let weight = weight ?? RyftFonts.numberWeight(forSize: size)
        let name = RyftFonts.postScriptName(for: weight)
        if RyftFonts.isAvailable(name) { return .custom(name, fixedSize: size).monospacedDigit() }
        return .system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}

extension View {
    /// A section or tile label: 13 pt Regular, sentence case, no tracking, `textSecondary`.
    func ryftLabelStyle(_ color: Color = Theme.textSecondary) -> some View {
        font(.ryft(.label))
            .foregroundStyle(color)
    }
}

// MARK: - Ryft light system (ADR 0031)

/// Units (ms, bpm, kcal, min, h, %, g) never take utilityCaps or micro.
/// Set a label with a unit as two runs, with the unit in utility as typed.
enum RyftType: CaseIterable, Sendable {
    /// Ryft/Hero 48
    case hero
    /// Ryft/Hero 40
    case heroSmall
    /// Ryft/Heading 28
    case heading
    /// Ryft/Heading 24
    case headingSmall
    /// Ryft/Card Title 18
    case cardTitle
    /// Ryft/Wordmark 18
    case wordmark
    /// Ryft/Body 15
    case body
    /// Ryft/Body Small 14
    case bodySmall
    /// Ryft/Button 14
    case button
    /// Ryft/Utility 11
    case utility
    /// Ryft/Utility Caps 11
    case utilityCaps
    /// Ryft/Micro 10
    case micro

    enum Family: Sendable { case inter, plexMono }

    var family: Family {
        switch self {
        case .utility, .utilityCaps, .micro: .plexMono
        default: .inter
        }
    }

    var weight: Font.Weight {
        switch self {
        case .hero, .heroSmall, .cardTitle, .button, .micro: .medium
        case .heading, .headingSmall, .wordmark: .semibold
        case .body, .bodySmall, .utility, .utilityCaps: .regular
        }
    }

    var size: CGFloat {
        switch self {
        case .hero: 48
        case .heroSmall: 40
        case .heading: 28
        case .headingSmall: 24
        case .cardTitle, .wordmark: 18
        case .body: 15
        case .bodySmall, .button: 14
        case .utility, .utilityCaps: 11
        case .micro: 10
        }
    }

    var lineHeightMultiple: CGFloat {
        switch self {
        case .hero, .heroSmall: 0.98
        case .heading, .headingSmall, .micro: 1.10
        case .cardTitle, .utility, .utilityCaps: 1.20
        case .wordmark, .button: 1
        case .body, .bodySmall: 1.45
        }
    }

    var trackingPercent: CGFloat {
        switch self {
        case .hero, .heroSmall: -0.03
        case .heading, .headingSmall: -0.02
        case .cardTitle: -0.01
        case .wordmark: -0.08
        case .body, .bodySmall, .button, .utility: 0
        case .utilityCaps, .micro: 0.04
        }
    }

    var isUppercased: Bool { self == .utilityCaps || self == .micro }

    fileprivate var textStyles: (swiftUI: Font.TextStyle, uiKit: UIFont.TextStyle)? {
        switch self {
        case .hero, .heroSmall: (.largeTitle, .largeTitle)
        case .heading: (.title, .title1)
        case .headingSmall: (.title2, .title2)
        case .cardTitle: (.headline, .headline)
        case .wordmark: nil
        case .body, .button: (.body, .body)
        case .bodySmall: (.subheadline, .subheadline)
        case .utility, .utilityCaps, .micro: (.caption2, .caption2)
        }
    }

    var relativeTo: Font.TextStyle? { textStyles?.swiftUI }

    var postScriptName: String {
        if family == .plexMono { return weight == .medium ? "IBMPlexMono-Medm" : "IBMPlexMono" }
        let cut = size < 24 ? "Inter18pt" : "Inter28pt"
        let face = weight == .regular ? "Regular" : weight == .medium ? "Medium" : "SemiBold"
        return "\(cut)-\(face)"
    }

    var lineHeight: CGFloat { size * lineHeightMultiple }
    func tracking(atSize size: CGFloat) -> CGFloat { size * trackingPercent }

    static func scaledSize(_ type: RyftType, for dynamicTypeSize: DynamicTypeSize) -> CGFloat {
        guard let style = type.textStyles else { return type.size }
        let category: UIContentSizeCategory = switch dynamicTypeSize {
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
        let traits = UITraitCollection(preferredContentSizeCategory: category)
        return UIFontMetrics(forTextStyle: style.uiKit).scaledValue(for: type.size, compatibleWith: traits)
    }

    fileprivate func systemFont(at size: CGFloat) -> UIFont {
        let uiWeight: UIFont.Weight = weight == .regular ? .regular : weight == .medium ? .medium : .semibold
        return family == .inter ? .systemFont(ofSize: size, weight: uiWeight) : .monospacedSystemFont(ofSize: size, weight: uiWeight)
    }
}

extension Font {
    static func ryftType(_ type: RyftType) -> Font {
        ryftType(type, fallbackSize: nil)
    }

    fileprivate static func ryftType(_ type: RyftType, fallbackSize: CGFloat?) -> Font {
        let font: Font
        if RyftFonts.isAvailable(type.postScriptName) {
            if let style = type.relativeTo {
                font = .custom(type.postScriptName, size: type.size, relativeTo: style)
            } else {
                font = .custom(type.postScriptName, fixedSize: type.size)
            }
        } else {
            let size = fallbackSize ?? type.textStyles.map { UIFontMetrics(forTextStyle: $0.uiKit).scaledValue(for: type.size) } ?? type.size
            font = .system(size: size, weight: type.weight, design: type.family == .inter ? .default : .monospaced)
        }
        return type.family == .inter ? font.monospacedDigit() : font
    }
}

private struct RyftTypeModifier: ViewModifier {
    let type: RyftType
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(type: RyftType) {
        self.type = type
    }

    func body(content: Content) -> some View {
        let size = RyftType.scaledSize(type, for: dynamicTypeSize)
        // Honour a view-local Dynamic Type setting even when a bundled face is unavailable.
        let styled = content.font(.ryftType(type, fallbackSize: size))
            .tracking(type.tracking(atSize: size))
            .textCase(type.isUppercased ? .uppercase : nil)
        if #available(iOS 26.0, *) {
            styled.lineHeight(.exact(points: size * type.lineHeightMultiple))
        } else {
            let face = UIFont(name: type.postScriptName, size: size) ?? type.systemFont(at: size)
            styled.lineSpacing(max(0, size * type.lineHeightMultiple - face.lineHeight))
        }
    }
}

extension View {
    func ryftType(_ type: RyftType) -> some View {
        modifier(RyftTypeModifier(type: type))
    }
}
