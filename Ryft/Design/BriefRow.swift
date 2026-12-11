// One pillar of the coach's brief card (RFT-171, design-spec §4): Train, Fuel or Recover. A label and a number on one
// baseline, the graphic (a ruler, or the macros), then the caption lines. It takes display values from
// `CoachBriefPresentation` and never sees the wire model; it is one VoiceOver element with the mapper's one sentence.
import SwiftUI

/// A ruler as display values: what `RulerScale` draws, without a word of its own (the row speaks).
struct BriefRulerContent: Equatable, Sendable {
    /// The zone's ink, one of `RulerScale.ZoneStyle`'s presets.
    enum Tint: Equatable, Sendable { case standard, strain, sleep }

    let range: ClosedRange<Double>
    /// `nil`: ticks only (a pending outline).
    let zone: ClosedRange<Double>?
    /// `nil`: no needle.
    let needle: Double?
    let tickCount: Int
    /// Already formatted ("0", "21"; "21:00", "00:00"). Empty: none.
    let labels: [String]
    let tint: Tint
    /// The 18 pt tick row (`RulerScale.Size.compact`) for list rows and tiles; else the regular 22.
    let compact: Bool

    var zoneStyle: RulerScale.ZoneStyle {
        switch tint {
        case .standard: .standard
        case .strain: .strain
        case .sleep: .sleep
        }
    }
}

/// `RulerScale` from display values, hidden from VoiceOver: the element around it says what it shows.
struct BriefRuler: View {
    let content: BriefRulerContent
    var followingGap: CGFloat?

    var body: some View {
        RulerScale(range: content.range, value: content.needle, zone: content.zone, zoneStyle: content.zoneStyle,
                   tickCount: content.tickCount, labels: content.labels, size: content.compact ? .compact : .regular,
                   accessibilityLabel: Text(verbatim: ""), accessibilityValue: Text(verbatim: ""),
                   followingGap: followingGap)
            .accessibilityHidden(true)
    }
}

/// What a `BriefRow` shows, all of it already in words (`CoachBriefPresentation.trainRow` / `fuelRow` / `recoverRow`).
struct BriefRowContent: Equatable, Sendable {
    enum Pillar: Equatable, Sendable { case train, fuel, recover }

    let pillar: Pillar
    /// "Train", "Fuel", "Recover".
    let label: String
    /// "6.7–10.7", "2,395", "22:00–22:30", or "–" without one.
    let value: String
    /// "of 21", "kcal"; `nil` without a value.
    let unit: String?
    /// Train and Recover; `nil` for Fuel.
    let ruler: BriefRulerContent?
    /// Fuel's three macros; empty hides them (no plan).
    let macros: [MacroContent]
    /// "Deficit halved today".
    let tag: String?
    /// "+250 kcal vs yesterday's plan".
    let delta: String?
    /// The lines under the graphic, each its own line ("2.4 so far · below the range"; "No fuel plan yet", the setup line).
    let captions: [String]
    /// A link under the captions ("Check in"); drawn only when the row gets an action.
    let actionTitle: String?
    /// The row's one sentence: "Train. Strain target 6.7 to 10.7 of 21. 2.4 so far, below the range."
    let accessibilityLabel: String
}

/// Label leading and value trailing on one baseline (from AX1 the label above the value), 6 under it the graphic, 8 under
/// that the caption lines. `action` draws `actionTitle` as a link (a 44 pt target, text height in layout) and offers it to VoiceOver as a custom action.
struct BriefRow: View {
    nonisolated static let graphicGap: CGFloat = 6, captionGap: CGFloat = 8

    private let content: BriefRowContent
    private let action: (() -> Void)?

    init(_ content: BriefRowContent, action: (() -> Void)? = nil) {
        self.content = content
        self.action = action
    }

    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    // MARK: Ryft light (ADR 0031)

