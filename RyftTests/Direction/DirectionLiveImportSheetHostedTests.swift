import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveImportSheetHostedTests {
    enum Frame: String, CaseIterable {
        case session = "258-3566"
        case match = "258-3682"
        case custom = "258-3836"
        case actions = "258-3965"
        case setup = "258-4113"
        case replace = "258-4224"
        case saved = "258-4325"

        var control: String {
            switch self {
            case .session: "import.sheet.close"
            case .match: "exercise.custom"
            case .custom: "customExercise.save"
            case .actions: "import.match.skip"
            case .setup: "import.discard"
            case .replace: "import.replace"
            case .saved: "import.discardJob.confirm"
            }
        }

        @MainActor func model() -> ImportFlowModel {
            switch self {
            case .session: ImportMockData.previewFlow()
            case .replace: ImportMockData.flow(.choose, enrolled: false)
            case .saved: ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.savedOnPhone))
            default: ImportMockData.flow(.map)
            }
        }
    }

    @Test(arguments: Frame.allCases) func germanAX5(_ frame: Frame) async throws {
        try await check(frame, german: true)
    }

    @Test(arguments: Frame.allCases) func englishDefault(_ frame: Frame) async throws {
        try await check(frame, german: false)
    }

    @Test func closingMidSetupShowsTheDirectionConfirmation() async throws {
        let importer = ImportCoordinatorTests().coordinator(.test(clock: TestClock(now: ImportBuildFixture.now),
                                                                  flags: [.designDirection: true, .trainImport: true], online: false))
        await importer.receive([.init(name: "plan.csv", result: .success(ImportMockData.plans))])
        let model = try #require(importer.flow)
        model.continueFromDetected()
        let selection = model.selection
        let live = DirectionLiveImport(model: model, importer: importer).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, live) { window in
            try await window.wait("Setup page") { window.nodes().contains { $0.identifier == "import.step.3" } }
            let close = try #require(window.nodes().first { $0.identifier == "import.cancel" })
            try #require(close.activate())
            try await window.wait("Direction discard setup") {
                window.presentedNodes()?.contains { $0.identifier == "import.discard" } == true
            }
            let keep = try #require(window.presentedNodes()?.first { $0.identifier == "import.confirm.cancel" })
            try #require(keep.activate())
            try await window.wait("Return to setup") { window.presentedView == nil }
            #expect(importer.flow === model && model.selection == selection && model.step == .choose)
        }
    }

    private func check(_ frame: Frame, german: Bool) async throws {
        let locale = Locale(identifier: german ? "de_DE" : "en_US")
        let lines = DirectionLiveImportHostedTests.Lines()
        let model = frame.model()
        let adapter = DirectionImportAdapter(model: model, step: model.step, locale: locale, ownsFlow: { true })
        let importer = ImportCoordinatorTests().coordinator(.test(clock: TestClock(now: ImportBuildFixture.now),
                                                                  flags: [.designDirection: true, .trainImport: true], online: false))
        let matches = DirectionImportMatches()
        if [.actions, .match, .custom].contains(frame) {
            let rows = try #require(model.mapping?.rows)
            let suggestion = rows.first { if case .check = $0.decision { return true }; return false }
            let row = try #require(frame == .match ? rows.first : suggestion ?? rows.first)
            matches.open(frame == .actions ? .actions : frame == .match ? .library : .custom, row: row)
            if frame == .match { matches.query = "press" }
            if frame == .custom, let target = matches.target, let base = model.draft(for: row.id) {
                matches.draft(target, adapter: adapter, base: base).muscle.wrappedValue = .chest
            }
        }
        let content = DirectionImportPage(adapter: adapter).directionPresented()
            .sheet(isPresented: .constant(true)) {
                Group {
                    switch frame {
                    case .session:
                        if let preview = model.build?.sessions.first(where: { $0.session != nil }) {
                            adapter.session(preview, close: {})
                        }
                    case .match, .actions, .custom:
                        if let item = matches.target { matches.contents(item, adapter: adapter) }
                    case .setup: DirectionImportDialog.setup.contents(model, in: importer, locale: locale)
                    case .replace: DirectionImportDialog.replace(0).contents(model, in: importer, locale: locale)
                    case .saved: DirectionImportDialog.saved(nil).contents(model, in: importer, locale: locale)
                    }
                }
                .onPreferenceChange(Text.LayoutKey.self) { lines.record($0) }
                .directionPresented().presentedRoot()
            }
            .environment(\.locale, locale)
            .environment(\.timeZone, ImportBuildFixture.berlin)
        try await HostedWindow.run(width: 393, height: 852, typeSize: german ? .accessibility5 : .large,
                                   category: german ? .accessibilityExtraExtraExtraLarge : .large,
                                   deviceInsets: UIEdgeInsets(top: 52, left: 0, bottom: 34, right: 0), content) { window in
            try await window.wait("Import sheet rendered") {
                lines.labels > 0 && window.presentedNodes()?.contains { $0.identifier == "import.sheet.close" } == true
            }
            try await lines.settle(window)
            #expect(lines.labels > 1)
            #expect(lines.problems.isEmpty, "\(lines.problems)")
            let nodes = try #require(window.presentedNodes())
            var controls = ["import.sheet.close", frame.control]
            if frame == .match { controls += ["import.match.filters", "import.match.clear"] }
            if [.setup, .replace, .saved].contains(frame) { controls.append("import.confirm.cancel") }
            for id in controls {
                let node = try #require(nodes.first { $0.identifier == id })
                #expect(!node.label.isEmpty, "\(id)")
                #expect(node.frame.width >= 44, "\(id) \(node.frame)")
                #expect(node.frame.height >= 44, "\(id) \(node.frame)")
            }
            let bounds = window.window.bounds
            let image = UIGraphicsImageRenderer(bounds: bounds).image { _ in
                window.window.drawHierarchy(in: bounds, afterScreenUpdates: true)
            }
            let suffix = german ? "de-ax5" : "en"
            try HostedShot.write(image, named: "\(frame.rawValue)-\(suffix)")
        }
    }
}
