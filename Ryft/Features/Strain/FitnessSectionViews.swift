import SwiftUI

struct FitnessLoadSection: View {
    let load: FitnessLoad

    var body: some View {
        VStack(alignment: .leading, spacing: StrainLayout.listTitleGap) {
            Text("Training load", comment: "Fitness section heading for cardio and muscular training load.")
                .ryftLabelStyle()
                .accessibilityAddTraits(.isHeader)
            explanation(load.explanation)
            row(load.cardio, label: load.cardioLabel, identifier: "fitness.load.cardio")
            row(load.muscular, label: load.muscularLabel, identifier: "fitness.load.muscular")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("fitness.load")
    }

    @ViewBuilder
    private func row(_ part: FitnessLoad.Part, label: String, identifier: String) -> some View {
        switch part {
        case .band(let band):
            Card {
                VStack(alignment: .leading, spacing: StrainLayout.listTitleGap) {
                    Text(verbatim: label).ryftLabelStyle()
                    Text(verbatim: band.display)
                        .font(.ryft(.metric))
                        .foregroundStyle(Theme.textPrimary)
                    Text(verbatim: band.status)
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textPrimary)
                    if let zone = RulerScale.zone(lo: band.low, hi: band.high) {
                        RulerScale(range: 0...max(band.acute, zone.upperBound, 1), value: band.acute, zone: zone,
                                   tickCount: RulerScale.Ticks.today, size: .compact,
                                   accessibilityLabel: Text(verbatim: band.accessibilityLabel),
                                   accessibilityValue: Text(verbatim: band.accessibilityValue), reduceMotion: true)
                            .accessibilityHidden(true)
                    }
                    if let guide = band.guide { explanation(guide) }
                    if let comparison = band.comparison { explanation(comparison) }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: band.accessibilityLabel))
            .accessibilityValue(Text(verbatim: band.accessibilityValue))
            .accessibilityIdentifier(identifier)
        case .building(let days, let needed):
            NeutralTile(Text(verbatim: label),
                        value: Text("\(days) of \(needed) days", comment: "Days with data out of the training-load baseline minimum."),
                        note: Text("Building your baseline", comment: "Training load is gathering enough days of data."))
                .accessibilityIdentifier(identifier)
        case .unavailable:
            NeutralTile(Text(verbatim: label), value: Text("–", comment: "A training load value is unavailable."),
                        accessibilityValue: Text("Not available", comment: "VoiceOver value for an unavailable training load."))
                .accessibilityIdentifier(identifier)
        }
    }
}

struct FitnessCardioSection: View {
    let cardio: FitnessCardio
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: StrainLayout.tileSpacing))
            : AnyLayout(HStackLayout(alignment: .top, spacing: StrainLayout.tileSpacing))
        VStack(alignment: .leading, spacing: StrainLayout.listTitleGap) {
            Text("Cardio fitness", comment: "Fitness section heading for VO₂ max and heart-rate recovery.")
                .ryftLabelStyle()
                .accessibilityAddTraits(.isHeader)
            layout {
                if let tile = cardio.vo2max { metric(tile, identifier: "fitness.cardio.vo2max") }
                if let tile = cardio.hrr { metric(tile, identifier: "fitness.cardio.hrr") }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("fitness.cardio")
    }

    private func metric(_ tile: FitnessCardio.Tile, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: StrainLayout.listTitleGap) {
            NeutralTile(Text(verbatim: tile.accessibilityLabel), value: Text(verbatim: tile.value),
                        unit: Text(verbatim: tile.unit), note: tile.delta.map { Text(verbatim: $0) },
                        accessibilityValue: Text(verbatim: tile.accessibilityValue))
                .accessibilityIdentifier(identifier)
            explanation(tile.explanation)
                .accessibilityHidden(true)
        }
    }
}

struct FitnessMusclesSection: View {
    let muscles: FitnessMuscles
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: StrainLayout.listTitleGap) {
            Text("Muscles", comment: "Fitness section heading for muscle freshness.")
                .ryftLabelStyle()
                .accessibilityAddTraits(.isHeader)
            explanation(muscles.explanation)
            if !muscles.front.isEmpty {
                group(Text("Front muscles", comment: "Heading for the front muscle freshness rows."), rows: muscles.front)
            }
            if !muscles.back.isEmpty {
                group(Text("Back muscles", comment: "Heading for the back muscle freshness rows."), rows: muscles.back)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("fitness.muscles")
    }

    private func group(_ title: Text, rows: [FitnessMuscles.Row]) -> some View {
        Card {
            VStack(alignment: .leading, spacing: StrainLayout.tileSpacing) {
                title.ryftLabelStyle()
                    .accessibilityAddTraits(.isHeader)
                ForEach(rows) { row($0) }
            }
        }
    }

    private func row(_ row: FitnessMuscles.Row) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: StrainLayout.listTitleGap))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: StrainLayout.tileSpacing))
        return layout {
            Text(verbatim: row.accessibilityLabel)
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(verbatim: row.state)
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textSecondary)
            Text(verbatim: row.freshness)
                .font(.ryft(.callout))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: row.accessibilityLabel))
        .accessibilityValue(Text(verbatim: row.accessibilityValue))
        .accessibilityIdentifier("fitness.muscle.\(row.muscle.rawValue)")
    }
}

private func explanation(_ text: String) -> some View {
    Text(verbatim: text)
        .font(.ryft(.caption))
        .foregroundStyle(Theme.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
}

#Preview("Training load · building", traits: .sizeThatFitsLayout) {
    DarkPreview {
        if let load = FitnessSections(detail: MockData.fitnessNewAccount).load {
            FitnessLoadSection(load: load)
        }
    }
}

#Preview("Cardio fitness · VO₂ max only", traits: .sizeThatFitsLayout) {
    DarkPreview {
        let score = DailyScore(day: MockData.todayScore.day, vo2max: 47.5)
        if let cardio = FitnessSections(detail: DayDetail(score: score, sleep: nil, workouts: [])).cardio {
            FitnessCardioSection(cardio: cardio)
        }
    }
}

#Preview("Cardio fitness · HR recovery only", traits: .sizeThatFitsLayout) {
    DarkPreview {
        let score = DailyScore(day: MockData.todayScore.day, hrrBpm: 33.5)
        if let cardio = FitnessSections(detail: DayDetail(score: score, sleep: nil, workouts: [])).cardio {
            FitnessCardioSection(cardio: cardio)
        }
    }
}

#Preview("Muscles") {
    ScrollView {
        DarkPreview {
            if let muscles = FitnessSections(detail: MockData.todayDetail).muscles {
                FitnessMusclesSection(muscles: muscles)
            }
        }
    }
    .background(Theme.background)
    .preferredColorScheme(.dark)
}

#Preview("Fitness sections · AX5") {
    let sections = FitnessSections(detail: MockData.todayDetail)
    ScrollView {
        DarkPreview {
            VStack(spacing: StrainLayout.sectionGap) {
                if let load = sections.load { FitnessLoadSection(load: load) }
                if let cardio = sections.cardio { FitnessCardioSection(cardio: cardio) }
                if let muscles = sections.muscles { FitnessMusclesSection(muscles: muscles) }
            }
        }
    }
    .background(Theme.background)
    .preferredColorScheme(.dark)
    .environment(\.dynamicTypeSize, .accessibility5)
}