    /// Brief section 97:533 / 97:607 / 97:624 inside its 12 pt padding: the header row (97:534), 8 pt to the graphic (the
    /// ruler with its scale 97:537, or the macro table 97:611), then the captions. The card draws the 1 pt top rule.
    private var ryftBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            BriefValueHeader(label: content.label, value: content.value, unit: content.unit)
            if let ruler = content.ruler {
                Group {
                    if content.pillar == .train {
                        RyftTrainRuler(content: ruler)
                    } else {
                        BriefRuler(content: ruler, followingGap: hasFooter ? Self.captionGap : nil)
                    }
                }
                .padding(.top, Self.ryftGraphicGap)
            }
            if !content.macros.isEmpty {
                MacroCells(macros: content.macros)
                    .padding(.top, Self.ryftGraphicGap)
            }
            ryftFooter
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
        .modifier(OptionalAccessibilityAction(title: shownAction, action: action))
    }

    /// Kopf → Lineal / Makros: 8 (97:533 and 97:607, `gap-[8px]`).
    nonisolated static let ryftGraphicGap: CGFloat = 8

    @ViewBuilder private var ryftFooter: some View {
        if content.tag != nil || content.delta != nil {
            TagAndDelta(tag: content.tag, delta: content.delta)
                .padding(.top, Self.captionGap)
        }
        if !content.captions.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(content.captions.enumerated()), id: \.offset) { _, caption in
                    Text(verbatim: caption)
                        .ryftType(.bodySmall)
                        .foregroundStyle(Theme.Ryft.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, Self.captionGap)
        }
        if let title = shownAction, let action {
            Button(action: action) { Text(verbatim: title) }
                .buttonStyle(RyftCompactLinkStyle())
                .padding(.top, Self.captionGap)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var existingBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            BriefValueHeader(label: content.label, value: content.value, unit: content.unit)
            graphic
            footer
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
        .modifier(OptionalAccessibilityAction(title: shownAction, action: action))
    }

    private var shownAction: String? { action == nil ? nil : content.actionTitle }
    private var hasFooter: Bool { !content.captions.isEmpty || shownAction != nil || content.tag != nil || content.delta != nil }

    @ViewBuilder private var graphic: some View {
        if let ruler = content.ruler {
            BriefRuler(content: ruler, followingGap: hasFooter ? Self.captionGap : nil)
                .padding(.top, Self.graphicGap)
        }
        if !content.macros.isEmpty {
            MacroCells(macros: content.macros)
                .padding(.top, Self.graphicGap)
        }
    }

    @ViewBuilder private var footer: some View {
        if content.tag != nil || content.delta != nil {
            TagAndDelta(tag: content.tag, delta: content.delta)
                .padding(.top, Self.captionGap)
        }
        if !content.captions.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(content.captions.enumerated()), id: \.offset) { _, caption in
                    Text(verbatim: caption)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, Self.captionGap)
        }
        if let title = shownAction, let action {
            Button(action: action) { Text(verbatim: title) }
                .buttonStyle(CompactLinkStyle())
                .padding(.top, Self.captionGap)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// `.ryftLink()`'s look (callout, `textPrimary`, underlined at 50 %, pressed 60 %) at the text's own height: the 44 pt
/// target is the hit shape around it, not layout, so "Check in" adds no visible height under the captions.
private struct CompactLinkStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.ryft(.callout))
            .foregroundStyle(InlineLink.ink)
            .underline(true, pattern: .solid, color: InlineLink.ink.opacity(InlineLink.underlineOpacity))
            .fixedSize(horizontal: false, vertical: true)
            .contentShape(MinimumTargetShape())
            .opacity(configuration.isPressed ? InlineLink.pressedOpacity : 1)
    }
}

/// A Ryft text link at its own height: Body Small in `forest` (text links, tokens.md), underlined; the 44 pt target is the
/// hit shape around it, so it adds no visible height.
struct RyftCompactLinkStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .underline()
            .ryftType(.bodySmall)
            .foregroundStyle(Theme.Ryft.forest)
            .fixedSize(horizontal: false, vertical: true)
            .contentShape(MinimumTargetShape())
            .opacity(configuration.isPressed ? InlineLink.pressedOpacity : 1)
    }
}

/// A label and a number with its unit (`NeutralTile`'s value line): one baseline below AX1, the label above from AX1.
struct BriefValueHeader: View {
    let label: String
    let value: String
    let unit: String?

    @Environment(\.isRyftTodaySheet) private var isRyftTodaySheet
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .title2) private var valueSize: CGFloat = NeutralTile.valueSize
    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// Brief Kopf 97:534: the label Utility Caps `muted` (97:535) and the value Body `ink` (97:536) at opposite ends on one
    /// baseline; the unit Utility `muted` as typed (a unit never takes caps, type.md). From AX1 the label above the value.
    @ViewBuilder private var ryftBody: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) {
                ryftLabel
                ryftValue
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Ryft.space(2)) {
                ryftLabel
                Spacer(minLength: 0)
                ryftValue
            }
        }
    }

    private var ryftLabel: some View {
        Text(verbatim: label)
            .ryftType(isRyftTodaySheet ? .body : .utilityCaps)
            .foregroundStyle(isRyftTodaySheet ? Theme.Ryft.ink : Theme.Ryft.muted)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var ryftValue: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Ryft.grid) {
            Text(verbatim: value)
                .ryftType(.body)
                .foregroundStyle(Theme.Ryft.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let unit {
                Text(verbatim: unit)
                    .ryftType(.utility)
                    .foregroundStyle(Theme.Ryft.muted)
                    .fixedSize()
            }
        }
    }

    @ViewBuilder private var existingBody: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) {
                labelText
                valueLine
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Metrics.itemSpacing) {
                labelText
                Spacer(minLength: 0)
                valueLine
            }
        }
    }

    private var labelText: some View {
        Text(verbatim: label)
            .font(.ryft(.label))
            .foregroundStyle(Theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var valueLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: NeutralTile.unitGap) {
            Text(verbatim: value)
                .font(.ryftNumber(size: valueSize, weight: .light))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                // A number is never cut: in a narrow column at a large size it gets smaller instead.
                .minimumScaleFactor(0.6)
            if let unit {
                Text(verbatim: unit)
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize()
            }
        }
    }
}

