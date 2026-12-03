import Foundation

extension Bundle {
    /// The app's strings in `locale`'s language, for text written outside a SwiftUI `Text` (a mapper, a VoiceOver sentence)
    /// that must follow a screen's or a preview's `\.locale`: `String(localized:defaultValue:bundle:locale:comment:)` formats
    /// with its `locale` but looks the key up in the bundle's preferred language, so a German preview would stay English.
    ///
    /// `.main` when the app already runs in that language (its first preferred localization starts with the language code,
    /// so "en-GB" counts as "en") or has no `.lproj` for it; else that language's `.lproj`. A missing key still falls back to
    /// the default value. Shared by `TrackerCheckText` and the coach brief; resolve it once per mapper or view, not per string.
    static func strings(for locale: Locale) -> Bundle {
        guard let language = locale.language.languageCode?.identifier,
              Bundle.main.preferredLocalizations.first?.hasPrefix(language) != true,
              let path = Bundle.main.path(forResource: language, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return .main }
        return bundle
    }
}
