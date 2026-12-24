// What each About you page shows between its lead and its actions (Figma S01 to S13): the birth year wheel, the consent
// for sex and weight, the sex cards and the weight card. `DirectionAboutYouGate` puts them into the stage page.
import SwiftUI

/// The sex question: its answers and the selected one, by id. Nothing is selected until a card is tapped.
struct DirectionAboutYouSex {
    let options: [DirectionGateOption]
    @Binding var selection: String?
    /// An unanswered question and a deliberate "Not set" both have a nil selection.
    let notSetSelected: Bool
    let canClear: Bool
}

/// The weight question. `tenths` is the weight on screen in tenths of a kilogram, nil while there is none.
struct DirectionAboutYouWeight {
    @Binding var tenths: Int?
    /// The lightest and the heaviest weight the scale reaches, in tenths of a kilogram.
    let bounds: ClosedRange<Int>
    /// What VoiceOver reads as the value, with the unit spoken in full.
    let spoken: Text
    /// The units the weight is in, as the phone's settings name them.
    let units: String
    var canClear = false
}

/// The birth year as the system's wheel in a card (376:4976). Its first row is the prompt and stands for no year, so nothing
/// is chosen until the person turns the wheel. One adjustable element for VoiceOver: a swipe up or down moves by one year.
struct DirectionBirthYearWheel: View {
    let years: [Int]
    @Binding var year: Int?

    var body: some View {
        let card = RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular)
        let prompt = Text("about_you_choose_birth_year", tableName: "Direction")
        Picker(selection: $year) {
            prompt.tag(Int?.none)
            ForEach(years, id: \.self) { Text(String($0)).tag(Int?.some($0)) }
        } label: {
            Text("birth_year", tableName: "Direction")
        }
        .pickerStyle(.wheel)
        .frame(maxWidth: .infinity)
        .frame(height: DirectionAboutYouMetrics.wheelHeight)
        .background(DirectionColor.pure, in: card)
        .clipShape(card)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("birth_year", tableName: "Direction"))
        .accessibilityValue(year.map { Text(String($0)) } ?? prompt)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: year = Self.year(after: year, by: 1, in: years)
            case .decrement: year = Self.year(after: year, by: -1, in: years)
            @unknown default: break
            }
        }
        .accessibilityIdentifier("aboutYou.year")
    }

    /// One year later or earlier among the years offered. From no year, either way starts at the latest one, the row next
    /// to the prompt; at an end the year stays.
    static func year(after year: Int?, by step: Int, in years: [Int]) -> Int? {
        guard let year else { return years.max() }
        let next = year + step
        return years.contains(next) ? next : year
    }
}

/// The consent for sex and weight as a page (376:5049): what is stored and what it is used for, and the privacy policy.
/// "Allow" and "Not now" are the page's actions.
struct DirectionAboutYouConsentText: View {
    let openPolicy: () -> Void

