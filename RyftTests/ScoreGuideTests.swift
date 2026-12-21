import Foundation
import Testing
@testable import Ryft

@Suite("Score guide content and strain")
struct ScoreGuideTests {
    /// In English and a US region: the values' formats follow the region (`percentValuesFollowTheLocale`).
    private let board = ScoreGuideContent(score: MockData.todayScore, locale: Locale(identifier: "en_US"))

    @Test func sectionOrderAndReadinessScore() throws {
        #expect(board.sections.map(\.id) == [.readiness, .recovery, .sleep, .strain])
        let readiness = try #require(board.sections.first?.values.first)
        #expect(readiness.title == String(localized: "Today"))
        #expect(readiness.text == "84")
    }

    @Test func valuesAreAbsentWithoutAScoreOrWithoutIndividualReadings() throws {
        let empty = ScoreGuideContent(score: nil)
        #expect(empty.sections.count == 4)
        #expect(empty.sections.allSatisfy { $0.values.isEmpty && $0.notes.isEmpty })

        let score = DailyScore(day: MockData.todayScore.day, sleepActualMin: 468)
        let partial = ScoreGuideContent(score: score)
        let sleep = try #require(partial.sections.first { $0.id == .sleep })
        #expect(sleep.values.map(\.title) == [String(localized: "Slept")])
        #expect(partial.sections.filter { $0.id != .sleep }.allSatisfy { $0.values.isEmpty })
    }

    @Test func sleepShowsServedTimeNeedAndPerformance() throws {
        let sleep = try #require(board.sections.first { $0.id == .sleep })
        #expect(sleep.values.map(\.title) == ["Slept", "Need", "Sleep performance"])
        #expect(sleep.values.map(\.text) == ["7:48 h", "8:18 h", "94%"])
    }

    @Test func recoveryShowsServedVitalsWithUsualLevelsWhereAvailable() throws {
        let recovery = try #require(board.sections.first { $0.id == .recovery })
        #expect(recovery.values.map(\.title) == ["Today", "Heart rate variability", "Resting heart rate", "Breathing rate", "Sleep performance"])
        try #require(recovery.values.count == 5)
        #expect(recovery.values.first?.text == "82%")
        #expect(recovery.values[1].text == "66 ms")
        #expect(recovery.values[1].detail?.hasPrefix("Usual: ") == true)
        #expect(recovery.values[2].text == "50 bpm")
        #expect(recovery.values[2].detail?.hasPrefix("Usual: ") == true)
        #expect(recovery.values[3].text.hasSuffix(" /min"))
        #expect(recovery.values[3].detail == nil)
    }

    /// The guide says no more than the tiles: a Recovery the tile withholds is absent, an estimate carries its caption,
    /// and an earlier day is named instead of "Today".
    @Test func valuesFollowWhatTheTilesShow() throws {
        let withheld = ScoreGuideContent(score: MockData.todayScore, shown: .init(recovery: nil))
        let recovery = try #require(withheld.sections.first { $0.id == .recovery })
        #expect(recovery.values.first?.title == "Heart rate variability", "no Recovery row where the tile shows –")

        let estimated = ScoreGuideContent(score: MockData.todayScore, shown: .init(recovery: 61, recoveryConfidence: .low),
                                          locale: Self.english)
        let estimate = try #require(estimated.sections.first { $0.id == .recovery }?.values.first)
        #expect(estimate.text == "61%" && estimate.detail == RecoveryRing.source(.low))
        #expect(estimated.sections.first { $0.id == .recovery }?.notes.first
                == "This Recovery is estimated from your morning check-in, not scored overnight.")
        #expect(board.sections.first { $0.id == .recovery }?.notes.isEmpty == true, "no estimate note for Recovery from the nights")

