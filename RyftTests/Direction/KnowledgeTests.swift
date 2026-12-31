import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct KnowledgeTests {
    #if DEBUG
    @Test func diaryKeepsSearchAndShowsTheBundledGuides() async throws {
        let home = ScrollView {
            DirectionFuelHome(data: .orchardPreview, actions: FuelHomeActions(search: { _ in }, barcode: {}))
                .padding(.horizontal, 14)
        }
        .background(DirectionColor.cloud)
        .directionPresented()
        try await HostedWindow.run(width: 393, height: 2450, home) { host in
            try await host.settle()
            for id in ["fuel.add.search", "fuel.add.barcode", "knowledge.open.protein", "knowledge.open.carbs",
                       "knowledge.open.fat", "knowledge.open.meal", "knowledge.open.water"] {
                try await host.wait(id) { host.nodes().contains { $0.identifier == id } }
            }
            try await capture(host, "food")
        }
    }

    @Test func smallWidthAndLargeTextKeepTheExamplesReachable() async throws {
        let screen = NavigationStack { KnowledgeArticle(topic: .hrv) {} }
            .environment(\.locale, Locale(identifier: "de_DE"))
            .dynamicTypeSize(.accessibility2).directionPresented()
        try await HostedWindow.run(width: 320, height: 2400, screen) { host in
            try await host.settle()
            for id in ["knowledge.article.hrv", "knowledge.pick.alternating", "knowledge.rmssd"] {
                try await host.wait(id) { host.nodes().contains { $0.identifier == id } }
            }
            try await capture(host, "large")
        }
    }

    private func capture(_ host: HostedWindow, _ name: String) async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/Knowledge")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.waitForTransitions()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }
    #endif

    @Test func everyArticleIsReachableAndIllustratedOffline() {
        let topics = KnowledgeTopic.groups.flatMap(\.topics)
        #expect(topics.count == 18)
        #expect(Set(topics) == Set(KnowledgeTopic.allCases))
        for topic in topics {
            #expect(UIImage(named: "Learn-" + topic.id) != nil)
            #expect(!topic.references.isEmpty && !topic.related.isEmpty)
            #expect(!topic.related.contains(topic))
            for source in topic.references {
                #expect(source.url?.scheme == "https")
                #expect(source.url?.query == nil)
            }
        }
        for index in 0...2 { #expect(UIImage(named: "Learn-meal" + String(index)) != nil) }
    }

    @Test(arguments: ["en_US", "de_DE"])
    func articlesAndSourcesHaveCopy(_ localeID: String) {
        let locale = Locale(identifier: localeID)
        for topic in KnowledgeTopic.allCases {
            let fields = ["title", "tease", "heading", "lead", "why", "body", "how", "hint"]
            let keys = fields.map { topic.key($0) } + topic.references.map(\.key)
            for key in keys {
                let text = DirectionUnwiredNotice.localized(key, locale: locale)
                #expect(!text.isEmpty && text != key)
            }
        }
        var labels = KnowledgeTopic.groups.map { "group_" + $0.name }
        labels += ["steady_note", "alternating_note", "colours", "endurance", "weights"]
        for kind in KnowledgeTopic.allCases.compactMap(KnowledgeExample.Kind.init) {
            labels += kind.options
            let prefixes: [String] = switch kind {
            case .run: ["time", "phase", "link"]
            case .meal: ["meal"]
            case .week: ["week"]
            case .bands: ["band"]
            case .beats: []
            }
            for prefix in prefixes { labels += kind.options.indices.map { kind.label(prefix, at: $0) } }
        }
        for label in labels {
            let key = "learn_" + label
            let text = DirectionUnwiredNotice.localized(key, locale: locale)
            #expect(!text.isEmpty && text != key)
        }
        let title = DirectionUnwiredNotice.localized("learn_hrv_title", locale: locale)
        #expect(title == (localeID == "de_DE" ? "Was ist HRV?" : "What is HRV?"))
        #expect(DirectionDetailFormat.text("learn_mean", locale: locale, 52).contains("52 ms"))
    }

    @Test func suggestionsFollowTheSelectedReadingAndTrainingType() {
        for metric in DirectionFocusMetric.allCases {
            #expect(KnowledgeTopic.forMetric(metric).first?.rawValue == metric.rawValue)
        }
        #expect(KnowledgeTopic.forMetric(.hrv) == [.hrv, .rmssd, .sdnn, .week, .receipt])
        #expect(KnowledgeSection.Context.training.topics(strength: true) == [.strength, .protein, .training])
        #expect(KnowledgeSection.Context.training.topics(strength: false) == [.training, .load, .meal])
    }

    @Test func workedExamplesStayIndependentOfScores() {
        let steady = BeatExample(alternating: false)
        let alternating = BeatExample(alternating: true)
        #expect(steady.mean == 800 && alternating.mean == 800)
        #expect(steady.rmssd == 0 && alternating.rmssd == 100)
        #expect(steady.fraction(before: 1) > alternating.fraction(before: 1))
        #expect(alternating.fraction(before: 4) == 1)
        let full = WeekExample(sunday: 0)
        #expect(full.mean == 52 && full.count == 7)
        for excluded in [1, 2] {
            let sample = WeekExample(sunday: excluded)
            #expect(sample.mean == 50 && sample.count == 6)
            #expect(sample.values[6] == nil)
        }
    }
}
