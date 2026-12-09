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

struct BriefCardContent: Equatable, Sendable {
    let day: String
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
    private let onViewed: ((String) -> Void)?
    private let note: Note
    @Environment(\.appEnvironment) private var env
    @State private var isVisible = false
    @State private var hasTrackedScreenView = false

    init(_ content: BriefCardContent, onWhy: (() -> Void)? = nil, onCheckIn: (() -> Void)? = nil,
         onSetup: (() -> Void)? = nil, onStatus: (() -> Void)? = nil, onViewed: ((String) -> Void)? = nil,
         @ViewBuilder note: () -> Note) {
        self.content = content
        self.onWhy = onWhy
        self.onCheckIn = onCheckIn
        self.onSetup = onSetup
        self.onStatus = onStatus
        self.onViewed = onViewed
        self.note = note()
    }

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    // MARK: Ryft light (ADR 0031): Brief 97:523 on Today t1 (97:484)

    /// Brief 97:523: 4 pt between the card's children (`gap-[4px]`).
    nonisolated static var ryftGap: CGFloat { 4 }
    /// Abstand 6 (97:532) between the description and the first section.
    nonisolated static var ryftLeadSpacer: CGFloat { 6 }
    /// A section's padding above and below its content, under its 1 pt top rule (97:533 `py-[12px]`).
    nonisolated static var ryftSectionPadding: CGFloat { 12 }
    /// Abstand 4 (97:628) before the status group (97:629).
    nonisolated static var ryftStatusSpacer: CGFloat { 4 }
    /// From the card to the status row under it (Abstand 4, 97:639, between 97:523 and 97:640).
    nonisolated static var ryftStatusRowGap: CGFloat { 4 }

    /// The card (`RyftCard`: `paper`, 1 pt `line`, 16 inside) with the header, Train, Fuel (and the guardrail), Recover and
    /// the status group; the status row ("Feeling off? Set a status") sits 4 under the card, outside its border (97:640).
    private var ryftBody: some View {
        VStack(alignment: .leading, spacing: Self.ryftStatusRowGap) {
            Card {
                VStack(alignment: .leading, spacing: Self.ryftGap) {
                    header
                    Color.clear.frame(height: Self.ryftLeadSpacer).accessibilityHidden(true)
                    ryftSection { BriefRow(content.train, action: onCheckIn) }
                    ryftSection {
                        BriefRow(content.fuel, action: onSetup)
                            .accessibilityIdentifier("coach.fuel")
                    }
                    if let guardrail = content.guardrail {
                        GuardrailPanel(guardrail)
                            .accessibilityIdentifier("coach.guardrail")
                    }
                    ryftSection { BriefRow(content.recover) }
                    Color.clear.frame(height: Self.ryftStatusSpacer).accessibilityHidden(true)
                    PillarConfidenceLine(content.confidence)
                    if Note.self != EmptyView.self {
                        note.padding(.top, Self.ryftGap)
                    }
                }
            }
            if let onStatus {
                BriefStatusControl(content.status, action: onStatus)
                    .accessibilityIdentifier("coach.status")
            }
        }
        .onGeometryChange(for: Bool.self) { geometry in
            guard let bounds = geometry.bounds(of: .scrollView) else { return geometry.size.width > 0 && geometry.size.height > 0 }
            let frame = geometry.frame(in: .scrollView)
            let intersection = frame.intersection(CGRect(origin: .zero, size: bounds.size))
            return intersection.width > 0 && intersection.height > 0
        } action: { visible in
            isVisible = visible
            guard visible else { return }
            if !hasTrackedScreenView {
                hasTrackedScreenView = true
                env.analytics.track(.screenViewed(.coachBrief))
            }
            onViewed?(content.day)
        }
        .onDisappear {
            isVisible = false
            hasTrackedScreenView = false
        }
        .onChange(of: content.day) { _, day in
            if isVisible { onViewed?(day) }
        }
    }

