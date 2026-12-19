import SwiftUI

struct DirectionProfileEdit: Identifiable {
    struct Option: Identifiable {
        let id: String
        let title: Text
    }

    enum Field {
        case number(UIKeyboardType), choices(() -> [Option]), time
    }

    let id: String
    let title: Text
    var value: String?
    var detail: String?
    var inputTitle: Text?
    var busy = false
    var field: Field = .number(.numberPad)
    var draft = ""
    var allowUnchanged = false
    var reset: Text?
    var save: ((String) async -> String?)?
    var authorization: (() -> ((@escaping () -> Void) -> AnyView)?)?
    var canEdit: Bool { save != nil }
}

struct DirectionProfileEditor: View {
    let edit: DirectionProfileEdit
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var draft: String
    @State private var working = false
    @State private var failure: String?
    @State private var authorization: Authorization?

    private struct Authorization: Identifiable {
        let id = UUID()
        let content: (@escaping () -> Void) -> AnyView
        let value: String
    }

    init(edit: DirectionProfileEdit) {
        self.edit = edit
        _draft = State(initialValue: edit.draft)
    }

    var body: some View {
        DirectionGatePage(title: edit.title, lead: edit.detail.map { Text(String($0)) },
                          header: DirectionGateHeader(isSheet: true, dismissible: !working)) {
            field.disabled(working)
            DirectionGateError(message: failure).accessibilityIdentifier("direction.profile.edit.error")
            DirectionGateButton(title: Text("save", tableName: "Direction"), busy: working) { save(draft) }
                .disabled(draft.isEmpty || (!edit.allowUnchanged && draft == edit.draft && failure == nil))
                .accessibilityIdentifier("direction.profile.edit.save")
            if let reset = edit.reset {
                DirectionGateButton(title: reset, style: .secondary) { save("") }.disabled(working)
            }
            DirectionGateButton(title: Text("profile_cancel", tableName: "Direction"), style: .quiet) { dismiss() }.disabled(working)
        }
        .interactiveDismissDisabled(working)
        .sheet(item: $authorization) { request in
            request.content {
                authorization = nil
                save(request.value, authorized: true)
            }
            .directionPresented()
        }
    }

    @ViewBuilder private var field: some View {
        switch edit.field {
        case let .number(keyboard):
            TextField(text: $draft) { edit.inputTitle ?? edit.title }
                .directionText(.button)
                .keyboardType(keyboard)
                .padding(.horizontal, DirectionSpacing.controlPadding)
                .frame(minHeight: DirectionHeight.hitArea)
                .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.field))
                .accessibilityIdentifier("direction.profile.edit.input")
        case let .choices(options):
            Picker(selection: $draft) {
                if draft.isEmpty { Text("profile_choose", tableName: "Direction").tag("") }
                ForEach(options()) { option in option.title.tag(option.id) }
            } label: { edit.title }
                .pickerStyle(.menu)
                .tint(DirectionColor.carbon)
                .frame(minHeight: DirectionHeight.hitArea)
                .accessibilityIdentifier("direction.profile.edit.input")
        case .time:
            DatePicker(selection: time, displayedComponents: .hourAndMinute) { edit.title }
                .environment(\.calendar, Self.calendar)
                .environment(\.timeZone, Self.calendar.timeZone)
                .frame(minHeight: DirectionHeight.hitArea)
                .accessibilityIdentifier("direction.profile.edit.input")
        }
    }

    // The draft is a wall-clock minute, independent of DST or the day the editor opened.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
        return calendar
    }()

    private var time: Binding<Date> {
        Binding(get: {
            Date(timeIntervalSinceReferenceDate: Double(Int(draft) ?? 0) * 60)
        }, set: {
            let time = Self.calendar.dateComponents([.hour, .minute], from: $0)
            draft = String((time.hour ?? 0) * 60 + (time.minute ?? 0))
        })
    }

    private func save(_ value: String, authorized: Bool = false) {
        guard let save = edit.save, !working else { return }
        if !authorized, !value.isEmpty, let content = edit.authorization?() {
            authorization = Authorization(content: content, value: value)
            return
        }
        working = true
        failure = nil
        Task {
            let result = await save(value)
            working = false
            if let result { failure = result } else { dismiss() }
        }
    }
}
