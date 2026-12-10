// "How today was decided" (RFT-171, design-spec §14, design note §4): the brief's inputs behind the card, section by
// section. The status line (paused) and the dated line (stale) first, then Training, Recovery and Fuel with their reason
// rows, then Yesterday, then the contract's levers, then the link to how RYFT scores. Complete without AI: no Plus rows,
// no "Ask about this". It reads the live model, so a refresh while it is open updates it; the presenter closes it when
// the brief goes (`coachWhySheet`).
import SwiftUI

struct CoachWhySheet: View {
    let model: CoachBriefModel
    let opening: CoachWhyOpening
    let guide: @MainActor () -> CoachScoreGuideDisplay

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft { ryftBody } else { existingBody }
    }

    // t4 is in the Ryft light system (PR 4a) wherever it opens (Today, Sleep, Fitness, Nutrition).
    private var ryftBody: some View { existingBody.ryftTodaySheet().environment(\.ryftScope, true) }

    @ViewBuilder private var existingBody: some View {
        let words = CoachWhyWords(locale: locale)
        NavigationStack {
            SheetFrame(Text(verbatim: words.title), closeLabel: Text(verbatim: words.close)) {
                if let presentation = model.presentation(strainSoFar: nil, locale: locale) {
                    ScrollViewReader { proxy in
                        CoachWhyBody(presentation: presentation, words: words, guide: guide)
                            .task {
                                // After the first layout, so the anchor is there to scroll to.
                                await Task.yield()
                                guard let section = opening.section else { return }
                                withAnimation(Theme.Motion.respecting(reduceMotion, Theme.Motion.standard)) {
                                    proxy.scrollTo(section, anchor: .top)
                                }
                            }
                    }
                }
            }
            .closeIdentifier("coach.why.close")
            .toolbar(.hidden, for: .navigationBar)
        }
        .presentationDetents([.large])
        .accessibilityIdentifier("coach.why.sheet")
    }
}

/// The guide shows the brief's day where the tab and Today's scores agree.
@MainActor
struct CoachScoreGuideLink: View {
    let today: TodayViewModel
    let recovery: RecoveryCheckinStore
    let briefDay: String
    let guide: @MainActor () -> CoachScoreGuideDisplay

    var content: ScoreGuideContent {
        let shown = guide()
        guard shown.day == briefDay else { return ScoreGuideContent(score: nil) }
        let day = today.content(recovery: recovery)
        let source = day.coachScoreGuideDisplay
        guard source.day == briefDay else { return ScoreGuideContent(score: nil) }
        return day.scoreGuide.keepingValues(in: shown.matchingSections(in: source))
    }

    var body: some View {
        RecoveryScoreGuide(content: content, opening: nil)
            .task { restoreCachedStatus() }
    }

    func restoreCachedStatus() {
        recovery.restoreCachedStatus()
    }
}

/// The sheet's own words (the brief's sentences are the mapper's), in the environment's locale.
struct CoachWhyWords {
    let title: String
    let close: String
    let levers: String
    let target: String
    let happened: String
    let changed: String
    let link: String
    let suggestedRange: String
    private let bundle: Bundle
    private let locale: Locale

    init(locale: Locale) {
        let bundle = Bundle.strings(for: locale)
        self.bundle = bundle
        self.locale = locale
        title = String(localized: "coach.why.title", defaultValue: "How today was decided", bundle: bundle, locale: locale,
                       comment: "Coach Why sheet: the title.")
        close = String(localized: "coach.why.close", defaultValue: "Close", bundle: bundle, locale: locale,
                       comment: "Coach Why sheet: the close button's label.")
        levers = String(localized: "coach.why.section.levers", defaultValue: "What could change this", bundle: bundle,
                        locale: locale, comment: "Coach Why sheet: the title over the levers (what the account can do).")
        target = String(localized: "coach.why.yesterday.target", defaultValue: "Target", bundle: bundle, locale: locale,
                        comment: "Coach Why sheet, Yesterday: the label over what yesterday's brief said.")
        happened = String(localized: "coach.why.yesterday.happened", defaultValue: "What happened", bundle: bundle,
                          locale: locale, comment: "Coach Why sheet, Yesterday: the label over yesterday's strain and food.")
        changed = String(localized: "coach.why.yesterday.changed", defaultValue: "What that changed today", bundle: bundle,
                         locale: locale, comment: "Coach Why sheet, Yesterday: the label over what yesterday changed today.")
        link = String(localized: "coach.why.link", defaultValue: "How RYFT scores", bundle: bundle, locale: locale,
                      comment: "Coach Why sheet: the link to the explainer of RYFT's scores.")
        suggestedRange = String(localized: "coach.train.rangeOnly", defaultValue: "Suggested range", bundle: bundle,
                                locale: locale, comment: "Coach Train row caption: a stale brief's range, without today's strain.")
    }

