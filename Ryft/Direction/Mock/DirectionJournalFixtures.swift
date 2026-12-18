#if DEBUG
import SwiftUI

enum DirectionJournalFixtures {
    static let rows: [DirectionJournalRow] = [
        .init(id: UUID(), name: "Alcohol", on: true, control: .yesNo),
        .init(id: UUID(), name: "Caffeine", on: true, control: .count(2)),
        .init(id: UUID(), name: "Last caffeine", on: true, control: .time(Date(timeIntervalSince1970: 52_200))),
        .init(id: UUID(), name: "Late meal", on: false, control: .yesNo),
        .init(id: UUID(), name: "Stress", on: true, control: .yesNo),
        .init(id: UUID(), name: "Screen before bed", on: false, control: .yesNo),
    ]

    static let days = ["Sat", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri"].enumerated().map { index, label in
        DirectionJournalEffects.Day(id: label, label: label, answered: index != 2 && index != 6)
    }

    static let effects = effects(locale: Locale(identifier: "en_US"))

    private static func effects(locale: Locale) -> [DirectionJournalEffects.Effect] {
        let german = locale.language.languageCode == .german
        let names = german ? ["Alkohol", "Stress", "Spätes Essen", "Koffein", "Bildschirm vor dem Schlafen"]
            : ["Alcohol", "Stress", "Late meal", "Caffeine", "Screen before bed"]
        let counts = [(12, 31), (9, 34), (14, 29), (38, 5)]
        let deltas = [-14, -9, -6]
        return names.enumerated().map { index, name in
            let locked = index == names.count - 1
            let subtitle = locked ? DirectionWorkoutFormat.text("journal_needs_yes", locale: locale, 3)
                : DirectionWorkoutFormat.text("journal_days_with_without", locale: locale, counts[index].0, counts[index].1)
            let delta = deltas.indices.contains(index) ? deltas[index] : nil
            return .init(id: UUID(), name: name, subtitle: subtitle, delta: delta, locked: locked)
        }
    }

    static func entry(chooser: Bool = false, earlier: Bool = false, notice: String? = nil, offline: Bool = false,
                      missing: Bool = false, retry: (() -> Void)? = nil, locale: Locale = .current) -> some View {
        let label = localKey(earlier ? "journal_how_was_day" : "journal_yesterday", locale: locale)
        let friday = Date(timeIntervalSince1970: 1_796_947_200)
        let thursday = friday.addingTimeInterval(-86_400)
            .formatted(Date.FormatStyle(locale: locale, timeZone: .gmt).weekday(.wide))
        let title = earlier ? String(format: label, locale: locale, thursday) : label
        let labels = (0..<7).map { offset in
            friday.addingTimeInterval(-Double(offset) * 86_400)
                .formatted(Date.FormatStyle(locale: locale, timeZone: .gmt).weekday(.abbreviated).month(.abbreviated).day())
        }
        let dayRows = labels.enumerated().map { index, label in
            let status = localKey([0, 3].contains(index) ? "journal_not_answered" : "journal_answered", locale: locale)
            let subtitle = index == 0 ? "\(localKey("journal_day_yesterday", locale: locale)) · \(status)" : status
            return DirectionJournalDayChooser.Day(id: String(index), title: label, subtitle: subtitle, selected: index == 0)
        }
        let german = ["Alkohol", "Koffein", "Letztes Koffein", "Spätes Essen", "Stress", "Bildschirm vor dem Schlafen"]
        let habits = locale.language.languageCode?.identifier == "de" ? zip(rows, german).map {
            DirectionJournalRow(id: $0.id, name: $1, on: $0.on, control: $0.control)
        } : rows
        let entry = DirectionJournal(title: title, date: labels[earlier ? 1 : 0], rows: missing ? [] : habits,
                                     notice: notice.map { localKey($0, locale: locale) }, canSave: !offline, working: false,
                                     close: {}, showDays: {}, choose: missing ? nil : {}, save: {},
                                     change: { _, _ in }, count: { _, _ in }, time: { _, _ in }, retry: retry)
        return DirectionJournalDayChooser.presenting(entry, isOpen: chooser, close: {}) {
            DirectionJournalDayChooser(days: dayRows, close: {}, select: { _ in })
        }.directionPresented()
    }

    static func effectsPage(locale: Locale) -> some View {
        let start = Date(timeIntervalSince1970: 1_796_947_200).addingTimeInterval(-6 * 86_400)
        let labels = days.enumerated().map { index, day in
            let date = start.addingTimeInterval(Double(index) * 86_400)
            let label = date.formatted(Date.FormatStyle(locale: locale, timeZone: .gmt).weekday(.abbreviated))
            return DirectionJournalEffects.Day(id: day.id, label: label, answered: day.answered)
        }
        return DirectionJournalEffects(days: labels, effects: effects(locale: locale), window: 90, close: {}, open: {})
            .directionPresented()
    }

    private static func localKey(_ key: String, locale: Locale) -> String {
        DirectionUnwiredNotice.localized(key, locale: locale)
    }

    static var settings: DirectionJournalSettingsInput {
        .init(habits: rows.map { .init(id: $0.id, title: $0.name, on: .constant($0.on), canDelete: false) },
              kinds: [.init(id: "yes_no", title: Text("journal_yes_or_no", tableName: "Direction")),
                      .init(id: "count", title: Text("journal_count", tableName: "Direction")),
                      .init(id: "time", title: Text("journal_time", tableName: "Direction"))],
              categories: [.init(id: "lifestyle", title: Text(String("Lifestyle")))], defaultCategory: "lifestyle",
              reminderOn: .constant(true), reminderTime: .constant(Date(timeIntervalSince1970: 77_400)),
              limit: nil, notice: nil, isValid: { !$0.isEmpty }, add: { _, _, _, _ in nil }, delete: { _ in nil }, load: {})
    }
}
#endif
