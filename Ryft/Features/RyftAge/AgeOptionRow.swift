import SwiftUI

struct AgeOptionRow: View {
    let option: RyftAgeOption
    @Environment(\.locale) private var locale

    var body: some View {
        let copy = RyftAgeCopy(locale: locale)
        if let target = copy.target(option), let current = copy.value(option.current, for: option.input) {
            let age = copy.decimal(option.age)
            let gained = copy.decimal(option.yearsGained)
            let younger = String(localized: "\(gained) years younger", locale: locale)
            let now = String(localized: "Now \(current)", locale: locale)
            let spokenTarget = copy.target(option, spoken: true) ?? target
            let spokenCurrent = copy.value(option.current, for: option.input, spoken: true) ?? current

            VStack(alignment: .leading, spacing: 2) {
                AgeRowHeading(title: Text(verbatim: target), value: Text(verbatim: age), valueStyle: .headline)
                PartsLine([now, younger], joined: String(localized: "Now \(current) · \(gained) years younger", locale: locale))
                    .font(.ryft(.label))
                    .foregroundStyle(Theme.textSecondary)
            }
            .ageRowPadding()
            .groupedRowHairline()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(spokenTarget) instead of \(spokenCurrent) would give a RYFT Age of \(age), \(gained) years younger."))
            .accessibilityIdentifier("age.option.\(option.input.rawValue)")
        }
    }
}
