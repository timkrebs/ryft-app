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

    @Test func tileTitleReservesTheGuideHitExtent() {
        let extent = Theme.Metrics.minHitTarget + 8 - GlowTileSpec.padding(for: .twoUp).trailing
        #expect(TodayLayout.Compact.tileTitleTrailingInset >= extent)
        #expect(TodayLayout.Compact.tileGuideInset == 8)
        #expect(ScoreGuideButton.targetSize == Theme.Metrics.minHitTarget)
    }

    @Test(arguments: [CGFloat(320), 354], ["Erholung", "Schlaf", "Belastung"])
    func germanTitleFitsBesideOrBelowTheGuide(_ width: CGFloat, _ title: String) {
        let label = Text(verbatim: title).ryftGlowLabelStyle(.caption)
            .environment(\.dynamicTypeSize, .large)
        let host = UIHostingController(rootView: label.fixedSize())
        let ideal = host.sizeThatFits(in: CGSize(width: width, height: 100))
        let padding = GlowTileSpec.padding(for: .twoUp)
        let room = TodayLayout.Compact.tileWidth(contentWidth: width) - padding.leading - padding.trailing
        let laidOut = UIHostingController(rootView: CompactTileTitle(label: label))
            .sizeThatFits(in: CGSize(width: room, height: 100))
        #expect(laidOut.width <= room + 0.5)
        if CompactTileTitleBesideGuide.minimumWidth(for: ideal.width) <= room {
            #expect(room - TodayLayout.Compact.tileTitleTrailingInset >= ideal.width * 0.7)
            #expect(laidOut.height <= ideal.height + 0.5)
        } else {
            #expect(room >= ideal.width)
            #expect(padding.top + TodayLayout.Compact.tileTitleBelowGuideInset >= ScoreGuideButton.targetSize)
            #expect(laidOut.height >= ideal.height + TodayLayout.Compact.tileTitleBelowGuideInset - 0.5)
        }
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
        let content = hero(today(DailyScore(day: day, readiness: 84)), card: nil)
        #expect(content.caption.delta == nil)
        #expect(content.centre == .numeral(84))
    }

    @Test func dueCheckinFillsThePendingCentreAndKeepsItsExplanation() {
        let pending = today(scoring: true)
        #expect(pending.orbit == .pending(previous: nil))
        let content = hero(pending)
        #expect(content.checkinDay == day)
        #expect(content.centreIsAction)
        #expect(content.checkinBelowRingDay == nil)
        #expect(content.showsPendingCopy)
        #expect(!content.showsNote)
        #expect(!pending.pendingTitle.isEmpty)
        #expect(!pending.pendingDetail.isEmpty)
        #expect(content.spokenNote == pending.pendingSpokenNote)
    }

    @Test func dueCheckinFillsTheEmptyOrbitWithoutAScore() {
        let empty = today()
        #expect(empty.orbit == .scored(.empty))
        let content = hero(empty)
        #expect(content.centreIsAction)
        #expect(content.checkinDay == day)
    }

    @Test func dueCheckinSitsBelowTheFirstImportCard() {
        let importing = today(importing: true)
        #expect(importing.hero.isImporting)
        let content = hero(importing)
        #expect(!content.centreIsAction)
        #expect(content.checkinBelowRingDay == day)
    }

    @Test(arguments: [CalibratingReason.noHrv, .noRhr])
    func dueCheckinKeepsTheMissingSignalExplanation(_ reason: CalibratingReason) throws {
        let blocked = today(DailyScore(day: day, calibrating: true, computedAt: now, calibratingReason: reason))
        let values = try #require(blocked.orbit.scoredValues)
        #expect(values.readiness == nil)
        let note = try #require(blocked.gaugeNote)
        let signal: CalibrationSignal = reason == .noHrv ? .hrv : .restingHR
        #expect(note == .blocked(CalibrationBlocker(signals: [signal], source: .unknown, link: nil)))
        let content = hero(blocked)
        #expect(content.centreIsAction)
        #expect(content.showsNote)
        #expect(content.spokenNote == note.text)
    }

    @Test func dueCheckinReplacesOnlyTheSameDaysNoReadinessNote() {
        let unready = today(DailyScore(day: day, computedAt: now))
        #expect(unready.gaugeNote == .noReadiness)
        let sameDay = hero(unready)
        #expect(sameDay.centreIsAction)
        #expect(!sameDay.showsNote)
        #expect(sameDay.spokenNote == nil)

        let anotherDay = hero(unready, wakeDay: tomorrow)
        #expect(anotherDay.checkinDay == tomorrow)
        #expect(anotherDay.centreIsAction)
        #expect(anotherDay.showsNote)
        #expect(anotherDay.spokenNote == unready.gaugeNoteText)
    }

    @Test func dueCheckinSitsBelowNumeralsAndBaselines() {
        let scored = today(DailyScore(day: day, readiness: 84))
        let prior = DailyScore(day: DayFormat.string(from: DayFormat.shift(now, days: -1)), readiness: 78)
        let pending = today(scoring: true, prior: [prior])
        let calibrating = today(DailyScore(day: day, baselineDays: 3, calibrating: true, computedAt: now))
        for (content, centre) in [(scored, TodayCompactHeroContent.Centre.numeral(84)),
                                  (pending, .numeral(78)), (calibrating, .baselines)] {
            let hero = hero(content)
            #expect(hero.centre == centre)
            #expect(!hero.centreIsAction)
            #expect(hero.checkinBelowRingDay == day)
        }
    }

    @Test func onlyADueCardWithAnEligibleSheetDayShowsTheAction() {
        let unready = today(DailyScore(day: day, computedAt: now))
        let cards: [RecoveryCheckinStore.CardState?] = [.skipped, .waiting, .waitingForConsent, .done(answer), nil]
        for card in cards {
            let content = hero(unready, card: card)
            #expect(content.checkinDay == nil)
            #expect(content.centre == .pending)
            #expect(content.showsNote)
        }
        let wrongDay = TodayCompactHeroContent(unready, card: .due, status: status(for: tomorrow), ringDay: day)
        #expect(wrongDay.checkinDay == nil)
        let missingStatus = TodayCompactHeroContent(unready, card: .due, status: nil, ringDay: day)
        #expect(missingStatus.checkinDay == nil)
    }

    @Test func tappingAFormerlyDueHeroRechecksTheCardAndBothDates() throws {
        let renderedDay = try #require(hero(today()).checkinDay)
        func canOpen(_ card: RecoveryCheckinStore.CardState, _ sheetDay: String, _ wakeDay: String) -> Bool {
            TodayCompactHeroContent.canOpenCheckin(on: renderedDay, card: card, status: status(for: sheetDay), ringDay: wakeDay)
        }
        #expect(canOpen(.due, day, day))
        #expect(!canOpen(.skipped, day, day))
        #expect(!canOpen(.waiting, day, day))
        #expect(!canOpen(.due, day, tomorrow))
        #expect(!canOpen(.due, tomorrow, day))
        #expect(!canOpen(.due, tomorrow, tomorrow))
        #expect(!TodayCompactHeroContent.canOpenCheckin(on: renderedDay, card: .due, status: nil, ringDay: day))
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

    private let now = Date(timeIntervalSince1970: 1_797_000_000)
    private var day: String { DayFormat.string(from: now) }
    private var tomorrow: String { DayFormat.string(from: DayFormat.shift(now, days: 1)) }

    private func today(_ score: DailyScore? = nil, scoring: Bool = false, prior: [DailyScore] = [],
                       importing: Bool = false) -> TodayContent {
        let facts = TodaySyncFacts(now: now, syncs: importing, today: score, prior: prior, hasScoredDay: score != nil || !prior.isEmpty,
                                   scoringWord: scoring ? ScoringWord(kind: .pending, at: now) : nil)
        let presentation = TodayPresentation.decide(facts.scores)
        return TodayContent(facts: facts, presentation: presentation, hero: TodayStates.hero(facts, presentation: presentation),
                            hasDataSource: true, readinessWeek: [], detailSleepMin: nil)
    }

    private var answer: RecoveryCheckin {
        let components = RecoveryComponents(wellness: 70, wellnessAbsolute: 70, wellnessPersonal: nil, duration: 85,
                                            regularity: nil, n2r: nil)
        return RecoveryCheckin(date: day, bedtime: now.addingTimeInterval(-8 * 3_600), wakeTime: now, tzOffsetSec: 0,
                               perceivedSleepQuality: 7, perceivedFreshness: 7, soreness: false, sleepDurationMin: 480,
                               recoveryScore: 75, components: components, acuteDrop: false, confounders: [],
                               confidence: .low, superseded: false, n2rBedtimeApplied: false, modelVersion: "fixture",
                               createdAt: now, updatedAt: now)
    }

    private func hero(_ day: TodayContent, card: RecoveryCheckinStore.CardState? = .due,
                      wakeDay: String? = nil) -> TodayCompactHeroContent {
        let wakeDay = wakeDay ?? self.day
        return TodayCompactHeroContent(day, card: card, status: status(for: wakeDay), ringDay: wakeDay)
    }

    private func status(for day: String) -> RecoveryStatus {
        RecoveryStatus(date: day, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                       checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
    }
}
