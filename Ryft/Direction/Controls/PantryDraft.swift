#if DEBUG
import Foundation

/// Two example weeks only. Monday is day zero. Swaps identify a slot in a particular week.
struct PantryDraft: Equatable {
    var race = 1
    var focus = 1
    var diet = 0
    var quick = false
    var snack = true
    var fish = true
    var morning = false
    var swaps: [Int: Int] = [:]

    var slots: [Int] { snack ? [0, 1, 2, 3] : [0, 1, 3] }

    private func choices(_ phase: Int, _ day: Int, _ slot: Int) -> [Int] {
        guard (0 ... 1).contains(phase), (0 ... 6).contains(day), slots.contains(slot),
              (0 ... 2).contains(race), (0 ... 2).contains(diet), (0 ... 2).contains(focus) else { return [] }
        let yogurt = diet == 2 ? 12 : 9
        let pool: [Int]
        switch slot {
        case 0: pool = [0, 1, 6, yogurt, 7]
        case 2: pool = [2, 11, yogurt, 1]
        default:
            let bowl = diet == 0 && fish ? 3 : (diet == 1 ? 13 : 4)
            pool = [bowl, 5, 8, 4, 10, 7, 14]
        }
        var unique = Set<Int>()
        let allowed = pool.filter { (!quick || Self.minutes($0) <= 15) && unique.insert($0).inserted }
        guard !allowed.isEmpty else { return [] }
        let eve = phase == 1 && day == 5
        var position = (day + (slot == 3 ? 2 : 0) + race) % allowed.count
        switch slot {
        case 0:
            if phase == 1, day == 6 { position = 0 }
            if focus == 2 { position = allowed.firstIndex(of: 6) ?? position }
        case 2:
            position = active(day) ? 0 : day % 3
        default:
            if slot == 3 && eve {
                position = allowed.firstIndex(of: 5) ?? position
            } else if active(day) && (slot == 1) == (morning || day == 6) {
                position = 0
            } else if focus == 2 {
                position = allowed.firstIndex(of: 8) ?? position
            }
        }
        if focus == 0, slot != 2, !eve {
            position = allowed.indices.min { Self.minutes(allowed[$0]) < Self.minutes(allowed[$1]) } ?? position
        }
        return Array(allowed[position...] + allowed[..<position])
    }

    /// Keep a still-compatible explicit choice ahead of the other meal's computed default.
    /// The unmodified pair is resolved before swapping so a lunch swap cannot change dinner.
    func recipe(_ phase: Int, _ day: Int, _ slot: Int) -> Int {
        let options = choices(phase, day, slot)
        guard let first = options.first else { return -1 }
        let key = phase * 100 + day * 10
        let chosen = swaps[key + slot].flatMap { options.contains($0) ? $0 : nil }
        guard slot == 1 || slot == 3 else { return chosen ?? first }
        let counterpart = slot == 1 ? 3 : 1
        let otherOptions = choices(phase, day, counterpart)
        let other = swaps[key + counterpart].flatMap { otherOptions.contains($0) ? $0 : nil }
        if let chosen, slot == 1 || chosen != other { return chosen }
        let preferred = slot == 1 ? first : options.first(where: { $0 != otherOptions.first }) ?? first
        if preferred != other { return preferred }
        return options.first(where: { $0 != other }) ?? -1
    }

    func alternatives(_ phase: Int, _ day: Int, _ slot: Int) -> [Int] {
        let current = recipe(phase, day, slot)
        let other = slot == 1 || slot == 3 ? recipe(phase, day, 4 - slot) : -1
        return choices(phase, day, slot).filter { $0 != current && $0 != other }
    }

    mutating func reconcile() {
        var kept = [Int: Int]()
        for (key, value) in swaps where key >= 0 && value >= 0 {
            let phase = key / 100
            let day = (key / 10) % 10
            let slot = key % 10
            if (0 ... 1).contains(phase), (0 ... 6).contains(day), slots.contains(slot), recipe(phase, day, slot) == value {
                kept[key] = value
            }
        }
        swaps = kept
    }

