#if DEBUG
import SwiftUI

extension DirectionActivityForm {
    private static let run = DirectionActivity(title: "outdoor_run", icon: .run, tint: DirectionColor.recovery,
                                               id: "running", formattedTitle: "Outdoor run")

    static let samplePicker = DirectionSportSelection(current: "running", catalog: { query, _ in
        let rows = [DirectionActivity(title: "strength_training", icon: .dumbbell, tint: DirectionColor.strain,
                                      id: "strength", formattedTitle: "Strength training"), run]
            .filter { query.isEmpty || $0.formattedTitle?.localizedCaseInsensitiveContains(query) == true }
        return .init(chips: DirectionActivityFixture().chips, groups: rows.isEmpty ? [] : [.init(title: "recent", rows: rows)])
    }, noMatch: { "No sport matches “\($0)”" }, choose: { _ in })

    static var sample: Self {
        let start = Date(timeIntervalSince1970: 1_797_061_200)
        let end = start.addingTimeInterval(32 * 60)
        return .init(editing: false, sport: run, picker: samplePicker, strength: nil, logInTrain: { false }, measured: nil,
                     start: .constant(start), end: .constant(end), range: start...end, duration: end.timeIntervalSince(start),
                     durationMinutes: .constant(32), durationRange: 1...1440,
                     nextDay: nil, timeIssues: [],
                     distance: .init(value: .constant("5.0"), unit: "km", spokenUnit: "kilometers", placeholder: "Optional", measuredValue: nil, warning: nil),
                     effort: .constant(7), spokenEffort: "7 of 10, Hard", notes: .constant(""), notesCount: nil, notesMessage: nil,
                     footer: nil, validation: [], canSave: true, saving: false, save: { .saved }, failure: "")
    }
}
#endif
