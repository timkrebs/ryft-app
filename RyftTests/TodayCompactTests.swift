import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Compact Today")
struct TodayCompactTests {
    @Test func firstScreenMeasurements() {
        #expect(TodayLayout.Compact.heroDial == 236)
        #expect(OrbitGaugeSize.compactHero.dial == 236)
        #expect(OrbitGaugeSize.compactHero.frame == 236)
        #expect(TodayLayout.Compact.tileHeight == 92)
        #expect(TodayLayout.Compact.tileGap == 12)
        #expect(TodayLayout.Compact.heroToTiles == 16)
        #expect(TodayLayout.Compact.tilesToBrief == 16)
        #expect(TodayLayout.Compact.briefToStatus == 4)
    }

    @Test(arguments: [320.0, 353.0, 400.0])
    func threeEqualTileWidths(_ contentWidth: CGFloat) {
        let tile = TodayLayout.Compact.tileWidth(contentWidth: contentWidth)
        #expect(TodayLayout.Compact.tileCount == 3)
        #expect(abs(tile * 3 + TodayLayout.Compact.tileGap * 2 - contentWidth) < 0.001)
        #expect(TodayLayout.Compact.tileWidth(contentWidth: 354) == 110)
    }

    @Test(arguments: DynamicTypeSize.allCases)
    func tilesStackFromAX1(_ size: DynamicTypeSize) {
        #expect(TodayLayout.Compact.stacksTiles(at: size) == (size >= .accessibility1))
    }

    @Test(arguments: [0, 84, 100, 114, nil] as [Int?], [false, true])
    func sleepUsesOnlyServedPerformance(_ performance: Int?, estimated: Bool) {
        var score = DailyScore(day: "2026-12-08", sleepPerformance: performance, sleepNeedMin: 480, sleepActualMin: 360)
        score.sleepEstimated = estimated
        let sleep = TodayCompactSleep(score: score)
        #expect(sleep.performance == performance)
        #expect(sleep.value == (performance.map(String.init) ?? Fmt.placeholder))
        #expect(sleep.unit == (performance == nil ? nil : "%"))
        #expect(sleep.isEstimated == (estimated && performance != nil))
    }

    @Test func orbitUsesSmoothIndependentTracks() {
        let mode = OrbitGaugeMode.scored(.previewScored)
        let scene = OrbitGaugeScene(mode: mode, size: .compactHero)
        #expect(scene.metrics.tier == .solid)
        #expect(!scene.drawsOuterTicks)
        #expect(scene.strainDot.radius > scene.recoveryDot.radius)
        #expect(scene.recoveryDot.radius > scene.sleepDot.radius)
        #expect(scene.recoveryDot.sweep > 0)
        #expect(scene.sleepDot.sweep > 0)
        let arrived = OrbitGaugeScene(mode: mode, size: .compactHero,
                                      entrance: OrbitEntranceFrame(seconds: OrbitEntranceFrame.end))
        for orbit in OrbitGaugeGeometry.Orbit.allCases {
            #expect(abs(arrived.dot(orbit).degrees - scene.dot(orbit).degrees) < 0.001)
        }
    }

    @Test func scoredHeroOmitsWeekDelta() {
        let content = hero(.scored(OrbitGaugeValues(readiness: 84)))
        #expect(content.caption.delta == nil)
        #expect(content.centre == .numeral(84))
    }

    @Test func checkInReplacesTheBlankCentreOnlyOnTheNotePath() {
        #expect(hero(.scored(.empty), note: true, checkin: checkin(due: true)).centre == .checkIn)
        #expect(hero(.scored(.empty), note: false, checkin: checkin(due: true)).centre == .pending)
        #expect(hero(.scored(.empty), note: true, checkin: checkin(due: false)).centre == .pending)
        #expect(hero(.scored(.empty), note: true).centre == .pending)
        #expect(hero(.scored(OrbitGaugeValues(readiness: 84)), note: true, checkin: checkin(due: true)).centre == .numeral(84))
        #expect(hero(.pending(previous: nil)).centre == .pending)
        #expect(hero(.calibrating(OrbitGaugeCalibration(nights: 3))).centre == .baselines)
    }

