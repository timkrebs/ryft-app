import SwiftUI
import UniformTypeIdentifiers

extension View {
    func directionImportPresentations(_ importer: ImportCoordinator, active: Bool) -> some View {
        let presented = importer.flow
        return fullScreenCover(item: Binding<ImportFlowModel?>(get: {
            guard active, let flow = importer.flow, importer.owns(flow) else { return nil }
            return flow
        }, set: { value in
            if active, importer.flow === presented { importer.flow = value }
        })) { model in
            DirectionLiveImport(model: model, importer: importer)
                .id(ObjectIdentifier(model))
                .directionPresented().hydrationScanSurface().presentedRoot()
        }
        .sheet(isPresented: Binding(get: { active && importer.showsUnavailable },
                                    set: { if active { importer.showsUnavailable = $0 } })) {
            DirectionLiveImportUnavailable { importer.showsUnavailable = false }
                .directionPresented().hydrationScanSurface().presentedRoot()
        }
    }
}

struct DirectionLiveImportUnavailable: View {
    let close: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        let message = DirectionImportAdapter.wording(
            "RYFT can't import training files for your account right now. The file wasn't read or changed.", locale: locale)
        DirectionImportUnavailable(message: message, close: close)
    }
}

struct DirectionLiveImport: View {
    @Bindable var model: ImportFlowModel
    let importer: ImportCoordinator
    @Environment(\.locale) private var locale

    var body: some View {
        if importer.owns(model) {
            let dialog = DirectionImportDialog.pending(model, in: importer)
            NavigationStack(path: $model.path) {
                page(.pick)
                    .navigationDestination(for: ImportFlowModel.Step.self) { page($0) }
            }
            .interactiveDismissDisabled(model.step != .pick)
            .onChange(of: model.canDiscardSavedJob) { _, allowed in
                if !allowed, model.confirmsDiscardJob { model.confirmsDiscardJob = false }
            }
            .fileImporter(isPresented: $model.showsPicker, allowedContentTypes: [.commaSeparatedText, .plainText],
                          allowsMultipleSelection: true) { result in
                Task { if importer.owns(model) { await model.picked(result) } }
            }
            .sheet(item: Binding(get: { DirectionImportDialog.pending(model, in: importer) },
                                 set: { if $0 == nil { dialog?.cancel(model, in: importer) } })) { choice in
                Group {
                    if DirectionImportDialog.pending(model, in: importer) == choice {
                        choice.contents(model, in: importer, locale: locale)
                    }
                }
                .directionPresented().presentedRoot()
            }
            .analyticsScreen(.trainImport)
        }
    }

    private func page(_ step: ImportFlowModel.Step) -> some View {
        DirectionImportPage(adapter: DirectionImportAdapter(model: model, step: step, locale: locale, ownsFlow: { importer.owns(model) }))
            .toolbar(.hidden, for: .navigationBar)
            .navigationBarBackButtonHidden(step == .result)
            .modifier(ImportBackSwipe(allowed: step != .result && !model.isStarting))
    }
}

/// The one page the stack is displaying. The page keeps transient sheet state and uncommitted edits.
struct DirectionImportPage: View {
    let adapter: DirectionImportAdapter
    @State private var matches = DirectionImportMatches()
    @State private var detail: ImportSessionPreview?

    var body: some View {
        let model = adapter.model
        if adapter.step == .result {
            page.modifier(ImportResultPresentation(model: model, isCurrent: { adapter.current }))
        } else if adapter.step == .preview {
            page.sheet(item: $detail) { preview in
                Group {
                    if adapter.current {
                        adapter.session(preview) { detail = nil }
                    }
                }
                .directionPresented().presentedRoot()
            }
        } else {
            page
        }
    }

    private var page: some View {
        DirectionImportFlow(step: adapter.step.rawValue, title: adapter.title, back: adapter.back, close: adapter.close,
                            primary: adapter.primary, quiet: adapter.quiet, reason: adapter.reason) {
            switch adapter.state {
            case .pick: adapter.pick
            case .detected, .unsupported: adapter.detected
            case .choose: adapter.choose
            case .map:
                adapter.map(matches)
                    .sheet(item: $matches.target) { item in
                        matches.contents(item, adapter: adapter).directionPresented().presentedRoot()
                    }
            case .preview: adapter.preview { detail = $0 }
            case .result, .done, .fallback: adapter.result
            }
        }
    }
}

@MainActor
struct DirectionImportAdapter {
    enum State: Equatable { case pick, detected, unsupported, choose, map, preview, result, done, fallback }

    let model: ImportFlowModel
    let step: ImportFlowModel.Step
    let locale: Locale
    let ownsFlow: () -> Bool

    /// Reuse Localizable for the original import's wording, including in a hosted German environment.
    static func wording(_ key: String.LocalizationValue, locale: Locale) -> String {
        let language = locale.language.languageCode?.identifier
        let bundle = language.flatMap { Bundle.main.path(forResource: $0, ofType: "lproj") }.flatMap(Bundle.init(path:)) ?? .main
        return String(localized: key, bundle: bundle, locale: locale)
    }

