import Foundation

/// Declaration order breaks ties. Action rows deliberately have no executable operation in the index.
enum ProfileSearchID: String, CaseIterable, Hashable, Identifiable {
    case account, body, goal, buddy, alerts, devices, privacy, units, training, sleep, journal, health
    case help, scores, plus, about, icon, advanced, progress, legal, logout, delete, export

    var id: Self { self }

    var route: DirectionProfileRoute? {
        switch self {
        case .account: .account
        case .body: .body
        case .goal: .goal
        case .alerts: .notifications
        case .devices: .devices
        case .privacy: .privacy
        case .units: .units
        case .training: .training
        case .sleep: .bedtime
        case .journal: .journal
        case .health: .appleHealth
        case .help: .help
        case .scores: .scores
        case .about: .whatsNew
        case .icon: .appIcon
        case .advanced: .advanced
        case .legal: .legal
        case .buddy, .plus, .progress, .logout, .delete, .export: nil
        }
    }

    init?(route: DirectionProfileRoute) {
        guard let id = Self.allCases.first(where: { $0.route == route }) else { return nil }
        self = id
    }
}

/// Only localized, non-personal titles and catalog words enter this short-lived snapshot.
/// Status strings, account models and actions belong to the presentation, never to the index.
struct ProfileSearchIndex {
    private struct Entry {
        let id: ProfileSearchID
        let title: String
        let words: String
    }

    private let entries: [Entry]
    private let locale: Locale

    init(available: [ProfileSearchID], title: (ProfileSearchID) -> String, locale: Locale,
         demo: Bool = false, icons: [DirectionAppIconChoice] = DirectionAppIconChoice.allCases) {
        self.locale = locale
        let allowed = Set(available)
        func localized(_ key: String) -> String { DirectionDetailFormat.text(key, locale: locale) }
        entries = ProfileSearchID.allCases.compactMap { id in
            guard allowed.contains(id) else { return nil }
            let name = Self.normalize(title(id), locale: locale)
            guard !name.isEmpty else { return nil }
            var terms = [name, localized("profile_search_alias_" + id.rawValue)]
            switch id {
            case .buddy:
                #if DEBUG
                terms += CompanionKind.allCases.map(\.name)
                #endif
                if demo { terms.append(localized("profile_search_buddy_demo")) }
            case .body, .units:
                if demo { terms.append(localized("profile_search_size_demo")) }
            case .alerts:
                if allowed.contains(.sleep) { terms.append(localized("profile_search_alerts_sleep")) }
            case .devices, .training:
                if allowed.contains(.health) { terms.append(localized("apple_health")) }
                if id == .training && demo { terms.append(localized("profile_search_training_demo")) }
            case .privacy:
                if allowed.contains(.export) { terms.append(localized("profile_search_export_alias")) }
            case .icon:
                terms += icons.map { localized($0.titleKey) }
            case .plus:
                if demo { terms.append(localized("profile_search_plus_demo")) }
            default: break
            }
            return Entry(id: id, title: name, words: Self.normalize(terms.joined(separator: " "), locale: locale))
        }
    }

    static func normalize(_ input: String, locale: Locale) -> String {
        input.lowercased(with: locale)
            .replacingOccurrences(of: "ß", with: "ss")
            .folding(options: .diacriticInsensitive, locale: locale)
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// nil means show the underlying list. An empty array represents a real search without hits.
    func results(for query: String) -> [ProfileSearchID]? {
        let normalized = Self.normalize(query, locale: locale)
        guard !normalized.isEmpty else { return nil }
        let tokens = normalized.split(separator: " ").map(String.init)
        var prefix: [ProfileSearchID] = []
        var rest: [ProfileSearchID] = []
        for entry in entries where tokens.allSatisfy({ entry.words.contains($0) }) {
            if entry.title.hasPrefix(normalized) { prefix.append(entry.id) } else { rest.append(entry.id) }
        }
        return prefix + rest
    }
}
