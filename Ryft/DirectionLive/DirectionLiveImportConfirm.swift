import SwiftUI

/// A confirmation belongs to the flow and, for destructive operations, to one file delivery or saved job.
enum DirectionImportDialog: Hashable, Identifiable {
    case setup
    case replace(Int)
    case saved(UUID?)

    var id: Self { self }

    @MainActor static func pending(_ model: ImportFlowModel, in importer: ImportCoordinator) -> Self? {
        guard importer.owns(model) else { return nil }
        if model.step == .result {
            guard model.confirmsDiscardJob, model.canDiscardSavedJob, model.jobToDiscard == model.savedJobID else { return nil }
            return .saved(model.jobToDiscard)
        }
        if importer.replacement != nil { return .replace(importer.replacementRevision) }
        return model.confirmsDiscard ? .setup : nil
    }

    @MainActor func cancel(_ model: ImportFlowModel, in importer: ImportCoordinator) {
        guard Self.pending(model, in: importer) == self else { return }
        switch self {
        case .setup: model.confirmsDiscard = false
        case .replace: importer.keepCurrent()
        case .saved:
            model.confirmsDiscardJob = false
        }
    }

    @MainActor func confirm(_ model: ImportFlowModel, in importer: ImportCoordinator) async {
        guard Self.pending(model, in: importer) == self, !model.isStarting else { return }
        switch self {
        case .setup:
            model.confirmsDiscard = false
            model.discard()
        case let .replace(revision):
            await importer.replaceCurrent(model, revision: revision)
        case let .saved(id):
            model.discardFailed = id.map { model.discardJob($0) } != true
        }
    }

    @MainActor func contents(_ model: ImportFlowModel, in importer: ImportCoordinator, locale: Locale) -> DirectionImportConfirm {
        func words(_ key: String.LocalizationValue) -> String { DirectionImportAdapter.wording(key, locale: locale) }
        let cancel = { self.cancel(model, in: importer) }
        let act: () -> Void = { Task { await confirm(model, in: importer) } }
        switch self {
        case .setup:
            return DirectionImportConfirm(
                title: words("Discard this import?"),
                message: words("RYFT forgets what it read from the file and your choices here. The file itself is not changed."),
                destructive: .init(title: words("Discard"), identifier: "import.discard", perform: act),
                cancelTitle: words("Keep going"), cancel: cancel)
        case let .replace(revision):
            let busy = importer.replacingRevision == revision
            return DirectionImportConfirm(
                title: words("Replace the import you're setting up?"),
                message: words("You're in the middle of another import. Opening this file starts over."),
                destructive: .init(title: words("Replace"), identifier: "import.replace", enabled: !busy, busy: busy, perform: act),
                cancelTitle: words("Keep current"), cancel: cancel, failure: importer.replacementFailure)
        case .saved:
            return DirectionImportConfirm(
                title: words("Discard the saved import?"),
                message: words("Nothing more is uploaded from it. Anything already imported stays in RYFT. The file itself is not changed."),
                destructive: .init(title: words("Discard"), identifier: "import.discardJob.confirm", perform: act),
                cancelTitle: words("Cancel"), cancel: cancel,
                failure: model.discardFailed ? words("RYFT couldn't save this change, so it's back as it was.") : nil)
        }
    }
}