        let earlier = ScoreGuideContent(score: MockData.todayScore, shown: .init(readiness: 84, recovery: 82, day: "Yesterday"))
        #expect(earlier.sections.compactMap { $0.values.first { $0.title == "Today" } }.isEmpty)
        #expect(earlier.sections.first { $0.id == .readiness }?.values.first?.title == "Yesterday")
        #expect(earlier.sections.first { $0.id == .strain }?.values.first?.title == "Yesterday")
    }

    @Test func strainShowsItsCaption() throws {
        let strain = try #require(board.sections.first { $0.id == .strain })
        #expect(strain.values.map(\.text) == ["\(Fmt.strain(12.4)) of 21 · moderate"])
    }

    @Test func missingHRVNamesOnlyHRVWhenRestingHeartRateArrived() throws {
        let score = missingScore(.noHrv, rhrDays: 24)
        let notes = try recoveryNotes(score)
        #expect(notes == ["No HRV has reached RYFT from your nights. \(Self.wearableScope)"])
    }

    @Test func missingHRVNamesBothSignalsWhenRestingHeartRateCountIsZero() throws {
        let notes = try recoveryNotes(missingScore(.noHrv, rhrDays: 0))
        #expect(notes == ["No HRV or resting heart rate has reached RYFT from your nights. \(Self.wearableScope)"])
    }

    @Test func missingRestingHeartRateNamesOnlyRestingHeartRate() throws {
        let notes = try recoveryNotes(missingScore(.noRhr, rhrDays: 0))
        #expect(notes == ["No resting heart rate has reached RYFT from your nights. \(Self.wearableScope)"])
    }

    /// F4b: the missing-input notes are about Recovery from the nights, never a check-in estimate.
    private static let wearableScope = "Recovery from your nights uses the other inputs that arrived."

    @Test func sourceSentenceRequiresAKnownSource() throws {
        let score = missingScore(.noHrv, rhrDays: 24)
        let known = CalibrationBlocker.resolve(score.missingSignals, trackers: [MockData.tracker("garmin")], devicesSetup: true)
        #expect(known.source == .notShared(app: "Garmin Connect"))
        let generic = try recoveryNotes(score)
        #expect(try recoveryNotes(score, blocker: known) == generic + ["Garmin Connect doesn't share HRV with Apple Health."])
        let unconfirmedSources: [CalibrationBlocker.Source] = [.unknown, .unexpected]
        for source in unconfirmedSources {
            let blocker = CalibrationBlocker(signals: score.missingSignals, source: source, link: nil)
            #expect(try recoveryNotes(score, blocker: blocker) == generic)
        }
    }

    @Test func allOutThresholdAgreesAcrossBothBands() {
        #expect(TodayStrainBand.allOutFrom == OrbitGaugeValues.strainAllOutFrom)
        #expect(OrbitGaugeValues.strainAllOutFrom == 18.0)
        #expect(TodayStrainBand(17.9) == .high)
        #expect(TodayStrainBand(18.0) == .allOut)
        #expect(MetricSpec.strainBand(17.9).label == TodayStrainBand.high.spoken)
        #expect(MetricSpec.strainBand(18.0).label == TodayStrainBand.allOut.spoken)
    }

    @Test func orbitSpeaksAllOutWithOrWithoutARecommendedRange() {
        let moderate = "Strain \(Fmt.strain(12.4)) of 21"
        let allOut = "Strain \(Fmt.strain(19.2)) of 21"
        #expect(OrbitGauge.spokenStrain(12.4, band: nil) == moderate)
        #expect(OrbitGauge.spokenStrain(12.4, band: 8...13) == "\(moderate), today's recommended range 8 to 13")
        #expect(OrbitGauge.spokenStrain(19.2, band: nil) == "\(allOut), all out")
        #expect(OrbitGauge.spokenStrain(19.2, band: 8...13) == "\(allOut), above today's recommended range 8 to 13, all out")
        #expect(OrbitGauge.spokenStrain(19.2, band: 18...20) == "\(allOut), today's recommended range 18 to 20, all out")
    }

    /// F3: sleep contributes only when it was scored, and the strain adjustment is named, in the card and the section.
    @Test func readinessSaysWhenSleepDropsOutAndTheStrainAdjustment() throws {
        let readiness = try #require(board.sections.first { $0.id == .readiness })
        for text in [board.comparison.joined(separator: " "), readiness.inputs] {
            #expect(text.contains("60%") && text.contains("40%"), "\(text)")
            #expect(text.contains("readiness starts from recovery") && text.contains("time in bed"), "\(text)")
            #expect(text.contains("up to 10 points") && text.contains("above 14") && text.contains("below 50"), "\(text)")
        }
    }

    /// F4c: what moves wearable Recovery, and that sleep alone gives none.
    @Test func recoveryInputsNameEachDirectionAndTheMinimum() throws {
        let recovery = try #require(board.sections.first { $0.id == .recovery })
        #expect(recovery.inputs.contains("a higher breathing rate lowers it"), "\(recovery.inputs)")
        #expect(recovery.inputs.contains("better sleep performance"), "\(recovery.inputs)")
        #expect(recovery.inputs.contains("at least one of HRV, resting heart rate or breathing rate"), "\(recovery.inputs)")
        #expect(recovery.inputs.contains("sleep alone gives no Recovery"), "\(recovery.inputs)")
    }

    /// F8: the scale and the need's strain term.
    @Test func sleepCopySaysTheScaleAndTheStrainTerm() throws {
        let sleep = try #require(board.sections.first { $0.id == .sleep })
        #expect(sleep.scale.contains("from 0 to 100%"), "\(sleep.scale)")
        #expect(sleep.inputs.contains("adds 3 minutes") && sleep.inputs.contains("up to 60 extra minutes"), "\(sleep.inputs)")
    }

    // MARK: Codex r2

    private static let english = Locale(identifier: "en_US")
    private static let german = Locale(identifier: "de_DE")

    private func section(_ id: ScoreGuideSection, _ content: ScoreGuideContent) throws -> ScoreGuideContent.Section {
        try #require(content.sections.first { $0.id == id })
    }

    /// Everything a section says, in reading order.
    private func words(_ id: ScoreGuideSection, _ content: ScoreGuideContent) throws -> String {
        let s = try section(id, content)
        return ([s.measures, s.scale, s.inputs] + s.notes).joined(separator: " ")
    }

    /// r2 #2: Readiness names how the strain adjustment grows and its bounds; Recovery its 7 baseline days and its bands.
    @Test("Readiness and Recovery say the adjustment, the bounds, the baseline and the bands", arguments: [true, false])
    func readinessAndRecoveryCopyIsComplete(_ isGerman: Bool) throws {
        let content = ScoreGuideContent(score: MockData.todayScore, locale: isGerman ? Self.german : Self.english)
        let readiness = try words(.readiness, content)
        let card = content.comparison.joined(separator: " ")
        let adjustment = isGerman
            ? ["bis zu 10 Punkte", "über 14", "unter 50", "von 14 bis 21", "zwischen 1 und 100"]
            : ["up to 10 points", "above 14", "below 50", "from 14 to 21", "between 1 and 100"]
        for phrase in adjustment {
            #expect(readiness.contains(phrase), "Readiness: \(phrase) in \(readiness)")
            #expect(card.contains(phrase), "the card: \(phrase) in \(card)")
        }
        let recovery = try words(.recovery, content)
        let bands = isGerman ? ["7 Tage", "ab 67 hoch", "34 bis 66 moderat", "unter 34 niedrig"]
                             : ["7 days", "67 and up is high", "34 to 66 moderate", "under 34 low"]
        for phrase in bands { #expect(recovery.contains(phrase), "Recovery: \(phrase) in \(recovery)") }
        let measured = isGerman ? "Es zählt nur gemessener Schlaf" : "Only measured sleep counts"
        #expect(recovery.contains(measured))
        let sectionRule = isGerman
            ? "Fehlen Schlafmessungen oder gibt es nur eine Schätzung aus der Zeit im Bett, ist deine Erholung der Ausgangswert für die Tagesform."
            : "If sleep data is missing or estimated from time in bed, readiness starts from recovery."
        let cardRule = isGerman ? "Wurde dein Schlaf nur geschätzt oder fehlen Schlafdaten, ist deine Erholung der Ausgangswert für die Tagesform."
            : "If sleep wasn’t measured, readiness starts from recovery, even when there’s an estimate based on time in bed."
        for (text, rule) in [(readiness, sectionRule), (card, cardRule)] {
            let start = try #require(text.range(of: rule))
            let deduction = try #require(text.range(of: isGerman ? "bis zu 10 Punkte" : "up to 10 points"))
            #expect(start.upperBound <= deduction.lowerBound)
        }
    }

    /// r2 #3: `sleep_estimated` decodes when present, false when absent, and survives the day cache.
    @Test func sleepEstimatedDecodesOnlyWhenPresent() throws {
        let estimated = try Fixture.decode(DailyScore.self, "daily_score_estimated_sleep")
        #expect(estimated.sleepEstimated)
        #expect(try !Fixture.decode(DailyScore.self, "daily_score").sleepEstimated, "an absent key is a measured night")
        let cached = try APIClient.jsonDecoder.decode(DailyScore.self, from: APIClient.jsonEncoder.encode(estimated))
        #expect(cached.sleepEstimated)
    }

    /// r2 #3: a night with only time in bed keeps its Sleep values, labelled as estimated, and is not a Recovery input; the
    /// Readiness says it came from Recovery alone.
    @Test("An estimated night: labelled in Sleep, out of Recovery, Readiness from Recovery alone", arguments: [true, false])
    func anEstimatedNightIsNotARecoveryInput(_ isGerman: Bool) throws {
        let score = try Fixture.decode(DailyScore.self, "daily_score_estimated_sleep")
        let content = ScoreGuideContent(score: score, locale: isGerman ? Self.german : Self.english)
        let estimatedLabel = isGerman ? "Aus der Zeit im Bett geschätzt" : "Estimated from time in bed"
        let sleep = try section(.sleep, content)
        // Slept and the performance are the night's estimates; the need isn't.
        try #require(sleep.values.count == 3)
        #expect(sleep.values.map(\.detail) == [estimatedLabel, nil, estimatedLabel], "\(sleep.values)")
        let recovery = try section(.recovery, content)
        #expect(recovery.values.count == 4, "the Recovery, HRV, resting heart rate, breathing rate; no sleep: \(recovery.values)")
        #expect(!recovery.values.map(\.title).contains(sleep.values[2].title), "\(recovery.values)")
        let readiness = try section(.readiness, content)
        let fromRecovery = isGerman ? "geht diese Tagesform allein von der Erholung aus" : "this Readiness starts from Recovery alone"
        #expect(readiness.notes.contains { $0.contains(fromRecovery) }, "\(readiness.notes)")
    }

    /// r2 #3: a measured night (the key absent) stays a Recovery input, with no estimate label or note.
    @Test func aMeasuredNightStaysARecoveryInput() throws {
        let content = ScoreGuideContent(score: try Fixture.decode(DailyScore.self, "daily_score"), locale: Self.english)
        let recovery = try section(.recovery, content)
        #expect(recovery.values.map(\.title).last == "Sleep performance", "\(recovery.values)")
        #expect(try section(.sleep, content).values.allSatisfy { $0.detail == nil })
        #expect(try section(.readiness, content).notes.isEmpty)
    }

    /// r2 #5: the value rows' percent in the region's format: a no-break space before % in German.
    @Test func percentValuesFollowTheLocale() throws {
        let german = ScoreGuideContent(score: MockData.todayScore, locale: Self.german)
        #expect(try section(.recovery, german).values.first?.text == "82\u{00A0}%")
        #expect(try section(.sleep, german).values.last?.text == "94\u{00A0}%")
        let english = ScoreGuideContent(score: MockData.todayScore, locale: Self.english)
        #expect(try section(.recovery, english).values.first?.text == "82%")
    }

    /// F9b: the strain tile keeps its band beside an earlier day or "calibrating".
    @Test func strainTileKeepsAllOutBesideTheDayOrCalibrating() {
        let value = Fmt.strain(21)
        let allOut = TodayStrainBand.allOut.spoken
        let earlier = tiles(strain: 21, caption: "Yesterday", isEarlierDay: true)
        #expect(earlier.strainSpoken == "\(value), \(allOut), Yesterday, not today's score")
        let calibrating = tiles(strain: 21, caption: "calibrating", isEarlierDay: false)
        #expect(calibrating.strainSpoken == "\(value), \(allOut), calibrating")
    }

    private func tiles(strain: Double, caption: String?, isEarlierDay: Bool) -> TodayTilesContent {
        TodayTilesContent(recovery: nil, recoveryCaption: caption, hrvWeek: [], sleepMinutes: nil, caption: caption,
                          sleepWeek: TodaySleepWeek(nights: []), strain: strain, isEarlierDay: isEarlierDay)
    }

    private func missingScore(_ reason: CalibratingReason, rhrDays: Int) -> DailyScore {
        var score = MockData.calibratingScore
        score.calibratingReason = reason
        score.baselineRhrDays = rhrDays
        return score
    }

    private func recoveryNotes(_ score: DailyScore, blocker: CalibrationBlocker? = nil) throws -> [String] {
        let content = ScoreGuideContent(score: score, blocker: blocker)
        return try #require(content.sections.first { $0.id == .recovery }).notes
    }
}

