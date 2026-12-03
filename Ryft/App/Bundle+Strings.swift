import Foundation

extension Bundle {
    /// The app's strings in `locale`'s language, for text written outside a SwiftUI `Text` (a mapper, a VoiceOver sentence)
    /// that must follow the environment's locale: `String(localized:defaultValue:bundle:locale:comment:)` formats with its
    /// `locale` but looks the key up in the bundle's preferred language, so a German preview would stay English. Returns the
    /// language's `.lproj` when the app has one and it isn't the app's own language already; else `.main` (a missing key
    /// still falls back to the English default value).
    static func strings(for locale: Locale) -> Bundle {
        guard let code = locale.language.languageCode?.identifier,
              code != Bundle.main.preferredLocalizations.first,
              let path = Bundle.main.path(forResource: code, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return .main }
        return bundle
    }
}