    /// "measured", "estimated", "missing": the section title's trailing word (the card's confidence words).
    func confidenceWord(_ kind: ConfidenceKind) -> String {
        switch kind {
        case .measured:
            String(localized: "coach.confidence.measured", defaultValue: "measured", bundle: bundle, locale: locale,
                   comment: "Coach confidence word: the pillar rests on measured data.")
        case .estimated:
            String(localized: "coach.confidence.estimated", defaultValue: "estimated", bundle: bundle, locale: locale,
                   comment: "Coach confidence word: the pillar rests on an estimate.")
        case .missing:
            String(localized: "coach.confidence.missing", defaultValue: "missing", bundle: bundle, locale: locale,
                   comment: "Coach confidence word: the pillar has no data.")
        }
    }

    /// VoiceOver for the Training section's range row: "Suggested range 11.2 to 15.2 of 21".
    func spokenRange(_ lo: String, _ hi: String) -> String {
        String(localized: "coach.why.range.a11y", defaultValue: "Suggested range \(lo) to \(hi) of 21", bundle: bundle,
               locale: locale, comment: "VoiceOver, coach Why sheet, Training: the suggested strain range on the 0 to 21 scale.")
    }
}

/// The scrolling body: the lines on top, the three sections, Yesterday, the levers, the link. 24 between sections.
private struct CoachWhyBody: View {
    let presentation: CoachBriefPresentation
    let words: CoachWhyWords
    let guide: @MainActor () -> CoachScoreGuideDisplay

