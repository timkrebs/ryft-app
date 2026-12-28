import SwiftUI

enum DirectionComingSoonArea: String {
    case fuel, nutrition, plus, ryftAge, garmin
    /// Logging an activity after the fact (Quick Add's Add activity) while the live app can't log one.
    case activities
    case workoutStart
}

extension EnvironmentValues {
    @Entry var directionComingSoon: Set<DirectionComingSoonArea> = []
}

struct DirectionComingSoonTag: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    private let style = DirectionTextStyle.tiny

    init() {}

    var body: some View {
        Text(String(Self.title(locale: locale)))
            .font(style.font(scaledSize: style.scaledSize(for: typeSize)).monospaced())
            .foregroundStyle(DirectionColor.muted)
            .fixedSize(horizontal: false, vertical: true)
    }

    static func title(locale: Locale) -> String {
        Bundle.main.localizedString(forKey: "coming_soon", value: nil, table: "Direction", localizations: [locale.language])
    }

    static func accessibilityLabel(for label: String, locale: Locale) -> String {
        label + ", " + title(locale: locale)
    }
}

#if DEBUG
#Preview {
    DirectionComingSoonTag().padding(DirectionSpacing.cardPadding).directionPresented()
}
#endif
