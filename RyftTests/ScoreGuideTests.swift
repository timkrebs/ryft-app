import Foundation
import Testing
@testable import Ryft

@Suite("Score guide content and strain")
struct ScoreGuideTests {
    private let board = ScoreGuideContent(score: MockData.todayScore)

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

        let estimated = ScoreGuideContent(score: MockData.todayScore, shown: .init(recovery: 61, recoveryDetail: "Estimated"))
        let estimate = try #require(estimated.sections.first { $0.id == .recovery }?.values.first)
        #expect(estimate.text == "61%" && estimate.detail == "Estimated")

        let earlier = ScoreGuideContent(score: MockData.todayScore, shown: .init(recovery: 82, day: "Yesterday"))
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
        #expect(notes == ["No HRV has reached RYFT from your nights. When Recovery is shown, it uses the other inputs that arrived."])
    }

    @Test func missingHRVNamesBothSignalsWhenRestingHeartRateCountIsZero() throws {
        let notes = try recoveryNotes(missingScore(.noHrv, rhrDays: 0))
        #expect(notes == ["No HRV or resting heart rate has reached RYFT from your nights. When Recovery is shown, it uses the other inputs that arrived."])
    }

    @Test func missingRestingHeartRateNamesOnlyRestingHeartRate() throws {
        let notes = try recoveryNotes(missingScore(.noRhr, rhrDays: 0))
        #expect(notes == ["No resting heart rate has reached RYFT from your nights. When Recovery is shown, it uses the other inputs that arrived."])
    }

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