    @Environment(ScreenModels.self) private var screens
    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft { ryftBody } else { existingBody }
    }

    private var ryftBody: some View {
            VStack(alignment: .leading, spacing: Theme.Ryft.screenPadding) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: presentation.stanceWord)
                        .ryftType(.heading).foregroundStyle(Theme.Ryft.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: presentation.line)
                        .ryftType(.body).foregroundStyle(Theme.Ryft.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: Theme.Ryft.space(4)) { sections }
            }
    }

    @ViewBuilder private var existingBody: some View {
        let why = presentation.why
        VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
            if why.statusLine != nil || why.staleLine != nil {
                VStack(alignment: .leading, spacing: 4) {
                    if let status = why.statusLine { CoachWhyLine(text: status) }
                    if let stale = why.staleLine { CoachWhyLine(text: stale, secondary: true) }
                }
            }
            ForEach(why.sections, id: \.title) { section in
                CoachWhySectionView(section: section, presentation: presentation, words: words)
                    .whyAnchor(CoachWhySection(section.id))
            }
            if let yesterday = why.yesterday, !(yesterday.target + yesterday.happened + yesterday.changed).isEmpty {
                // "Yesterday", or the day before the brief's own day when that isn't yesterday (a stale brief's).
                CoachWhyGroup(title: yesterday.title, trailing: nil, identifier: "coach.why.section.yesterday") {
                    VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                        block(words.target, yesterday.target)
                        block(words.happened, yesterday.happened)
                        block(words.changed, yesterday.changed)
                    }
                }
                .whyAnchor(.yesterday)
            }
            if !why.levers.isEmpty {
                CoachWhyGroup(title: words.levers, trailing: nil, identifier: "coach.why.section.levers") {
                    VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                        ForEach(Array(why.levers.enumerated()), id: \.offset) { _, lever in
                            CoachWhyLine(text: lever)
                        }
                    }
                }
            }
            NavigationLink {
                CoachScoreGuideLink(today: screens.today, recovery: screens.recoveryCheckin,
                                    briefDay: presentation.brief.day, guide: guide)
            } label: {
                Text(verbatim: words.link)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .ryftLink()
            .accessibilityIdentifier("coach.why.link")
        }
    }

    @ViewBuilder private var sections: some View {
        let why = presentation.why
        if why.statusLine != nil || why.staleLine != nil {
            VStack(alignment: .leading, spacing: 4) {
                if let status = why.statusLine { CoachWhyLine(text: status) }
                if let stale = why.staleLine { CoachWhyLine(text: stale, secondary: true) }
            }
        }
        ForEach(why.sections, id: \.title) { section in
            CoachWhySectionView(section: section, presentation: presentation, words: words)
                .whyAnchor(CoachWhySection(section.id))
        }
        if let yesterday = why.yesterday, !(yesterday.target + yesterday.happened + yesterday.changed).isEmpty {
            // "Yesterday", or the day before the brief's own day when that isn't yesterday (a stale brief's).
            CoachWhyGroup(title: yesterday.title, trailing: nil, identifier: "coach.why.section.yesterday") {
                block(words.target, yesterday.target)
                block(words.happened, yesterday.happened)
                block(words.changed, yesterday.changed)
            }
            .whyAnchor(.yesterday)
        }
        if !why.levers.isEmpty {
            CoachWhyGroup(title: words.levers, trailing: nil, identifier: "coach.why.section.levers") {
                ForEach(Array(why.levers.enumerated()), id: \.offset) { _, lever in
                    CoachWhyLine(text: lever)
                }
            }
        }
        NavigationLink {
            CoachScoreGuideLink(today: screens.today, recovery: screens.recoveryCheckin,
                                briefDay: presentation.brief.day, guide: guide)
        } label: {
            Text(verbatim: words.link)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .ryftLink()
        .accessibilityIdentifier("coach.why.link")
    }

    @ViewBuilder
    private func block(_ label: String, _ lines: [String]) -> some View {
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                blockLabel(Text(verbatim: label))
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    CoachWhyLine(text: line)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    /// "Target", "What happened": `label` `textSecondary`; with the Ryft light system a section label's Utility Caps 11 in
    /// `muted` (the brief card's section labels, 97:535).
    @ViewBuilder private func blockLabel(_ text: Text) -> some View {
        if designRyft {
            text.ryftType(.utilityCaps).foregroundStyle(Theme.Ryft.muted)
        } else {
            text.font(.ryft(.label)).foregroundStyle(Theme.textSecondary)
        }
    }
}

/// Where the sheet scrolls to for a section (a row's opening, PR B review B4): a clear strip right above the section, laid
/// out in the gap before it (the negative padding gives that height back, so nothing moves). Scrolled to the top, the strip
/// takes the pinned header's band (`SheetFrame`'s `underPinnedHeader`, 12, over the scroll view's top) and the body's own
/// gap under it (`SheetFrameSpec.bodyGap`): the section's title and its measured/estimated word sit 12 under the band's
/// rule, as the body's first line sits under the header at rest, at any text size. Today's card opens at the top (no
/// section) and never scrolls.
private enum CoachWhyAnchor {
    static let height = PinnedBarSpec.topPadding + SheetFrameSpec.bodyGap
}

private extension View {
    func whyAnchor(_ section: CoachWhySection) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .frame(height: CoachWhyAnchor.height)
                .id(section)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            self
        }
        .padding(.top, -CoachWhyAnchor.height)
    }
}

private extension CoachWhySection {
    init(_ id: CoachWhyContent.Section.ID) {
        switch id {
        case .training: self = .training
        case .recovery: self = .recovery
        case .fuel: self = .fuel
        }
    }

    var identifier: String {
        switch self {
        case .training: "coach.why.section.training"
        case .recovery: "coach.why.section.recovery"
        case .fuel: "coach.why.section.fuel"
        case .yesterday: "coach.why.section.yesterday"
        }
    }
}

