#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionTodayBriefingTests {
    @Test(arguments: [
        (0, DirectionRecoveryBand.low), (33, .low), (34, .moderate), (66, .moderate), (67, .high), (100, .high),
    ])
    func bandSentencesInBothLanguages(score: Int, expected: DirectionRecoveryBand) {
        let band = DirectionRecoveryBand.from(score: score)
        #expect(band == expected)
        let english: String
        let german: String
        switch expected {
        case .high:
            english = "Your recovery is high. Up for a workout?"
            german = "Du bist gut erholt. Wie wäre es mit einem Training?"
        case .moderate:
            english = "Your recovery is moderate. Aim for a steady workout today."
            german = "Du bist teilweise erholt. Wähle heute ein ruhiges Training."
        case .low:
            english = "Your recovery is low. Give yourself an easy day."
            german = "Dein Erholungswert ist niedrig. Gönn dir einen ruhigen Tag."
        }
        #expect(DirectionLiveMeasurements.briefing(band: band, calibrating: false, estimated: false, coachLine: nil,
                                                   locale: Locale(identifier: "en")) == english)
        #expect(DirectionLiveMeasurements.briefing(band: band, calibrating: false, estimated: false, coachLine: nil,
                                                   locale: Locale(identifier: "de")) == german)
    }

    @Test(arguments: [
        (DirectionRecoveryBand.high, "Your recovery is high", "If you feel up to it, try a harder workout today.",
         "Du bist gut erholt", "Wenn du magst, trainiere heute etwas intensiver."),
        (.moderate, "Your recovery is moderate", "Finish today’s workout with a little energy to spare.",
         "Du bist teilweise erholt", "Lass beim Training heute etwas Kraft übrig."),
        (.low, "Your recovery is low", "Give yourself time to rest today.", "Dein Erholungswert ist niedrig", "Gönn dir heute etwas Ruhe."),
    ])
    func detailBannerInBothLanguages(band: DirectionRecoveryBand, title: String, subtitle: String,
                                     germanTitle: String, germanSubtitle: String) {
        let english = Locale(identifier: "en")
        let german = Locale(identifier: "de")
        #expect(DirectionUnwiredNotice.localized(band.detailTitleKey, locale: english) == title)
        #expect(DirectionUnwiredNotice.localized(band.detailSubtitleKey, locale: english) == subtitle)
        #expect(DirectionUnwiredNotice.localized(band.detailTitleKey, locale: german) == germanTitle)
        #expect(DirectionUnwiredNotice.localized(band.detailSubtitleKey, locale: german) == germanSubtitle)
    }

    @Test func noBriefingWithoutMeasuredRecoveryOrDuringCalibration() {
        let locale = Locale(identifier: "en")
        #expect(DirectionLiveMeasurements.briefing(band: nil, calibrating: false, estimated: false, coachLine: "Coach", locale: locale).isEmpty)
        #expect(DirectionLiveMeasurements.briefing(band: .high, calibrating: true, estimated: false, coachLine: "Coach", locale: locale).isEmpty)
        #expect(DirectionLiveMeasurements.briefing(band: .high, calibrating: false, estimated: true, coachLine: "Coach", locale: locale).isEmpty)
    }

    @Test(arguments: [false, true])
    func todaysCoachBriefReplacesBandWhenEnabled(enabled: Bool) throws {
        let rig = DirectionProfileTestRig(flags: [.todayRecommendation: enabled])
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let score = DailyScore(day: reads.key, readiness: 82, state: .balanced, recovery: 82, strain: 10,
                               baselineDays: 12, computedAt: rig.clock.now(), scoringState: .scored)
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let brief = try CoachBriefTestSupport.edited(MockCoach.Scenario.mara.fixtureName) { $0["day"] = reads.key }
        let pages = try #require(reads.pages(today: rig.screens.today, brief: brief))
        let coach = CoachBriefPresentation(brief, strainSoFar: score.strain, now: rig.clock.now(), calendar: reads.calendar, locale: reads.locale)
        #expect(pages.today.briefingSubtitle == (enabled ? coach.line : "Your recovery is high. Up for a workout?"))
        #expect(pages.today.recoveryBand == "High")
        #expect(pages.recovery.briefingTitle == (enabled ? coach.stanceWord : "Your recovery is high"))
        #expect(pages.recovery.briefingSubtitle == (enabled ? coach.line : "If you feel up to it, try a harder workout today."))

        let yesterday = DayFormat.string(from: DayFormat.shift(reads.day, days: -1, calendar: reads.calendar), calendar: reads.calendar)
        let oldBrief = try CoachBriefTestSupport.edited(MockCoach.Scenario.mara.fixtureName) { $0["day"] = yesterday }
        #expect(reads.pages(today: rig.screens.today, brief: oldBrief)?.today.briefingSubtitle == "Your recovery is high. Up for a workout?")
    }

    @Test(arguments: [false, true])
    func strainTileOpensDailyStrain(prototype: Bool) async throws {
        let data = DirectionDeviceFixtures.device.today
        let content = DirectionUnwiredContent(day: data.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil, requestID: nil)
        let status = DirectionReadStatus(state: .device, data: content, seconds: 0) {}
        var route: DirectionRoute?
        let page = Group {
            if prototype {
                DirectionToday(data: data, states: DirectionStateFixtures.data, state: .device)
            } else {
                DirectionToday(data: data, calendar: content.calendar, readStatus: status, showsEffort: false)
            }
        }
        .environment(\.directionOpen) { route = $0 }
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("Strain is a route button") { window.nodes().contains { $0.identifier == "direction.today.strain" } }
            let strain = try #require(window.nodes().first { $0.identifier == "direction.today.strain" })
            try #require(strain.activate())
            #expect(route == .strainDetail)
        }
    }
}
#endif
