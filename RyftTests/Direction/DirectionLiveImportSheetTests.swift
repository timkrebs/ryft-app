import Foundation
import SwiftData
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveImportSheetTests {
    private let locale = Locale(identifier: "en_US")

    private func coordinator(store: Persistence? = nil) -> ImportCoordinator {
        ImportCoordinatorTests().coordinator(.test(clock: TestClock(now: ImportBuildFixture.now),
                                                   flags: [.designDirection: true, .trainImport: true], online: false, persistence: store))
    }

    private func setup(_ importer: ImportCoordinator) async throws -> ImportFlowModel {
        await importer.receive([.init(name: "plans.csv", result: .success(ImportMockData.plans))])
        let model = try #require(importer.flow)
        model.continueFromDetected()
        model.selection?.activePlan = nil
        try #require(model.selection?.plans.isEmpty == false)
        model.selection?.plans[0].isOn = false
        #expect(model.step == .choose)
        return model
    }

    @Test func keepGoingKeepsEveryChoiceAndDiscardClosesOnlyOnce() async throws {
        let importer = coordinator()
        let model = try await setup(importer)
        let page = DirectionImportAdapter(model: model, step: .choose, locale: locale, ownsFlow: { importer.owns(model) })
        let choices = try #require(model.selection)
        let files = model.files
        page.close()
        let sheet = try #require(DirectionImportDialog.pending(model, in: importer))
        #expect(sheet == .setup)
        #expect(sheet.contents(model, in: importer, locale: locale).cancelTitle == "Keep going")
        sheet.cancel(model, in: importer)
        #expect(importer.flow === model && model.selection == choices && model.files == files)
        #expect(DirectionImportDialog.pending(model, in: importer) == nil)
        page.close()
        await sheet.confirm(model, in: importer)
        #expect(importer.flow == nil && model.selection == nil && model.files.isEmpty)
        importer.start()
        let next = try #require(importer.flow)
        await sheet.confirm(model, in: importer)
        #expect(importer.flow === next)
    }

    @Test func failedOrSupersededReplacementLeavesTheEarlierImport() async throws {
        let importer = coordinator()
        let original = try await setup(importer)
        let choices = original.selection
        let files = original.files
        await importer.receive([.init(name: "bad.csv", result: .failure(.unreadable))])
        let failed = try #require(DirectionImportDialog.pending(original, in: importer))
        await failed.confirm(original, in: importer)
        #expect(failed.contents(original, in: importer, locale: locale).failure?.isEmpty == false)
        #expect(importer.flow === original && original.files == files && original.selection == choices)
        failed.cancel(original, in: importer)
        #expect(importer.replacement == nil && importer.replacementFailure == nil)
        let incoming = ImportFileAccess.Loaded(name: "new.csv", result: .success(ImportMockData.workouts))
        await importer.receive([incoming])
        let replacement = try #require(DirectionImportDialog.pending(original, in: importer))
        await failed.confirm(original, in: importer)
        #expect(importer.flow === original)
        replacement.cancel(original, in: importer)
        #expect(importer.flow === original && original.selection == choices && importer.replacement == nil)
        await importer.receive([incoming])
        let latest = try #require(DirectionImportDialog.pending(original, in: importer))
        await latest.confirm(original, in: importer)
        let next = try #require(importer.flow)
        #expect(next !== original && next.step == .detected && next.detection.hasWorkouts)
        #expect(importer.replacement == nil)
        await latest.confirm(original, in: importer)
        #expect(importer.flow === next)
    }

    @Test func oldDialogCannotReplaceANewAccountsFlow() async throws {
        let importer = coordinator()
        let original = try await setup(importer)
        await importer.receive([.init(name: "new.csv", result: .success(ImportMockData.workouts))])
        let sheet = try #require(DirectionImportDialog.pending(original, in: importer))
        await importer.accountChanged(signedIn: false)
        importer.start()
        let next = try #require(importer.flow)
        await sheet.confirm(original, in: importer)
        #expect(importer.flow === next && next.files.isEmpty)
        #expect(DirectionImportDialog.pending(original, in: importer) == nil)
    }

    @Test func savedJobSurvivesCancelAndRefusedDeletionThenDiscardsOffline() async throws {
        let store = HydrationDocumentStore()
        let importer = coordinator(store: store)
        let account = try #require(importer.uploader.currentAccount)
        let plan = ImportUploadPlan(sessions: ImportUploadHarness.sessions(1))
        let started = await importer.uploader.start(plan, account: account, source: .alphaProgression, zone: ImportBuildFixture.berlin,
                                                    duplicatesChecked: true)
        try #require(started)
        await importer.uploader.resume()
        importer.resume()
        let model = try #require(importer.flow)
        let id = try #require(model.savedJobID)
        try #require(model.job?.phase == .paused(.offline))
        func jobs() throws -> [UUID] {
            try ModelContext(store.container).fetch(FetchDescriptor<PendingImport>()).map(\.id)
        }
        model.confirmsDiscardJob = true
        let dialog = try #require(DirectionImportDialog.pending(model, in: importer))
        #expect(dialog == .saved(id))
        dialog.cancel(model, in: importer)
        #expect(try jobs() == [id])
        #expect(!model.confirmsDiscardJob && importer.flow === model)
        model.confirmsDiscardJob = true
        store.refusesWrites = true
        await dialog.confirm(model, in: importer)
        #expect(dialog.contents(model, in: importer, locale: locale).failure == "RYFT couldn't save this change, so it's back as it was.")
        #expect(DirectionImportDialog.pending(model, in: importer) == dialog)
        #expect(importer.flow === model && model.savedJobID == id && importer.uploader.hasUnfinishedJob)
        #expect(try jobs() == [id])
        store.refusesWrites = false
        #expect(store.save())
        #expect(try jobs() == [id])
        await dialog.confirm(model, in: importer)
        #expect(try jobs().isEmpty)
        #expect(importer.flow == nil && importer.uploader.status == nil)
    }

    @Test func bothDraftEntrancesKeepUncommittedInputAndValidateBeforeSaving() throws {
        let model = ImportMockData.flow(.map)
        var owns = true
        let adapter = DirectionImportAdapter(model: model, step: .map, locale: locale, ownsFlow: { owns })
        let matches = DirectionImportMatches()
        let row = try #require(model.mapping?.rows.first)
        let base = try #require(model.draft(for: row.id))
        let actions = matches.actions(row, adapter: adapter)
        actions.createCustom()
        let first = try #require(matches.target)
        let draft = matches.draft(first, adapter: adapter, base: base)
        draft.wrappedValue = CustomExerciseDraft(name: String(repeating: "🏋️", count: 81), kind: .machine, muscle: .chest,
                                                  loadType: .time, unilateral: true)
        matches.save(first, adapter: adapter, base: base)
        #expect(matches.target?.id == first.id && draft.wrappedValue.nameIsTooLong)
        draft.name.wrappedValue = "  My lift  "
        let input = draft.wrappedValue
        matches.target = nil
        actions.chooseAnother()
        #expect(matches.query == row.source.name)
        matches.route = .custom
        let reopened = try #require(matches.target)
        draft.name.wrappedValue = "Late edit"
        #expect(matches.draft(reopened, adapter: adapter, base: base).wrappedValue == input)
        #expect(model.mapping?.row(row.id)?.decision == row.decision)
        owns = false
        matches.save(reopened, adapter: adapter, base: base)
        #expect(model.mapping?.row(row.id)?.decision == row.decision)
        owns = true
        matches.save(reopened, adapter: adapter, base: base)
        #expect(matches.target == nil)
        #expect(model.mapping?.row(row.id)?.draft == ImportCustomDraft(input, base: base))
        #expect(model.job == nil)
    }

    @Test func sessionUsesTheBuiltSetsAndTheFlowZone() throws {
        let model = ImportMockData.previewFlow()
        let preview = try #require(model.build?.sessions.first { $0.session != nil })
        let session = try #require(preview.session)
        let adapter = DirectionImportAdapter(model: model, step: .preview, locale: locale, ownsFlow: { true })
        let detail = adapter.session(preview, close: {})
        #expect(detail.title == ImportPreviewText.dayAndTitle(preview, zone: model.deps.zone, locale: locale))
        #expect(detail.movements.map(\.sets) == session.exercises.map { exercise in
            exercise.sets.map { SetText.short($0, locale: locale) }
        })
        #expect((detail.skipped != nil) == (preview.skippedSetCount > 0))
    }

    @Test func searchAndChoiceUseTheExistingLibrary() throws {
        let model = ImportMockData.flow(.map)
        let library = model.deps.library.exercises
        let exercise = try #require(library.first { !$0.slug.isEmpty && !$0.primaryMuscles.isEmpty })
        let results = AddExerciseSheet.results(in: library, query: "  \(exercise.slug.uppercased()) ", muscle: exercise.primaryMuscles.first,
                                               kind: exercise.kind)
        #expect(results.contains { $0.id == exercise.id })
        let adapter = DirectionImportAdapter(model: model, step: .map, locale: locale, ownsFlow: { true })
        let matches = DirectionImportMatches()
        let row = try #require(model.mapping?.rows.first)
        let actions = matches.actions(row, adapter: adapter)
        actions.open()
        #expect(matches.route == .actions && matches.target?.key == row.id)
        let item = try #require(matches.target)
        let menu = matches.menu(row, item, adapter) { matches.target = nil }
        menu.choose.perform()
        #expect(matches.route == .library)
        let pick = matches.option(exercise, row: row, item: item, adapter: adapter)
        pick.action.perform()
        #expect(model.mapping?.row(row.id)?.exerciseID == exercise.id && matches.target == nil)
        actions.open()
        let next = try #require(matches.target)
        matches.menu(row, next, adapter) { matches.target = nil }.skip.perform()
        pick.action.perform()
        #expect(model.mapping?.row(row.id)?.decision == .skip && matches.target == nil)
    }
}