/// One of Training, Recovery, Fuel: its lines, the range (Training), the baselines' progress (Training, calibrating), then
/// its reason rows, each block between hairlines. A section with nothing to say shows the pillar's missing word only.
private struct CoachWhySectionView: View {
    let section: CoachWhyContent.Section
    let presentation: CoachBriefPresentation
    let words: CoachWhyWords

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft { ryftBody } else { existingBody }
    }

    @ViewBuilder private var ryftBody: some View {
        let trailing = CoachWhyTrailing(kind: section.confidence.kind, word: words.confidenceWord(section.confidence.kind))
        CoachWhyGroup(title: section.title, trailing: trailing, identifier: CoachWhySection(section.id).identifier) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                block
            }
        }
    }

    @ViewBuilder private var existingBody: some View {
        let trailing = CoachWhyTrailing(kind: section.confidence.kind, word: words.confidenceWord(section.confidence.kind))
        CoachWhyGroup(title: section.title, trailing: trailing, identifier: CoachWhySection(section.id).identifier) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(blocks.enumerated()), id: \.offset) { index, block in
                    if index > 0 { BriefRule().padding(.vertical, Theme.Metrics.itemSpacing) }
                    block
                }
            }
        }
    }

    /// The section's blocks in order, as views.
    private var blocks: [AnyView] {
        var views: [AnyView] = []
        if section.id == .training { views.append(AnyView(rangeRow)) }
        // Fuel first (steps 3–5 design-spec §6): the card's panel leads the Fuel section, calm, so the sheet names it.
        if let guardrail = section.guardrail { views.append(AnyView(GuardrailPanel(guardrail))) }
        if !section.lines.isEmpty {
            views.append(AnyView(VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(section.lines.enumerated()), id: \.offset) { _, line in
                    CoachWhyLine(text: line)
                }
            }))
        }
        if !section.progress.isEmpty {
            views.append(AnyView(VStack(alignment: .leading, spacing: TickRow.rowSpacing) {
                ForEach(Array(section.progress.enumerated()), id: \.offset) { _, row in
                    TickRow(label: Text(verbatim: row.label), minutes: Double(row.count), scaleMax: Double(row.needed),
                            value: Text(verbatim: row.value), accessibilityLabel: Text(verbatim: "\(row.label), \(row.value)"))
                }
            }))
        }
        for reason in section.reasons { views.append(AnyView(ReasonRow(reason))) }
        return views
    }

    /// "Suggested range 11.2–15.2 of 21", as on the card; without a range, why there is none.
    @ViewBuilder private var rangeRow: some View {
        let train = presentation.trainRow
        if let range = presentation.brief.train.strainTarget, RulerScale.zone(lo: range.min, hi: range.max) != nil {
            let lo = Fmt.strain(range.min, locale: presentation.locale), hi = Fmt.strain(range.max, locale: presentation.locale)
            BriefValueHeader(label: words.suggestedRange, value: train.value, unit: train.unit)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: words.spokenRange(lo, hi)))
        } else if let reason = train.captions.first {
            CoachWhyLine(text: reason)
        }
    }
}

/// A section's title (13, `textSecondary`, a header) with the pillar's mark and word at its trailing edge (stacked from AX1),
/// over a `Card`. The title line is one VoiceOver heading: "Training, measured".
private struct CoachWhyTrailing {
    let kind: ConfidenceKind
    let word: String
}

