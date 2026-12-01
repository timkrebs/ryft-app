import Foundation
import Testing
@testable import Ryft

@Suite("Fitness sections")
struct FitnessSectionsTests {
    private let locale = Locale(identifier: "en_US")

    @Test func scoredDayShowsAllSections() throws {
        let sections = FitnessSections(detail: try scoredDetail(), locale: locale)
        let load = try #require(sections.load)
        guard case let .band(cardio) = load.cardio, case let .band(muscular) = load.muscular else {
            Issue.record("Expected both training-load parts to have a band")
            return
        }
        #expect(cardio.state == .optimal && cardio.acute == 612 && cardio.low == 432 && cardio.high == 702 && cardio.ratio == 1.13)
        #expect(muscular.state == .below && muscular.acute == 118 && muscular.low == 120 && muscular.high == 195 && muscular.ratio == 0.79)
        #expect(sections.cardio?.vo2max?.value == "47.5")
        #expect(sections.cardio?.vo2max?.delta?.contains("+0.4") == true)
        #expect(sections.cardio?.hrr?.value == "34")
        #expect(sections.muscles != nil && !sections.isEmpty)
    }

    @Test func newAccountShowsOnlyBaselineCounts() throws {
        let score = try Fixture.decode(DailyScore.self, "daily_score_fitness_new_account")
        let detail = DayDetail(score: score, sleep: nil, workouts: [])
        let sections = FitnessSections(detail: detail, locale: locale)
        let load = try #require(sections.load)
        #expect(load.cardio == .building(daysWithData: 6, needed: 21))
        #expect(load.muscular == .building(daysWithData: 0, needed: 21))
        #expect(sections.cardio == nil && sections.muscles == nil)
    }

    @Test func enoughDaysWithAnUnknownStateShowsUnavailable() throws {
        var detail = try scoredDetail()
        let load = try #require(detail.score.trainingLoad)
        let part = LoadPart(acute7D: 612, chronic28DWeekly: 540, ratio: 1.13, optimalLow: 432, optimalHigh: 702,
                            state: nil, daysWithData: 21, windowDays: 28)
        detail.score.trainingLoad = TrainingLoad(cardio: part, muscular: load.muscular)

        let sections = FitnessSections(detail: detail, locale: locale)
        #expect(sections.load?.cardio == .unavailable)
        if case .band(let band)? = sections.load?.muscular {
            #expect(band.state == .below)
        } else {
            Issue.record("Expected the muscular load band to remain available")
        }
    }

    @Test func vo2maxOnlyHasNoRecoveryOrDeltaTile() throws {
        let score = DailyScore(day: "2026-11-26", vo2max: 47.5)
        let detail = DayDetail(score: score, sleep: nil, workouts: [])
        let sections = FitnessSections(detail: detail, locale: Locale(identifier: "de_DE"))
        let cardio = try #require(sections.cardio)
        let vo2max = try #require(cardio.vo2max)
        #expect(sections.load == nil)
        #expect(vo2max.value == "47,5" && vo2max.unit == "ml/kg/min" && vo2max.delta == nil)
        #expect(cardio.hrr == nil)
    }

    @Test func hrrOnlyHasNoVO2MaxTile() throws {
        let score = DailyScore(day: "2026-11-26", hrrBpm: 33.5)
        let detail = DayDetail(score: score, sleep: nil, workouts: [])
        let cardio = try #require(FitnessSections(detail: detail, locale: locale).cardio)
        #expect(cardio.hrr?.value == "34" && cardio.hrr?.unit == "bpm")
        #expect(cardio.vo2max == nil)
    }

