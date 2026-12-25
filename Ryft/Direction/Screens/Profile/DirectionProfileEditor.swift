import SwiftUI

struct DirectionProfileEdit: Identifiable {
    struct Option: Identifiable {
        let id: String
        let title: Text
    }

    enum Field {
        case number(UIKeyboardType), duration(ClosedRange<Int>), choices(() -> [Option]), time
    }

    let id: String
    let title: Text
    var value: String?
    var detail: String?
    var unit: Text?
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
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var draft: String
    @State private var working = false
    @State private var discardPrompt = false
    private var hasChanges: Bool { draft != edit.draft }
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
                          header: DirectionGateHeader(isSheet: true, dismissible: !working && !hasChanges)) {
            field.disabled(working)
            DirectionGateError(message: failure).accessibilityIdentifier("direction.profile.edit.error")
            DirectionGateButton(title: Text("save", tableName: "Direction"), busy: working) { save(draft) }
                .disabled(draft.isEmpty || (!edit.allowUnchanged && draft == edit.draft && failure == nil))
                .accessibilityIdentifier("direction.profile.edit.save")
            if let reset = edit.reset {
                DirectionGateButton(title: reset, style: .secondary) { save("") }.disabled(working)
            }
            DirectionGateButton(title: Text("profile_cancel", tableName: "Direction"), style: .quiet, action: cancel)
                .disabled(working)
                .accessibilityIdentifier("direction.profile.edit.cancel")
        }
        .interactiveDismissDisabled(working || hasChanges)
        .directionEscape(cancel)
        .alert(Text("profile_unsaved", tableName: "Direction"), isPresented: $discardPrompt) {
            Button(role: .cancel) {} label: { Text("profile_keep_editing", tableName: "Direction") }
            Button(role: .destructive) { dismiss() } label: { Text("profile_discard_edits", tableName: "Direction") }
        }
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
            HStack {
                TextField(text: $draft) { edit.title }
                    .directionText(.button)
                    .keyboardType(keyboard)
                    .frame(minHeight: DirectionHeight.hitArea)
                    .accessibilityLabel { label in
                        label
                        if let unit = edit.unit { unit }
                    }
                    .accessibilityIdentifier("direction.profile.edit.input")
                if let unit = edit.unit {
                    unit.directionText(.label).foregroundStyle(DirectionColor.muted)
                        .accessibilityIdentifier("direction.profile.edit.unit")
                }
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.field))
        case let .duration(range):
            duration(range)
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

    // Retain every served minute, including learned baselines that aren't multiples of 15.
    private func duration(_ range: ClosedRange<Int>) -> some View {
        let value = min(range.upperBound, max(range.lowerBound, Int(draft) ?? range.lowerBound))
        let hours = Binding(get: { value / 60 }, set: { draft = String(min(range.upperBound, $0 * 60 + value % 60)) })
        let minutes = Binding(get: { value % 60 }, set: { draft = String(value / 60 * 60 + $0) })
        // At accessibility sizes two menus and their units don't fit side by side: the minutes wrapped and clipped (AX5).
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return layout {
            durationPart(hours, values: (range.lowerBound / 60)...(range.upperBound / 60), hours: true)
            durationPart(minutes, values: 0...min(59, range.upperBound - value / 60 * 60), hours: false)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.field))
    }

    private func durationPart(_ selection: Binding<Int>, values: ClosedRange<Int>, hours: Bool) -> some View {
        let unit = hours ? DirectionUnwiredNotice.localized("unit_h", locale: locale) : UnitDuration.minutes.symbol
        let duration = Duration.seconds(selection.wrappedValue * (hours ? 3600 : 60))
        let allowed: Set<Duration.UnitsFormatStyle.Unit> = hours ? [.hours] : [.minutes]
        let spoken = duration.formatted(.units(allowed: allowed, width: .wide).locale(locale))
        return HStack(spacing: DirectionControlMetrics.tickGap) {
            Picker(selection: selection) {
                ForEach(values, id: \.self) { value in Text(String(value)).tag(value) }
            } label: { Text(String(unit)) }
                .pickerStyle(.menu)
                .tint(DirectionColor.carbon)
                .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
                // Menu pickers supply their own numeric value. Give VoiceOver an adjustable control with the full unit.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(edit.title)
                .accessibilityValue(Text(String(spoken)))
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: selection.wrappedValue = min(values.upperBound, selection.wrappedValue + 1)
                    case .decrement: selection.wrappedValue = max(values.lowerBound, selection.wrappedValue - 1)
                    @unknown default: break
                    }
                }
                .accessibilityIdentifier(hours ? "direction.profile.edit.hours" : "direction.profile.edit.minutes")
            Text(String(unit)).directionText(.label).foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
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

    private func cancel() {
        guard !working, authorization == nil, !discardPrompt else { return }
        if hasChanges { discardPrompt = true } else { dismiss() }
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