private struct CoachWhyGroup<Content: View>: View {
    let title: String
    let trailing: CoachWhyTrailing?
    let identifier: String
    @ViewBuilder let content: () -> Content

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.designRyft) private var designRyft
    @ScaledMetric(relativeTo: .caption) private var markGap: CGFloat = 4

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            headerRow
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: trailing.map { "\(title), \($0.word)" } ?? title))
                .accessibilityAddTraits(.isHeader)
            if designRyft {
                GroupedCard {
                    ForEach(subviews: content()) { row in
                        row
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, Theme.Ryft.space(4))
                            .padding(.vertical, 14)
                            .groupedRowHairline()
                    }
                }
            } else {
                Card { content() }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder private var headerRow: some View {
        if designRyft {
            ryftHeader
        } else {
            header
        }
    }

    /// The Ryft light system: the title a section label's Utility Caps 11 in `muted` (97:535), the pillar's word Utility 11
    /// `muted` after the brief's square status mark (`RyftStatusMark`, 97:8964–8966: measured filled, estimated outlined in
    /// `ink`, missing outlined in `muted`); the word says the state, the mark never alone. Stacked from AX1, as the base.
    @ViewBuilder private var ryftHeader: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Ryft.space(1)))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Theme.Ryft.space(3)))
        layout {
            Text(verbatim: title)
                .ryftType(.utilityCaps)
                .foregroundStyle(Theme.Ryft.muted)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
            if let trailing {
                HStack(spacing: Theme.Ryft.space(2)) {
                    RyftStatusMark(state: Self.ryftState(trailing.kind))
                    Text(verbatim: trailing.word)
                        .ryftType(.utility)
                        .foregroundStyle(Theme.Ryft.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    static func ryftState(_ kind: ConfidenceKind) -> RyftStatusMark.State {
        switch kind {
        case .measured: .measured
        case .estimated: .pending
        case .missing: .missing
        }
    }

    @ViewBuilder private var header: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Theme.Metrics.itemSpacing))
        layout {
            // `GroupTitle`'s type and width, in `textSecondary`: these titles carry meaning (the pillar a reason is about),
            // so they get body contrast, not a grouped list's tertiary (ui-validator round 1).
            Text(verbatim: title)
                .font(.ryft(.label))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
            if let trailing {
                HStack(spacing: markGap) {
                    ConfidenceMark(trailing.kind)
                    Text(verbatim: trailing.word)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// A sentence of the sheet: callout, wrapping, never cut. `secondary`: `textSecondary` (the stale line), else `textPrimary`.
private struct CoachWhyLine: View {
    let text: String
    var secondary = false

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// The Ryft light system (tokens.md → Retired tokens): Body 15 in `ink`, the stale line in `muted` (7.10:1 on paper).
    private var ryftBody: some View {
        Text(verbatim: text)
            .ryftType(.body)
            .foregroundStyle(secondary ? Theme.Ryft.muted : Theme.Ryft.ink)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var existingBody: some View {
        Text(verbatim: text)
            .font(.ryft(.callout))
            .foregroundStyle(secondary ? Theme.textSecondary : Theme.textPrimary)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - previews (dark only; the contract's fixtures through the mapper, on a model that serves them)

/// The sheet over a model holding `scenario`'s brief on the mock's day, opened at `section`.
private struct CoachWhySheetPreview: View {
    let scenario: MockCoach.Scenario
    var section: CoachWhySection?
    var typeSize: DynamicTypeSize = .large
    var locale = MockCoach.locale
    /// The Ryft light system on (ADR 0031).
    var ryft = false
    @State private var model: CoachBriefModel?

    var body: some View {
        Color.clear
            .sheet(isPresented: .constant(model != nil)) {
                if let model {
                    CoachWhySheet(model: model, opening: CoachWhyOpening(section: section)) { .unavailable }
                        .environment(\.locale, locale)
                        .environment(\.dynamicTypeSize, typeSize)
                        .environment(\.designRyft, ryft)
                        .presentedRoot()
                }
            }
            .task { model = await CoachBriefModel.preview(scenario) }
            .previewEnvironment()
            .environment(\.designRyft, ryft)
            .preferredColorScheme(RyftDesign.colorScheme(ryft))
    }
}

#Preview("Why sheet · Mara") { CoachWhySheetPreview(scenario: .mara) }
#Preview("Why sheet · Jonas") { CoachWhySheetPreview(scenario: .jonas) }
#Preview("Why sheet · Jonas · at Yesterday") { CoachWhySheetPreview(scenario: .jonas, section: .yesterday) }
#Preview("Why sheet · Jonas · AX3") { CoachWhySheetPreview(scenario: .jonas, typeSize: .accessibility3) }
#Preview("Why sheet · Jonas · German") { CoachWhySheetPreview(scenario: .jonas, locale: Locale(identifier: "de_DE")) }
#Preview("Why sheet · Mara · AX3") { CoachWhySheetPreview(scenario: .mara, typeSize: .accessibility3) }
#Preview("Why sheet · calibrating") { CoachWhySheetPreview(scenario: .calibrating) }
#Preview("Why sheet · paused") { CoachWhySheetPreview(scenario: .paused) }
#Preview("Why sheet · stale") { CoachWhySheetPreview(scenario: .stale) }
#Preview("Why sheet · not set up") { CoachWhySheetPreview(scenario: .notSetUp) }
#Preview("Why sheet · Ryft light · Jonas") { CoachWhySheetPreview(scenario: .jonas, ryft: true) }
#Preview("Why sheet · Ryft light · Mara · AX3") {
    CoachWhySheetPreview(scenario: .mara, typeSize: .accessibility3, ryft: true)
}
#Preview("Why sheet · Ryft light · calibrating") { CoachWhySheetPreview(scenario: .calibrating, ryft: true) }
#Preview("Why sheet · Ryft light · stale") { CoachWhySheetPreview(scenario: .stale, ryft: true) }