    /// A change that rounds to zero is "0.0", never "+0.0"/"-0.0"; VoiceOver hears the reference spelled out.
    @Test func vo2maxChangeRoundsBeforeTheSign() throws {
        let en = Locale(identifier: "en_US")
        #expect(FitnessCardio.signedChange(0.4, locale: en) == "+0.4")
        #expect(FitnessCardio.signedChange(-1.26, locale: en) == "-1.3")
        #expect(FitnessCardio.signedChange(0.04, locale: en) == "0.0")
        #expect(FitnessCardio.signedChange(-0.04, locale: en) == "0.0")
        let score = DailyScore(day: "2026-11-26", vo2max: 47.5, vo2maxDelta7D: 0.4)
        let tile = try #require(FitnessSections(detail: DayDetail(score: score, sleep: nil, workouts: []), locale: en).cardio?.vo2max)
        #expect(tile.delta == "+0.4 vs 7 d")
        #expect(tile.accessibilityValue.contains("+0.4 versus 7 days ago"))
        #expect(!tile.accessibilityValue.contains("vs 7 d"))
    }

    @Test func absentDataCreatesNoSections() {
        let score = DailyScore(day: "2026-11-26", vo2maxDelta7D: 0.4, activeMin: 74)
        var detail = DayDetail(score: score, sleep: nil, workouts: [])
        #expect(FitnessSections(detail: nil, locale: locale).isEmpty)
        let sections = FitnessSections(detail: detail, locale: locale)
        #expect(sections.load == nil && sections.cardio == nil && sections.muscles == nil)
        detail.muscles = []
        #expect(FitnessSections(detail: detail, locale: locale).isEmpty)
    }

    @Test func muscleGroupsKeepContractOrder() throws {
        let detail = try Fixture.decode(DayDetail.self, "day_detail_fitness")
        let muscles = try #require(FitnessSections(detail: detail, locale: locale).muscles)
        #expect(muscles.front.map(\.muscle) == [.chest, .frontDelts, .sideDelts, .biceps, .forearms, .abs, .obliques, .quads, .adductors])
        #expect(muscles.back.map(\.muscle) == [.lats, .upperBack, .traps, .rearDelts, .triceps, .lowerBack, .glutes, .hamstrings, .calves])
        let chest = try #require(muscles.front.first)
        #expect(chest.accessibilityLabel == Muscle.chest.title && chest.freshness == "38")
        #expect(chest.accessibilityValue.contains("38") && chest.accessibilityValue.contains("14"))
    }

    @Test @MainActor func pageContentGatesFitnessByFlagAndBoardState() throws {
        let detail = try scoredDetail()
        var content = StrainPreview.content()
        content.fitness = StrainViewModel.fitnessSections(detail: detail, structureV2: false, look: content.board.look, locale: locale)
        #expect(content.fitness == nil)
        #expect(StrainViewModel.fitnessSections(detail: detail, structureV2: true, look: .loaded, locale: locale) != nil)
        #expect(StrainViewModel.fitnessSections(detail: detail, structureV2: true, look: .loading, locale: locale) == nil)
        let failure = SleepLoadFailure(reason: .unreachable)
        #expect(StrainViewModel.fitnessSections(detail: detail, structureV2: true, look: .failed(failure), locale: locale) == nil)
        #expect(StrainViewModel.fitnessSections(detail: nil, structureV2: true, look: .loaded, locale: locale) == nil)
    }

    // MARK: Codex review of #157

    /// Finding 3: below 21 days C1 withholds the band, so a `state` sent anyway shows the baseline count, never a band.
    @Test func coverageComesBeforeState() throws {
        let part = LoadPart(acute7D: 612, chronic28DWeekly: 540, ratio: 1.13, optimalLow: 432, optimalHigh: 702,
                            state: .optimal, daysWithData: 6, windowDays: 28)
        let detail = DayDetail(score: DailyScore(day: "2026-11-26", trainingLoad: TrainingLoad(cardio: part, muscular: part)),
                               sleep: nil, workouts: [])
        let load = try #require(FitnessSections(detail: detail, locale: locale).load)
        #expect(load.cardio == .building(daysWithData: 6, needed: 21))
    }

