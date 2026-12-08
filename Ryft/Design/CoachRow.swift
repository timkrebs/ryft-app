// One slice of the brief as a tile (RFT-171, design-spec §10): Fitness (the strain range), Nutrition (the fuel plan) or Sleep
// (the window), for the screens that show one pillar. `NeutralTile`'s anatomy (radius 22, padding 14 / 16 / 12, `surface`),
// not a glow tile; the whole tile is one button that opens the Why sheet at the slice's section.
import SwiftUI

struct CoachRowContent: Equatable, Sendable {
    enum Slice: String, Equatable, Sendable { case fitness, nutrition, sleep }

    /// What a tap opens: the Why sheet at the slice's section, or, for Nutrition without a plan (`CoachBrief.setupEntry`),
    /// "Set up your coach" or the consent screen (consent missing and agreeing can help:
    /// `ConsentState.policyConsentCanHelp`).
    enum Opens: Equatable, Sendable { case why, setup, consent }

    let slice: Slice
    /// "Today's brief · Ease" (a no-break space before the "·", so a wrap never starts a line with it), or stale
    /// "From yesterday · Sun 17 Jan".
    let kicker: String
    /// "6.7–10.7", "2,900", "21:15–21:45", or "–".
    let value: String
    let unit: String?
    /// Fitness and Sleep: compact, no labels, no needle (Strain's hero ruler is right above the Fitness row).
    let ruler: BriefRulerContent?
    /// Nutrition: the three macros on one wrapping line.
    let macros: [MacroContent]
    /// What the value is, the first caption: "Strain range", "Fuel plan", "Sleep window"; nil on an empty slice ("–").
    let noun: String?
    let tag: String?
    /// "12.4 so far · in the range", "Need 8:15 · wake 06:30", the delta line, or the slice's empty line(s).
    let captions: [String]
    /// "Today's brief, Ease. Strain range 6.7 to 10.7 of 21. 2.4 so far, below the range."
    let accessibilityLabel: String
    /// "Opens how today was decided", or "Opens your consent".
    let accessibilityHint: String
    var opens: Opens = .why
}

/// A coach row as a page places it (Fitness, Nutrition, Sleep): its words and what its tap does. The tab owns the sheet,
/// the page only lays the row out, so pages stay values for previews and hosted tests.
struct CoachRowSlot {
    let content: CoachRowContent
    let open: () -> Void
}

struct CoachRow: View {
    private let content: CoachRowContent
    private let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.appEnvironment) private var env

    init(_ content: CoachRowContent, action: @escaping () -> Void) {
        self.content = content
        self.action = action
    }

    var body: some View {
        Button {
            if content.opens == .why { env.analytics.track(.coachAction(.recommendationOpened)) }
            action()
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: content.kicker)
                        .font(.ryft(.label))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .imageScale(.small)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                }
                valueLine.padding(.top, NeutralTile.labelGap)
                if let ruler = content.ruler {
                    BriefRuler(content: ruler, followingGap: content.captions.isEmpty ? nil : BriefRow.captionGap)
                        .padding(.top, BriefRow.graphicGap)
                }
                if !content.macros.isEmpty {
                    // One wrapping line; one macro per line at the accessibility sizes (design-spec §5, AX3).
                    let layout = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                        : AnyLayout(FlowLayout(spacing: Theme.Metrics.itemSpacing, lineSpacing: 4))
                    layout {
                        ForEach(Array(content.macros.enumerated()), id: \.offset) { _, macro in
                            HStack(spacing: 6) {
                                MacroMark(macro.kind)
                                MacroValue(macro: macro)
                            }
                        }
                    }
                    .padding(.top, BriefRow.graphicGap)
                }
                // The noun first, then the tag, then the other captions: each on its own line (AX3 too).
                if let noun = content.noun {
                    Text(verbatim: noun)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, BriefRow.captionGap)
                }
                if let tag = content.tag {
                    OutlineTag(tag).padding(.top, BriefRow.captionGap)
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
                    // Under the noun with no tag between: the caption stack's own line gap.
                    .padding(.top, content.noun != nil && content.tag == nil ? 2 : BriefRow.captionGap)
                }
            }
            .multilineTextAlignment(.leading)
            .padding(NeutralTile.padding)
            .frame(maxWidth: .infinity, minHeight: NeutralTile.height, alignment: .topLeading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: NeutralTile.radius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: NeutralTile.radius, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
        .accessibilityHint(Text(verbatim: content.accessibilityHint))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("coach.row.\(content.slice.rawValue)")
    }

    private var valueLine: some View {
        // The value line of a brief row, without a label (the kicker is the label).
        BriefValueOnly(value: content.value, unit: content.unit)
    }
}

