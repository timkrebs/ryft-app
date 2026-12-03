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
        Card {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                summary
                switch content.state {
                case .open: openActions
                case .accepted: acceptedLine
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var summary: some View {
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
        .accessibilityLabel(Text(verbatim: spokenSummary))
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

    @ViewBuilder private var openActions: some View {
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

    private var acceptedLine: some View {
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

    private var spokenSummary: String {
        String(localized: "coach.proposal.a11y",
               defaultValue: "\(words.label). \(content.title). From \(content.before) to \(content.after). \(content.reason)",
               bundle: .strings(for: locale), locale: locale,
               comment: "VoiceOver, coach proposal (Plus): the label, the change's title, its before and after values, the reason.")
    }

    private var words: Words { Words(locale: locale, after: content.after) }

    private struct Words {
        let label, now, next, notNow, accept, assurance, accepted, acceptedSpoken, undo: String

        init(locale: Locale, after: String) {
            label = String(localized: "coach.proposal.label", defaultValue: "Suggested change", bundle: .strings(for: locale), locale: locale,
                           comment: "Coach proposal (Plus): the card's label.")
            now = String(localized: "coach.proposal.now", defaultValue: "Now", bundle: .strings(for: locale), locale: locale,
                         comment: "Coach proposal (Plus): the label over the current value.")
            next = String(localized: "coach.proposal.next", defaultValue: "Proposed", bundle: .strings(for: locale), locale: locale,
                          comment: "Coach proposal (Plus): the label over the proposed value.")
            notNow = String(localized: "coach.proposal.notNow", defaultValue: "Not now", bundle: .strings(for: locale), locale: locale,
                            comment: "Coach proposal (Plus): the button that declines the change.")
            accept = String(localized: "coach.proposal.accept", defaultValue: "Accept", bundle: .strings(for: locale), locale: locale,
                            comment: "Coach proposal (Plus): the button that accepts the change.")
            assurance = String(localized: "coach.proposal.assurance", defaultValue: "Nothing changes until you accept.",
                               bundle: .strings(for: locale), locale: locale, comment: "Coach proposal (Plus): under the two buttons.")
            accepted = String(localized: "coach.proposal.accepted", defaultValue: "Accepted · \(after)", bundle: .strings(for: locale), locale: locale,
                              comment: "Coach proposal (Plus): after accepting; the new value, e.g. 22:00.")
            acceptedSpoken = String(localized: "coach.proposal.accepted.a11y", defaultValue: "Accepted. \(after).",
                                    bundle: .strings(for: locale), locale: locale, comment: "VoiceOver, coach proposal (Plus): after accepting; the new value.")
            undo = String(localized: "coach.proposal.undo", defaultValue: "Undo", bundle: .strings(for: locale), locale: locale,
                          comment: "Coach proposal (Plus): the link that takes an accepted change back.")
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
