import SwiftUI

enum BodyWeight {
    private static let range = 25.0...350.0

    static var rangeMessage: String {
        String(localized: "Enter a weight from 25 to 350 kg with up to one decimal place.")
    }

    static func isValid(_ kg: Double) -> Bool {
        range.contains(kg) && abs(kg * 10 - (kg * 10).rounded()) < 0.000_001
    }

    static func number(_ kg: Double, locale: Locale) -> String {
        kg.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(1))) // rounding: not a served value
    }

    static func parse(_ text: String, locale: Locale) -> Double? {
        let decimal = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: locale.decimalSeparator ?? ".", with: ".")
        let parts = decimal.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), let whole = parts.first, !whole.isEmpty,
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              parts.count == 1 || parts[1].count == 1,
              let kg = Double(decimal), isValid(kg) else { return nil }
        return kg
    }
}

extension Sex {
    var title: LocalizedStringKey {
        switch self {
        case .female: return "Female"
        case .male: return "Male"
        case .unspecified: return "Prefer not to say"
        }
    }
}

extension WeightSource {
    var title: Text {
        switch self {
        case .healthkit: return Text("From Apple Health")
        case .manual: return Text("Entered by you")
        }
    }
}

/// The same optional controls in About you and in Today's sheet.
struct BodyDetailsFields: View {
    @Binding var sex: Sex?
    @Binding var weight: String
    let prefillWeight: () async -> Double?
    var didPrefillWeight: (String) -> Void = { _ in }
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @State private var readWeight = false
    @State private var editedWeight = false

    var body: some View {
        VStack(alignment: .leading, spacing: OnboardingSpec.actionGap) {
            GroupedCard(typeSize.isAccessibilitySize ? nil : GroupTitle(Text("Sex"))) {
                if typeSize.isAccessibilitySize {
                    SexMenuRow(selection: sex, identifier: "bodyDetails.sex", choose: { sex = sex == $0 ? nil : $0 })
                } else {
                    ValueChipGroup {
                        ForEach(Sex.allCases, id: \.self) { option in
                            let selected = option == sex
                            let title = Text(option.title)
                            Button {
                                sex = selected ? nil : option
                            } label: {
                                ValueChip(selected ? Text(Image(systemName: "checkmark")) + Text(verbatim: " ") + title : title)
                                    .frame(minHeight: Theme.Metrics.minHitTarget)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(title)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, GroupedListSpec.rowInset)
                    .padding(.vertical, GroupedListSpec.footerGap)
                }
            } footer: {
                GroupFooter(Text("To compare your cardio fitness with people of your age and sex, nothing else."))
            }
            BodyWeightField(text: Binding(get: { weight }, set: {
                editedWeight = true
                weight = $0
            }))
        }
        .task {
            guard !readWeight else { return }
            readWeight = true
            guard let prefill = await prefillWeight(), !Task.isCancelled, !editedWeight, weight.isEmpty else { return }
            weight = BodyWeight.number(prefill, locale: locale)
            didPrefillWeight(weight)
        }
    }
}

/// Menus use a checkmark for the current choice. The optional form can return to having no selection.
struct SexMenuRow: View {
    let selection: Sex?
    var isSaving = false
    let identifier: String
    let choose: (Sex) -> Void
    var remove: (() -> Void)?

    var body: some View {
        GroupedRow.menu(Text("Sex"), value: value, identifier: identifier) {
            ForEach(Sex.allCases, id: \.self) { sex in
                Button { choose(sex) } label: {
                    if selection == sex {
                        Label { Text(sex.title) } icon: { Image(systemName: "checkmark") }
                    } else {
                        Text(sex.title)
                    }
                }
                .accessibilityAddTraits(selection == sex ? .isSelected : [])
            }
            if let remove, selection != nil { Button("Remove", role: .destructive, action: remove) }
        }
    }

    private var value: Text {
        if isSaving { return Text(verbatim: BodySettingsEditor.savingWord) }
        return selection.map { Text($0.title) } ?? Text("Not set")
    }
}

struct BodyWeightField: View {
    @Binding var text: String
    @FocusState private var focused: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        let error = !text.isEmpty && BodyWeight.parse(text, locale: locale) == nil
            ? Text(verbatim: BodyWeight.rangeMessage) : nil
        GroupedCard(footer: error) {
            FormField(Text("Weight"), isFocused: focused) {
                // The field's title says "Weight" already: the placeholder says it may stay empty.
                TextField(text: $text) { Text("Optional") }
                    .keyboardType(.decimalPad)
                    .focused($focused)
                    .accessibilityValue(BodyWeight.parse(text, locale: locale).map {
                        Text("\(BodyWeight.number($0, locale: locale)) kilograms")
                    } ?? Text(verbatim: text))
                    .accessibilityIdentifier("bodyDetails.weight")
            } trailing: {
                Text("kg")
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
            }
        }
    }
}

struct BodyDetailsNotice: View {
    let message: String
    /// Status and request ID of a failed save (`BodySettingsEditor.bodyDetailsDetails`): then it reads as birth year's
    /// failure does, with its Details.
    var details: String? = nil

    var body: some View {
        if let details {
            InlineMessage(message: message, systemImage: "exclamationmark.circle", details: details, identifier: "bodyDetails")
        } else {
            GroupFooter(Text(verbatim: message))
        }
    }
}
