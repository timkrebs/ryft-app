import Foundation

struct DirectionReleaseNotes {
    struct Highlight: Equatable {
        let title: String.LocalizationValue
        let detail: String.LocalizationValue
        let icon: DirectionIcon

        func localized(in locale: Locale) -> (title: String, detail: String) {
            (String(localized: LocalizedStringResource(title, table: "Direction", locale: locale)),
             String(localized: LocalizedStringResource(detail, table: "Direction", locale: locale)))
        }
    }

    let month: Date
    let highlights: [Highlight]

    static func versionTitle(_ version: String) -> String {
        DirectionDetailFormat.text("profile_release", DirectionDetailFormat.releaseVersion(version))
    }

    /// The releases this entry announces. The title shows the installed one (`versionTitle`), so a 1.1.0 build reads
    /// "RYFT 1.1"; a version with its own news gets its own entry instead of repeating this one.
    private static let releases: Set<String> = ["1.0", "1.1"]

    /// `version` is the bundle's marketing version, which a release build takes from `VERSION`.
    static func notes(for version: String) -> Self? {
        guard releases.contains(DirectionDetailFormat.releaseVersion(version)) else { return nil }
        return Self(
            month: Date(timeIntervalSince1970: 1_797_465_600),
            highlights: [
                .init(title: "a_lighter_design", detail: "cards_type_and_colour_reworked", icon: .sun),
                .init(title: "quick_add", detail: "log_a_workout_meal_or_note_from_any_tab", icon: .plus),
                .init(title: "muscle_groups", detail: "load_and_freshness_per_muscle", icon: .dumbbell),
            ]
        )
    }
}