    /// Today's wiring for C5: only the shown day's missing readiness, and only a due card, offer the check-in.
    @Test func checkinInputsFollowTheDueCardAndTheShownDay() {
        let status = checkin(due: true)
        func inputs(_ note: TodayPresentation.Note?, ring: String = "2026-12-08",
                    _ card: RecoveryCheckinStore.CardState?) -> (Bool, Bool) {
            let i = TodayCompactHeroContent.checkinInputs(note: note, ringDay: ring, scoreDay: "2026-12-08", card: card,
                                                          status: status)
            return (i.showsMissingReadinessNote, i.checkin != nil)
        }
        #expect(inputs(.noReadiness, .due) == (true, true))
        #expect(inputs(.noReadiness, ring: "2026-12-07", .due) == (false, true))
        #expect(inputs(.noReadiness, .skipped) == (true, false))
        #expect(inputs(.noReadiness, .waiting) == (true, false))
        #expect(inputs(.noReadiness, nil) == (true, false))
        #expect(inputs(nil, .due) == (false, true))
        // Wrong day or not due: the ring keeps its pending centre.
        for (note, ring, card) in [(TodayPresentation.Note.noReadiness, "2026-12-07", RecoveryCheckinStore.CardState.due),
                                   (.noReadiness, "2026-12-08", .skipped)] {
            let i = TodayCompactHeroContent.checkinInputs(note: note, ringDay: ring, scoreDay: "2026-12-08", card: card,
                                                          status: status)
            #expect(hero(.scored(.empty), note: i.showsMissingReadinessNote, checkin: i.checkin).centre == .pending)
        }
    }

    @Test func briefUsesServedBandAndOneBedtimeRow() {
        let presentation = MockCoach.presentation(.mara)
        let card = presentation.card(setup: nil, style: .compact)
        #expect(card.train.ruler?.labels == ["0", "7", "14", "21"])
        #expect(card.train.ruler?.zone == presentation.trainRow.ruler?.zone)
        #expect(card.train.ruler?.tint == .strain)
        #expect(card.train.ruler?.needle == presentation.strainSoFar)
        #expect(card.train.captions.isEmpty)
        #expect(card.recover.value == presentation.recoverRow.value)
        #expect(card.recover.ruler == nil)
        #expect(card.recover.captions.isEmpty)
        #expect(card.statusInCard == nil)
        #expect(card.status == presentation.status)
        #expect(!card.showsKicker)
    }

    @Test(arguments: [MockCoach.Scenario.stale, .paused, .nullRecovery, .notSetUp, .guardrail, .calibrating])
    func briefRetainsAlternateStates(_ scenario: MockCoach.Scenario) {
        let presentation = MockCoach.presentation(scenario)
        let setup = scenario.brief.setupEntry(consentCanHelp: false)
        let standard = presentation.card(setup: setup)
        let compact = presentation.card(setup: setup, style: .compact)
        #expect(compact.line == standard.line)
        #expect(compact.train.actionTitle == standard.train.actionTitle)
        if standard.train.ruler?.needle == nil {
            #expect(compact.train.captions == standard.train.captions)
        }
        #expect(compact.fuel == standard.fuel)
        #expect(compact.guardrail == standard.guardrail)
        #expect(compact.confidence == standard.confidence)
        #expect(compact.showsKicker == scenario.brief.stale)
        #expect(compact.kicker == standard.kicker)
    }

    @Test func missingBedtimeKeepsItsExplanation() {
        let presentation = MockCoach.presentation(MockCoach.noWindowBrief, strainSoFar: nil)
        let card = presentation.card(setup: nil, style: .compact)
        #expect(card.recover.value == Fmt.placeholder)
        #expect(card.recover.ruler == nil)
        #expect(card.recover.captions == presentation.noWindowLines)
    }

    private func hero(_ mode: OrbitGaugeMode, note: Bool = false, checkin: RecoveryStatus? = nil) -> TodayCompactHeroContent {
        TodayCompactHeroContent(mode: mode, showsBand: true, showsMissingReadinessNote: note, checkin: checkin)
    }

    private func checkin(due: Bool) -> RecoveryStatus {
        RecoveryStatus(date: "2026-12-08", source: .none, confidence: nil, recoveryScore: nil, needsCheckin: due,
                       checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
    }
}
