// RYFT Age's sample people (RFT-142, docs/work/rft-142/ui.md §9): the brief's numbers, exactly, for the previews of the
// two Design primitives (`ConfidenceLine`, `SignedYearsBar`). Display values only: `GET /v1/age` is not in API.md yet, so
// this is not a wire model and no name here is a contract. The app's PR 2 replaces it with fixtures decoded from API.md.
// The texts are English and verbatim; the screen's strings come with the screen.
import Foundation

extension MockData {
    struct AgeSample {
        struct Row {
            let name: String
            /// "10,400 a day".
            let value: String
            /// Signed as the formula signs it: negative is younger. `nil`: not counted.
            let years: Double?
            let quality: ConfidenceLine.Mark
            /// The row's confidence text: "measured · Apple Watch", "estimated from your morning check-in".
            let detail: String

            /// "0.6 years younger", "0.2 years older", "0.0 years", "Not counted".
            var yearsText: String {
                guard let years else { return "Not counted" }
                let size = String(format: "%.1f", abs(years))
                if SignedYearsBarSpec.isZero(years) { return "0.0 years" }
                return years < 0 ? "\(size) years younger" : "\(size) years older"
            }
        }

        let person: String
        let calendarAge: Int
        let age: Double
        let rows: [Row]

        /// The rows' years: they sum to `age − calendarAge`.
        var delta: Double { rows.compactMap(\.years).reduce(0, +) }

        /// "4 measured", "2 estimated", "2 missing": one item per quality that occurs, in that order.
        var confidenceItems: [ConfidenceLine.Item] {
            ConfidenceLine.Mark.allCases.compactMap { mark in
                let count = rows.filter { $0.quality == mark }.count
                return count == 0 ? nil : ConfidenceLine.Item(mark, "\(count) \(mark.word)")
            }
        }
    }

    /// Mara, 31, Apple Watch day and night: RYFT Age 26.4, 4.6 years younger, confidence high.
    static let ageMara = AgeSample(person: "Mara", calendarAge: 31, age: 26.4, rows: [
        .init(name: "Resting heart rate", value: "52 bpm", years: 0.0, quality: .measured, detail: "measured · Apple Watch"),
        .init(name: "Steps", value: "10,400 a day", years: -0.6, quality: .measured, detail: "measured · Apple Watch"),
        .init(name: "Sleep", value: "7.4 h a night", years: 0.0, quality: .measured, detail: "measured · Apple Watch"),
        .init(name: "Active-zone minutes", value: "380 a week", years: -2.3, quality: .measured, detail: "measured · Apple Watch"),
        .init(name: "Cardio fitness", value: "VO₂max 42 · expected 36.8", years: -1.9, quality: .measured,
              detail: "measured · Apple Watch"),
        .init(name: "Sleep regularity", value: "34 min", years: 0.2, quality: .measured, detail: "measured · Apple Watch"),
    ])

    /// Jonas, 38, Garmin by day, no watch at night: RYFT Age 39.3, 1.3 years older, confidence medium. No fitness row.
    static let ageJonas = AgeSample(person: "Jonas", calendarAge: 38, age: 39.3, rows: [
        .init(name: "Resting heart rate", value: "64 bpm", years: 0.2, quality: .measured, detail: "measured · Garmin"),
        .init(name: "Steps", value: "7,200 a day", years: 0.5, quality: .measured, detail: "measured · Garmin"),
        .init(name: "Sleep", value: "6.9 h a night", years: 0.0, quality: .estimated,
              detail: "estimated from your morning check-in"),
        .init(name: "Active-zone minutes", value: "150 a week", years: -0.5, quality: .measured, detail: "measured · Garmin"),
        .init(name: "Sleep regularity", value: "52 min", years: 1.1, quality: .estimated,
              detail: "estimated from your morning check-ins"),
    ])

    /// Jonas without any watch: RYFT Age 38.5, confidence low. Resting heart rate and zone minutes are not counted.
    static let ageJonasNoWatch = AgeSample(person: "Jonas, no watch", calendarAge: 38, age: 38.5, rows: [
        .init(name: "Resting heart rate", value: "–", years: nil, quality: .missing,
              detail: "Not counted. Wear your watch by day to add your resting heart rate."),
        .init(name: "Steps", value: "7,200 a day", years: 0.5, quality: .measured, detail: "measured · iPhone"),
        .init(name: "Sleep", value: "6.9 h a night", years: 0.0, quality: .estimated,
              detail: "estimated from your morning check-in"),
        .init(name: "Active-zone minutes", value: "–", years: nil, quality: .missing,
              detail: "Not counted. Zone minutes need heart rate by day."),
    ])
}
