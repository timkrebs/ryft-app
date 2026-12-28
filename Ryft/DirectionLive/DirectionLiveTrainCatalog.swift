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
        .init(id: "fitness", title: "train_fitness_classes", width: 155, sports: [.hiit, .yoga, .pilates, .mobility]),
        .init(id: "ball", title: "train_ball_sports", width: 117, sports: [.football, .tennis, .padel]),
        .init(id: "mountain", title: "train_mountain_sports", width: 167, sports: [.climbing, .skiing, .skiTouring]),
        .init(id: "rowing", title: "train_rowing", width: 91, sports: [.rowing]),
        .init(id: "other", title: "train_other_sports", width: 118, sports: [.other]),
    ]

    enum PickerPurpose {
        case start([Sport])
        case log([Sport])
        case change

        var favorites: [Sport] {
            switch self {
            case let .start(sports), let .log(sports): sports
            case .change: []
            }
        }

        func mode(_ sport: Sport, locale: Locale) -> String? {
            switch self {
            case .change, .log: return nil
            case .start:
                let key = sport == .strength ? "train_mode_sets" : sport.hasGPS ? "train_mode_gps" : "train_mode_timer"
                return DirectionDetailFormat.text(key, locale: locale)
            }
        }
    }

    static func catalog(recents: [Sport], query: String, filter: String?, locale: Locale,
                        sports: [Sport] = Sport.allCases, purpose: PickerPurpose = .start([])) -> DirectionActivityData {
        let changingSport = if case .change = purpose { true } else { false }
        let selected = categories.first { $0.id == filter && $0.sports.contains(where: sports.contains) }
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let chips = categories.filter { $0.sports.contains(where: sports.contains) }
            .map { DirectionActivityChip(title: $0.title, width: $0.width, id: $0.id) }
        let favorites = purpose.favorites.filter(sports.contains)
        var groups: [DirectionActivityGroup] = []
        var shown = Set<Sport>()
        func append(_ title: LocalizedStringKey, _ choices: [Sport]) {
            let rows = choices.compactMap { sport -> DirectionActivity? in
                guard sports.contains(sport), matches(sport, query: term, locale: locale, changingSport: changingSport),
                      shown.insert(sport).inserted else { return nil }
                var row = activity(sport, locale: locale, changingSport: changingSport)
                row.isFavorite = favorites.contains(sport)
                row.modeTitle = purpose.mode(sport, locale: locale)
                return row
            }
            if !rows.isEmpty { groups.append(.init(title: title, rows: rows)) }
        }
        if term.isEmpty, selected == nil {
            append("train_favorites", favorites)
            append("recent", recents)
        }
        var sections = categories
        // Frame 253:3281 lists Cycling before Walking in the editor.
        if changingSport, let walk = sections.firstIndex(where: { $0.id == "walking" }),
           let bike = sections.firstIndex(where: { $0.id == "cycling" }) {
            sections.swapAt(walk, bike)
        }
        for category in sections where selected == nil || selected?.id == category.id {
            append(category.title, category.sports)
        }
        var data = DirectionActivityData(chips: chips, groups: groups, available: !sports.isEmpty, offersOther: sports.contains(.other))
        if case .log = purpose { data.logging = true }
        return data
    }

    private static func name(_ sport: Sport, locale: Locale) -> String {
        Bundle.main.localizedString(forKey: sport.nameKey, value: sport.name, table: nil, localizations: [locale.language])
    }

    static func activity(_ sport: Sport, locale: Locale, changingSport: Bool) -> DirectionActivity {
        let icon: DirectionIcon = switch sport {
        case .trailRunning, .hiking, .climbing, .skiing, .skiTouring: .mountain
        default: Self.icon(sport.symbol)
        }
        let tint: Color = switch sport {
        case .running, .trailRunning, .indoorRunning: DirectionColor.recovery
        case .walking, .hiking, .swimming: DirectionColor.sleep
        default: DirectionColor.strain
        }
        let title = changingSport ? sportTitle(sport, locale) : name(sport, locale: locale)
        return .init(title: "", icon: icon, tint: tint, id: sport.rawValue, formattedTitle: title)
    }

    private static func sportTitle(_ sport: Sport, _ locale: Locale) -> String {
        switch sport {
        case .running: DirectionDetailFormat.text("outdoor_run", locale: locale)
        case .indoorRunning: DirectionDetailFormat.text("indoor_run", locale: locale)
        case .trailRunning: DirectionDetailFormat.text("trail_run", locale: locale)
        case .cycling: DirectionDetailFormat.text("outdoor_ride", locale: locale)
        case .indoorCycling: DirectionDetailFormat.text("indoor_ride", locale: locale)
        case .walking: DirectionDetailFormat.text("outdoor_walk", locale: locale)
        case .hiking: DirectionDetailFormat.text("hike", locale: locale)
        case .strength: DirectionDetailFormat.text("strength_training", locale: locale)
        default: name(sport, locale: locale)
        }
    }

    private static func matches(_ sport: Sport, query: String, locale: Locale, changingSport: Bool) -> Bool {
        guard !query.isEmpty else { return true }
        let name = Self.name(sport, locale: locale)
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive, .anchored]
        let names = changingSport ? [name, sportTitle(sport, locale)] : [name]
        let words = names.flatMap { $0.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init) }
        let candidates = names + words + (SportPicker.synonyms[sport] ?? [])
        return candidates.contains { $0.range(of: query, options: options, locale: locale) != nil }
    }

    static func muscles(_ entries: [MuscleFreshness], day: Date) -> DirectionMuscleData {
        let known = Dictionary(entries.compactMap { entry in entry.known.map { ($0, entry) } }, uniquingKeysWith: { first, _ in first })
        let rows = known.keys.sorted { lhs, rhs in
            let a = known[lhs]?.sets7D ?? 0, b = known[rhs]?.sets7D ?? 0
            return a == b ? lhs.rawValue < rhs.rawValue : a > b
        }.compactMap { muscle -> DirectionMuscleRow? in
            guard let entry = known[muscle] else { return nil }
            let state: String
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

#if DEBUG
struct TrainingPickerPreview: View {
    @State private var favorites: [Sport] = [.running, .yoga]
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionSelectActivity(catalog: { query, filter in
            var data = DirectionLiveTrain.catalog(recents: [.cycling], query: query, filter: filter, locale: locale,
                                                  purpose: .start(favorites))
            data.setFavorite = { id, selected in
                favorites.removeAll { $0.rawValue == id }
                if selected, let sport = Sport(rawValue: id) { favorites.insert(sport, at: 0) }
            }
            return data
        }, choose: { _ in }, close: {})
            .directionPresented()
    }
}

#Preview("Training · Sportarten") {
    TrainingPickerPreview()
}
#endif