    var body: some View {
        let metrics = DirectionAboutYouMetrics.self
        VStack(alignment: .leading, spacing: 0) {
            paragraph(Text("about_you_consent_zones", tableName: "Direction"))
            paragraph(Text("about_you_consent_estimates", tableName: "Direction")).padding(.top, metrics.consentGap)
            Button(action: openPolicy) {
                Text("read_the_privacy_policy", tableName: "Direction")
                    .directionText(.button, lineHeight: metrics.consentLinkLine)
                    .foregroundStyle(DirectionColor.carbon)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(DirectionPressStyle())
            .accessibilityIdentifier("aboutYou.consent.policy")
            // The 44 pt hit area stands around the link's line, which sits 45 pt under the paragraph.
            .padding(.top, metrics.consentLinkTop - (DirectionHeight.hitArea - metrics.consentLinkLine) / 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, DirectionSpacing.titlePadding)
    }

    private func paragraph(_ text: Text) -> some View {
        text
            .directionText(.bodyL, lineHeight: DirectionWeekMetrics.leadLine)
            .foregroundStyle(DirectionColor.muted)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The sex question's cards (376:5103): one answer, none selected until a tap. A tap selects and stays; the page's
/// Continue moves on.
struct DirectionSexChoices: View {
    let input: DirectionAboutYouSex
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The cards rise in once the page is on screen.
    let shown: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        let options = input.options
        let count = options.count + (input.canClear ? 1 : 0)
        let gap = DirectionAboutYouMetrics.sexGap
        let columns = typeSize >= .xLarge ? 1 : 2
        VStack(spacing: gap) {
            ForEach(0 ..< ((count + columns - 1) / columns), id: \.self) { row in
                HStack(spacing: gap) {
                    ForEach(0 ..< columns, id: \.self) { column in
                        let index = row * columns + column
                        if index < count {
                            choice(index, count: count)
                                .directionStaggeredAppear(index: index, count: count, active: shown)
                        } else {
                            Color.clear.frame(height: 1).accessibilityHidden(true)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }

    @ViewBuilder private func choice(_ index: Int, count: Int) -> some View {
        if index < input.options.count {
            let option = input.options[index]
            DirectionChoiceCard(title: option.label, selected: option.id == input.selection, hint: position(index, of: count)) {
                input.selection = option.id
            }
            .accessibilityIdentifier("aboutYou.sex." + option.id)
        } else if input.canClear {
            DirectionChoiceCard(title: Text("about_you_not_set", tableName: "Direction"), selected: input.notSetSelected,
                                hint: position(index, of: count)) {
                input.selection = nil
            }
            .accessibilityIdentifier("aboutYou.sex.none")
        }
    }

    /// "Option 2 of 3": the card's place among its siblings, as a radio group has it.
    private func position(_ index: Int, of count: Int) -> Text {
        Text(String(DirectionDetailFormat.text("week_choice_position", locale: locale,
                                               DirectionDetailFormat.integer(index + 1, locale: locale),
                                               DirectionDetailFormat.integer(count, locale: locale))))
    }
}

/// The weight card (376:5258): the value with its unit, the scale under a fixed needle, and a button for 0.1 kg less or
/// more. Empty, the value reads "– kg" and the scale rests where it starts. The value and the scale are one adjustable
/// element for VoiceOver; the two buttons stay buttons. The units line stands under the card.
struct DirectionWeightCard: View {
    private var motion = DirectionInteractionMotion()
    @Environment(\.locale) private var locale
    private let input: DirectionAboutYouWeight
    private let metrics = DirectionAboutYouMetrics.self

    init(_ input: DirectionAboutYouWeight) {
        self.input = input
    }

    var body: some View {
        let card = RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular)
        VStack(spacing: metrics.captionTop) {
            VStack(spacing: 0) {
                VStack(spacing: metrics.rulerTop) {
                    value
                    DirectionWeightRuler(tenths: input.$tenths, bounds: input.bounds)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("weight", tableName: "Direction"))
                .accessibilityValue(input.spoken)
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: step(1)
                    case .decrement: step(-1)
                    @unknown default: break
                    }
                }
                .accessibilityIdentifier("aboutYou.weight.value")
                HStack(spacing: 0) {
                    stepper(metrics.minusGlyph, label: Text("about_weight_less", tableName: "Direction"),
                            identifier: "aboutYou.weight.minus", by: -1)
                    if input.canClear {
                        Button { input.tenths = nil } label: {
                            Text("activity_clear", tableName: "Direction")
                                .directionText(.button)
                                .foregroundStyle(DirectionColor.carbon)
                                .frame(width: metrics.stepperGap)
                                .frame(minHeight: DirectionHeight.hitArea)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(DirectionPressStyle())
                        .disabled(input.tenths == nil)
                        .accessibilityIdentifier("aboutYou.weight.clear")
                    } else {
                        Color.clear.frame(width: metrics.stepperGap, height: 0)
                    }
                    stepper(metrics.plusGlyph, label: Text("about_weight_more", tableName: "Direction"),
                            identifier: "aboutYou.weight.plus", by: 1)
                }
                .padding(.top, metrics.stepperTop)
            }
            .padding(.top, metrics.valueTop)
            .padding(.bottom, metrics.weightBottom)
            .frame(maxWidth: .infinity)
            .background(DirectionColor.pure, in: card)
            .clipShape(card)
            units
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }

    private var value: some View {
        let reduceMotion = motion.reduceMotion
        let number = input.tenths.map { DirectionDetailFormat.decimal(Double($0) / 10, locale: locale) } ?? metrics.emptyValue
        return Text(String(DirectionDetailFormat.text("weight_kg", locale: locale, number)))
            .directionWeekNumber(.weight)
            .monospacedDigit()
            .foregroundStyle(DirectionColor.carbon)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(reduceMotion ? .identity : .numericText(value: Double(input.tenths ?? metrics.weightRest)))
            .animation(reduceMotion ? nil : DirectionMotion.Week.selection(reduceMotion: false), value: input.tenths)
            .padding(.horizontal, DirectionTodayMetrics.cardInset)
    }

    private var units: some View {
        Text(String(DirectionDetailFormat.text("about_units_line", locale: locale, input.units)))
            .directionText(.labelMedium, lineHeight: metrics.captionLine)
            .foregroundStyle(DirectionColor.muted)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, DirectionSpacing.titlePadding - DirectionSpacing.cardPadding)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("units", tableName: "Direction"))
            .accessibilityValue(Text(String(input.units)))
            .accessibilityIdentifier("aboutYou.units")
    }

    private func stepper(_ glyph: String, label: Text, identifier: String, by delta: Int) -> some View {
        Button { step(delta) } label: {
            Text(String(glyph))
                .directionText(.button)
                .foregroundStyle(DirectionColor.carbon)
                .frame(width: metrics.stepper, height: metrics.stepper)
                .background(DirectionColor.cloud, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(DirectionPressStyle())
        .buttonRepeatBehavior(.enabled)
        .disabled(!canStep(delta))
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }

    /// One tenth of a kilogram up or down. From the empty card the step starts where the scale rests, so the first tap
    /// reads 69.9 or 70.1.
    static func stepped(_ tenths: Int?, by delta: Int, in bounds: ClosedRange<Int>, rest: Int = DirectionAboutYouMetrics.weightRest) -> Int {
        DirectionWeightRuler.clamped(DirectionWeightRuler.clamped(tenths ?? rest, to: bounds) + delta, to: bounds)
    }

    private func canStep(_ delta: Int) -> Bool {
        Self.stepped(input.tenths, by: delta, in: input.bounds) != input.tenths
    }

    private func step(_ delta: Int) {
        let next = Self.stepped(input.tenths, by: delta, in: input.bounds)
        if next != input.tenths { input.tenths = next }
    }
}