/// The guide built the way Today builds it (`TodayContent.scoreGuide`), from the demo scenarios.
@MainActor
@Suite("Score guide from Today's content")
struct ScoreGuideTodayTests {
    /// F4a: a check-in estimate carries the tile's source and says it isn't an overnight score.
    @Test func aCheckInEstimateIsExplainedAsOne() throws {
        let base = board()
        var presentation = base.presentation
        presentation.tiles.recoveryRing = .estimated(61, .medium)
        let content = Self.content(base, presentation: presentation)
        let recovery = try #require(content.scoreGuide.sections.first { $0.id == .recovery })
        let value = try #require(recovery.values.first)
        #expect(value.text == Self.percent(61), "in the region's format, as Today builds it")
        #expect(value.detail == RecoveryRing.source(.medium))
        #expect(recovery.notes.contains("This Recovery is estimated from your morning check-in, not scored overnight."),
                "\(recovery.notes)")
    }

    /// F5: a `short_history` row with a known blocker (Garmin, no HRV) explains the missing HRV.
    @Test func blockedEarlyExplainsTheMissingHRV() throws {
        let content = board(.blockedEarly)
        guard case .blocked(let blocker) = content.presentation.note else {
            Issue.record("blockedEarly should resolve a blocker: \(String(describing: content.presentation.note))")
            return
        }
        #expect(blocker.signals == [.hrv])
        let recovery = try #require(content.scoreGuide.sections.first { $0.id == .recovery })
        #expect(recovery.values.first?.text == Self.percent(71), "the Recovery is displayed")
        #expect(recovery.notes.first?.hasPrefix("No HRV has reached RYFT from your nights.") == true, "\(recovery.notes)")
        #expect(recovery.notes.contains("Garmin Connect doesn't share HRV with Apple Health."), "\(recovery.notes)")
    }

    /// F8: a row without `sleep_actual_min` shows the tile's minutes (today's opened night), not none.
    @Test func sleepShowsTheTilesMinutes() throws {
        let base = board()
        var presentation = base.presentation
        presentation.tiles.source?.sleepActualMin = nil
        let content = Self.content(base, presentation: presentation, detailSleepMin: 452)
        #expect(content.sleepMinutes == 452)
        let sleep = try #require(content.scoreGuide.sections.first { $0.id == .sleep })
        #expect(sleep.values.first == ScoreGuideContent.Value(title: String(localized: "Slept"), text: "7:32 h"), "\(sleep.values)")
    }

    /// Today builds the guide in the device's region (this simulator's may be German: "61 %").
    private static func percent(_ value: Int) -> String {
        ScoreGuideContent.Words(locale: .current).percent(value)
    }

    private static func content(_ base: TodayContent, presentation: TodayPresentation,
                                detailSleepMin: Int? = nil) -> TodayContent {
        TodayContent(facts: base.facts, presentation: presentation, hero: base.hero, hasDataSource: base.hasDataSource,
                     readinessWeek: base.readinessWeek, detailSleepMin: detailSleepMin ?? base.detailSleepMin)
    }

    private func board(_ scenario: TodayScenario? = nil) -> TodayContent {
        let state = AppState.preview(scenario: scenario)
        let sync = SyncService.ungated(env: state.env)
        let steps = LiveSyncSteps(state: state, sync: sync)
        let coordinator = SyncCoordinator(steps: steps, clock: state.env.clock)
        return TodayViewModel(state: state, sync: sync, coordinator: coordinator, apiStatus: APIStatus()).content
    }
}
