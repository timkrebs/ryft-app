// One input behind the brief, for the Why sheet (RFT-171, design-spec §9): "Load this week 810", a compact ruler with the
// account's usual as one tick (D6), "Your usual 600", and for an estimated value why. Display values from
// `CoachBriefPresentation`; the direction ("Above your usual.") is spoken from the code, never computed here.
import SwiftUI

struct ReasonRowContent: Equatable, Sendable {
    /// "Load this week", "Recovery".
    let title: String
    /// "810", "52", "−640", or "–".
    let value: String
    /// "of 100", "kcal a day"; `nil` for load.
    let unit: String?
    /// `nil`: no ruler (no reference on the wire: kcal a day, availability).
    let ruler: BriefRulerContent?
    /// "Your usual 600", "over 3 days", the estimated line; each its own line.
    let captions: [String]
    /// "Load this week. 810. Your usual 600. Above your usual."
    let accessibilityLabel: String
}

/// Title leading and value trailing on one baseline (from AX1 the title above), the compact ruler 6 under it (keeping its
/// height at every size), the captions 8 under that. `onAsk` (Plus only) adds "Ask about this" as a 44 pt link and a VoiceOver
/// action. One element.
struct ReasonRow: View {
    private let content: ReasonRowContent
    private let onAsk: (() -> Void)?

    @Environment(\.locale) private var locale
    @Environment(\.isRyftTodaySheet) private var isRyftTodaySheet
    @Environment(\.usesRyftScope) private var designRyft

    init(_ content: ReasonRowContent, onAsk: (() -> Void)? = nil) {
        self.content = content
        self.onAsk = onAsk
    }

    var body: some View {
        let askTitle = onAsk == nil ? nil : Self.askTitle(locale)
        VStack(alignment: .leading, spacing: 0) {
            BriefValueHeader(label: content.title, value: content.value, unit: content.unit)
            if let ruler = content.ruler {
                BriefRuler(content: ruler, followingGap: content.captions.isEmpty ? nil : BriefRow.captionGap)
                    .padding(.top, isRyftTodaySheet ? Theme.Ryft.space(2) : BriefRow.graphicGap)
            }
            if !content.captions.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(content.captions.enumerated()), id: \.offset) { _, caption in
                        styledCaption(Text(verbatim: caption))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, BriefRow.captionGap)
            }
            if let onAsk, let askTitle {
                Button(action: onAsk) { Text(verbatim: askTitle) }
                    .ryftLink()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
        .modifier(OptionalAccessibilityAction(title: askTitle, action: onAsk))
    }

    /// `caption` `textSecondary`; with the Ryft light system Body Small 14 in `muted` (the brief card's description, 97:531):
    /// "Your usual 600" and the estimated line are sentences, so they keep their case.
    @ViewBuilder private func styledCaption(_ text: Text) -> some View {
        if designRyft {
            text.ryftType(isRyftTodaySheet ? .utility : .bodySmall).foregroundStyle(Theme.Ryft.muted)
        } else {
            text.font(.ryft(.caption)).foregroundStyle(Theme.textSecondary)
        }
    }

    /// Looked up only when the row asks (Plus), once per body.
    private static func askTitle(_ locale: Locale) -> String {
        String(localized: "coach.reason.ask", defaultValue: "Ask about this", bundle: .strings(for: locale), locale: locale,
               comment: "Coach, Why sheet (Plus): a link under a reason that asks the coach about it.")
    }
}

// MARK: - previews (dark only)

private struct ReasonRowPreviewBoard: View {
    @Environment(\.locale) private var locale

    var body: some View {
        let jonas = MockCoach.presentation(.jonas, locale: locale).why
        let reasons = jonas.sections.flatMap(\.reasons)
        VStack(alignment: .leading, spacing: 16) {
            // Load 810 / 600 measured, recovery 52 estimated, fuel −640 over 3 days (no ruler).
            ForEach(Array(reasons.enumerated()), id: \.offset) { _, row in
                Card { ReasonRow(row) }
            }
            if let first = reasons.first {
                Card { ReasonRow(first, onAsk: {}) }
            }
        }
    }
}

#Preview("ReasonRow") {
    ScrollView { DarkPreview { ReasonRowPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, MockCoach.locale)
}

#Preview("ReasonRow · German") {
    ScrollView { DarkPreview { ReasonRowPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, Locale(identifier: "de"))
}

#Preview("ReasonRow · AX3") {
    ScrollView { DarkPreview { ReasonRowPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, MockCoach.locale)
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("ReasonRow · Ryft light") {
    ScrollView { ReasonRowPreviewBoard().padding(Theme.Ryft.screenPadding) }
        .ryftDesignPreview()
        .environment(\.locale, MockCoach.locale)
}
