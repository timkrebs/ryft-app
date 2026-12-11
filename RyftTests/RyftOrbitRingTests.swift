import SwiftUI
import Testing
@testable import Ryft

struct RyftOrbitRingTests {
    @Test func centrelineDiametersFromOutsideIn() {
        #expect(RyftOrbitRing.strain.diameter == 216)
        #expect(RyftOrbitRing.recovery.diameter == 168)
        #expect(RyftOrbitRing.sleep.diameter == 120)
    }

    @Test func arcsUseEachMetricsScale() {
        let zero = OrbitGaugeValues(readiness: nil, recoveryScore: 0, sleepPerformance: 0, strain: 0)
        let full = OrbitGaugeValues(readiness: nil, recoveryScore: 100, sleepPerformance: 100, strain: 21)
        for ring in RyftOrbitRing.allCases {
            #expect(ring.fraction(in: .scored(zero)) == 0)
            #expect(ring.fraction(in: .scored(full)) == 1)
            #expect(ring.fraction(in: .scored(.empty)) == nil)
        }
        let mixed = OrbitGaugeValues(readiness: 91, recoveryScore: 25, sleepPerformance: 75, strain: 10.5)
        #expect(RyftOrbitRing.strain.fraction(in: .scored(mixed)) == 0.5)
        #expect(RyftOrbitRing.recovery.fraction(in: .scored(mixed)) == 0.25)
        #expect(RyftOrbitRing.sleep.fraction(in: .scored(mixed)) == 0.75)
    }

    @MainActor
    @Test("At AX3 a full-size 100 and its localized label fit below the rings", arguments: ["en_US", "de_DE"])
    func accessibilityReadout(language: String) async throws {
        let locale = Locale(identifier: language)
        let side = RyftOrbitGauge.side
        let board = VStack(spacing: 0) {
            // Reference glyphs and the top of the ring frame in the same window and type environment.
            Text(verbatim: "100").ryftType(.hero).fixedSize().accessibilityIdentifier("reference")
            RyftOrbitGauge(mode: .scored(OrbitGaugeValues(readiness: 100)), side: side, reduceMotion: true, animatesEntrance: false)
            Text("Readiness").ryftType(.utilityCaps).fixedSize().accessibilityIdentifier("referenceLabel")
        }
        .padding(.horizontal, Theme.Ryft.screenPadding)
        .environment(\.locale, locale)
        .ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, typeSize: .accessibility3, category: .accessibilityExtraLarge, board) { w in
            try await w.settle()
            let nodes = w.nodes()
            let expected = try #require(nodes.first { $0.identifier == "reference" }).frame
            let score = try #require(nodes.first { $0.identifier != "reference" && $0.label == "100" }).frame
            let expectedLabel = try #require(nodes.first { $0.identifier == "referenceLabel" }).frame
            let word = language == "de_DE" ? "Tagesform" : "Readiness"
            let label = try #require(nodes.first { $0.identifier != "referenceLabel" && $0.label.lowercased() == word.lowercased() }).frame
            #expect(score.minY >= expected.maxY + side - 1)
            #expect(label.minY >= score.maxY)
            for (actual, reference) in [(score, expected), (label, expectedLabel)] {
                #expect(abs(actual.width - reference.width) < 1 && abs(actual.height - reference.height) < 1)
                #expect(actual.minX >= Theme.Ryft.screenPadding && actual.maxX <= 375 - Theme.Ryft.screenPadding)
            }
        }
    }

    @MainActor
    @Test("Ink follows the trimmed extent of each arc, including the gaps in estimated Recovery and Sleep arcs",
          arguments: [0.0, 0.5, 1.0], [false, true])
    func arcEdges(fraction: Double, estimated: Bool) throws {
        var values = OrbitGaugeValues(recovery: fraction, sleep: fraction, strain: fraction * OrbitGaugeValues.strainScale)
        values.recoveryEstimated = estimated
        values.sleepEstimated = !estimated
        let side = RyftOrbitGauge.side
        let gauge = RyftOrbitGauge(mode: .scored(values), side: side, reduceMotion: true, animatesEntrance: false)
            .background(Theme.Ryft.paper)
        let bitmap = try #require(RenderedBitmap(gauge, scale: 4))
        let ink = NocturneTokenTests.resolve(Theme.Ryft.ink)
        for ring in RyftOrbitRing.allCases {
            // Sample the middle of the one-point outer edge, well away from the endpoint dots.
            func inkSamples(_ angles: ClosedRange<Int>) -> Int {
                angles.count { degrees in
                    let angle = Double(degrees) * .pi / 180
                    let radius = ring.diameter / 2 + 1.5
                    let x = Int((side / 2 + radius * sin(angle)) * 4)
                    let y = Int((side / 2 - radius * cos(angle)) * 4)
                    let i = (y * bitmap.width + x) * 4
                    return zip(bitmap.bytes[i..<i + 3], [ink.r, ink.g, ink.b]).allSatisfy { abs(Double($0) / 255 - $1) < 0.1 }
                }
            }
            for start in [40, 220] {
                let count = inkSamples(start...start + 90)
                if fraction == 0 || (fraction == 0.5 && start == 220) {
                    #expect(count == 0)
                } else if (estimated && ring == .recovery) || (!estimated && ring == .sleep) {
                    #expect(count > 10 && count < 80)
                } else {
                    #expect(count > 80)
                }
            }
        }
    }

    @MainActor
    @Test("The orbit qualifies the displayed night's sleep, including the previous night while pending",
          arguments: [false, true], [false, true])
    func sleepEstimate(pending: Bool, estimated: Bool) async throws {
        let today = MockData.todayScore
        var shown = DailyScore(day: pending ? DayFormat.string(from: DayFormat.shift(today.date, days: -1)) : today.day,
                               readiness: 70, recovery: 71, strain: 11, sleepPerformance: 84)
        shown.sleepEstimated = estimated
        let facts = TodayScoreFacts(day: today.day, today: pending ? nil : shown, scoringState: pending ? .pending : .scored,
                                    prior: pending ? [shown] : [])
        let mode = OrbitGaugeMode(TodayPresentation.decide(facts))
        #expect(mode.isPending == pending)
        #expect(RyftOrbitRing.sleep.isEstimated(in: mode) == estimated)
        #expect(!RyftOrbitRing.recovery.isEstimated(in: mode))
        let page = VStack {
            OrbitGauge(mode: mode, identifier: "light").ryftDesignPreview()
            OrbitGauge(mode: mode, identifier: "classic").environment(\.designRyft, false)
        }
        try await HostedWindow.run(width: 375, height: 852, page) { w in
            try await w.settle()
            let estimate = String(localized: "Estimated from time in bed")
            for id in ["light", "classic"] {
                let value = try #require(w.nodes().first { $0.identifier == id }?.value)
                #expect(value.contains("Sleep 84"))
                #expect(value.contains(estimate) == (id == "light" && estimated))
                #expect(value.contains("Last scored") == pending)
            }
        }
    }

    @Test(arguments: [0, 3, 10])
    func calibrationUsesOnlyTheOuterRing(_ nights: Int) {
        let mode = OrbitGaugeMode.calibrating(OrbitGaugeCalibration(nights: nights, required: 10))
        #expect(RyftOrbitRing.strain.fraction(in: mode) == Double(nights) / 10)
        #expect(RyftOrbitRing.recovery.fraction(in: mode) == nil)
        #expect(RyftOrbitRing.sleep.fraction(in: mode) == nil)
    }
}
