import Foundation
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveImportTests {
    private func flow(_ harness: ImportUploadHarness) -> ImportFlowModel {
        let store = harness.persistence
        let library = TrainLibrary.preview(store: store, outbox: .preview(store: store), enrolled: false)
        return ImportFlowModel(deps: .init(
            library: library, mappings: ImportMappingStore(env: harness.env), uploader: harness.uploader,
            clock: harness.clock, zone: ImportBuildFixture.berlin, account: { harness.account },
            isOnline: { harness.connectivity.isOnline }, aliases: { ExerciseAliases.bundled },
            checkExisting: { _ in .unchecked }, announce: { _ in }))
    }

    private func page(_ model: ImportFlowModel, owner: ImportCoordinator? = nil) -> DirectionImportAdapter {
        .init(model: model, step: model.step, locale: Locale(identifier: "en_US"), ownsFlow: { owner?.owns(model) ?? true })
    }

    @Test func everyRegisteredExportThroughTheDirectionSteps() async throws {
        let fixtures: [ImportFormatID: [String]] = [.alphaProgression: ["ap-plans", "ap-workouts"]]
        #expect(Set(TrainImportFormats.all.map(\.id)) == Set(fixtures.keys))
        for format in TrainImportFormats.all {
            let names = try #require(fixtures[format.id])
            let harness = ImportUploadHarness(clock: TestClock(now: ImportBuildFixture.now))
            let model = flow(harness)
            #expect(page(model).state == .pick)
            page(model).primary?.perform()
            #expect(model.showsPicker)
            model.showsPicker = false
            await model.receive([.init(name: "notes.csv", result: .success(ImportMockData.garbage))])
            #expect(page(model).state == .unsupported)
            #expect(page(model).primary == nil)
            await model.receive(try names.map { .init(name: "\($0).csv", result: .success(try ImportFixture.data($0))) })
            let detected = page(model)
            #expect(detected.state == .detected)
            #expect(model.detection.bundle?.format == format.id)
            let next = try #require(detected.primary)
            next.perform()
            next.perform()
            #expect(model.path == [.detected, .choose])
            #expect(page(model).state == .choose)
            page(model).primary?.perform()
            await model.mappingTask?.value
            #expect(page(model).state == .map)
            let mapping = try #require(model.mapping)
            for row in mapping.rows { model.choose(row.id, ImportBuildFixture.exercise(row.source.name)) }
            page(model).primary?.perform()
            await model.buildTask?.value
            let preview = page(model)
            #expect(preview.state == .preview)
            #expect(model.totals?.plans == 1)
            #expect(model.totals?.sessions == 6)
            #expect(harness.requests.isEmpty)
            let hold = RequestHold()
            harness.live.trainImportSource.beforeImport = { await hold.wait() }
            await preview.start()
            await preview.start()
            #expect(page(model).state == .result)
            #expect(harness.jobs().count == 1)
            #expect(page(model).quiet == nil)
            hold.release()
            await harness.uploader.resume()
            #expect(page(model).state == .done)
            #expect(harness.requests.flatMap(\.sessionIDs).count == 6)
            #expect(!model.confirmsDiscardJob)
            var finish: ImportFlowModel.Finish?
            model.onFinish = { finish = $0 }
            page(model).primary?.perform()
            #expect(finish == .openHistory)
        }
    }

    @Test func discardCannotRetractAnInFlightRequest() async throws {
        let harness = ImportUploadHarness(clock: TestClock(now: ImportBuildFixture.now))
        let hold = RequestHold()
        defer { hold.release() }
        harness.live.trainImportSource.finishesCancelledRequests = true
        harness.live.trainImportSource.beforeImport = { await hold.wait() }
        let importer = ImportCoordinator(env: harness.env, library: ImportCoordinatorTests().library, uploader: harness.uploader,
                                         showStrain: {}, openRoute: { _ in })
        harness.gate = .gate(.consentRequired)
        try #require(await harness.run(ImportUploadPlan(sessions: ImportUploadHarness.sessions(1))))
        importer.resume()
        let model = try #require(importer.flow)
        let id = try #require(model.savedJobID)
        model.confirmsDiscardJob = true
        let dialog = try #require(DirectionImportDialog.pending(model, in: importer))
        harness.gate = nil
        let upload = Task { await harness.uploader.resume() }
        try #require(await eventually { hold.waiting == 1 })
        #expect(model.job?.phase == .uploading)
        #expect(DirectionImportDialog.pending(model, in: importer) == nil)
        await dialog.confirm(model, in: importer)
        #expect(importer.flow === model && !model.discardFailed)
        #expect(page(model).quiet == nil)
        #expect(!harness.uploader.discard(savedJob: id))
        #expect(harness.uploader.isRunning && harness.jobs().map(\.id) == [id])

        // Even a new pass that stops at the gate cannot retract the first request.
        harness.uploader.pauseForFlag()
        harness.gate = .gate(.consentRequired)
        await harness.uploader.resume()
        try #require(model.job?.phase == .paused(.gated(.gate(.consentRequired))))
        #expect(!model.canDiscardSavedJob && DirectionImportDialog.pending(model, in: importer) == nil)
        #expect(!harness.uploader.discard(savedJob: id))
        #expect(harness.jobs().map(\.id) == [id])
        hold.release()
        await upload.value
        #expect(model.job?.phase == .finished)
        #expect(harness.requests.count == 1 && model.job?.sessions.done == 1)
    }

    @Test func closeAndDiscardSetupPreserveTheOfflineJob() async throws {
        let harness = ImportUploadHarness(online: false, clock: TestClock(now: ImportBuildFixture.now))
        let model = flow(harness)
        await model.receive([.init(name: "plans.csv", result: .success(try ImportFixture.data("ap-plans")))])
        page(model).primary?.perform()
        #expect(await harness.run(ImportUploadPlan(sessions: ImportUploadHarness.sessions(1))))
        let saved = try #require(harness.jobs().first?.id)
        var finishes: [ImportFlowModel.Finish] = []
        model.onFinish = { finishes.append($0) }
        page(model).close()
        #expect(model.confirmsDiscard && model.selection != nil && !model.files.isEmpty)
        #expect(finishes.isEmpty)
        model.discard()
        #expect(finishes == [.close])
        #expect(harness.jobs().map(\.id) == [saved])
        #expect(harness.requests.isEmpty)
    }

    @Test func refusedStartKeepsTheDraftAndTheEarlierJob() async throws {
        let harness = ImportUploadHarness(online: false, clock: TestClock(now: ImportBuildFixture.now))
        let model = flow(harness)
        await model.receive([.init(name: "plans.csv", result: .success(try ImportFixture.data("ap-plans")))])
        page(model).primary?.perform()
        page(model).primary?.perform()
        await model.mappingTask?.value
        let rows = try #require(model.mapping?.rows)
        for row in rows { model.choose(row.id, ImportBuildFixture.exercise(row.source.name)) }
        page(model).primary?.perform()
        await model.buildTask?.value
        let plan = try #require(model.build?.plans.first)
        model.setPlanName("My plan", for: plan)
        #expect(await harness.run(ImportUploadPlan(sessions: ImportUploadHarness.sessions(1))))
        let saved = try #require(harness.jobs().first?.id)
        await page(model).start()
        #expect(page(model).state == .preview && page(model).reason != nil)
        #expect(model.planName(plan) == "My plan" && model.canImport)
        #expect(harness.jobs().map(\.id) == [saved])
        #expect(harness.requests.isEmpty)
    }

    @Test func pausedAndRejectedJobsUseTheExistingControls() {
        for status in [MockTrainImport.offline, MockTrainImport.partlyDone] {
            let model = ImportMockData.flow(.result, uploader: ImportMockData.uploader(status))
            let result = page(model)
            #expect(result.state == .fallback)
            #expect(result.primary == nil && result.quiet == nil && result.back == nil)
        }
    }

    @Test func disabledImportShowsOnlyUnavailable() async throws {
        let rig = ImportCoordinatorTests()
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.designDirection: true, .trainImport: false])
        let importer = rig.coordinator(env)
        let url = try rig.csv()
        #expect(await importer.open([url]))
        #expect(importer.showsUnavailable && importer.flow == nil)
        #expect(importer.uploader.status == nil && api.trainImportSource.requests.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func signOutInvalidatesEvenACapturedAction() async throws {
        let rig = ImportCoordinatorTests()
        let env = AppEnvironment.test(flags: [.designDirection: true, .trainImport: true])
        let importer = rig.coordinator(env)
        #expect(await importer.open([try rig.csv()]))
        let model = try #require(importer.flow)
        let detected = page(model, owner: importer)
        #expect(detected.current)
        let next = try #require(detected.primary)
        await env.auth.signOut()
        #expect(!detected.current)
        next.perform()
        #expect(model.selection == nil)
        await importer.accountChanged(signedIn: false)
        #expect(importer.flow == nil && importer.replacement == nil && importer.waitingFileName == nil)
    }

    @Test func oldFinishCannotCloseTheNewSetup() async throws {
        let rig = ImportCoordinatorTests()
        let importer = rig.coordinator(.test(flags: [.designDirection: true, .trainImport: true]))
        importer.start()
        let first = try #require(importer.flow)
        #expect(await importer.open([try rig.csv()]))
        await importer.replaceCurrent()
        let second = try #require(importer.flow)
        first.finish(.openHistory)
        #expect(importer.owns(second) && !importer.owns(first))
        #expect(rig.opened.routes.isEmpty)
    }

    @Test func flagOffKeepsBothLegacyPresentations() throws {
        let importer = ImportCoordinatorTests().coordinator(.test(flags: [.designDirection: false]))
        #expect(!importer.usesDirection)
        let source = try DirectionSources.read("Ryft/Features/Train/Import/ImportFlowView.swift")
        let branch = try #require(try DirectionSources.slice(in: source, startingAt: "func importPresentations"))
        #expect(branch.bare.contains("if importer.usesDirection"))
        #expect(try DirectionSources.contains(#"else\s*\{\s*legacyImportPresentations\("#, in: branch.bare))
        let old = try #require(try DirectionSources.slice(in: source, startingAt: "func legacyImportPresentations"))
        #expect(old.bare.contains("ImportFlowView(model: $0)"))
        #expect(old.bare.contains("ImportUnavailableSheet()"))
    }
}
