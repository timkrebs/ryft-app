import SwiftUI

struct DirectionImportPick: View {
    let headline: String
    let description: String
    let plansTitle: String
    let workoutsTitle: String
    let instruction: String
    var reading: [String] = []
    struct Problem {
        let message: String
        let retry: String
        let identifier: String
    }

    var problems: [Problem] = []
    let choose: () -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
            DirectionImportLabel(headline, .titleLarge)
                .accessibilityAddTraits(.isHeader)
            DirectionImportLabel(description, .bodyM)
                .foregroundStyle(DirectionColor.muted)
        }
        .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
        .padding(.vertical, DirectionOnboardingMetrics.smallGap)
        DirectionCard {
            VStack(spacing: 0) {
                if reading.isEmpty {
                    slot(plansTitle)
                    DirectionImportStyle.divider
                    slot(workoutsTitle)
                } else {
                    ForEach(reading.indices, id: \.self) { index in
                        DirectionImportRow(title: reading[index], icon: .doc) { ProgressView() }
                    }
                }
            }
        }
        DirectionImportStyle.note(instruction)
        ForEach(problems.indices, id: \.self) { index in
            let problem = problems[index]
            DirectionImportStyle.note(problem.message).accessibilityIdentifier(problem.identifier)
            DirectionImportStyle.secondary(problem.retry, action: choose)
        }
    }

    private func slot(_ title: String) -> some View {
        Button(action: choose) {
            DirectionImportRow(title: title, detail: DirectionDetailFormat.text("import_not_chosen", locale: locale), icon: .doc) {
                DirectionIconView(.plus).accessibilityHidden(true)
            }
        }
        .buttonStyle(.plain)
    }
}

enum DirectionImportDetectedData {
    struct File: Identifiable {
        let id: Int
        let name: String
        let detail: String
    }

    struct Summary {
        let source: String
        let plans: String?
        let workouts: String?
        let spoken: String
    }
}

struct DirectionImportDetected<Warnings: View>: View {
    let filesTitle: String
    let addFile: String
    let removeFile: String
    var summary: DirectionImportDetectedData.Summary?
    var unsupported: String?
    var caption: String?
    var files: [DirectionImportDetectedData.File] = []
    var reading = false
    var notices: [String] = []
    var addTitle: String?
    var zone: String?
    let choose: () -> Void
    let remove: (Int) -> Void
    @ViewBuilder let warnings: () -> Warnings

    @Environment(\.locale) private var locale

    var body: some View {
        if let unsupported {
            DirectionCard {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    DirectionIconView(.info, size: DirectionControlMetrics.mark)
                        .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea)
                        .background(DirectionColor.strain.opacity(DirectionSurfaceMetrics.factorTileOpacity),
                                    in: RoundedRectangle(cornerRadius: 14))
                        .accessibilityHidden(true)
                    DirectionImportLabel(DirectionDetailFormat.text("import_unsupported", locale: locale), .headline)
                        .accessibilityIdentifier("import.unsupported").accessibilityAddTraits(.isHeader)
                    DirectionImportLabel(unsupported, .bodyM)
                    if let caption { DirectionImportLabel(caption, .label).foregroundStyle(DirectionColor.muted) }
                    DirectionPrimaryButton("import_another", action: choose).accessibilityIdentifier("import.chooseAnother")
                }
                .padding(.horizontal, 20).padding(.vertical, DirectionSpacing.titlePadding)
            }
        } else if let summary {
            DirectionCard {
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.valueChevronGap) {
                    DirectionImportLabel(summary.source, .headline)
                    if let plans = summary.plans { DirectionImportLabel(plans, .bodyM) }
                    if let workouts = summary.workouts { DirectionImportLabel(workouts, .bodyM).foregroundStyle(DirectionColor.muted) }
                }
                .padding(.horizontal, DirectionControlMetrics.textInset).padding(.vertical, DirectionSpacing.controlPadding)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(summary.spoken)))
            .accessibilityIdentifier("import.summary")
        }
        ForEach(notices.indices, id: \.self) { index in DirectionImportStyle.note(notices[index]) }
        if let addTitle { DirectionImportStyle.secondary(addTitle, action: choose) }
        if reading {
            DirectionCard {
                VStack(spacing: 0) {
                    ForEach(files) { file in DirectionImportRow(title: file.name, detail: file.detail, icon: .doc) { ProgressView() } }
                }
            }
        } else if !files.isEmpty {
            fileList
        }
        warnings()
        if let zone { DirectionImportStyle.note(zone) }
    }

    private var fileList: some View {
        Group {
            DirectionImportStyle.section(filesTitle)
            DirectionCard {
                VStack(spacing: 0) {
                    ForEach(files) { file in
                        DirectionImportRow(title: file.name, detail: file.detail, icon: .doc) {
                            Button { remove(file.id) } label: {
                                DirectionIconView(.x).foregroundStyle(DirectionColor.muted)
                                    .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(String(removeFile)))
                            .accessibilityValue(Text(String(file.name)))
                            .padding(.trailing, -DirectionSurfaceMetrics.tileGap)
                        }
                        DirectionImportStyle.divider
                    }
                    Button(action: choose) {
                        DirectionImportRow(title: addFile, icon: .plus) { EmptyView() }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("import.addFile")
                }
            }
        }
    }
}

