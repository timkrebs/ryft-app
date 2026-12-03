// A short note written by AI from the account's numbers (RFT-171, design-spec §11.1, Plus). Built and previewed; nothing shows
// it yet (the contract has no note, gap G5). A 24 pt hairline, the label, then the paragraph indented 12, its numbers as
// `NumberChip`s. No icon, no colour, no card of its own. Unavailable is no view at all: the brief card is complete without it.
import SwiftUI

struct NoteBlockContent: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case fresh
        /// Written on an earlier day: "Sun 17 Jan".
        case fromDay(String)
        /// RYFT's fixed answer, not written by AI.
        case standardAnswer
        /// Plus without the AI consent: one line and a switch.
        case consentOff
    }

    enum Segment: Equatable, Sendable {
        case text(String)
        /// A number as served; tapping it opens the Why sheet at its section.
        case number(String)
    }

    let kind: Kind
    let segments: [Segment]

    /// The paragraph as one string, for VoiceOver.
    var paragraph: String {
        segments.map {
            switch $0 {
            case .text(let s), .number(let s): s
            }
        }
        .joined()
    }
}

/// `onNumber` gets the index of the tapped number among the paragraph's numbers. `consent` is the switch's value in
/// `.consentOff` (without it the row is not drawn).
struct NoteBlock: View {
    nonisolated static let ruleWidth: CGFloat = 24, labelGap: CGFloat = 6, paragraphGap: CGFloat = 8, indent: CGFloat = 12

    private let content: NoteBlockContent
    private let onNumber: (Int) -> Void
    private let onShowSources: () -> Void
    private let consent: Binding<Bool>?

    @Environment(\.locale) private var locale

    init(_ content: NoteBlockContent, onNumber: @escaping (Int) -> Void, onShowSources: @escaping () -> Void,
         consent: Binding<Bool>? = nil) {
        self.content = content
        self.onNumber = onNumber
        self.onShowSources = onShowSources
        self.consent = consent
    }

    var body: some View {
        let words = Words(locale: locale, kind: content.kind)
        switch content.kind {
        case .consentOff:
            if let consent {
                Toggle(isOn: consent) {
                    Text(verbatim: words.consentLine)
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .toggleStyle(.ryft)
            }
        default:
            note(words)
        }
    }

    private func note(_ words: Words) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle()
                .fill(Theme.textTertiary)
                .frame(width: Self.ruleWidth, height: Theme.Metrics.hairline)
            Text(verbatim: words.label)
                .font(.ryft(.label))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Self.labelGap)
            paragraph
                .padding(.leading, Self.indent)
                .padding(.top, Self.paragraphGap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: words.spokenLabel + " " + content.paragraph))
        .accessibilityAction(named: Text(verbatim: words.showSources), onShowSources)
    }

    /// The words and the chips flowing as one paragraph; without numbers, plain text.
    @ViewBuilder private var paragraph: some View {
        if !tokens.contains(where: { if case .chip = $0 { true } else { false } }) {
            Text(verbatim: content.paragraph)
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            chipParagraph
        }
    }

    private var chipParagraph: some View {
        FlowLayout(spacing: 0, lineSpacing: 4) {
            ForEach(Array(tokens.enumerated()), id: \.offset) { _, token in
                switch token {
                case .word(let w):
                    Text(verbatim: w)
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(minHeight: chipHeightFloor)
                case .chip(let text, let index):
                    NumberChip(text) { onNumber(index) }
                }
            }
        }
    }

    /// Words keep their trailing space so the flow spaces them as text does; numbers become chips.
    private enum Token { case word(String), chip(String, Int) }

    private var tokens: [Token] {
        var result: [Token] = []
        var numberIndex = 0
        for segment in content.segments {
            switch segment {
            case .text(let text):
                var word = ""
                for character in text {
                    word.append(character)
                    if character == " " {
                        result.append(.word(word))
                        word = ""
                    }
                }
                if !word.isEmpty { result.append(.word(word)) }
            case .number(let text):
                result.append(.chip(text, numberIndex))
                numberIndex += 1
            }
        }
        return result
    }

    /// A word line is as tall as a chip, so chips and words share a baseline row.
    @ScaledMetric(relativeTo: .callout) private var chipHeightFloor: CGFloat = 24

    /// The block's words, from one bundle lookup per body; only the ones `kind` shows.
    private struct Words {
        var label = "", spokenLabel = "", showSources = "", consentLine = ""

        init(locale: Locale, kind: NoteBlockContent.Kind) {
            let bundle = Bundle.strings(for: locale)
            if case .consentOff = kind {
                consentLine = String(localized: "coach.note.consent", defaultValue: "Add a short note written by AI from your numbers",
                                     bundle: bundle, locale: locale,
                                     comment: "Coach (Plus): the switch that allows a short note written by AI from the account's numbers.")
                return
            }
            switch kind {
            case .fromDay(let day):
                label = String(localized: "coach.note.label.dated", defaultValue: "Written by AI from your numbers · \(day)", bundle: bundle,
                               locale: locale,
                               comment: "Coach note (Plus): the label over a note written on an earlier day; the day, e.g. Sun 17 Jan.")
            case .standardAnswer:
                label = String(localized: "coach.note.standard", defaultValue: "RYFT's standard answer · not written by AI", bundle: bundle,
                               locale: locale, comment: "Coach note (Plus): the label over RYFT's fixed answer, which no AI wrote.")
            default:
                label = String(localized: "coach.note.label", defaultValue: "Written by AI from your numbers", bundle: bundle, locale: locale,
                               comment: "Coach note (Plus): the label over a note an AI wrote from the account's numbers.")
            }
            switch kind {
            case .standardAnswer:
                spokenLabel = String(localized: "coach.note.standard.a11y", defaultValue: "RYFT's standard answer, not written by AI.",
                                     bundle: bundle, locale: locale, comment: "VoiceOver, coach note (Plus): said before RYFT's fixed answer.")
            default:
                spokenLabel = String(localized: "coach.note.label.a11y", defaultValue: "Written by AI from your numbers.", bundle: bundle,
                                     locale: locale, comment: "VoiceOver, coach note (Plus): said before a note an AI wrote.")
            }
            showSources = String(localized: "coach.note.chipAction", defaultValue: "Show where the numbers come from", bundle: bundle,
                                 locale: locale,
                                 comment: "VoiceOver action on a coach note (Plus): opens the sheet that shows where its numbers come from.")
        }
    }
}

// MARK: - previews (dark only; the paragraph is synthetic)

private struct NoteBlockPreviewBoard: View {
    @Environment(\.locale) private var locale
    @State private var consent = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach([MockCoach.NoteState.fresh, .fromDay, .standardAnswer, .consentOff], id: \.self) { state in
                Card {
                    NoteBlock(MockCoach.note(state, locale: locale), onNumber: { _ in }, onShowSources: {},
                              consent: state == .consentOff ? $consent : nil)
                }
            }
        }
    }
}

#Preview("NoteBlock") {
    ScrollView { DarkPreview { NoteBlockPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, MockCoach.locale)
}

#Preview("NoteBlock · German") {
    ScrollView { DarkPreview { NoteBlockPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, Locale(identifier: "de"))
}

#Preview("NoteBlock · AX3") {
    ScrollView { DarkPreview { NoteBlockPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, MockCoach.locale)
        .environment(\.dynamicTypeSize, .accessibility3)
}
