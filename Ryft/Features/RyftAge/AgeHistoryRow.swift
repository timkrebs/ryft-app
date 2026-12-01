import SwiftUI

struct AgeHistoryRow: View {
    let week: RyftAgeWeek
    @Environment(\.locale) private var locale

    var body: some View {
        let copy = RyftAgeCopy(locale: locale)
        let date = copy.date(week.weekEnd)
        let spokenDate = copy.date(week.weekEnd, spoken: true)
        let age = copy.decimal(week.age)
        let qualifiers = copy.qualifiers(preliminary: week.status == .preliminary, confidence: week.confidence)
        let spoken = String(localized: "Week ending \(spokenDate): RYFT Age \(age), \(copy.years(week.delta, spoken: true)).", locale: locale)
        VStack(alignment: .leading, spacing: 2) {
            AgeRowHeading(title: Text("Week ending \(date)"), value: Text(verbatim: age))
            PartsLine([copy.years(week.delta)] + qualifiers)
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textTertiary)
        }
        .ageRowPadding()
        .groupedRowHairline()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: ([spoken] + qualifiers.map { $0 + "." }).joined(separator: " ")))
        .accessibilityIdentifier("age.history.\(week.weekEnd)")
    }
}