    func wording(_ key: String.LocalizationValue) -> String { Self.wording(key, locale: locale) }

    var current: Bool { ownsFlow() && model.step == step }

    var state: State {
        switch step {
        case .pick: return .pick
        case .detected:
            if case .notSupported = model.detection.state { return .unsupported }
            return .detected
        case .choose: return .choose
        case .map: return .map
        case .preview: return .preview
        case .result:
            if case .paused? = model.job?.phase { return .fallback }
            if model.job?.isFinished == true { return model.job?.hasRejected == true ? .fallback : .done }
            return .result
        }
    }

    var title: String {
        switch step {
        case .pick, .detected, .result: wording("Import training data")
        case .map: wording("Match exercises")
        case .choose: wording("What to import")
        case .preview: wording("Preview")
        }
    }

    var back: (() -> Void)? {
        guard step != .pick, step != .result else { return nil }
        return {
            guard current, !model.isStarting, !model.path.isEmpty else { return }
            model.path.removeLast()
        }
    }

    func close() {
        guard current, !model.isStarting else { return }
        if step == .result { model.close() } else { model.cancel() }
    }

    func pickFiles() {
        guard current, !model.isReading else { return }
        model.chooseFiles()
    }

    var primary: DirectionImportAction? {
        let next = wording("Continue")
        switch state {
        case .pick:
            return .init(title: wording("Choose files"), identifier: "import.choose", enabled: !model.isReading, perform: pickFiles)
        case .detected:
            let detection = model.detection
            if !detection.canContinue, detection.state != .reading, detection.state != .mixedApps {
                return .init(title: wording("Choose another file"), identifier: "import.chooseAnother", perform: pickFiles)
            }
            return .init(title: next, identifier: "import.continue", enabled: detection.canContinue) {
                if current { model.continueFromDetected() }
            }
        case .choose:
            return .init(title: next, identifier: "import.continue", enabled: model.selectionBlock == nil) {
                if current { model.continueFromChoose() }
            }
        case .map:
            return .init(title: next, identifier: "import.continue", enabled: model.libraryState == .ready && model.mapping?.leftToCheck == 0) {
                if current { model.continueFromMap() }
            }
        case .preview:
            if model.buildState == .ready, model.isAlreadyImported {
                return .init(title: wording("Done"), identifier: "import.done", perform: {
                    if current, model.buildState == .ready, model.isAlreadyImported { model.finish(.close) }
                })
            }
            let keep = !model.uploadsAvailable && model.buildState == .ready
            let title = keep ? wording("Keep on this iPhone") : model.totals.map(ImportPreviewSummary.importTitle) ?? wording("Import")
            let disclosure = keep ? wording("RYFT can keep this import on your iPhone and upload it when importing is switched on for your account.") : nil
            return .init(title: title, identifier: keep ? "import.keep" : "import.import", enabled: model.canImport, busy: model.isStarting,
                         disclosure: disclosure) {
                Task { await start() }
            }
        case .done:
            return .init(title: wording("Open history"), identifier: "import.openHistory") {
                if current, state == .done { model.openHistory() }
            }
        case .unsupported, .result, .fallback: return nil
        }
    }

    func start() async {
        guard current, step == .preview, model.canImport else { return }
        await model.startImport()
    }

    var quiet: DirectionImportAction? {
        switch state {
        case .done:
            return .init(title: wording("Done"), identifier: "import.done") {
                if current, state == .done { model.done() }
            }
        default: return nil
        }
    }

    var reason: String? {
        switch step {
        case .choose:
            switch model.selectionBlock {
            case .nothingSelected: return wording("Turn on at least one to continue.")
            case .emptyRange: return wording("Widen the range or turn history off.")
            case nil: break
            }
        case .map:
            if model.libraryState == .ready, let left = model.mapping?.leftToCheck, left > 0 {
                return wording("\(left) left to check.")
            }
        case .preview where model.startRefused, .result where model.blockedByRunningJob && model.job?.isFinished == false:
            return wording("An import is in progress. Finish it before starting another.")
        default: break
        }
        return nil
    }
}

#if DEBUG
#Preview("Live import unavailable") {
    DirectionLiveImportUnavailable(close: {}).directionPresented()
}

private struct ImportCoverPreview: View {
    @Environment(ScreenModels.self) private var screens

    var body: some View {
        Color.clear.importPresentations(screens.importer).onAppear { screens.importer.start() }
    }
}

#Preview("Live import cover") {
    ImportCoverPreview().previewEnvironment(.preview(flags: [.designDirection: true, .trainImport: true]))
}

#Preview("Live import") {
    DirectionImportPage(adapter: .init(model: ImportMockData.flow(.choose), step: .choose,
                                       locale: .init(identifier: "en"), ownsFlow: { true }))
        .previewEnvironment().directionPresented()
}
#endif