    func shopping(_ phase: Int) -> [Int: Int] {
        var counts = [Int: Int]()
        for day in 0 ... 6 {
            for slot in slots {
                for id in Self.ingredients(recipe(phase, day, slot)) {
                    counts[id, default: 0] += 1
                }
            }
        }
        return counts
    }

    private func active(_ day: Int) -> Bool { [1, 3, 6].contains(day) }

    func start(_ day: Int) -> String {
        guard active(day) else { return "" }
        return day == 6 ? "09:00" : (morning ? "07:30" : "18:00")
    }

    func time(_ day: Int, _ slot: Int) -> String {
        guard slots.contains(slot), (0 ... 6).contains(day) else { return "" }
        switch slot {
        case 0: return day == 6 ? "07:00" : (active(day) && morning ? "09:00" : "08:00")
        case 1: return "12:30"
        case 2: return "16:30"
        default: return "19:30"
        }
    }

    func link(_ phase: Int, _ day: Int, _ slot: Int) -> String {
        link(phase, day, slot, locale: .current)
    }

    func link(_ phase: Int, _ day: Int, _ slot: Int, locale: Locale) -> String {
        guard slots.contains(slot) else { return "" }
        let key: String
        switch (day, slot) {
        case (5, 3) where phase == 1: key = "eve"
        case (6, 0): key = "start"
        case (6, 1): key = "after"
        case (1, 0) where morning, (3, 0) where morning: key = "after"
        case (1, 2) where !morning, (3, 2) where !morning: key = "before"
        case (1, 3) where !morning, (3, 3) where !morning: key = "after"
        default: return ""
        }
        return DirectionDetailFormat.text("pantry_data_" + key, locale: locale)
    }

    func training(_ phase: Int, _ day: Int) -> String {
        training(phase, day, locale: .current)
    }

    func training(_ phase: Int, _ day: Int, locale: Locale) -> String {
        switch day {
        case 6 where phase == 1:
            let distance = DirectionDetailFormat.text("pantry_data_km_\(race)", locale: locale)
            return DirectionDetailFormat.text("pantry_data_race", locale: locale, distance)
        case 5 where phase == 1: return DirectionDetailFormat.text("pantry_data_night", locale: locale)
        case 1 where phase == 0: return DirectionDetailFormat.text("pantry_data_fast", locale: locale, 25 + race * 10)
        case 1, 3: return DirectionDetailFormat.text("pantry_data_easy", locale: locale, phase == 1 ? 15 : 15 + race * 10)
        case 6: return DirectionDetailFormat.text("pantry_data_long", locale: locale, 35 + race * 10)
        default: return DirectionDetailFormat.text("pantry_data_rest", locale: locale)
        }
    }

    func date(_ phase: Int, _ day: Int) -> String { date(phase, day, locale: .current) }

    func date(_ phase: Int, _ day: Int, locale: Locale) -> String {
        guard (0 ... 1).contains(phase), (0 ... 6).contains(day) else { return "" }
        let weekday = DirectionDetailFormat.text("pantry_data_day_\(day)", locale: locale)
        return DirectionDetailFormat.text("pantry_data_date_\(phase)", locale: locale, weekday, (phase == 0 ? 11 : 22) + day)
    }

    func explanation(_ phase: Int, _ day: Int) -> String {
        if day == 5 && phase == 1 {
            return summit("pantry_data_tomorrow", summit("pantry_data_km_\(race)"), Self.name(recipe(phase, day, 3)))
        }
        guard active(day) else { return summit(focus == 2 ? "pantry_data_prep" : "pantry_data_off") }
        let first: String
        if day == 6 {
            first = summit(phase == 1 ? "pantry_data_race_start" : "pantry_data_long_start", start(day))
        } else if morning {
            first = summit("pantry_data_early")
        } else {
            first = summit(snack ? "pantry_data_late_snack" : "pantry_data_late", start(day))
        }
        let next = recipe(phase, day, day == 6 ? 1 : (morning ? 0 : 3))
        return first + " " + summit("pantry_data_next", Self.name(next))
    }
}
#endif