/// The tag and the delta: one line when they fit (below AX1), else each on its own line.
private struct TagAndDelta: View {
    let tag: String?
    let delta: String?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            stacked
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 8) { parts }
                    .fixedSize(horizontal: true, vertical: false)
                stacked
            }
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 6) { parts }
    }

    @Environment(\.usesRyftScope) private var designRyft

    @ViewBuilder private var parts: some View {
        if designRyft {
            ryftParts
        } else {
            existingParts
        }
    }

    @ViewBuilder private var ryftParts: some View {
        if let tag { OutlineTag(tag) }
        if let delta {
            Text(verbatim: delta)
                .ryftType(.bodySmall)
                .foregroundStyle(Theme.Ryft.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var existingParts: some View {
        if let tag { OutlineTag(tag) }
        if let delta {
            Text(verbatim: delta)
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A named VoiceOver action when there is one.
struct OptionalAccessibilityAction: ViewModifier {
    let title: String?
    let action: (() -> Void)?

    func body(content: Content) -> some View {
        if let title, let action {
            content.accessibilityAction(named: Text(verbatim: title), action)
        } else {
            content
        }
    }
}

// MARK: - previews (dark only; Mara and Jonas from the contract's fixtures, the rest from the other fixtures)

/// Every row state of design-spec §16, from the mapper on the mock briefs.
private struct BriefRowPreviewBoard: View {
    enum Group { case train, fuel, recover }
    let group: Group

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                Card { BriefRow(row, action: row.actionTitle == nil ? nil : {}) }
            }
        }
    }

    private var rows: [BriefRowContent] {
        func p(_ s: MockCoach.Scenario, sofar: Double?? = .none) -> CoachBriefPresentation {
            MockCoach.presentation(s, strainSoFar: sofar, locale: locale)
        }
        switch group {
        case .train:
            return [p(.jonas).trainRow,                 // below
                    p(.mara).trainRow,                  // inside
                    p(.guardrail).trainRow,             // above
                    p(.mara, sofar: .some(nil)).trainRow, // not scored
                    p(.stale).trainRow,                 // stale
                    p(.paused).trainRow,                // no range: paused
                    p(.nullRecovery).trainRow,          // no range: no recovery, Check in
                    p(.calibrating).trainRow,           // no range: calibrating
                    MockCoach.presentation(MockCoach.noRangeBrief, strainSoFar: nil, locale: locale).trainRow]
        case .fuel:
            return [p(.mara).fuelRow, p(.jonas).fuelRow, p(.paused).fuelRow, p(.noFoodLog).fuelRow, p(.notSetUp).fuelRow]
        case .recover:
            return [p(.mara).recoverRow, MockCoach.presentation(MockCoach.noWindowBrief, strainSoFar: nil, locale: locale).recoverRow]
        }
    }
}

private func rowBoard(_ group: BriefRowPreviewBoard.Group, typeSize: DynamicTypeSize = .large,
                      locale: Locale = MockCoach.locale) -> some View {
    ScrollView {
        DarkPreview { BriefRowPreviewBoard(group: group) }
    }
    .background(Theme.background)
    .environment(\.locale, locale)
    .environment(\.dynamicTypeSize, typeSize)
}

#Preview("BriefRow · Ryft light") {
    ScrollView {
        VStack(alignment: .leading, spacing: 16) {
            BriefRowPreviewBoard(group: .train)
            BriefRowPreviewBoard(group: .fuel)
        }
        .padding(20)
    }
    .environment(\.locale, MockCoach.locale)
    .ryftDesignPreview()
}

#Preview("BriefRow · Train") { rowBoard(.train) }
#Preview("BriefRow · Fuel") { rowBoard(.fuel) }
#Preview("BriefRow · Recover") { rowBoard(.recover) }
#Preview("BriefRow · Fuel · German") { rowBoard(.fuel, locale: Locale(identifier: "de")) }
#Preview("BriefRow · Train · AX3") { rowBoard(.train, typeSize: .accessibility3) }
#Preview("BriefRow · Fuel · AX3") { rowBoard(.fuel, typeSize: .accessibility3) }
#Preview("BriefRow · Recover · AX3") { rowBoard(.recover, typeSize: .accessibility3) }
