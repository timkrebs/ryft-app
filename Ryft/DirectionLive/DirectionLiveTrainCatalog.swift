import SwiftUI

extension DirectionLiveTrain {
    static func icon(_ symbol: String) -> DirectionIcon {
        if symbol.hasPrefix("dumbbell") { return .dumbbell }
        if symbol.contains("cycle") { return .bike }
        if symbol.contains("hiking") || symbol.contains("climb") { return .mountain }
        if symbol.contains("walk") { return .walk }
        if symbol.contains("run") { return .run }
        if symbol.contains("swim") { return .drop }
        return .bolt
    }

    private struct Category {
        let id: String
        let title: LocalizedStringKey
        let width: CGFloat
        let sports: [Sport]
    }

    private static let categories: [Category] = [
        .init(id: "running", title: "running", width: 83, sports: [.running, .indoorRunning, .trailRunning]),
        .init(id: "walking", title: "walking", width: 81, sports: [.walking, .hiking]),
        .init(id: "cycling", title: "cycling", width: 78, sports: [.cycling, .indoorCycling, .mountainBiking, .gravel]),
        .init(id: "strength", title: "strength", width: 87, sports: [.strength]),
        .init(id: "swimming", title: "swimming", width: 98, sports: [.swimming]),
    ]

    static func catalog(recents: [Sport], query: String, filter: String?, locale: Locale,
                        sports: [Sport] = Sport.allCases) -> DirectionActivityData {
        let selected = categories.first { $0.id == filter }
        let all = selected?.sports.filter(sports.contains) ?? sports
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let chips = categories.filter { $0.sports.contains(where: sports.contains) }
            .map { DirectionActivityChip(title: $0.title, width: $0.width, id: $0.id) }
        let recent = recents.filter(sports.contains)
        var groups: [DirectionActivityGroup] = []
        if term.isEmpty, selected == nil, !recent.isEmpty {
            groups.append(.init(title: "recent", rows: recent.map { activity($0, locale: locale) }))
        }
        let results = all.filter { matches($0, query: term, locale: locale) }
        for category in categories {
            let sports = category.sports.filter(results.contains)
            if !sports.isEmpty { groups.append(.init(title: category.title, rows: sports.map { activity($0, locale: locale) })) }
        }
        let uncategorized = results.filter { sport in !categories.contains { $0.sports.contains(sport) } }
        if !uncategorized.isEmpty {
            let sorted = uncategorized.sorted { name($0, locale: locale).compare(name($1, locale: locale), locale: locale) == .orderedAscending }
            groups.append(.init(title: "train_more_activities", rows: sorted.map { activity($0, locale: locale) }))
        }
        return DirectionActivityData(chips: chips, groups: groups, available: !sports.isEmpty, offersOther: sports.contains(.other))
    }

    private static func name(_ sport: Sport, locale: Locale) -> String {
        Bundle.main.localizedString(forKey: sport.nameKey, value: sport.name, table: nil, localizations: [locale.language])
    }

    private static func activity(_ sport: Sport, locale: Locale) -> DirectionActivity {
        let icon: DirectionIcon = switch sport {
        case .trailRunning, .hiking, .climbing, .skiing, .skiTouring: .mountain
        default: Self.icon(sport.symbol)
        }
        let tint: Color = switch sport {
        case .running, .trailRunning, .indoorRunning: DirectionColor.recovery
        case .walking, .hiking, .swimming: DirectionColor.sleep
        default: DirectionColor.strain
        }
        return .init(title: "", icon: icon, tint: tint, id: sport.rawValue, formattedTitle: name(sport, locale: locale))
    }

    private static func matches(_ sport: Sport, query: String, locale: Locale) -> Bool {
        guard !query.isEmpty else { return true }
        let name = Self.name(sport, locale: locale)
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive, .anchored]
        let candidates = [name] + name.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
            + (SportPicker.synonyms[sport] ?? [])
        return candidates.contains { $0.range(of: query, options: options, locale: locale) != nil }
    }

    static func muscles(_ entries: [MuscleFreshness], day: Date) -> DirectionMuscleData {
        let known = Dictionary(entries.compactMap { entry in entry.known.map { ($0, entry) } }, uniquingKeysWith: { first, _ in first })
        let rows = known.keys.sorted { lhs, rhs in
            let a = known[lhs]?.sets7D ?? 0, b = known[rhs]?.sets7D ?? 0
            return a == b ? lhs.rawValue < rhs.rawValue : a > b
        }.compactMap { muscle -> DirectionMuscleRow? in
            guard let entry = known[muscle] else { return nil }
            let state: String.LocalizationValue
            let tint: Color
            let filter: Int
            switch entry.state {
            case .fresh: (state, tint, filter) = ("fresh", DirectionColor.recovery, 1)
            case .recovering: (state, tint, filter) = ("recovering", DirectionColor.sleep, 2)
            case .fatigued: (state, tint, filter) = ("loaded", DirectionColor.strain, 3)
            }
            return DirectionMuscleRow(title: LocalizedStringKey(muscle.title), state: state,
                                      format: entry.sets7D == 1 ? "train_muscle_one_set_history" : "train_muscle_set_history",
                                      sets: entry.sets7D, length: CGFloat(entry.freshness) / 100 * DirectionCoverMetrics.muscleGauge,
                                      tint: tint, freshness: entry.freshness, filter: filter, regions: regions(muscle), id: muscle.rawValue)
        }
        return DirectionMuscleData(day: day, comparisonDays: week, rows: rows, live: true)
    }

    private static func regions(_ muscle: Muscle) -> [String] {
        switch muscle {
        case .chest: ["front/Chest"]
        case .lats: ["back/Lats"]
        case .traps: ["front/Traps", "back/Traps"]
        case .biceps: ["front/Biceps"]
        case .triceps: ["front/Triceps", "back/Triceps"]
        case .forearms: ["front/Forearms", "back/Forearms"]
        case .abs: ["front/Abs"]
        case .obliques: ["front/Obliques"]
        case .glutes: ["back/Glutes"]
        case .quads: ["front/Quads"]
        case .hamstrings: ["back/Hamstrings"]
        case .adductors: ["front/Adductors"]
        case .calves: ["front/Calves", "back/Calves"]
        case .upperBack: ["back/Upper back"]
        case .frontDelts, .sideDelts: ["front/Shoulders"]
        case .rearDelts: ["back/Shoulders"]
        case .lowerBack: ["back/Lower back"]
        }
    }
}
