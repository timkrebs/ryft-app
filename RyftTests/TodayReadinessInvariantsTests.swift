import Foundation
import Testing
@testable import Ryft

// #203 removed `ReadinessCopy.sentence(…)` and its tests. The invariants behind them still hold for what Today
// shows in its place: the orbit's label and spoken value, the note under the orbit, and the baselines counter.
// Synthetic rows, fixed dates.

private let day = "2026-10-22"
private let computed = Date(timeIntervalSince1970: 1_792_650_000)

/// Scored days before `day`, oldest first, without vitals (path L stays on its short-history branch).
private func history(_ count: Int) -> [DailyScore] {
    guard count > 0, let today = DayFormat.date(from: day) else { return [] }
    return (1...count).reversed().map { offset in
        DailyScore(day: DayFormat.string(from: DayFormat.shift(today, days: -offset)), readiness: 70, recovery: 66,
                   strain: 6, baselineDays: 0, calibrating: true, computedAt: computed, scoringState: .scored)
    }
}

@Suite("Today: the readiness copy's invariants on the orbit, its note and the counter")
struct TodayReadinessInvariantsTests {
    // MARK: an unscored row never reads as calibrating

    /// API.md's placeholder (`DailyScore.empty`), the same with year-1 `computed_at` as the wire sends it, and a row
    /// claiming `calibrating` without `computed_at`: no baselines label, no counter, no learning note, no "of 7".
    @MainActor @Test(arguments: [0, 3])
    func anUnscoredRowIsNeverLearningItsBaseline(priorDays: Int) throws {
        let decoded = try Fixture.decode(DayDetail.self, "day_unscored").score
        let rows: [(String, DailyScore)] = [
            ("empty", .empty(day: day)),
            ("placeholder", DailyScore(day: day, state: .calibrating, baselineDays: 0, calibrating: false,
                                       computedAt: Date(timeIntervalSince1970: -62_135_596_800))),
            ("wire placeholder", DailyScore(day: day, readiness: decoded.readiness, state: decoded.state,
                                            baselineDays: decoded.baselineDays, calibrating: decoded.calibrating,
                                            computedAt: decoded.computedAt)),
            ("claims calibrating", DailyScore(day: day, state: .calibrating, baselineDays: 2, calibrating: true)),
        ]
        for (name, row) in rows {
            #expect(row.standing == .unscored, "\(name)")
            let content = Self.content(row, prior: history(priorDays))
            if case .calibrating = content.hero { Issue.record("\(name): the baselines counter") }
            #expect(content.orbit.calibration == nil, "\(name)")
            #expect(content.readinessLabel != String(localized: "Baselines"), "\(name)")
            if case .learning? = content.gaugeNote { Issue.record("\(name): a learning note") }
            let spoken = Self.spokenOrbit(content)
            #expect(!spoken.contains("of 7") && !spoken.localizedCaseInsensitiveContains("baseline"), "\(name): \(spoken)")
            let note = content.gaugeNoteText ?? ""
            #expect(!note.localizedCaseInsensitiveContains("baseline") && !note.contains("of 7"), "\(name): \(note)")
            let snapshot = ReadinessSnapshot.make(day: day, presentation: content.presentation, now: computed)
            #expect(snapshot?.kind != .calibrating && snapshot?.baselineNights == nil, "\(name)")
        }
    }

    // MARK: no_hrv / no_rhr never count nights

