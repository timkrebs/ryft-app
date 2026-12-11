import Foundation

/// A request already awaiting credentials or a retry must still belong to an enabled feature when it leaves.
enum FeatureRoute: Sendable {
    case flag(FeatureFlag), diary, pilot, coachSetup, photo

    /// DELETE pays an existing erasure. Named read exceptions belong only to reconciliation or an account export.
    static func required(method: String, path: String, origin: Self? = nil, accountExport: Bool = false,
                         reconcilingPhoto: Bool = false, body: Data? = nil) -> Self? {
        guard method != "DELETE" else { return nil }
        let route = APIClient.route(path)
        if method == "POST", route == "/v1/me/ai-consent", let body,
           let choice = try? JSONDecoder().decode(ConsentChange.self, from: body), choice.choice == .declined { return nil }
        if method == "GET" {
            if let id = APIClient.hydrationDeletionLookup, path == "/v1/hydration/tags/\(id.uuidString.lowercased())" { return nil }
            if route == "/v1/me/nutrition-export" || (accountExport && route == "/v1/me/status") { return nil }
            if reconcilingPhoto && (route.hasPrefix("/v1/nutrition/recognition/") || route.hasPrefix("/v1/nutrition/meals/")) { return nil }
        }
        return Self(path: path) ?? origin
    }

    private struct ConsentChange: Decodable { let choice: AIConsentChoice }

    init?(path: String) {
        let route = APIClient.route(path)
        switch route {
        case "/v1/coach/brief", "/v1/me/status": self = .flag(.todayRecommendation)
        case "/v1/train/import": self = .flag(.trainImport)
        case "/v1/me/plus/token", "/v1/me/plus/transactions": self = .flag(.plusEnabled)
        case "/v1/users/goal-profile", "/v1/nutrition/n2r/profile": self = .coachSetup
        case "/v1/me/ai-consent": self = .photo
        case "/v1/nutrition/glucose", "/v1/nutrition/guidance/current": self = .pilot
        case "/v1/me/nutrition-export": self = .diary
        case let path where path.hasPrefix("/v1/hydration/"): self = .flag(.hydrationEnabled)
        case let path where path.hasPrefix("/v1/coaching/"): self = .pilot
        case let path where path.hasPrefix("/v1/nutrition/recognition/"): self = .photo
        case let path where path.hasPrefix("/v1/nutrition/"): self = .diary
        default: return nil
        }
    }

    @MainActor
    func isAvailable(in flags: FeatureFlagProvider) -> Bool {
        switch self {
        case .flag(let flag): flags.newest(flag)
        case .diary: flags.nutritionAccess != .unavailable
        case .pilot: flags.nutritionAccess == .full
        case .coachSetup: flags.newest(.todayRecommendation) || flags.nutritionAccess == .full
        case .photo: flags.newest(.nutritionRecognition) && flags.nutritionAccess != .unavailable
        }
    }
}
