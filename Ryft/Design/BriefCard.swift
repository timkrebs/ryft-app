// The coach's daily brief as one card (RFT-171, design-spec §3): the stance word and its one line (a button to the Why sheet),
// then Train, Fuel (and "Fuel first" under it in a guardrail state), Recover, the per-pillar confidence and the status control,
// each block between hairlines. Display values only (`CoachBriefPresentation.card`); no colour of its own, no glow, no dot
// numeral: `signal` only on the Train needle. VoiceOver reads six elements in that order (seven with the guardrail panel,
// eight with a note), each one sentence.
import SwiftUI

/// The status control's words: "Feeling off?" and the link "Set a status"; paused, "Your status is set." and "Change it".
struct BriefStatusContent: Equatable, Sendable {
    let prompt: String
    let action: String
    /// "Feeling off? Set a status."
    let accessibilityLabel: String
}

enum BriefCardStyle: Equatable, Sendable {
    case standard, compact
}

struct BriefCardContent: Equatable, Sendable {
    /// "Today's brief", or stale "From yesterday · Sun 17 Jan".
    let kicker: String
    /// "Why", beside the kicker while the card opens the Why sheet.
    let why: String
    /// "Build", "Ease", ….
    let stance: String
    /// Up to two sentences; empty draws nothing.
    let line: String
    /// "Ease. Your load is above your usual. You've eaten under your plan for 3 days." (stale adds the long date).
    let headerAccessibilityLabel: String
    /// "Opens how today was decided".
    let headerAccessibilityHint: String
    let train: BriefRowContent
    let fuel: BriefRowContent
    let recover: BriefRowContent
    let guardrail: GuardrailPanelContent?
    let confidence: PillarConfidenceContent
    let status: BriefStatusContent
    let style: BriefCardStyle
    let showsKicker: Bool

    var statusInCard: BriefStatusContent? { style == .standard ? status : nil }
}

/// `onWhy` makes the header a button (and shows "Why ›"); `onCheckIn` draws Train's "Check in" when the brief offers it;
/// `onSetup` draws the no-plan Fuel row's "Set up" or "Review consent" (`CoachBriefPresentation.card(setup:)`); `onStatus`
/// draws the status control (nil: not drawn, five elements). `note` (Plus) goes after the confidence line.
struct BriefCard<Note: View>: View {
    nonisolated static var headerGap: CGFloat { 4 }
    nonisolated static var ruleTop: CGFloat { 16 }
    nonisolated static var blockGap: CGFloat { Theme.Metrics.itemSpacing }

    private let content: BriefCardContent
    private let onWhy: (() -> Void)?
    private let onCheckIn: (() -> Void)?
    private let onSetup: (() -> Void)?
    private let onStatus: (() -> Void)?
    private let note: Note

    init(_ content: BriefCardContent, onWhy: (() -> Void)? = nil, onCheckIn: (() -> Void)? = nil,
         onSetup: (() -> Void)? = nil, onStatus: (() -> Void)? = nil, @ViewBuilder note: () -> Note) {
        self.content = content
        self.onWhy = onWhy
        self.onCheckIn = onCheckIn
        self.onSetup = onSetup
        self.onStatus = onStatus
        self.note = note()
    }

    var body: some View {
        let compact = content.style == .compact
        Card {
            VStack(alignment: .leading, spacing: 0) {
                header
                BriefRule().padding(.top, compact ? 10 : Self.ruleTop).padding(.bottom, Self.blockGap)
                BriefRow(content.train, compact: compact, action: onCheckIn)
                rule
                BriefRow(content.fuel, compact: compact, action: onSetup)
                    .accessibilityIdentifier("coach.fuel")
                if let guardrail = content.guardrail {
                    GuardrailPanel(guardrail)
                        .padding(.top, Self.blockGap)
                        .accessibilityIdentifier("coach.guardrail")
                }
                rule
                BriefRow(content.recover, compact: compact)
                if !compact { rule }
                PillarConfidenceLine(content.confidence, wraps: compact)
                    .padding(.top, compact ? Self.blockGap : 0)
                if Note.self != EmptyView.self {
                    note.padding(.top, Self.blockGap)
                }
                if let onStatus, let status = content.statusInCard {
                    BriefRule().padding(.top, Self.blockGap)
                    BriefStatusControl(status, action: onStatus)
                        .accessibilityIdentifier("coach.status")
                }
            }
        }
    }

    private var rule: some View {
        BriefRule().padding(.vertical, Self.blockGap)
    }