struct DirectionImportUnavailable: View {
    let message: String
    let close: () -> Void
    @State private var height: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.locale) private var locale

    var body: some View {
        GeometryReader { proxy in
            contents.environment(\.directionSheetHitArea, DirectionImportStyle.sheetHitArea(width: proxy.size.width))
        }
        .presentationDetents([.height(max(303 - 34, height))])
        .presentationCornerRadius(DirectionQuickAddMetrics.corner)
        .presentationBackground { Color.clear.directionDimmedSheet(in: Rectangle()) }
        .presentationDragIndicator(size.isAccessibilitySize ? .visible : .hidden)
        .accessibilityAction(.escape, close)
    }

    private var contents: some View {
        ScrollView {
            VStack(spacing: DirectionSurfaceMetrics.tileGap) {
                if size.isAccessibilitySize {
                    DirectionCircleButton(closeLabel: "close", action: close)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, DirectionSpacing.controlPadding)
                        .padding(.top, DirectionSpacing.cardPadding)
                    DirectionImportLabel(DirectionDetailFormat.text("import_unavailable_title", locale: locale), .titleSheet)
                        .padding(.horizontal, DirectionSpacing.titlePadding)
                        .accessibilityAddTraits(.isHeader)
                } else {
                    DirectionSheetHeader("import_unavailable_title", close: close)
                        .padding(.bottom, DirectionSurfaceMetrics.iconGap)
                }
                DirectionImportLabel(message, .bodyLParagraph)
                    .padding(.horizontal, DirectionSpacing.controlPadding)
                DirectionSecondaryButton("workout_done", action: close)
                    .accessibilityIdentifier("import.unavailable.ok")
                    .padding(.horizontal, DirectionSpacing.controlPadding)
            }
            .padding(.bottom, DirectionSpacing.titlePadding)
            .onGeometryChange(for: CGFloat.self) { ceil($0.size.height) } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .foregroundStyle(DirectionColor.carbon)
    }
}

#if DEBUG
#Preview("Pick") {
    DirectionImportFlow(step: 1, title: "Import training data", close: {}) {
        DirectionImportPick(
            headline: "Import a plan and your workout history",
            description: "Choose the CSV files exported from Alpha Progression: the plans file, the workouts file, or both.",
            plansTitle: "Plans file",
            workoutsTitle: "Workouts file",
            instruction: "Save the files from the other app to Files, then choose them here.",
            choose: {})
    }.directionPresented()
}

#Preview("Detected") {
    DirectionImportFlow(step: 2, title: "Import training data", back: {}, close: {}) {
        DirectionImportDetected(
            filesTitle: "Files",
            addFile: "Add another file",
            removeFile: "Remove file",
            files: [.init(id: 1, name: "plans.csv", detail: "1 plan · 2 days")], choose: {}, remove: { _ in }) {}
    }.directionPresented()
}

#Preview("Not supported") {
    DirectionImportFlow(step: 2, title: "Import training data", back: {}, close: {}) {
        DirectionImportDetected(filesTitle: "Files", addFile: "Add another file", removeFile: "Remove file",
                                unsupported: "“notes.csv” doesn’t look like an export.", choose: {}, remove: { _ in }) {}
    }.directionPresented()
}

#Preview("Unavailable") {
    DirectionImportUnavailable(
        message: "RYFT can’t import training files for your account right now.",
        close: {}).background(DirectionColor.cloud).directionPresented()
}
#endif
