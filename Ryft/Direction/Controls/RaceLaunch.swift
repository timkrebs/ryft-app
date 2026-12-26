#if DEBUG
import SwiftUI

extension RaceDraft {
    func weekSummary(_ number: Int) -> String {
        let header = summit("race_summary", title, number, total(number))
        let items = (0 ... 6).compactMap { day -> String? in
            guard let item = session(number, day) else { return nil }
            return date(number, day) + " · " + item
        }
        return ([header] + items).joined(separator: "\n")
    }
}

struct RaceLaunch: View {
    let model: SummitModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let active = model.race.active {
                Text(verbatim: active.weekSummary(4)).font(.headline)
                SummitButton(title: summit("race_next_4")) {
                    model.race.week = 4
                    model.race.begin()
                }.accessibilityIdentifier("race.launch")
            } else {
                SummitButton(title: summit("race_build")) { model.race.begin() }
                    .accessibilityIdentifier("race.launch")
            }
        }.summitCard()
    }
}

#Preview {
    RaceLaunch(model: SummitModel()).directionPresented()
}
#endif