    @ViewBuilder private var header: some View {
        if content.style == .compact {
            CompactBriefCardHeader(content: content, onWhy: onWhy)
        } else if let onWhy {
            Button(action: onWhy) { BriefCardHeader(content: content, showsWhy: true) }
                .buttonStyle(PressableButtonStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: content.headerAccessibilityLabel))
                .accessibilityHint(Text(verbatim: content.headerAccessibilityHint))
                .accessibilityAddTraits(.isButton)
        } else {
            BriefCardHeader(content: content, showsWhy: false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: content.headerAccessibilityLabel))
        }
    }
}

private struct CompactBriefCardHeader: View {
    let content: BriefCardContent
    let onWhy: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: BriefCard<EmptyView>.headerGap) {
            if let onWhy {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Metrics.itemSpacing) {
                        stance.fixedSize()
                        Spacer(minLength: 0)
                        whyButton(onWhy)
                    }
                    VStack(alignment: .leading, spacing: BriefCard<EmptyView>.headerGap) {
                        stance
                        whyButton(onWhy)
                    }
                }
            } else {
                stance
            }
            if content.showsKicker {
                Text(verbatim: content.kicker)
                    .ryftLabelStyle()
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !content.line.isEmpty {
                Text(verbatim: content.line)
                    .ryftLabelStyle()
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var stance: some View {
        Text(verbatim: content.stance)
            .font(.ryft(.headline))
            .foregroundStyle(Theme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private func whyButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(verbatim: content.why)
                Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true)
            }
            .font(.ryft(.label))
            .foregroundStyle(Theme.textSecondary)
            .fixedSize()
            .contentShape(MinimumTargetShape())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityHint(Text(verbatim: content.headerAccessibilityHint))
    }
}

extension BriefCard where Note == EmptyView {
    init(_ content: BriefCardContent, onWhy: (() -> Void)? = nil, onCheckIn: (() -> Void)? = nil,
         onSetup: (() -> Void)? = nil, onStatus: (() -> Void)? = nil) {
        self.init(content, onWhy: onWhy, onCheckIn: onCheckIn, onSetup: onSetup, onStatus: onStatus) { EmptyView() }
    }
}

/// The kicker (with "Why ›" trailing), the stance word, the line. From AX1 "Why ›" goes under the line, leading.
private struct BriefCardHeader: View {
    let content: BriefCardContent
    let showsWhy: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: BriefCard<EmptyView>.headerGap) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Metrics.itemSpacing) {
                Text(verbatim: content.kicker)
                    .font(.ryft(.label))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if showsWhy && !typeSize.isAccessibilitySize { why }
            }
            Text(verbatim: content.stance)
                .font(.ryft(.title))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if !content.line.isEmpty {
                Text(verbatim: content.line)
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if showsWhy && typeSize.isAccessibilitySize { why.padding(.top, 4) }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var why: some View {
        HStack(spacing: 4) {
            Text(verbatim: content.why)
            Image(systemName: "chevron.right").imageScale(.small)
        }
        .font(.ryft(.caption))
        .foregroundStyle(Theme.textSecondary)
    }
}

/// The card's hairline: `separator`, 1 pt.
struct BriefRule: View {
    var body: some View {
        Rectangle()
            .fill(Theme.separator)
            .frame(height: Theme.Metrics.hairline)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }
}

/// "Feeling off? Set a status": one button, the prompt in `textSecondary`, the link words in `textPrimary` underlined at 50 %
/// (`InlineLink`), at least 44 tall, wrapping at large sizes with padding that grows with the text (`GaugeNoteLink`).
struct BriefStatusControl: View {
    private let content: BriefStatusContent
    private let centered: Bool
    private let action: () -> Void

    @ScaledMetric(relativeTo: .callout) private var inset: CGFloat = 6

