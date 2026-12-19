import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Run with -testLanguage de / en for the matching Localizable catalog as well as SwiftUI's locale.
@MainActor
@Suite(.serialized)
struct DirectionLiveImportHostedTests {
    enum Frame: String, CaseIterable {
        case pick = "257-3323"
        case detected = "257-3415"
        case unsupported = "257-3523"
        case choose = "257-3600"
        case map = "257-3720"
        case preview = "257-3844"
        case keep = "preview-keep"
        case paused = "result-paused"
        case rejected = "result-rejected"
        case result = "257-3961"
        case done = "257-4035"
        case unavailable = "258-3438"

        @MainActor func model() -> ImportFlowModel? {
            switch self {
            case .pick: return ImportMockData.flow(.pick)
            case .detected: return ImportMockData.flow(.detected)
            case .unsupported:
                return ImportMockData.flow(.detected, files: [.init(id: 0, name: "notes.csv", status: .failed(.notSupported))])
            case .choose: return ImportMockData.flow(.choose, enrolled: false)
            case .map: return ImportMockData.flow(.map)
            case .preview: return ImportMockData.previewFlow()
            case .keep: return ImportMockData.previewFlow(uploader: ImportMockData.uploader(nil, available: false))
            case .paused: return ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.offline))
            case .rejected: return ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.partlyDone))
            case .result: return ImportMockData.flow(.result, uploader: ImportMockData.uploader(MockTrainImport.uploading))
            case .done:
                var status = MockTrainImport.done
                status.duplicatesFound = [.init(id: ImportBuildFixture.id(1), kind: .session, title: "Upper Body",
                                                date: ImportMockData.now, reason: nil, requestID: nil, blocked: false)]
                return ImportMockData.flow(.result, uploader: ImportMockData.uploader(status))
            case .unavailable: return nil
            }
        }
    }

    /// Check the settled layout. A label can move to a new line or change size after its first measurement.
    final class Lines {
        private var samples: [HostedSettling.Entry] = []
        var labels: Int { samples.count }

        @MainActor func settle(_ window: HostedWindow) async throws {
            try await HostedSettling.untilQuiet(movingSamples: Int(Duration.seconds(6) / HostedSettling.interval)) {
                let nodes = window.presentedNodes() ?? window.nodes()
                return samples + nodes.map { HostedSettling.Entry(label: $0.label, frame: "\($0.frame)") }
            }
        }

        var problems: [String] = []

        func record(_ layouts: Text.LayoutKey.Value) {
            samples = []
            problems = []
            for item in layouts {
                let layout = item.layout
                guard let run = layout.first?.first, let copy = run[DirectionImportCopy.self]?.value,
                      let start = run.characterIndices.first else { continue }
                let starts = layout.compactMap { $0.first?.characterIndices.first }.map { start.distance(to: $0) }
                samples.append(.init(label: copy, frame: "\(starts) truncated: \(layout.isTruncated)"))
                if layout.isTruncated { problems.append("Truncated \(copy)") }
                let characters = Array(copy.utf16)
                for line in layout.dropFirst() {
                    guard let next = line.first?.characterIndices.first else { continue }
                    let offset = start.distance(to: next)
                    guard offset > 0, offset < characters.count,
                          let left = Unicode.Scalar(characters[offset - 1]), let right = Unicode.Scalar(characters[offset]) else { continue }
                    if CharacterSet.letters.contains(left), CharacterSet.letters.contains(right) {
                        problems.append("Mid-word break at \(offset) in \(copy)")
                    }
                }
            }
        }
    }

    @Test(arguments: [true, false]) func legacyPresenterWhenDirectionIsOff(unavailable: Bool) async throws {
        let importer = ImportCoordinatorTests().coordinator(.test(flags: [.designDirection: false, .trainImport: true]))
        let host = Color.clear.importPresentations(importer).onAppear {
            if unavailable { importer.showsUnavailable = true } else { importer.start() }
        }
        try await HostedWindow.run(width: 393, height: 852, host) { window in
            let identifier = unavailable ? "import.unavailable.ok" : "import.choose"
            try await window.wait("Legacy import presentation") {
                window.presentedNodes()?.contains { $0.identifier == identifier } == true
            }
            let nodes = try #require(window.presentedNodes())
            if unavailable {
                #expect(nodes.contains { $0.identifier == identifier && $0.label == String(localized: "OK") })
            } else {
                #expect(nodes.contains { $0.identifier == "import.cancel" })
                #expect(!nodes.contains { $0.identifier == "import.step.1" })
            }
        }
    }

    @Test(arguments: ["en_US", "de_DE"])
    func keepDisclosureStaysAboveThePinnedAction(language: String) async throws {
        let locale = Locale(identifier: language)
        let model = ImportMockData.previewFlow(uploader: ImportMockData.uploader(nil, available: false))
        try #require((model.build?.sessions.count ?? 0) >= 10)
        let page = DirectionImportPage(adapter: .init(model: model, step: .preview, locale: locale, ownsFlow: { true }))
            .directionPresented().environment(\.locale, locale).environment(\.timeZone, ImportBuildFixture.berlin)
        try await HostedWindow.run(width: 375, height: 667, deviceInsets: .init(top: 20, left: 0, bottom: 0, right: 0), page) { window in
            try await window.settle()
            let nodes = window.nodes()
            let keep = try #require(nodes.first { $0.identifier == "import.keep" })
            let disclosure = try #require(nodes.first { $0.identifier == "import.keep.disclosure" })
            let german = language == "de_DE"
            #expect(keep.label == (german ? "Auf diesem iPhone behalten" : "Keep on this iPhone"))
            let expected = german
                ? "RYFT kann diesen Import auf deinem iPhone speichern und übertragen, sobald Importe für dein Konto freigeschaltet sind."
                : "RYFT can keep this import on your iPhone and upload it when importing is switched on for your account."
            #expect(disclosure.label == expected)
            let bounds = window.window.bounds
            #expect(bounds.contains(disclosure.frame) && bounds.contains(keep.frame))
            #expect(disclosure.frame.minY > bounds.midY && disclosure.frame.maxY <= keep.frame.minY)
            #expect(keep.frame.minY - disclosure.frame.maxY <= DirectionSpacing.controlPadding)
        }
    }

    enum Legacy: CaseIterable { case bodyweight, paused, rejected }

    @Test(arguments: Legacy.allCases)
    func legacyTextHasContrastOnItsRenderedCard(state: Legacy) async throws {
        let model: ImportFlowModel
        let label: String
        switch state {
        case .bodyweight:
            model = ImportMockData.flow(.map)
            let row = try #require(model.mapping?.rows.first { $0.source.plusLoads != nil })
            let plus = try #require(row.source.plusLoads)
            model.choose(row.id, MockTrain.dip)
            model.search = row.source.name
            label = BodyweightText.question(name: row.source.name, plus: plus)
        case .paused, .rejected:
            let job = state == .paused ? MockTrainImport.offline : MockTrainImport.partlyDone
            model = ImportMockData.flow(.result, uploader: ImportMockData.uploader(job))
            label = ImportResultText.lead(job.phase, hasRejected: job.hasRejected)
        }
        let locale = Locale(identifier: "en_US")
        let page = DirectionImportPage(adapter: .init(model: model, step: model.step, locale: locale, ownsFlow: { true }))
            .directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("Legacy import label") { window.node(label) != nil }
            try await window.settle()
            let node = try #require(window.node(label))
            try #require(window.window.bounds.contains(node.frame))
            let pixels = try WindowPixels(window)
            let ground = pixels.at(DirectionSpacing.cardPadding + CardSpec.padding / 2, node.frame.midY)
            #expect(NocturneTokenTests.matches(ground, NocturneTokenTests.resolve(Theme.surface)))
            // Exclude the result icon. Require actual glyph pixels to meet WCAG contrast against the adjacent card.
            let left = DirectionSpacing.cardPadding + CardSpec.padding + (state == .bodyweight ? 0 : ImportLayout.leadCircle + ImportLayout.leadGap)
            let text = node.frame.intersection(window.window.bounds.insetBy(dx: left, dy: 0))
            try #require(!text.isEmpty)
            let readable = pixels.count(in: text) { NocturneTokenTests.ratio($0, on: ground) >= 4.5 }
            #expect(readable > 20)
            if state != .bodyweight {
                #expect(window.nodes().contains { $0.identifier == "import.discardJob" } == (state == .paused))
            }
        }
    }

    @Test(arguments: Frame.allCases) func germanAX5(_ frame: Frame) async throws {
        try await check(frame, german: true)
    }

    @Test(arguments: Frame.allCases) func englishDefault(_ frame: Frame) async throws {
        try await check(frame, german: false)
    }

    private func check(_ frame: Frame, german: Bool) async throws {
        let locale = Locale(identifier: german ? "de_DE" : "en_US")
        let lines = Lines()
        let model = frame.model()
        let content = Group {
            if let model {
                DirectionImportPage(adapter: .init(model: model, step: model.step, locale: locale, ownsFlow: { true }))
                    .onPreferenceChange(Text.LayoutKey.self) { lines.record($0) }
                    .directionPresented()
            } else {
                DirectionColor.cloud.ignoresSafeArea().sheet(isPresented: .constant(true)) {
                    DirectionLiveImportUnavailable(close: {})
                        .onPreferenceChange(Text.LayoutKey.self) { lines.record($0) }
                        .directionPresented().presentedRoot()
                }
            }
        }
        .environment(\.locale, locale)
        .environment(\.timeZone, ImportBuildFixture.berlin)
        try await HostedWindow.run(width: 393, height: 852, typeSize: german ? .accessibility5 : .large,
                                   category: german ? .accessibilityExtraExtraExtraLarge : .large,
                                   deviceInsets: UIEdgeInsets(top: 52, left: 0, bottom: 34, right: 0), content) { window in
            try await window.wait("Import text rendered") { lines.labels > 0 }
            try await lines.settle(window)
            #expect(lines.labels > 0)
            #expect(lines.problems.isEmpty, "\(lines.problems)")
            if let model {
                let nodes = window.nodes()
                let id = model.step == .result ? "import.close" : "import.cancel"
                let close = try #require(nodes.first { $0.identifier == id })
                #expect(!close.label.isEmpty && close.frame.width >= 44 && close.frame.height >= 44)
                #expect(nodes.contains { $0.identifier == "import.step.\(model.step.rawValue)" && !$0.label.isEmpty })
                if frame == .result {
                    #expect(!nodes.contains { $0.identifier == "import.discardJob" })
                    let progress = try #require(nodes.first { $0.identifier == "import.progress" })
                    #expect(progress.value == model.job.map(ImportResultText.progressValue))
                }
            } else {
                #expect(window.presentedNodes()?.contains { $0.identifier == "import.unavailable.ok" } == true)
            }
            let image = try await PagedWindowShot.image(window)
            #expect(lines.problems.isEmpty, "\(lines.problems)")
            let suffix = german ? "de-ax5" : "en"
            try HostedShot.write(image, named: "\(frame.rawValue)-\(suffix)")
        }
    }
}
