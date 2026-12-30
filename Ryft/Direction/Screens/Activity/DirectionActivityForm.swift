import SwiftUI

struct DirectionSportSelection {
    let current: String
    let catalog: (String, String?) -> DirectionActivityData
    let noMatch: (String) -> String
    let choose: (String) -> Void
}

struct DirectionActivityForm {
    struct Issue: Identifiable, Equatable {
        let id: String
        let text: String
    }

    struct Distance {
        let value: Binding<String>
        let unit: String
        let spokenUnit: String
        let placeholder: String
        let measuredValue: String?
        let warning: Issue?
        var treadmill = false
    }

    enum Strength {
        case suggestion(String, addHere: () -> Void)
        case reminder(String)
    }

    enum SaveResult { case ignored, invalid, failed, saved }

    let editing: Bool
    let sport: DirectionActivity
    let picker: DirectionSportSelection?
    let strength: Strength?
    let logInTrain: () -> Bool
    let measured: String?
    let start: Binding<Date>
    let end: Binding<Date>
    let range: ClosedRange<Date>
    let duration: TimeInterval
    let durationMinutes: Binding<Int>?
    let durationRange: ClosedRange<Int>
    let nextDay: String?
    let timeIssues: [Issue]
    let distance: Distance?
    let effort: Binding<Int?>
    let spokenEffort: String
    let notes: Binding<String>
    let notesCount: String?
    let notesMessage: String?
    let footer: String?
    let validation: [String]
    let canSave: Bool
    let saving: Bool
    let save: () -> SaveResult
    let failure: String
    var recordedActive: Double?
    var waitForMinute: (() async throws -> Void)?

    var suggestsTrain: Bool {
        if case .suggestion = strength { return true }
        return false
    }
}