    /// Finding 3: a missing count, or one outside 0…window_days, is unavailable, never "0 of 21 days".
    @Test(arguments: [nil, -1, 29])
    func invalidCountIsUnavailable(days: Int?) throws {
        let part = LoadPart(acute7D: 612, chronic28DWeekly: 540, ratio: 1.13, optimalLow: 432, optimalHigh: 702,
                            state: .optimal, daysWithData: days, windowDays: 28)
        let detail = DayDetail(score: DailyScore(day: "2026-11-26", trainingLoad: TrainingLoad(cardio: part, muscular: nil)),
                               sleep: nil, workouts: [])
        let load = try #require(FitnessSections(detail: detail, locale: locale).load)
        #expect(load.cardio == .unavailable)
        #expect(load.muscular == .unavailable)
    }

    /// Finding 4: a malformed cardio part leaves the valid muscular band; with neither part there's no section.
    @Test func validSiblingStillShows() throws {
        let original = try #require(try scoredDetail().score.trainingLoad)
        let detail = DayDetail(score: DailyScore(day: "2026-11-26", trainingLoad: TrainingLoad(cardio: nil, muscular: original.muscular)),
                               sleep: nil, workouts: [])
        let load = try #require(FitnessSections(detail: detail, locale: locale).load)
        #expect(load.cardio == .unavailable)
        guard case .band(let band) = load.muscular else { Issue.record("Expected the muscular band"); return }
        #expect(band.state == .below)
        let none = DayDetail(score: DailyScore(day: "2026-11-26", trainingLoad: TrainingLoad(cardio: nil, muscular: nil)),
                             sleep: nil, workouts: [])
        #expect(FitnessSections(detail: none, locale: locale).load == nil)
    }

    /// Finding 2: a newer score (a range refresh) wins over the cached detail's for load and cardio; muscles stay the detail's.
    @Test func newerScoreWinsOverTheDetails() throws {
        let detail = try scoredDetail()
        let newer = LoadPart(acute7D: 900, chronic28DWeekly: 540, ratio: 1.67, optimalLow: 432, optimalHigh: 702,
                             state: .above, daysWithData: 28, windowDays: 28)
        var score = detail.score
        score.trainingLoad = TrainingLoad(cardio: newer, muscular: detail.score.trainingLoad?.muscular)
        score.vo2max = 48.1
        let sections = FitnessSections(detail: detail, score: score, locale: locale)
        guard case .band(let band)? = sections.load?.cardio else { Issue.record("Expected the cardio band"); return }
        #expect(band.state == .above && band.acute == 900)
        #expect(sections.cardio?.vo2max?.value == "48.1")
        #expect(sections.muscles == FitnessSections(detail: detail, locale: locale).muscles)
    }

    /// #172: in Demo a range refresh after the detail is the newest score (`Repository.newestScore`). Its score must carry
    /// the detail's load and cardio, or Fitness drops both sections (`testFitnessSectionsInDemo`, failing on slower VMs).
    @Test func demoRangeRefreshKeepsLoadAndCardio() async throws {
        let today = try #require(DayFormat.date(from: MockData.todayScore.day))
        for date in [today, DayFormat.shift(today, days: -1)] {
            let detail = MockData.detail(for: date)
            let range = try await MockDataSource.shared.days(from: date, to: date)
            let newest = try #require(range.first)
            #expect(newest.trainingLoad == detail.score.trainingLoad && newest.trainingLoad != nil)
            #expect(newest.vo2max == detail.score.vo2max && newest.hrrBpm == detail.score.hrrBpm && newest.vo2max != nil)
            let sections = FitnessSections(detail: detail, score: newest, locale: locale)
            #expect(sections.load != nil && sections.cardio != nil && sections.muscles != nil)
        }
    }

    private func scoredDetail() throws -> DayDetail {
        var detail = try Fixture.decode(DayDetail.self, "day_detail_fitness")
        detail.score = try Fixture.decode(DailyScore.self, "daily_score_fitness")
        return detail
    }
}
