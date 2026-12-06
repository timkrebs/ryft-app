// A change the coach suggests (RFT-171, design-spec §11.3, Plus): "Suggested change", a before → after pair, one reason, and
// two equal outline pills so neither is the nudge. Built and previewed; nothing shows it yet (no proposal in the contract, G5).
// Declined is no view: the caller removes the card (250 ms opacity, a cut under Reduce Motion).
import SwiftUI

struct ProposalCardContent: Equatable, Sendable {
    enum State: Equatable, Sendable { case open, accepted }

    /// "Go to bed earlier".
    let title: String
    /// "22:30" and "22:00", as served.
    let before: String
    let after: String
    /// One line: why.
    let reason: String
    let state: State
}

struct ProposalCard: View {
    private let content: ProposalCardContent
    private let onDecline: () -> Void
    private let onAccept: () -> Void
    private let onUndo: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .title2) private var valueSize: CGFloat = NeutralTile.valueSize

    init(_ content: ProposalCardContent, onDecline: @escaping () -> Void, onAccept: @escaping () -> Void,
         onUndo: @escaping () -> Void) {
        self.content = content
        self.onDecline = onDecline
        self.onAccept = onAccept
        self.onUndo = onUndo
    }

    var body: some View {
        let words = Words(locale: locale, content: content)
        Card {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                summary(words)
                switch content.state {
                case .open: openActions(words)
                case .accepted: acceptedLine(words)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func summary(_ words: Words) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: words.label).ryftLabelStyle()
            Text(verbatim: content.title)
                .font(.ryft(.headline))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .lastTextBaseline, spacing: 16) {
                pair(words.now, content.before)
                Text(verbatim: "→")
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textSecondary)
                pair(words.next, content.after)
            }
            Text(verbatim: content.reason)
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: words.spokenSummary))
    }

    private func pair(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: label)
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textSecondary)
            Text(verbatim: value)
                .font(.ryftNumber(size: valueSize, weight: .light))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    @ViewBuilder private func openActions(_ words: Words) -> some View {
        let pills = Group {
            PillButton(Text(verbatim: words.notNow), style: .secondary, action: onDecline)
            PillButton(Text(verbatim: words.accept), style: .secondary, action: onAccept)
        }
        if typeSize.isAccessibilitySize {
            VStack(spacing: 8) { pills }
        } else {
            HStack(spacing: 8) { pills }
        }
        Text(verbatim: words.assurance)
            .font(.ryft(.caption))
            .foregroundStyle(Theme.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
    }

    private func acceptedLine(_ words: Words) -> some View {
        HStack(alignment: .center, spacing: Theme.Metrics.itemSpacing) {
            Text(verbatim: words.accepted)
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(Text(verbatim: words.acceptedSpoken))
            Spacer(minLength: 0)
            Button(action: onUndo) { Text(verbatim: words.undo) }
                .ryftLink()
        }
    }

    /// The card's words, from one bundle lookup per body.
    private struct Words {
        let label, now, next, notNow, accept, assurance, accepted, acceptedSpoken, undo, spokenSummary: String

        init(locale: Locale, content: ProposalCardContent) {
            let bundle = Bundle.strings(for: locale)
            let after = content.after
            let label = String(localized: "coach.proposal.label", defaultValue: "Suggested change", bundle: bundle, locale: locale,
                               comment: "Coach proposal (Plus): the card's label.")
            self.label = label
            now = String(localized: "coach.proposal.now", defaultValue: "Now", bundle: bundle, locale: locale,
                         comment: "Coach proposal (Plus): the label over the current value.")
            next = String(localized: "coach.proposal.next", defaultValue: "Proposed", bundle: bundle, locale: locale,
                          comment: "Coach proposal (Plus): the label over the proposed value.")
            notNow = String(localized: "coach.proposal.notNow", defaultValue: "Not now", bundle: bundle, locale: locale,
                            comment: "Coach proposal (Plus): the button that declines the change.")
            accept = String(localized: "coach.proposal.accept", defaultValue: "Accept", bundle: bundle, locale: locale,
                            comment: "Coach proposal (Plus): the button that accepts the change.")
            assurance = String(localized: "coach.proposal.assurance", defaultValue: "Nothing changes until you accept.",
                               bundle: bundle, locale: locale, comment: "Coach proposal (Plus): under the two buttons.")
            accepted = String(localized: "coach.proposal.accepted", defaultValue: "Accepted · \(after)", bundle: bundle, locale: locale,
                              comment: "Coach proposal (Plus): after accepting; the new value, e.g. 22:00.")
            acceptedSpoken = String(localized: "coach.proposal.accepted.a11y", defaultValue: "Accepted. \(after).",
                                    bundle: bundle, locale: locale, comment: "VoiceOver, coach proposal (Plus): after accepting; the new value.")
            undo = String(localized: "coach.proposal.undo", defaultValue: "Undo", bundle: bundle, locale: locale,
                          comment: "Coach proposal (Plus): the link that takes an accepted change back.")
            spokenSummary = String(localized: "coach.proposal.a11y",
                                   defaultValue: "\(label). \(content.title). From \(content.before) to \(after). \(content.reason)",
                                   bundle: bundle, locale: locale,
                                   comment: "VoiceOver, coach proposal (Plus): the label, the change's title, its before and after values, the reason.")
        }
    }
}

// MARK: - previews (dark only; synthetic proposal)

private struct ProposalCardPreviewBoard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ProposalCard(MockCoach.proposal(.open), onDecline: {}, onAccept: {}, onUndo: {})
            ProposalCard(MockCoach.proposal(.accepted), onDecline: {}, onAccept: {}, onUndo: {})
        }
    }
}

#Preview("ProposalCard") {
    ScrollView { DarkPreview { ProposalCardPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, MockCoach.locale)
}

#Preview("ProposalCard · German") {
    ScrollView { DarkPreview { ProposalCardPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, Locale(identifier: "de"))
}

#Preview("ProposalCard · AX3") {
    ScrollView { DarkPreview { ProposalCardPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, MockCoach.locale)
        .environment(\.dynamicTypeSize, .accessibility3)
}