    /// A section (97:533 / 97:607 / 97:624): a 1 pt `line` rule on top, 12 above and below the content.
    private func ryftSection(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .padding(.vertical, Self.ryftSectionPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .top) { BriefRule() }
    }

    private var existingBody: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                header
                BriefRule().padding(.top, Self.ruleTop).padding(.bottom, Self.blockGap)
                BriefRow(content.train, action: onCheckIn)
                rule
                BriefRow(content.fuel, action: onSetup)
                    .accessibilityIdentifier("coach.fuel")
                if let guardrail = content.guardrail {
                    GuardrailPanel(guardrail)
                        .padding(.top, Self.blockGap)
                        .accessibilityIdentifier("coach.guardrail")
                }
                rule
                BriefRow(content.recover)
                rule
                PillarConfidenceLine(content.confidence)
                if Note.self != EmptyView.self {
                    note.padding(.top, Self.blockGap)
                }
                if let onStatus {
                    BriefRule().padding(.top, Self.blockGap)
                    BriefStatusControl(content.status, action: onStatus)
                        .accessibilityIdentifier("coach.status")
                }
            }
        }
        .onGeometryChange(for: Bool.self) { geometry in
            guard let bounds = geometry.bounds(of: .scrollView) else { return geometry.size.width > 0 && geometry.size.height > 0 }
            let frame = geometry.frame(in: .scrollView)
            let intersection = frame.intersection(CGRect(origin: .zero, size: bounds.size))
            return intersection.width > 0 && intersection.height > 0
        } action: { visible in
            isVisible = visible
            guard visible else { return }
            if !hasTrackedScreenView {
                hasTrackedScreenView = true
                env.analytics.track(.screenViewed(.coachBrief))
            }
            onViewed?(content.day)
        }
        .onDisappear {
            isVisible = false
            hasTrackedScreenView = false
        }
        .onChange(of: content.day) { _, day in
            if isVisible { onViewed?(day) }
        }
    }

    private var rule: some View {
        BriefRule().padding(.vertical, Self.blockGap)
    }

    @ViewBuilder private var header: some View {
        if let onWhy {
            Button {
                env.analytics.track(.coachAction(.whyOpened))
                onWhy()
            } label: { BriefCardHeader(content: content, showsWhy: true) }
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

extension BriefCard where Note == EmptyView {
    init(_ content: BriefCardContent, onWhy: (() -> Void)? = nil, onCheckIn: (() -> Void)? = nil,
         onSetup: (() -> Void)? = nil, onStatus: (() -> Void)? = nil, onViewed: ((String) -> Void)? = nil) {
        self.init(content, onWhy: onWhy, onCheckIn: onCheckIn, onSetup: onSetup, onStatus: onStatus, onViewed: onViewed) {
            EmptyView()
        }
    }
}

/// The kicker (with "Why ›" trailing), the stance word, the line. From AX1 "Why ›" goes under the line, leading.
private struct BriefCardHeader: View {
    let content: BriefCardContent
    let showsWhy: Bool

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// Haltung 97:524 and the description 97:531, 4 apart: the stance in Card Title `ink` (97:525) leading, "Why" in Utility
    /// Caps `muted` with a 12 pt chevron 4 after it (97:526–528) trailing, vertically centred; the line in Body Small `muted`.
    /// The kicker ("Today's brief", or a stale brief's "From yesterday · …") stays above it in Utility Caps `muted`: t1 has
    /// no kicker, but a stale brief must say so. From AX1 "Why" goes under the line, leading.
    private var ryftBody: some View {
        VStack(alignment: .leading, spacing: BriefCard<EmptyView>.ryftGap) {
            Text(verbatim: content.kicker)
                .ryftType(.utilityCaps)
                .foregroundStyle(Theme.Ryft.muted)
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .center, spacing: Theme.Ryft.space(3)) {
                Text(verbatim: content.stance)
                    .ryftType(.cardTitle)
                    .foregroundStyle(Theme.Ryft.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if showsWhy && !typeSize.isAccessibilitySize { ryftWhy }
            }
            if !content.line.isEmpty {
                Text(verbatim: content.line)
                    .ryftType(.bodySmall)
                    .foregroundStyle(Theme.Ryft.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if showsWhy && typeSize.isAccessibilitySize { ryftWhy.padding(.top, Theme.Ryft.grid) }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    /// The chevron: 12 × 12 (97:528), 4 after the word (97:526 `gap-[4px]`).
    private static let ryftChevron: CGFloat = 12

    private var ryftWhy: some View {
        HStack(spacing: Theme.Ryft.grid) {
            Text(verbatim: content.why)
                .ryftType(.utilityCaps)
            Image(systemName: "chevron.right")
                .resizable()
                .scaledToFit()
                .frame(width: Self.ryftChevron, height: Self.ryftChevron)
                .accessibilityHidden(true)
        }
        .foregroundStyle(Theme.Ryft.muted)
    }

    private var existingBody: some View {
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
    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            // The section's 1 pt `line` top border (97:533 `border-t`).
            Rectangle()
                .fill(Theme.Ryft.line)
                .frame(height: Theme.Ryft.lineWidth)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        } else {
            existingBody
        }
    }

    private var existingBody: some View {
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
    private let action: () -> Void

    @ScaledMetric(relativeTo: .callout) private var inset: CGFloat = 6

    init(_ content: BriefStatusContent, action: @escaping () -> Void) {
        self.content = content
        self.action = action
    }

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// Status setzen 97:640: a row at least 44 high, its words centred (97:641 sits 48 in from either side, 12 from the
    /// top) in Body Small: the prompt `muted`, the link words `forest` underlined (text links, tokens.md). The whole row is
    /// the button; it wraps at large sizes and grows with the text.
    nonisolated static var ryftInset: CGFloat { 12 }

    private var ryftBody: some View {
        Button(action: action) {
            (Text(verbatim: content.prompt).foregroundStyle(Theme.Ryft.muted)
                + Text(verbatim: " ")
                + Text(verbatim: content.action)
                    .foregroundStyle(Theme.Ryft.forest)
                    .underline())
                .ryftType(.bodySmall)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, Self.ryftInset)
                .frame(maxWidth: .infinity, minHeight: Theme.Metrics.minHitTarget, alignment: .center)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
        .accessibilityAddTraits(.isButton)
    }

    private var existingBody: some View {
        Button(action: action) {
            (Text(verbatim: content.prompt).foregroundStyle(Theme.textSecondary)
                + Text(verbatim: " ")
                + Text(verbatim: content.action)
                    .foregroundStyle(InlineLink.ink)
                    .underline(true, pattern: .solid, color: InlineLink.ink.opacity(InlineLink.underlineOpacity)))
                .font(.ryft(.callout))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, inset)
                .frame(maxWidth: .infinity, minHeight: Theme.Metrics.minHitTarget, alignment: .leading)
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

@MainActor
private func ryftCardPreview(_ scenario: MockCoach.Scenario, typeSize: DynamicTypeSize = .large) -> some View {
    ScrollView {
        CoachBriefCardPreview(scenario: scenario).padding(20)
    }
    .frame(width: 393)
    .environment(\.locale, MockCoach.locale)
    .environment(\.dynamicTypeSize, typeSize)
    .previewEnvironment(.preview(flags: [.designRyft: true]))
    .ryftDesignPreview()
}

#Preview("BriefCard · Ryft light · Build (Mara)") { ryftCardPreview(.mara) }
#Preview("BriefCard · Ryft light · Stale") { ryftCardPreview(.stale) }
#Preview("BriefCard · Ryft light · Hold, calibrating") { ryftCardPreview(.calibrating) }
#Preview("BriefCard · Ryft light · Build (Mara) · AX3") { ryftCardPreview(.mara, typeSize: .accessibility3) }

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
