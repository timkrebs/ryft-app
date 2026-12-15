import SwiftUI

struct DirectionGateOption: Identifiable {
    let id: String
    let label: Text
}

struct DirectionAboutYouGate: View {
    let header: DirectionGateHeader
    let years: [Int]
    @Binding var year: Int?
    let bodyDetails: DirectionBodyDetailsDraft?
    let units: String
    let maxHeartRate: Int?
    let sleepMinutes: Int?
    let keepsBodyDetailsOnDevice: Bool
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
                if keepsBodyDetailsOnDevice {
                    DirectionGateNote(text: Text("about_you_kept_on_device", tableName: "Direction"), style: .caption)
                        .accessibilityIdentifier("aboutYou.keptOnDevice")
                }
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
            bodyDetails?.consent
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
    let consentVersionAvailable: Bool
    let consentsToBodyDetails: Bool
    let toggleConsent: () -> Void
    let openPolicy: () -> Void

    var fields: some View {
        let notSet = Text("about_you_not_set", tableName: "Direction")
        return Group {
            DirectionGateMenu(title: "sex", value: sexOptions.first { $0.id == sex }?.label ?? notSet) {
                Picker(selection: $sex) {
                    notSet.tag(String?.none)
                    ForEach(sexOptions) { $0.label.tag(String?.some($0.id)) }
                } label: { Text("sex", tableName: "Direction") }
            }
            .accessibilityIdentifier("bodyDetails.sex")
            DirectionLabeledField("weight", value: $weight, prompt: notSet,
                                  decimal: .init(unit: Text("about_you_weight_unit", tableName: "Direction"),
                                                 spokenValue: weightSpoken, identifier: "bodyDetails.weight"))
            if let weightError { DirectionGateNote(text: Text(String(weightError)), style: .caption) }
        }
    }

    var consent: some View {
        VStack(alignment: .leading, spacing: 0) {
            DirectionSelectRow("about_you_body_consent", subtitle: "about_you_body_consent_detail", kind: .check,
                               selected: consentsToBodyDetails, action: toggleConsent)
                .accessibilityValue(Text(consentsToBodyDetails ? "consent_checked" : "consent_unchecked", tableName: "Direction"))
                .accessibilityIdentifier("aboutYou.bodyConsent")
                .disabled(!consentVersionAvailable)
            DirectionGateLink(title: Text("read_the_privacy_policy", tableName: "Direction"), action: openPolicy)
                .accessibilityIdentifier("aboutYou.policy")
        }
    }
}

struct DirectionGateReadout: View {
    let title: Text
    var value: Text?
    var detail: Text?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
                HStack {
                    title.directionText(.bodyMStrong)
                    Spacer(minLength: DirectionSpacing.cardGap)
                    if let value { value.directionText(.bodyM) }
                    DirectionIconView(.right).accessibilityHidden(true)
                }
                if let detail { DirectionGateNote(text: detail, style: .caption) }
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.vertical, DirectionOnboardingMetrics.smallGap)
            .frame(minHeight: DirectionHeight.hitArea)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
