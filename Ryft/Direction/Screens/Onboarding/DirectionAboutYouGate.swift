import SwiftUI

struct DirectionGateOption: Identifiable {
    let id: String
    let label: Text
}

enum DirectionAboutYouField: Equatable {
    case sex, weight
}

struct DirectionAboutYouGate: View {
    let header: DirectionGateHeader
    let years: [Int]
    @Binding var year: Int?
    let bodyDetails: DirectionBodyDetailsDraft?
    let units: String
    let maxHeartRate: Int?
    let sleepMinutes: Int?
    let error: DirectionGateError
    let continueTitle: Text
    let busy: Bool
    let canSave: Bool
    let save: () -> Void

    var body: some View {
        DirectionOnboardingFrame(route: .aboutYou, back: header.back, backDisabled: busy,
                                 headingID: "direction.gate.heading") {
            VStack(spacing: DirectionSpacing.cardGap) {
                fields.disabled(busy)
                DirectionAboutYouEstimate(maxHeartRate: maxHeartRate, sleepMinutes: sleepMinutes)
                error
            }
        } actions: {
            DirectionGateButton(title: continueTitle, busy: busy, action: save)
                .disabled(!canSave)
                .accessibilityIdentifier("aboutYou.continue")
        }
    }

    private var fields: some View {
        let chooseYear = Text("about_you_choose_birth_year", tableName: "Direction")
        return VStack(spacing: DirectionSpacing.cardGap) {
            DirectionGateMenu(title: "birth_year", value: year.map { Text(String($0)) } ?? chooseYear) {
                Picker(selection: $year) {
                    chooseYear.tag(Int?.none)
                    ForEach(years, id: \.self) { Text(String($0)).tag(Int?.some($0)) }
                } label: { Text("birth_year", tableName: "Direction") }
            }
            .accessibilityIdentifier("aboutYou.year")
            bodyDetails?.fields
            DirectionLabeledField("units", readout: units)
                .accessibilityIdentifier("aboutYou.units")
        }
    }
}

struct DirectionAboutYouEstimate: View {
    let maxHeartRate: Int?
    let sleepMinutes: Int?
    @Environment(\.locale) private var locale

    var body: some View {
        let metrics = DirectionOnboardingMetrics.self
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("from_this_ryft_estimates", tableName: "Direction").directionText(.smallMedium)
                    .foregroundStyle(DirectionColor.muted)
                    .frame(minHeight: metrics.estimateTitleSlot, alignment: .top)
                summary.directionText(.bodyMStrong)
            }
            .padding(.horizontal, metrics.estimateInset)
            .padding(.vertical, metrics.sampleGap)
            .frame(minHeight: metrics.estimateHeight, alignment: .topLeading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("aboutYou.estimate")
        }
        .padding(.top, DirectionSpacing.controlPadding - DirectionSpacing.cardGap)
    }

    private var summary: Text {
        guard let maxHeartRate, let sleepMinutes else {
            return Text("about_you_estimate_unavailable", tableName: "Direction")
        }
        let duration = DirectionDetailFormat.text("onboarding_estimate_duration",
                                                  DirectionDetailFormat.integer(sleepMinutes / 60, locale: locale),
                                                  DirectionDetailFormat.integer(sleepMinutes % 60, locale: locale))
        return Text(String(DirectionDetailFormat.text("max_heart_rate_and_sleep_need",
                                                       DirectionDetailFormat.integer(maxHeartRate, locale: locale), duration)))
    }
}

private struct DirectionGateMenu<Options: View>: View {
    let title: LocalizedStringKey
    let value: Text
    @ViewBuilder let options: () -> Options

    var body: some View {
        Menu(content: options) {
            DirectionLabeledField(title, readout: value)
        }
        .accessibilityLabel(Text(title, tableName: "Direction"))
        .accessibilityValue(value)
    }
}

struct DirectionBodyDetailsDraft {
    let sexOptions: [DirectionGateOption]
    @Binding var sex: String?
    @Binding var weight: String
    let weightSpoken: Text
    let weightError: String?
    let canEdit: Bool
    @Binding var openedField: DirectionAboutYouField?
    let open: (DirectionAboutYouField) -> Void

    var fields: some View {
        let notSet = Text("about_you_not_set", tableName: "Direction")
        return Group {
            let sexValue = canEdit ? sexOptions.first { $0.id == sex }?.label ?? notSet : notSet
            fieldButton("sex", value: sexValue, field: .sex)
                .accessibilityIdentifier("bodyDetails.sex")
                .popover(isPresented: showsSexPicker) {
                    VStack(spacing: DirectionSpacing.cardGap) {
                        sexChoice(notSet, id: nil)
                        ForEach(sexOptions) { option in
                            sexChoice(option.label, id: option.id)
                        }
                    }
                    .padding(DirectionSpacing.controlPadding)
                    .presentationCompactAdaptation(.popover)
                    .directionPresented()
                }
            if canEdit {
                DirectionLabeledField("weight", value: $weight, prompt: notSet,
                                      decimal: .init(unit: Text("about_you_weight_unit", tableName: "Direction"),
                                                     spokenValue: weightSpoken, identifier: "bodyDetails.weight"),
                                      requestsFocus: openedField == .weight)
                if let weightError { DirectionGateNote(text: Text(String(weightError)), style: .caption) }
            } else {
                fieldButton("weight", value: notSet, field: .weight)
                    .accessibilityIdentifier("bodyDetails.weight")
            }
        }
    }

    private var showsSexPicker: Binding<Bool> {
        Binding(get: { canEdit && openedField == .sex }, set: { if !$0, openedField == .sex { openedField = nil } })
    }

    private func fieldButton(_ title: LocalizedStringKey, value: Text, field: DirectionAboutYouField) -> some View {
        Button { open(field) } label: {
            DirectionLabeledField(title, readout: value)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title, tableName: "Direction"))
        .accessibilityValue(value)
    }

    private func sexChoice(_ title: Text, id: String?) -> some View {
        DirectionSelectRow(text: title, kind: .radio, selected: sex == id) {
            sex = id
            openedField = nil
        }
        .accessibilityIdentifier("bodyDetails.sex.option.\(id ?? "none")")
    }
}

#if DEBUG
#Preview("About you · Empty") {
    DirectionAboutYouPreview(filled: false).directionPresented()
}

#Preview("About you · Filled") {
    DirectionAboutYouPreview(filled: true).directionPresented()
}

private struct DirectionAboutYouPreview: View {
    let filled: Bool
    @State private var openedField: DirectionAboutYouField?

    var body: some View {
        let weight = Text(String(DirectionDetailFormat.text("weight_kg", "78")))
        DirectionAboutYouGate(header: .init(back: {}), years: [1994], year: .constant(filled ? 1994 : nil),
                              bodyDetails: .init(sexOptions: [.init(id: "male", label: Text("male", tableName: "Direction"))],
                                                 sex: .constant("male"), weight: .constant("78"), weightSpoken: weight, weightError: nil,
                                                 canEdit: filled, openedField: $openedField, open: { openedField = $0 }),
                              units: String(localized: "metric_from_your_iphone", table: "Direction"), maxHeartRate: filled ? 188 : nil,
                              sleepMinutes: filled ? 465 : nil, error: .init(message: nil), continueTitle: Text("continue", tableName: "Direction"),
                              busy: false, canSave: filled, save: {})
    }
}
#endif
