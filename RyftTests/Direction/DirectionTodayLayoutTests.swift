#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
struct DirectionTodayLayoutTests {
    private let fixture = DirectionDeviceFixtures.device
    private let viewport = CGSize(width: 393, height: 852)

    @Test(arguments: [true, false])
    func scoreTilesMatchWithAndWithoutTarget(hasTarget: Bool) async throws {
        let today = data(strain: 12.4, target: hasTarget ? 11.2...15.2 : nil)
        let sizes = try await scoreSizes(today)
        #expect(abs(sizes.recovery.width - sizes.strain.width) <= 0.5)
        #expect(abs(sizes.recovery.height - sizes.strain.height) <= 0.5)
        #expect(abs(sizes.recovery.width - 177.5) <= 0.5)
        #expect(abs(sizes.recovery.height - 170) <= 0.5)
    }

    @Test func loadingAndLoadedScoreTilesHaveTheSameHeight() async throws {
        let scoreRows = DirectionLoadingMetrics.today.compactMap { row -> (cards: [DirectionSkeletonCard], height: CGFloat)? in
            guard case .cards(let cards) = row.content, cards.count == 2 else { return nil }
            return (cards, row.height)
        }
        let (cards, height) = try #require(scoreRows.first)
        let loading = size(DirectionSkeletonCards(cards: cards, height: height, screen: .today), width: 365, typeSize: .large)
        #expect(cards.map(\.width) == [177.5, 177.5])
        let loaded = try await scoreSizes(data(strain: 12.4, target: 11.2...15.2))
        let pending = try await scoreSizes(data(strain: nil, target: nil))
        let calibrating = try await scoreSizes(fixture.today, calibrating: true)
        #expect(abs(loading.height - loaded.recovery.height) <= 0.5)
        #expect(abs(loading.height - loaded.strain.height) <= 0.5)
        #expect(abs(loading.height - pending.recovery.height) <= 0.5)
        #expect(abs(loading.height - pending.strain.height) <= 0.5)
        // The seven-night calibration grid keeps its intrinsic height.
        #expect(calibrating.recovery.height >= loading.height)
        #expect(abs(calibrating.recovery.height - calibrating.strain.height) <= 0.5)
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility3])
    func sleepReservesItsChartArea(typeSize: DynamicTypeSize) {
        let withoutStages = DirectionNightData(score: fixture.sleepScore, duration: fixture.sleepDuration,
                                               bedBy: fixture.bedBy, ticks: [], stages: [], coverage: fixture.night.coverage)
        let loaded = size(DirectionTodaySleep(night: fixture.night), width: 365, typeSize: typeSize)
        let empty = size(DirectionTodaySleep(night: withoutStages), width: 365, typeSize: typeSize)
        #expect(loaded.height == empty.height)
        if typeSize == .large { #expect(loaded == CGSize(width: 365, height: 206)) }
    }

    @Test(arguments: ["en_US", "de_DE"])
    func voiceOverNamesTheRangeAndAbsentMeasurements(language: String) async throws {
        let german = language == "de_DE"
        let target = german ? "11,2 – 15,2" : "11.2 – 15.2"
        let caption = german ? "Zielbereich" : "Target range"
        let unavailable = german ? "Kein Zielbereich" : "No target range"
        let noStages = german ? "Für diese Nacht fehlen die Schlafphasen" : "No sleep stages for this night"
        let locale = Locale(identifier: language)
        try await HostedWindow.run(width: viewport.width, height: viewport.height,
                                   page(data(strain: 12.4, target: 11.2...15.2)).environment(\.locale, locale)) { window in
            try await window.wait("the served target range") { self.strainNode(in: window, german: german) != nil }
            let strain = try #require(strainNode(in: window, german: german))
            #expect(strain.label.contains(target))
            #expect(strain.label.contains(caption))
            for id in ["direction.today.recovery", "direction.today.sleep"] {
                let control = try #require(window.nodes().first { $0.identifier == id })
                #expect(control.frame.width >= 44 && control.frame.height >= 44)
            }

            window.host.rootView = AnyView(page(data(strain: 12.4, target: nil)).environment(\.locale, locale))
            try await window.wait("the absent target and sleep stages") {
                self.strainNode(in: window, german: german)?.label.contains(unavailable) == true
                    && window.nodes().contains { $0.identifier == "direction.today.sleep" && $0.label.contains(noStages) }
            }
            let missing = try #require(strainNode(in: window, german: german))
            #expect(!missing.label.contains(target))
            #expect(missing.label.contains(unavailable))
        }
    }

    private func data(strain: Double?, target: ClosedRange<Double>?) -> DirectionTodayData {
        DirectionTodayData(day: fixture.day, recovery: fixture.recovery, strain: strain, strainTarget: target,
                           hrv: fixture.hrv, hrvDelta: fixture.delta, comparisonDays: fixture.comparisonDays,
                           hrvBars: fixture.barHeights,
                           night: DirectionNightData(score: fixture.sleepScore, duration: fixture.sleepDuration, bedBy: fixture.bedBy,
                                                     ticks: [], stages: []),
                           hrvMetric: "SDNN")
    }

    @ViewBuilder private func page(_ data: DirectionTodayData, calibrating: Bool = false) -> some View {
        let calendar = DirectionDetailFormat.utcCalendar
        let read = DirectionUnwiredContent(day: data.day, calendar: calendar, staleSince: nil, requestID: nil)
        let status = DirectionReadStatus(state: .device, data: read, seconds: 0, keepsValues: true, retry: {})
        ScrollView {
            if calibrating {
                DirectionToday(data: data, states: DirectionStateFixtures.data, state: .calibrating)
            } else {
                DirectionToday(data: data, calendar: calendar, readStatus: status, showsEffort: false)
            }
        }
    }

    private func scoreSizes(_ data: DirectionTodayData, calibrating: Bool = false) async throws -> (recovery: CGSize, strain: CGSize) {
        var sizes: (recovery: CGSize, strain: CGSize)?
        let content = page(data, calibrating: calibrating).environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: viewport.width, height: viewport.height, content) { window in
            try await window.wait("the score tiles") {
                window.nodes().contains { $0.identifier == "direction.today.recovery" } && self.strainNode(in: window) != nil
            }
            let recovery = try #require(window.nodes().first { $0.identifier == "direction.today.recovery" })
            let strain = try #require(strainNode(in: window))
            sizes = (recovery.frame.size, strain.frame.size)
        }
        return try #require(sizes)
    }

    private func strainNode(in window: HostedWindow, german: Bool = false) -> HostedWindow.Node? {
        window.nodes().first { $0.label.hasPrefix(german ? "Belastung" : "Strain") }
    }

    private func size(_ view: some View, width: CGFloat, typeSize: DynamicTypeSize) -> CGSize {
        UIHostingController(rootView: view.environment(\.dynamicTypeSize, typeSize).environment(\.locale, Locale(identifier: "en_US")))
            .sizeThatFits(in: CGSize(width: width, height: viewport.height))
    }
}
#endif
