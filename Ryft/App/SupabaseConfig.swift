// Build-time configuration: the RYFT platform URL and the Supabase project,
// from Info.plist (RyftAPIURL, RyftSupabaseURL, RyftSupabasePublishableKey).
// Those are filled from Config/Production.xcconfig (Debug: Config/Debug.xcconfig,
// which includes it), so nothing project-specific is hard-coded in Swift.
// All values are publishable; the key is fine in the binary.
import Foundation

struct SupabaseConfig: Equatable {
    let url: URL
    let publishableKey: String

    /// `nil` when a value is missing; `problem` says which. The app then shows
    /// that on Welcome instead of crashing (demo data still works).
    static let current = SupabaseConfig(info: Bundle.main.infoDictionary ?? [:])

    init?(info: [String: Any]) {
        guard let urlString = Bundle.configValue("RyftSupabaseURL", in: info),
              let url = URL(string: urlString), url.host != nil,
              let key = Bundle.configValue("RyftSupabasePublishableKey", in: info) else { return nil }
        self.url = url
        self.publishableKey = key
    }

    /// GoTrue lives under `/auth/v1` of the project URL.
    var authURL: URL { url.appendingPathComponent("auth/v1") }

    /// Where Supabase sends confirmation and password-reset links. Must be in
    /// the project's redirect URLs (Authentication → URL Configuration).
    static let redirectURL = URL(string: "ryft://auth/callback")!
    /// Used only by the active system browser session. Keep email recovery on its existing path.
    static let oauthRedirectURL = URL(string: "ryft://auth/oauth/callback")!
    static let entry = AuthEntry(Bundle.configValue("RyftAuthEntry"))

    /// The universal-link form (Associated Domains `applinks:ryftlab.de`). Accepted
    /// already; becomes `redirectURL` once ryftlab.de serves the
    /// apple-app-site-association file and Supabase allows it (docs/APP_STORE.md).
    static let universalRedirectURL = URL(string: "https://ryftlab.de/auth/callback")!

    /// A confirmation or reset link, in either form.
    static func isAuthCallback(_ url: URL) -> Bool {
        if url.scheme == redirectURL.scheme, url.host == redirectURL.host, url.path == redirectURL.path { return true }
        return url.scheme == "https" && url.host == universalRedirectURL.host
            && url.path == universalRedirectURL.path
    }

    /// "This build is missing …", or `nil` when everything is set (see PlatformConfig).
    static var problem: String? {
        let missing = PlatformConfig.missing
        guard !missing.isEmpty else { return nil }
        return String(localized: "This build is missing \(missing.formatted(.list(type: .and))). Fill them in Config/Production.xcconfig and rebuild.")
    }
}

/// The ways in Welcome shows, in order.
enum WelcomeOption: Equatable { case apple, google, createAccount, logIn }

enum AuthEntry: String {
    case legacy, transition, social

    init(_ configured: String?) {
        self = configured.flatMap(Self.init(rawValue:)) ?? .legacy
    }

    var googleEnabled: Bool { self != .legacy }
    var emailEnabled: Bool { self != .social }

    var welcomeOptions: [WelcomeOption] {
        var options: [WelcomeOption] = [.apple]
        if googleEnabled { options.append(.google) }
        if emailEnabled { options.append(contentsOf: [.createAccount, .logIn]) }
        return options
    }
}

enum GoogleOAuth {
    static func isReturnPath(_ url: URL) -> Bool {
        url.scheme == SupabaseConfig.oauthRedirectURL.scheme && url.host == SupabaseConfig.oauthRedirectURL.host
            && url.path == SupabaseConfig.oauthRedirectURL.path
    }

    static func accepts(_ url: URL) -> Bool {
        guard isReturnPath(url), let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.percentEncodedPath == SupabaseConfig.oauthRedirectURL.path,
              components.user == nil, components.password == nil, components.port == nil, components.fragment == nil,
              let items = components.queryItems else { return false }
        let codes = items.filter { $0.name == "code" }
        return codes.count == 1 && codes[0].value?.isEmpty == false
            && !items.contains { ["access_token", "refresh_token", "error", "error_code", "error_description"].contains($0.name) }
    }

    /// Supabase's redirect when identity linking finds the Google identity already on another account: exactly one
    /// `error_code=identity_already_exists` on the return path, and nothing in the query or the fragment (where Supabase
    /// repeats the error) but error fields: never a code or a token.
    static func isIdentityConflict(_ url: URL) -> Bool {
        guard isReturnPath(url), let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.percentEncodedPath == SupabaseConfig.oauthRedirectURL.path,
              components.user == nil, components.password == nil, components.port == nil,
              let items = components.queryItems else { return false }
        var fragmentItems: [URLQueryItem] = []
        if let fragment = components.percentEncodedFragment, !fragment.isEmpty {
            guard let parsed = URLComponents(string: "ryft:?" + fragment)?.queryItems else { return false }
            fragmentItems = parsed
        }
        let errorFields: Set = ["error", "error_code", "error_description"]
        let codes = items.filter { $0.name == "error_code" }
        return codes.count == 1 && codes[0].value == "identity_already_exists"
            && (items + fragmentItems).allSatisfy { errorFields.contains($0.name) }
    }

    static func acceptsAuthorization(_ url: URL, authURL: URL) -> Bool {
        guard url.scheme == "https", url.user == nil, url.password == nil, url.fragment == nil else { return false }
        if url.host == authURL.host, url.port == authURL.port {
            return url.path == authURL.appendingPathComponent("authorize").path
        }
        return url.host == "accounts.google.com" && (url.port == nil || url.port == 443)
    }
}

extension Bundle {
    /// An Info.plist value filled from a build setting. Empty, unexpanded
    /// (`$(…)`) and placeholder (`<…>`, `YOUR-…`) values count as missing.
    static func configValue(_ key: String, in info: [String: Any]? = Bundle.main.infoDictionary) -> String? {
        guard let raw = info?[key] as? String else { return nil }
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, !value.hasPrefix("$("), !value.contains("<"), !value.contains("YOUR-") else { return nil }
        return value
    }
}