    @MainActor @Test("no_* rows never count nights or show a digit",
                     arguments: [(0, 74 as Int?), (0, nil), (3, 74), (6, nil), (24, 70)])
    func noReasonRowsNeverCountNights(_ days: Int, _ readiness: Int?) {
        for reason in [CalibratingReason.noHrv, .noRhr] {
            let row = DailyScore(day: day, readiness: readiness, state: .calibrating, baselineDays: days, calibrating: true,
                                 computedAt: computed, scoringState: .scored, baselineHrvDays: days, baselineRhrDays: 24,
                                 calibratingReason: reason)
            let content = Self.content(row, prior: history(4))
            #expect(content.hero == .score, "\(reason) \(days)")
            #expect(content.orbit.calibration == nil, "\(reason) \(days)")
            #expect(content.readinessLabel != String(localized: "Baselines"))
            guard case .blocked? = content.gaugeNote else {
                Issue.record("\(reason) \(days): expected the blocked note, got \(String(describing: content.gaugeNote))")
                continue
            }
            let note = content.gaugeNoteText ?? ""
            #expect(!note.isEmpty && !note.contains(where: \.isNumber), "\(note)")
            // VoiceOver hears the note with the gauge: it adds no count either.
            #expect(content.gaugeSpokenNote == note)
            #expect(!Self.spokenOrbit(content).contains("of 7"))
            let snapshot = ReadinessSnapshot.make(day: day, presentation: content.presentation, now: computed)
            #expect(snapshot?.kind != .calibrating && snapshot?.baselineNights == nil)
        }
        // The legacy row (no reason, a short history) keeps its counter.
        let legacy = DailyScore(day: day, readiness: readiness, state: .calibrating, baselineDays: days, calibrating: true,
                                computedAt: computed, scoringState: .scored)
        let content = Self.content(legacy, prior: history(4))
        #expect(content.orbit.calibration?.counted == min(days, 7))
        #expect(Self.spokenOrbit(content).contains("of 7\u{00A0}nights"))
    }

    // MARK: calibrating rows count nights

    /// The counter counts nights so far against 7 (it used to count nights to go): the orbit's count, its spoken value
    /// with the no-break space, the "Baselines" label, the widget's nights, and the S2 note's words.
    @MainActor @Test(arguments: [1, 4])
    func calibratingRowsCountNights(_ nights: Int) {
        let row = DailyScore(day: day, state: .calibrating, baselineDays: nights, calibrating: true, computedAt: computed,
                             scoringState: .scored, baselineHrvDays: nights, baselineRhrDays: nights,
                             calibratingReason: .shortHistory)
        let content = Self.content(row, prior: history(nights))
        #expect(content.hero == .calibrating(nights: nights))
        #expect(content.orbit.calibration?.counted == nights)
        #expect(content.readinessLabel == String(localized: "Baselines"))
        #expect(Self.spokenOrbit(content)
            == "\(nights) of 7\u{00A0}nights. Readiness appears once the baselines are complete.")
        let snapshot = ReadinessSnapshot.make(day: day, presentation: content.presentation, now: computed)
        #expect(snapshot?.kind == .calibrating && snapshot?.baselineNights == nights)

        // S2: the same row with a readiness: the score, and the note counts the same nights.
        var scored = row
        scored.readiness = 71
        scored.recovery = 71
        let s2 = Self.content(scored, prior: history(nights))
        #expect(s2.hero == .score && s2.orbit.calibration?.counted == nights)
        #expect(s2.gaugeNoteText == "Learning your baselines: \(nights) of 7\u{00A0}nights.")
        #expect(s2.gaugeSpokenNote == s2.gaugeNoteText)
    }

    // MARK: helpers

    @MainActor private static func content(_ today: DailyScore, prior: [DailyScore]) -> TodayContent {
        let now = (DayFormat.date(from: day) ?? computed).addingTimeInterval(7.5 * 3_600)
        var s = TodaySyncFacts(now: now)
        s.today = today
        s.prior = prior
        s.hasScoredDay = (prior + [today]).contains(where: TodayStates.isScored)
        let p = TodayPresentation.decide(s.scores)
        return TodayContent(facts: s, presentation: p, hero: TodayStates.hero(s, presentation: p), hasDataSource: true,
                            readinessWeek: [], detailSleepMin: nil)
    }

    /// The orbit's VoiceOver value as `TodayView` builds it: the mode's spoken value, then the note it is given.
    private static func spokenOrbit(_ c: TodayContent) -> String {
        switch c.orbit {
        case .scored(let v, _):
            let spoken = OrbitGauge.spokenValue(v, showsBand: c.showsReadinessBand, delta: c.readinessDelta,
                                                recoveryConfidence: c.recoveryConfidence, speaksReadinessScale: true)
            return c.gaugeSpokenNote.map { "\(spoken). \($0)" } ?? spoken
        case .calibrating(let calibration):
            return OrbitGauge.spokenValue(calibration)
        case .pending(let previous):
            return "\(OrbitGauge.spokenPending(previous)). \(c.pendingSpokenNote)"
        }
    }
}
