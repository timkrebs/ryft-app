import SwiftUI

/// A blocking page. Only the names of missing settings reach the message.
struct DirectionMisconfiguredBuild: View {
    let missing: [String]
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    private let metrics = DirectionLaunchMetrics.self

    var body: some View {
        GeometryReader { proxy in
            let inset = typeSize.isAccessibilitySize ? DirectionSpacing.controlPadding : metrics.messageInset
            let width = proxy.size.width - 2 * inset
            let safeArea = proxy.safeAreaInsets
            let lift = typeSize.isAccessibilitySize ? 0 : metrics.messageLift
            ScrollView {
                VStack(spacing: metrics.titleGap) {
                    DirectionLaunchTile().accessibilityHidden(true)
                    VStack(spacing: metrics.detailGap) {
                        heading(width: width)
                        if let message = Self.message(missing: missing, locale: locale) {
                            fittedText(message, style: .bodyLParagraph, width: width)
                                .directionText(.bodyLParagraph)
                                .foregroundStyle(DirectionColor.muted)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, inset)
                .padding(.bottom, max(0, 2 * lift + safeArea.top - safeArea.bottom))
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background { DirectionPageBackground() }
    }

    static func message(missing: [String], locale: Locale) -> String? {
        guard !missing.isEmpty else { return nil }
        let https = DirectionDetailFormat.text("misconfigured_https_only", locale: locale)
        let list = missing.map { $0.replacingOccurrences(of: "(HTTPS only in Release)", with: https) }
            .formatted(.list(type: .and).locale(locale))
        let key: String.LocalizationValue = missing.count == 1 ? "misconfigured_message" : "misconfigured_message_plural"
        return DirectionDetailFormat.text(key, locale: locale, list)
    }

    private func heading(width: CGFloat) -> some View {
        let title = DirectionDetailFormat.text("misconfigured_title", locale: locale)
        // The system face can fit the English title on one line. Keep the frame's last word on its own.
        var lines = title
        if locale.language.languageCode == .english, let space = lines.lastIndex(of: " ") {
            lines.replaceSubrange(space...space, with: "\n")
        }
        return fittedText(lines, style: .titleLarge, width: width)
            .directionText(.titleLarge)
            .foregroundStyle(DirectionColor.carbon)
            .accessibilityLabel(Text(String(title)))
            .accessibilityAddTraits(.isHeader)
    }

    /// Keep a long setting name intact even on a narrow phone. Only a word wider than the entire line
    /// needs a smaller font. All other words and the line height keep their Dynamic Type size.
    private func fittedText(_ copy: String, style: DirectionTextStyle, width: CGFloat) -> Text {
        let size = style.scaledSize(for: typeSize)
        let font = style.uiFont(scaledSize: size)
        var text = AttributedString(copy)
        for word in copy.split(whereSeparator: \.isWhitespace) {
            let natural = (String(word) as NSString).size(withAttributes: [.font: font]).width
            if width > 0, natural > width, let range = text.range(of: String(word)) {
                text[range].font = style.font(scaledSize: floor(size * width / natural))
            }
        }
        return .init(text)
    }
}

#if DEBUG
#Preview("Misconfigured build") {
    DirectionMisconfiguredBuild(missing: ["RYFT_API_URL"]).directionPresented()
}

#Preview("Misconfigured build · AX5") {
    DirectionMisconfiguredBuild(missing: ["RYFT_API_URL", "RYFT_SUPABASE_PUBLISHABLE_KEY"])
        .environment(\.locale, Locale(identifier: "de"))
        .dynamicTypeSize(.accessibility5)
        .directionPresented()
}
#endif