    init(_ content: BriefStatusContent, centered: Bool = false, action: @escaping () -> Void) {
        self.content = content
        self.centered = centered
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            (Text(verbatim: content.prompt).foregroundStyle(Theme.textSecondary)
                + Text(verbatim: " ")
                + Text(verbatim: content.action)
                    .foregroundStyle(InlineLink.ink)
                    .underline(true, pattern: .solid, color: InlineLink.ink.opacity(InlineLink.underlineOpacity)))
                .font(.ryft(centered ? .label : .callout))
                .multilineTextAlignment(centered ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, inset)
                .frame(maxWidth: .infinity, minHeight: Theme.Metrics.minHitTarget, alignment: centered ? .center : .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - previews (dark only; every state of design-spec §3.3 from the contract's fixtures)

/// One card from a mock brief, through the mapper, in the environment's locale.
struct CoachBriefCardPreview: View {
    let scenario: MockCoach.Scenario
    var note: MockCoach.NoteState?

    @Environment(\.locale) private var locale
    @State private var consent = false

    var body: some View {
        // The no-plan Fuel row's link as Today draws it ("Set up"; no consent screen in previews).
        let setup = scenario.brief.setupEntry(consentCanHelp: false)
        let card = MockCoach.presentation(scenario, locale: locale).card(setup: setup)
        if let note {
            BriefCard(card, onWhy: {}, onCheckIn: {}, onSetup: setup == nil ? nil : {}, onStatus: {}) {
                NoteBlock(MockCoach.note(note, locale: locale), onNumber: { _ in }, onShowSources: {},
                          consent: note == .consentOff ? $consent : nil)
            }
        } else {
            BriefCard(card, onWhy: {}, onCheckIn: {}, onSetup: setup == nil ? nil : {}, onStatus: {})
        }
    }
}

@MainActor
private func cardPreview(_ scenario: MockCoach.Scenario, note: MockCoach.NoteState? = nil,
                         typeSize: DynamicTypeSize = .large, locale: Locale = MockCoach.locale) -> some View {
    ScrollView {
        DarkPreview { CoachBriefCardPreview(scenario: scenario, note: note) }
    }
    .background(Theme.background)
    .environment(\.locale, locale)
    .environment(\.dynamicTypeSize, typeSize)
}

#Preview("BriefCard · Build (Mara)") { cardPreview(.mara) }
#Preview("BriefCard · Ease (Jonas)") { cardPreview(.jonas) }
#Preview("BriefCard · Ease (Jonas) · German") { cardPreview(.jonas, locale: Locale(identifier: "de")) }
#Preview("BriefCard · Hold, calibrating") { cardPreview(.calibrating) }
#Preview("BriefCard · Hold, calibrating · German") { cardPreview(.calibrating, locale: Locale(identifier: "de")) }
#Preview("BriefCard · No recovery") { cardPreview(.nullRecovery) }
#Preview("BriefCard · No food logged") { cardPreview(.noFoodLog) }
#Preview("BriefCard · Stale") { cardPreview(.stale) }
#Preview("BriefCard · Paused") { cardPreview(.paused) }
#Preview("BriefCard · Paused · German") { cardPreview(.paused, locale: Locale(identifier: "de")) }
#Preview("BriefCard · Guardrail") { cardPreview(.guardrail) }
#Preview("BriefCard · Guardrail · German") { cardPreview(.guardrail, locale: Locale(identifier: "de")) }
#Preview("BriefCard · Not set up") { cardPreview(.notSetUp) }
#Preview("BriefCard · Plus note") { cardPreview(.jonas, note: .fresh) }
#Preview("BriefCard · Plus consent off") { cardPreview(.jonas, note: .consentOff) }
#Preview("BriefCard · Build (Mara) · AX3") { cardPreview(.mara, typeSize: .accessibility3) }
#Preview("BriefCard · Ease (Jonas) · AX3") { cardPreview(.jonas, typeSize: .accessibility3) }
#Preview("BriefCard · Hold, calibrating · AX3") { cardPreview(.calibrating, typeSize: .accessibility3) }
#Preview("BriefCard · Guardrail · AX3") { cardPreview(.guardrail, typeSize: .accessibility3) }
#Preview("BriefCard · Not set up · AX3") { cardPreview(.notSetUp, typeSize: .accessibility3) }

#Preview("BriefStatusControl", traits: .sizeThatFitsLayout) {
    BriefStatusPreviewBoard().environment(\.locale, MockCoach.locale)
}

#Preview("BriefStatusControl · German", traits: .sizeThatFitsLayout) {
    BriefStatusPreviewBoard().environment(\.locale, Locale(identifier: "de"))
}

#Preview("BriefStatusControl · AX3", traits: .sizeThatFitsLayout) {
    BriefStatusPreviewBoard()
        .environment(\.locale, MockCoach.locale)
        .environment(\.dynamicTypeSize, .accessibility3)
}

private struct BriefStatusPreviewBoard: View {
    @Environment(\.locale) private var locale

    var body: some View {
        DarkPreview {
            VStack(alignment: .leading, spacing: 16) {
                Card { BriefStatusControl(MockCoach.presentation(.mara, locale: locale).status) {} }
                Card { BriefStatusControl(MockCoach.presentation(.paused, locale: locale).status) {} }
            }
        }
    }
}
