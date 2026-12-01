import SwiftUI

enum ConfidenceKind { case measured, estimated, missing }

struct ConfidenceMark: View {
    private let kind: ConfidenceKind
    @ScaledMetric(relativeTo: .caption) private var scaledSize: CGFloat = 12

    init(_ kind: ConfidenceKind) { self.kind = kind }

    var body: some View {
        let size = min(20, scaledSize)
        ZStack(alignment: .leading) {
            switch kind {
            case .measured:
                Circle().fill(Theme.textPrimary)
            case .estimated:
                Rectangle()
                    .fill(Theme.textPrimary)
                    .frame(width: size / 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .clipShape(Circle())
                Circle().strokeBorder(Theme.textPrimary, lineWidth: 1.5)
            case .missing:
                Circle().strokeBorder(Theme.textTertiary, lineWidth: 1.5)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A confidence word and three counts. The caller decides which observations count toward each mark.
struct ConfidenceLine: View {
    enum Level { case high, medium, low }
    enum Style { case standard, inline }

    struct Counts: Equatable {
        var measured: Int
        var estimated: Int
        var missing: Int
    }

    private let level: Level
    private let counts: Counts
    private let label: Text
    private let style: Style
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    init(_ level: Level, counts: Counts, label: Text = Text("Confidence"), style: Style = .standard) {
        self.level = level
        self.counts = counts
        self.label = label
        self.style = style
    }

    var body: some View {
        Group {
            switch style {
            case .standard:
                VStack(alignment: .leading, spacing: 6) {
                    label
                        .font(.ryft(.label))
                        .foregroundStyle(Theme.textSecondary)
                    wordLabel
                    if typeSize.isAccessibilitySize {
                        stackedCounts
                    } else {
                        ViewThatFits(in: .horizontal) {
                            countLine.fixedSize(horizontal: true, vertical: false)
                            stackedCounts
                        }
                    }
                }
            case .inline:
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 6) {
                        wordLabel
                        inlineCounts
                    }
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 16) {
                            wordLabel
                            countLine
                        }
                            .fixedSize(horizontal: true, vertical: false)
                        VStack(alignment: .leading, spacing: 6) {
                            wordLabel
                            inlineCounts
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(Text(verbatim: String(localized: "\(word). \(measured), \(estimated), \(missing).", locale: locale)))
    }

    private var word: String {
        switch level {
        case .high: String(localized: "High", locale: locale)
        case .medium: String(localized: "Medium", locale: locale)
        case .low: String(localized: "Low", locale: locale)
        }
    }

    private var wordLabel: some View {
        Text(verbatim: word)
            .font(.ryft(.headline))
            .foregroundStyle(Theme.textPrimary)
    }

    private var measured: String { String(localized: "\(counts.measured) measured", locale: locale) }
    private var estimated: String { String(localized: "\(counts.estimated) estimated", locale: locale) }
    private var missing: String { String(localized: "\(counts.missing) missing", locale: locale) }

    private var stackedCounts: some View { VStack(alignment: .leading, spacing: 6) { marks } }
    private var countLine: some View { HStack(spacing: 16) { marks } }

    private var inlineCounts: some View {
        ViewThatFits(in: .horizontal) {
            countLine.fixedSize(horizontal: true, vertical: false)
            stackedCounts
        }
    }

    @ViewBuilder private var marks: some View {
        mark(.measured, measured, counts.measured)
        mark(.estimated, estimated, counts.estimated)
        mark(.missing, missing, counts.missing)
    }

    private func mark(_ kind: ConfidenceKind, _ words: String, _ count: Int) -> some View {
        HStack(spacing: 4) {
            ConfidenceMark(kind)
            Text(verbatim: style == .standard ? words : count.formatted(.number.locale(locale)))
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

private struct ConfidenceLinePreview: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
            Card { ConfidenceLine(.high, counts: .init(measured: 4, estimated: 0, missing: 0)) }
            Card { ConfidenceLine(.medium, counts: .init(measured: 3, estimated: 1, missing: 0)) }
            Card { ConfidenceLine(.low, counts: .init(measured: 1, estimated: 1, missing: 2)) }
            Card { ConfidenceLine(.low, counts: .init(measured: 0, estimated: 0, missing: 0)) }
            Card { ConfidenceLine(.medium, counts: .init(measured: 3, estimated: 1, missing: 0), style: .inline) }
        }
    }
}

#Preview("ConfidenceLine") { DarkPreview { ConfidenceLinePreview() } }
#Preview("ConfidenceLine · German") {
    DarkPreview { ConfidenceLinePreview() }.environment(\.locale, Locale(identifier: "de_DE"))
}
#Preview("ConfidenceLine · AX3") {
    ScrollView { DarkPreview { ConfidenceLinePreview() } }.environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("ConfidenceLine · light") {
    ConfidenceLinePreview().padding(20).frame(width: 390).background(Theme.background).preferredColorScheme(.light)
}

private struct ConfidenceMarkPreview: View {
    var body: some View {
        Card {
            HStack(spacing: 16) {
                ConfidenceMark(.measured)
                ConfidenceMark(.estimated)
                ConfidenceMark(.missing)
            }
        }
    }
}

#Preview("ConfidenceMark") { DarkPreview { ConfidenceMarkPreview() } }
#Preview("ConfidenceMark · AX3") {
    DarkPreview { ConfidenceMarkPreview() }.environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("ConfidenceMark · light") {
    ConfidenceMarkPreview().padding(20).frame(width: 390).background(Theme.background).preferredColorScheme(.light)
}
