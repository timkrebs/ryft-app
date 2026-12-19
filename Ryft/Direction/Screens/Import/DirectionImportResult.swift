import SwiftUI

struct DirectionImportResult: View {
    let progressTitle: String
    let progressNote: String
    let recalculate: String
    let duplicateAction: String

    struct Count: Identifiable {
        let title: String
        var id: String { title }
        let value: String
        var detail: String?
        var hint: String?
        var action: (() -> Void)?
    }

    struct Progress {
        let fraction: Double
        let summary: String
        let spoken: String
    }

    var progress: Progress?
    var counts: [Count] = []
    var recalculating = false
    var duplicates: String?
    var duplicateNames: [String] = []
    var importDuplicates: (() -> Void)?
    var received: DirectionImportAction?
    @State private var expanded = false

    @Environment(\.locale) private var locale

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                tile
                if let progress {
                    DirectionImportLabel(progressTitle, .headline)
                    DirectionImportLabel(progress.summary, .label).foregroundStyle(DirectionColor.muted)
                    Capsule().fill(DirectionColor.hairline)
                        .overlay(alignment: .leading) {
                            GeometryReader { proxy in
                                Capsule().fill(DirectionColor.carbon).frame(width: proxy.size.width * progress.fraction)
                            }
                        }
                        .frame(height: DirectionSurfaceMetrics.stageTrackHeight)
                        .accessibilityElement()
                        .accessibilityLabel(Text(String(progressTitle)))
                        .accessibilityValue(Text(String(progress.spoken)))
                        .accessibilityIdentifier("import.progress")
                } else {
                    DirectionImportLabel(DirectionDetailFormat.text("import_finished", locale: locale), .headline)
                        .accessibilityIdentifier("import.result").accessibilityAddTraits(.isHeader)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, DirectionSpacing.titlePadding)
        }
        if progress != nil {
            DirectionImportStyle.note(progressNote)
        } else {
            totals
            if recalculating { DirectionImportStyle.note(recalculate) }
            if let duplicates, let importDuplicates { duplicateCard(duplicates, action: importDuplicates) }
            if let received { DirectionImportStyle.secondary(received.title, action: received.perform) }
        }
    }

    private var tile: some View {
        ZStack {
            if progress == nil {
                DirectionIconView(.check, size: DirectionControlMetrics.mark)
            } else {
                Circle().strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.icon)
                    .overlay {
                        Circle().inset(by: DirectionStroke.icon / 2).trim(from: 0, to: 0.25)
                            .stroke(DirectionColor.sleep, lineWidth: DirectionStroke.icon).rotationEffect(.degrees(-90))
                    }
                    .frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
            }
        }
        .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea)
        .background(progress == nil ? DirectionSurfaceMetrics.recoveryTint : DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityHidden(true)
    }

    private var totals: some View {
        DirectionCard {
            VStack(spacing: 0) {
                ForEach(counts) { count in
                    if count.id != counts.first?.id { DirectionImportStyle.divider }
                    let row = DirectionImportRow(title: count.title, detail: count.detail) {
                        DirectionImportLabel(count.value, .bodyM).foregroundStyle(DirectionColor.muted)
                    }
                    .accessibilityElement(children: .combine)
                    if let action = count.action {
                        Button(action: action) { row }
                            .buttonStyle(.plain)
                            .accessibilityHint(Text(String(count.hint ?? "")))
                            .accessibilityIdentifier("import.openPlan")
                    } else {
                        row
                    }
                }
            }
        }
    }

    private func duplicateCard(_ title: String, action: @escaping () -> Void) -> some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                Button { expanded.toggle() } label: {
                    DirectionImportLabel(title, .bodyM).frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("import.duplicatesFound")
                if expanded {
                    ForEach(duplicateNames.indices, id: \.self) { index in DirectionImportLabel(duplicateNames[index], .label) }
                }
                DirectionImportStyle.secondary(duplicateAction, action: action)
                    .accessibilityIdentifier("import.importDuplicates")
            }
            .padding(DirectionSpacing.controlPadding)
        }
    }
}

#if DEBUG
#Preview("Result") {
    DirectionImportFlow(step: 6, title: "Import training data", close: {}) {
        DirectionImportResult(
            progressTitle: "Import progress",
            progressNote: "You can close this.",
            recalculate: "Past strain on these days is being recalculated. It may take a minute to show.",
            duplicateAction: "Import these too",
            progress: .init(fraction: 0.67, summary: "4 of 6 workouts · Plan: done", spoken: "67 percent"))
    }.directionPresented()
}

#Preview("Done") {
    DirectionImportFlow(step: 6, title: "Import training data", close: {},
                        primary: .init(title: "Open history", identifier: "import.openHistory", perform: {}),
                        quiet: .init(title: "Done", identifier: "import.done", perform: {})) {
        DirectionImportResult(progressTitle: "Import progress", progressNote: "You can close this.",
                              recalculate: "Past strain on these days is being recalculated. It may take a minute to show.",
                              duplicateAction: "Import these too", counts: [.init(title: "Workouts imported", value: "5")],
                              recalculating: true)
    }.directionPresented()
}
#endif