/// The 24 Light number and its unit, leading.
private struct BriefValueOnly: View {
    let value: String
    let unit: String?

    @ScaledMetric(relativeTo: .title2) private var valueSize: CGFloat = NeutralTile.valueSize

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: NeutralTile.unitGap) {
            Text(verbatim: value)
                .font(.ryftNumber(size: valueSize, weight: .light))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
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

// MARK: - previews (dark only)

/// The row states of steps 3–5 design-spec §10: Fitness in / below / above / not scored / stale / paused / no range,
/// Nutrition plan / halved / rest-day delta / not counted / no plan (setup, consent), Sleep window / no window.
private struct CoachRowPreviewBoard: View {
    let slice: CoachRowContent.Slice
    @Environment(\.locale) private var locale

    private var rows: [CoachRowContent] {
        func row(_ s: MockCoach.Scenario, strainSoFar: Double?? = .none) -> CoachRowContent {
            MockCoach.presentation(s, strainSoFar: strainSoFar, locale: locale).coachRow(slice)
        }
        func row(_ brief: CoachBrief) -> CoachRowContent {
            MockCoach.presentation(brief, strainSoFar: nil, locale: locale).coachRow(slice)
        }
        switch slice {
        case .fitness:
            return [row(.mara), row(.jonas), row(.guardrail), row(.mara, strainSoFar: .some(nil)), row(.stale), row(.paused),
                    row(.calibrating)]
        case .nutrition:
            return [row(.mara), row(.jonas), row(MockCoach.restDayBrief), row(.noFoodLog), row(.notSetUp), row(.stale)]
        case .sleep:
            return [row(.mara), row(.jonas), row(MockCoach.noWindowBrief)]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, content in
                CoachRow(content) {}
            }
        }
    }
}

private func coachRowPreview(_ slice: CoachRowContent.Slice, locale: Locale = MockCoach.locale,
                             ax3: Bool = false) -> some View {
    ScrollView { DarkPreview { CoachRowPreviewBoard(slice: slice) } }
        .background(Theme.background)
        .environment(\.locale, locale)
        .environment(\.dynamicTypeSize, ax3 ? .accessibility3 : .large)
}

#Preview("CoachRow · Fitness") { coachRowPreview(.fitness) }
#Preview("CoachRow · Fitness · AX3") { coachRowPreview(.fitness, ax3: true) }
#Preview("CoachRow · Fitness · German") { coachRowPreview(.fitness, locale: Locale(identifier: "de_DE")) }
#Preview("CoachRow · Nutrition") { coachRowPreview(.nutrition) }
#Preview("CoachRow · Nutrition · AX3") { coachRowPreview(.nutrition, ax3: true) }
#Preview("CoachRow · Nutrition · German") { coachRowPreview(.nutrition, locale: Locale(identifier: "de_DE")) }
#Preview("CoachRow · Sleep") { coachRowPreview(.sleep) }
#Preview("CoachRow · Sleep · AX3") { coachRowPreview(.sleep, ax3: true) }
#Preview("CoachRow · Sleep · German") { coachRowPreview(.sleep, locale: Locale(identifier: "de_DE")) }
#Preview("CoachRow · German · AX3") {
    coachRowPreview(.nutrition, locale: Locale(identifier: "de_DE"), ax3: true)
}
