import Foundation
import Testing
@testable import Ryft

/// The coach brief's wire models against the JSON examples of `API.md` -> Coach (RFT-171). The fixtures
/// `coach-*.json` are copied verbatim from the contract; they are never edited to make a test pass.
@Suite("Coach brief decoding")
struct CoachBriefDecodingTests {
    private func brief(_ name: String) throws -> CoachBrief {
        try Fixture.decode(CoachBrief.self, name)
    }

    @Test func buildDay() throws {
        let b = try brief("coach-brief-mara-build")
        #expect(b.day == "2027-01-18" && !b.stale)
        #expect(b.setup == CoachSetup(state: .ready, missing: []))
        #expect(b.stance == .build)
        #expect(b.train.strainTarget == CoachRange(min: 11.2, max: 15.2) && b.train.shift.isEmpty)
        let fuel = try #require(b.fuel)
        #expect(fuel.energyKcal == 2395 && fuel.proteinG == 130 && fuel.carbG == 300 && fuel.fatG == 75)
        #expect(fuel.deficit == .noDeficit && fuel.deficitReason == nil && fuel.deficitSignals.isEmpty)
        #expect(fuel.sessionClass == .moderate && fuel.sessionClassSource == .target)
        #expect(fuel.delta == CoachFuelDelta(energyKcal: 90, proteinG: 0, carbG: 40, fatG: -8, reason: .sessionClass))
        #expect(b.recover == CoachRecover(bedtimeFrom: "22:00", bedtimeTo: "22:30", wake: "06:45", needMin: 465))
        #expect(b.reasons == [CoachReason(code: .recoveryHigh, pillar: .recovery, value: 72, usual: nil, unit: .score,
                                          days: nil, quality: .measured)])
        #expect(b.confidence == CoachConfidence(overall: .high, training: .measured, recovery: .measured, fuel: .measured))
        #expect(b.calibration == nil && b.guardrails.isEmpty && b.levers.isEmpty)
        let yesterday = try #require(b.yesterday)
        #expect(yesterday.strain == 11.6 && yesterday.strainTarget == CoachRange(min: 10.9, max: 14.9))
        #expect(yesterday.energyKcal == 2290 && yesterday.energyTargetKcal == 2305 && yesterday.stance == .build)
        #expect(yesterday.effect.isEmpty)
        #expect(b.asOf == DateParsing.rfc3339("2027-01-18T06:42:17Z"))
    }

    @Test func easeDay() throws {
        let b = try brief("coach-brief-jonas-ease")
        #expect(b.stance == .ease)
        #expect(b.train.strainTarget == CoachRange(min: 6.7, max: 10.7))
        #expect(b.train.shift == [.loadAboveUsual, .fuelLow])
        let fuel = try #require(b.fuel)
        #expect(fuel.energyKcal == 2900 && fuel.proteinG == 182 && fuel.carbG == 398 && fuel.fatG == 64)
        #expect(fuel.deficit == .loosened && fuel.deficitReason == .signals)
        #expect(fuel.deficitSignals == [.loadAboveUsual, .fuelLow])
        #expect(fuel.sessionClass == .zone2Low)
        #expect(fuel.delta?.reason == .deficitLoosened && fuel.delta?.energyKcal == 250)
        #expect(b.confidence.recovery == .estimated)
    }

    @Test func calibratingDay() throws {
        let b = try brief("coach-brief-calibrating")
        #expect(b.stance == .hold && b.train.strainTarget == nil)
        #expect(b.calibration == CoachCalibration(loadDays: 9, loadDaysNeeded: 21, nights: 4, nightsNeeded: 7))
        #expect(b.confidence == CoachConfidence(overall: .low, training: .missing, recovery: .estimated, fuel: .missing))
        #expect(b.fuel?.sessionClass == .rest && b.fuel?.sessionClassSource == .noSource && b.fuel?.delta == nil)
        #expect(b.levers == [CoachStep(code: .sleepWindow, days: nil)])
        #expect(b.yesterday?.stance == nil && b.yesterday?.strainTarget == nil)
    }

    @Test func pausedDay() throws {
        let b = try brief("coach-brief-paused")
        #expect(b.stance == .paused && b.train.strainTarget == nil && b.levers.isEmpty)
        #expect(b.fuel?.deficit == .paused && b.fuel?.deficitReason == .protective)
        #expect(b.fuel?.delta?.reason == .deficitPaused)
        #expect(b.reasons.map(\.code) == [.recoveryLow, .statusSick])
        let status = try #require(b.reasons.last)
        #expect(status.pillar == nil && status.value == nil && status.unit == nil && status.quality == .measured)
    }

    @Test func guardrailDay() throws {
        let b = try brief("coach-brief-guardrail")
        #expect(b.stance == .recover)
        #expect(b.train.strainTarget == CoachRange(min: 6, max: 10))
        #expect(b.train.shift == [.fuelLow, .availabilityRed])
        #expect(b.fuel?.deficit == .paused && b.fuel?.deficitReason == .availability && b.fuel?.deficitSignals == [])
        #expect(b.fuel?.delta?.reason == .other)
        #expect(b.reasons.last == CoachReason(code: .availabilityRed, pillar: .fuel, value: 24, usual: nil,
                                              unit: .kcalPerKgFfm, days: nil, quality: .measured))
        #expect(b.guardrails == [CoachGuardrail(code: .availabilityRed, since: "2027-01-16",
                                                changed: [.targetCapped, .deficitPaused, .energyRaised, .carbFloor],
                                                clearsWhen: CoachStep(code: .eatToPlan, days: nil))])
        #expect(b.yesterday?.effect == [.targetLowered, .deficitPaused])
        #expect(b.levers.map(\.code) == [.eatToPlan, .sleepWindow])
    }

    @Test func noFoodLogDay() throws {
        let b = try brief("coach-brief-no-food-log")
        #expect(b.stance == .build)
        #expect(b.confidence == CoachConfidence(overall: .medium, training: .measured, recovery: .measured, fuel: .missing))
        #expect(b.fuel?.energyKcal == 2540)
        #expect(b.yesterday?.energyKcal == nil && b.yesterday?.energyTargetKcal == 2420)
    }

    @Test func notSetUpDay() throws {
        let b = try brief("coach-brief-not-set-up")
        #expect(b.setup == CoachSetup(state: .notStarted, missing: [.goal, .height, .weight]))
        #expect(b.fuel == nil)
        #expect(b.stance == .hold && b.train.strainTarget == CoachRange(min: 9.5, max: 13.5))
        #expect(b.recover?.wake == "07:00")
    }

    @Test func staleBrief() throws {
        let b = try brief("coach-brief-stale")
        #expect(b.stale && b.day == "2027-01-17")
        #expect(b.asOf == DateParsing.rfc3339("2027-01-18T05:10:00Z"))
        #expect(b.stance == .build)
    }

    @Test func nullRecovery() throws {
        let b = try brief("coach-brief-null-recovery")
        #expect(b.stance == .hold && b.train.strainTarget == nil)
        #expect(b.confidence == CoachConfidence(overall: .low, training: .measured, recovery: .missing, fuel: .measured))
        #expect(b.reasons.isEmpty)
        #expect(b.fuel?.deficit == .active && b.fuel?.deficitReason == nil)
        #expect(b.fuel?.delta == CoachFuelDelta(energyKcal: -240, proteinG: 0, carbG: -60, fatG: 0, reason: .deficitResumed))
        #expect(b.levers == [CoachStep(code: .checkIn, days: nil)])
    }

    @Test func decisionLog() throws {
        let rows = try Fixture.decode([CoachDecision].self, "coach-decisions")
        let row = try #require(rows.first)
        #expect(rows.count == 1 && row.day == "2027-01-17")
        #expect(row.brief.stance == .build && !row.brief.stale)
        #expect(row.brief.fuel?.delta == nil)
        #expect(row.brief.yesterday?.stance == .hold && row.brief.yesterday?.energyKcal == nil)
        #expect(row.modelVersion == "2026.12.3" && row.coachingVersion == "1.2.0")
        #expect(row.writtenAt == DateParsing.rfc3339("2027-01-17T06:38:53Z"))
        let outcome = try #require(row.outcome)
        #expect(outcome.strain == 11.6 && outcome.energyKcal == 2290 && outcome.energyTargetKcal == 2305)
        #expect(outcome.athleteStatus == nil)
        #expect(outcome.finalAt == DateParsing.rfc3339("2027-01-18T06:42:18Z"))
    }

    // MARK: open values and whole numbers

    @Test func unknownCodesDecodeAndKeepTheirValue() throws {
        let original = try String(decoding: Fixture.data("coach-brief-guardrail"), as: UTF8.self)
        let edited = original
            .replacingOccurrences(of: "\"stance\": \"recover\"", with: "\"stance\": \"surge\"")
            .replacingOccurrences(of: "\"code\": \"recovery_medium\"", with: "\"code\": \"hrv_trend\"")
            .replacingOccurrences(of: "\"quality\": \"measured\" },\n    { \"code\": \"availability_red\"",
                                  with: "\"quality\": \"inferred\" },\n    { \"code\": \"availability_red\"")
            .replacingOccurrences(of: "\"code\": \"sleep_window\"", with: "\"code\": \"stretch\"")
            .replacingOccurrences(of: "\"deficit\": \"paused\"", with: "\"deficit\": \"resting\"")
            .replacingOccurrences(of: "\"pillar\": \"fuel\"", with: "\"pillar\": \"mind\"")
            .replacingOccurrences(of: "\"overall\": \"high\"", with: "\"overall\": \"certain\"")
        #expect(edited != original)

        let b = try APIClient.jsonDecoder.decode(CoachBrief.self, from: Data(edited.utf8))
        #expect(b.stance.rawValue == "surge" && !b.stance.isKnown)
        #expect(b.stance.resolved == .hold)
        #expect(b.reasons.first?.code.rawValue == "hrv_trend" && b.reasons.first?.code.isKnown == false)
        #expect(b.reasons.first?.quality.rawValue == "inferred")
        #expect(b.levers.last?.code.rawValue == "stretch" && b.levers.last?.code.isKnown == false)
        #expect(b.fuel?.deficit.rawValue == "resting")
        #expect(b.reasons.last?.pillar?.rawValue == "mind")
        #expect(b.confidence.overall.rawValue == "certain")
        // The known neighbours are untouched.
        #expect(b.levers.first?.code == .eatToPlan && b.guardrails.first?.code == .availabilityRed)
    }

    @Test func unknownSetupStateIsIncomplete() throws {
        let original = try String(decoding: Fixture.data("coach-brief-not-set-up"), as: UTF8.self)
        let edited = original.replacingOccurrences(of: "\"not_started\"", with: "\"parked\"")
        let b = try APIClient.jsonDecoder.decode(CoachBrief.self, from: Data(edited.utf8))
        #expect(b.setup.state.rawValue == "parked" && !b.setup.state.isKnown)
        #expect(b.setup.state.resolved == .incomplete)
        #expect(CoachSetupState.notStarted.resolved == .notStarted)
        #expect(CoachStance.paused.resolved == .paused && CoachStance.build.resolved == .build)
    }

    @Test func wholeNumbersDecodeAsFractions() throws {
        let json = #"{"min": 6, "max": 10}"#
        let range = try APIClient.jsonDecoder.decode(CoachRange.self, from: Data(json.utf8))
        #expect(range == CoachRange(min: 6.0, max: 10.0))
    }

    /// API.md, note for the app (A4): every field optional, every enum open, the screen never fails. `null` lists, missing
    /// keys, a wrong type and a list entry without its code all cost only themselves.
    @Test func nullListsAndMissingKeysStillDecode() throws {
        let json = #"""
        {
          "day": "2027-01-18",
          "setup": null,
          "train": { "strain_target": { "min": 6.7 }, "shift": null },
          "fuel": { "energy_kcal": 2900, "protein_g": 182, "carb_g": 398.0, "fat_g": 64, "deficit_signals": null,
                    "delta": { "reason": "other" } },
          "recover": { "bedtime_from": "21:15", "wake": "06:30", "need_min": 495 },
          "reasons": [ { "pillar": "recovery", "value": 52 }, { "code": "load_above_usual", "value": "lots", "days": 2.0 } ],
          "confidence": { "training": "measured" },
          "calibration": { "load_days": 9 },
          "guardrails": null,
          "yesterday": { "effect": null, "strain": 11.6 },
          "levers": [ { "code": "eat_to_plan", "days": 2 }, { "days": 3 }, 7 ]
        }
        """#
        let b = try APIClient.jsonDecoder.decode(CoachBrief.self, from: Data(json.utf8))
        #expect(b.day == "2027-01-18" && b.asOf == nil && !b.stale)
        #expect(b.stance == .hold)
        #expect(b.setup == CoachSetup(state: .incomplete, missing: []))
        #expect(b.train == CoachTrain(strainTarget: nil, shift: []))
        let fuel = try #require(b.fuel)
        #expect(fuel.energyKcal == 2900 && fuel.carbG == 398)
        #expect(fuel.deficit == .noDeficit && fuel.deficitReason == nil && fuel.deficitSignals.isEmpty && fuel.delta == nil)
        #expect(b.recover == nil)
        #expect(b.reasons == [CoachReason(code: .loadAboveUsual, pillar: nil, value: nil, usual: nil, unit: nil, days: 2,
                                          quality: .estimated)])
        #expect(b.confidence == CoachConfidence(overall: .low, training: .measured, recovery: .missing, fuel: .missing))
        #expect(b.calibration == nil && b.guardrails.isEmpty)
        #expect(b.yesterday?.strain == 11.6 && b.yesterday?.effect == [] && b.yesterday?.stance == nil)
        #expect(b.levers == [CoachStep(code: .eatToPlan, days: 2)])

        let empty = try APIClient.jsonDecoder.decode(CoachBrief.self, from: Data("{}".utf8))
        #expect(empty.stance == .hold && empty.reasons.isEmpty && empty.levers.isEmpty && empty.fuel == nil)
        #expect(empty.confidence == CoachConfidence(overall: .low, training: .missing, recovery: .missing, fuel: .missing))
    }

    /// Review finding 7: an omitted or `null` macro delta is unknown (`nil`), never an "unchanged" 0; a served 0 stays 0.
    @Test func deltaOmittedMacroDecodesNil() throws {
        let omitted = #"{"energy_kcal": -288, "carb_g": -68, "fat_g": 0, "reason": "session_class"}"#
        let delta = try APIClient.jsonDecoder.decode(CoachFuelDelta.self, from: Data(omitted.utf8))
        #expect(delta.energyKcal == -288)
        #expect(delta.proteinG == nil)
        #expect(delta.carbG == -68)
        #expect(delta.fatG == 0)
        #expect(delta.reason == .sessionClass)

        let nulls = #"{"energy_kcal": 90, "protein_g": null, "carb_g": 0, "fat_g": null, "reason": "session_class"}"#
        let nulled = try APIClient.jsonDecoder.decode(CoachFuelDelta.self, from: Data(nulls.utf8))
        #expect(nulled.proteinG == nil)
        #expect(nulled.carbG == 0)
        #expect(nulled.fatG == nil)
    }

    @Test func openCodesRoundTrip() throws {
        let b = try brief("coach-brief-jonas-ease")
        let data = try #require(WireCoding.encode(b))
        let again = try APIClient.jsonDecoder.decode(CoachBrief.self, from: data)
        #expect(again.stance == b.stance && again.fuel == b.fuel && again.train == b.train)
    }
}
