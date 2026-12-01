import SwiftUI

struct AgeInputRow: View {
    let row: RyftAgeCopy.InputRow
    let input: RyftAgeInput

    @ScaledMetric(relativeTo: .callout) private var titleLineCenter: CGFloat = 9

    var body: some View {
        HStack(alignment: .top, spacing: GroupedListSpec.rowSpacing) {
            ConfidenceMark(mark)
                .alignmentGuide(.top) { $0.height / 2 - titleLineCenter }
            VStack(alignment: .leading, spacing: 2) {
                AgeRowHeading(title: Text(verbatim: row.title), value: Text(verbatim: row.contribution),
                              valueColor: row.kind == .missing ? Theme.textSecondary : Theme.textPrimary)
                if let value = row.value {
                    Text(verbatim: value).font(.ryft(.label)).foregroundStyle(Theme.textSecondary)
                }
                if let note = row.note {
                    Text(verbatim: note).font(.ryft(.caption)).foregroundStyle(Theme.textTertiary)
                }
            }
        }
        .ageRowPadding()
        .groupedRowHairline()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: row.spoken))
        .accessibilityIdentifier("age.row.\(input.rawValue)")
    }

    private var mark: ConfidenceKind {
        switch row.kind {
        case .measured: .measured
        case .estimated: .estimated
        case .missing: .missing
        }
    }
}

struct AgeTogetherRow: View {
    let delta: Double
    @Environment(\.locale) private var locale

    var body: some View {
        let copy = RyftAgeCopy(locale: locale)
        HStack(alignment: .top, spacing: GroupedListSpec.rowSpacing) {
            ConfidenceMark(.missing).hidden()
            AgeRowHeading(title: Text("Together"), value: Text(verbatim: copy.years(delta)),
                          titleStyle: .headline, valueStyle: .headline)
        }
        .ageRowPadding()
        .groupedRowHairline()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Together: \(copy.years(delta, spoken: true))."))
        .accessibilityIdentifier("age.row.together")
    }
}

/// A row's title and reading share a baseline when both fit. At AX sizes the reading sits under the title.
struct AgeRowHeading: View {
    let title: Text
    let value: Text
    var titleStyle: RyftTextStyle = .callout
    var valueStyle: RyftTextStyle = .callout
    var valueColor = Theme.textPrimary

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                stacked
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: GroupedListSpec.rowSpacing) {
                        titleText.fixedSize(horizontal: true, vertical: false)
                        Spacer(minLength: 0)
                        valueText.fixedSize(horizontal: true, vertical: false)
                    }
                    stacked
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var titleText: some View { title.font(.ryft(titleStyle)).foregroundStyle(Theme.textPrimary) }
    private var valueText: some View { value.font(.ryft(valueStyle)).foregroundStyle(valueColor).monospacedDigit() }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 2) {
            titleText
            valueText
        }
    }
}

extension View {
    func ageRowPadding() -> some View {
        fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, GroupedListSpec.rowInset)
            .padding(.vertical, GroupedListSpec.rowSpacing)
    }
}
