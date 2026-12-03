// One slice of the brief as a tile (RFT-171, design-spec §10): Fitness (the strain range), Nutrition (the fuel plan) or Sleep
// (the window), for the screens that show one pillar. `NeutralTile`'s anatomy (radius 22, padding 14 / 16 / 12, `surface`),
// not a glow tile; the whole tile is one button that opens the Why sheet at the slice's section.
import SwiftUI

struct CoachRowContent: Equatable, Sendable {
    enum Slice: Equatable, Sendable { case fitness, nutrition, sleep }

    let slice: Slice
    /// "Today's brief · Ease", or stale "From yesterday · Sun 17 Jan".
    let kicker: String
    /// "6.7–10.7", "2,900", "21:15–21:45", or "–".
    let value: String
    let unit: String?
    /// Fitness and Sleep: compact, no labels; Fitness has no needle (Today's strain is on its own tile).
    let ruler: BriefRulerContent?
    /// Nutrition: the three macros on one wrapping line.
    let macros: [MacroContent]
    let tag: String?
    /// "Sleep need 8:15 · wake 06:30", or the slice's empty line(s).
    let captions: [String]
    /// "Today's brief, Ease. Strain range 6.7 to 10.7 of 21."
    let accessibilityLabel: String
    /// "Opens how today was decided".
    let accessibilityHint: String
}

struct CoachRow: View {
    private let content: CoachRowContent
    private let action: () -> Void

    init(_ content: CoachRowContent, action: @escaping () -> Void) {
        self.content = content
        self.action = action
    }

    var body: some View {
        Button(action: action) {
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
                    FlowLayout(spacing: Theme.Metrics.itemSpacing, lineSpacing: 4) {
                        ForEach(Array(content.macros.enumerated()), id: \.offset) { _, macro in
                            HStack(spacing: 6) {
                                MacroMark(macro.kind)
                                MacroValue(macro: macro)
                            }
                        }
                    }
                    .padding(.top, BriefRow.graphicGap)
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
                    .padding(.top, BriefRow.captionGap)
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

private struct CoachRowPreviewBoard: View {
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach([MockCoach.Scenario.mara, .jonas, .stale], id: \.self) { s in
                let p = MockCoach.presentation(s, locale: locale)
                ForEach([CoachRowContent.Slice.fitness, .nutrition, .sleep], id: \.self) { slice in
                    CoachRow(p.coachRow(slice)) {}
                }
            }
            // Empty slices: no range (calibrating), no plan (not set up), no window.
            CoachRow(MockCoach.presentation(.calibrating, locale: locale).coachRow(.fitness)) {}
            CoachRow(MockCoach.presentation(.notSetUp, locale: locale).coachRow(.nutrition)) {}
            CoachRow(MockCoach.presentation(MockCoach.noWindowBrief, strainSoFar: nil, locale: locale).coachRow(.sleep)) {}
        }
    }
}

#Preview("CoachRow") {
    ScrollView { DarkPreview { CoachRowPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, MockCoach.locale)
}

#Preview("CoachRow · AX3") {
    ScrollView { DarkPreview { CoachRowPreviewBoard() } }
        .background(Theme.background)
        .environment(\.locale, MockCoach.locale)
        .environment(\.dynamicTypeSize, .accessibility3)
}
