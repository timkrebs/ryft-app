// The coach's brief for previews and shots (RFT-171): the nine JSON examples of `API.md` -> Coach, as string literals
// identical to `RyftTests/Fixtures/coach-brief-*.json`, decoded with the app's shared decoder. `MockCoachFixtureTests` checks
// that each decodes to the same brief as its fixture file, so a contract change can't leave the previews behind. Mara is
// fixture 1, Jonas fixture 2. The strain so far comes from Today's score read in the app; here each person has one.
import Foundation

enum MockCoach {
    /// The people of the contract's examples, one per state.
    enum Scenario: String, CaseIterable, Hashable, Sendable {
        /// Fixture 1: build, all measured, needle inside the range.
        case mara
        /// Fixture 2: ease, deficit halved, needle below the range.
        case jonas
        /// Fixture 3: hold while the baselines calibrate.
        case calibrating
        /// Fixture 4: a status is set.
        case paused
        /// Fixture 5: the availability guardrail, stance recover.
        case guardrail
        /// Fixture 6: fuel missing (nothing counted yet).
        case noFoodLog
        /// Fixture 7: no fuel plan, setup not started.
        case notSetUp
        /// Fixture 8: yesterday's brief.
        case stale
        /// Fixture 9: no recovery yet today.
        case nullRecovery

        /// The fixture file's name in `RyftTests/Fixtures`.
        var fixtureName: String {
            switch self {
            case .mara: "coach-brief-mara-build"
            case .jonas: "coach-brief-jonas-ease"
            case .calibrating: "coach-brief-calibrating"
            case .paused: "coach-brief-paused"
            case .guardrail: "coach-brief-guardrail"
            case .noFoodLog: "coach-brief-no-food-log"
            case .notSetUp: "coach-brief-not-set-up"
            case .stale: "coach-brief-stale"
            case .nullRecovery: "coach-brief-null-recovery"
            }
        }

        var json: String {
            switch self {
            case .mara: MockCoach.maraJSON
            case .jonas: MockCoach.jonasJSON
            case .calibrating: MockCoach.calibratingJSON
            case .paused: MockCoach.pausedJSON
            case .guardrail: MockCoach.guardrailJSON
            case .noFoodLog: MockCoach.noFoodLogJSON
            case .notSetUp: MockCoach.notSetUpJSON
            case .stale: MockCoach.staleJSON
            case .nullRecovery: MockCoach.nullRecoveryJSON
            }
        }

        var brief: CoachBrief { MockCoach.decode(json, fixtureName) }

        /// Today's strain so far: Mara 12.4 (inside 11.2–15.2), Jonas 2.4 (below 6.7–10.7), guardrail 10.8 (above 6.0–10.0),
        /// not set up 10.2 (inside 9.5–13.5), no food log 4.1 (below 11.0–15.0); `nil` where the card has no range or is stale.
        var strainSoFar: Double? {
            switch self {
            case .mara: 12.4
            case .jonas: 2.4
            case .guardrail: 10.8
            case .notSetUp: 10.2
            case .noFoodLog: 4.1
            case .calibrating, .paused, .stale, .nullRecovery: nil
            }
        }
    }

    /// English as the spec writes it ("Sun 17 Jan", 24-hour times).
    static let locale = Locale(identifier: "en_GB")

    /// The account's calendar: Gregorian in Berlin.
    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        return c
    }

    /// 2027-01-18 08:30 in Berlin: the fixtures' day, so fixture 8 (2027-01-17) is yesterday's.
    static var now: Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: 18, hour: 8, minute: 30)) ?? Date(timeIntervalSince1970: 0)
    }

    /// The mapper on a scenario. `strainSoFar`: `.none` keeps the scenario's, `.some(nil)` is "not scored yet".
    static func presentation(_ scenario: Scenario, strainSoFar: Double?? = .none, locale: Locale = locale) -> CoachBriefPresentation {
        presentation(scenario.brief, strainSoFar: strainSoFar ?? scenario.strainSoFar, locale: locale)
    }

    static func presentation(_ brief: CoachBrief, strainSoFar: Double?, locale: Locale = locale) -> CoachBriefPresentation {
        CoachBriefPresentation(brief, strainSoFar: strainSoFar, now: now, calendar: calendar, locale: locale)
    }

    /// Mara's macros, for the primitives' previews.
    static var macros: [MacroContent] {
        presentation(.mara).fuelRow.macros
    }

    // MARK: variants (synthetic, built from Mara and the guardrail example)

    /// Mara's day with a stance the app doesn't know and no range: shows like `hold`, "No range today".
    static var noRangeBrief: CoachBrief {
        let m = Scenario.mara.brief
        return CoachBrief(day: m.day, asOf: m.asOf, stale: false, setup: m.setup, stance: CoachStance(rawValue: "taper"),
                          train: CoachTrain(strainTarget: nil, shift: []), fuel: m.fuel, recover: m.recover,
                          reasons: m.reasons, confidence: m.confidence, calibration: nil, guardrails: [],
                          yesterday: m.yesterday, levers: [])
    }

    /// Mara's day without a sleep window (no usual wake time yet).
    static var noWindowBrief: CoachBrief {
        let m = Scenario.mara.brief
        return CoachBrief(day: m.day, asOf: m.asOf, stale: false, setup: m.setup, stance: m.stance, train: m.train,
                          fuel: m.fuel, recover: nil, reasons: m.reasons, confidence: m.confidence, calibration: nil,
                          guardrails: [], yesterday: m.yesterday, levers: [])
    }

    /// Mara's day as a rest day: the plan 288 kcal lower than yesterday's, with less carbohydrate and the same protein (a
    /// served `0`), as #183's rest-day line says it.
    static var restDayBrief: CoachBrief {
        let m = Scenario.mara.brief
        let fuel = m.fuel.map { f in
            CoachFuel(energyKcal: 2107, proteinG: f.proteinG, carbG: 232, fatG: f.fatG, deficit: f.deficit,
                      deficitReason: f.deficitReason, deficitSignals: f.deficitSignals, sessionClass: .rest,
                      sessionClassSource: CoachSessionClassSource(rawValue: "none"),
                      delta: CoachFuelDelta(energyKcal: -288, proteinG: 0, carbG: -68, fatG: 0, reason: .sessionClass))
        }
        return CoachBrief(day: m.day, asOf: m.asOf, stale: false, setup: m.setup, stance: m.stance, train: m.train,
                          fuel: fuel, recover: m.recover, reasons: m.reasons, confidence: m.confidence, calibration: nil,
                          guardrails: [], yesterday: m.yesterday, levers: m.levers)
    }

    /// The guardrail example as served, with `clears_when.days` 2, and with only a change code the app doesn't know.
    static var guardrailBriefs: [CoachBrief] {
        let g = Scenario.guardrail.brief
        func with(_ guardrail: CoachGuardrail) -> CoachBrief {
            CoachBrief(day: g.day, asOf: g.asOf, stale: g.stale, setup: g.setup, stance: g.stance, train: g.train, fuel: g.fuel,
                       recover: g.recover, reasons: g.reasons, confidence: g.confidence, calibration: g.calibration,
                       guardrails: [guardrail], yesterday: g.yesterday, levers: g.levers)
        }
        guard let served = g.guardrails.first else { return [g] }
        return [g,
                with(CoachGuardrail(code: served.code, since: served.since, changed: served.changed,
                                    clearsWhen: CoachStep(code: .eatToPlan, days: 2))),
                with(CoachGuardrail(code: served.code, since: served.since,
                                    changed: [CoachGuardrailChange(rawValue: "sodium_floor")], clearsWhen: served.clearsWhen))]
    }

    // MARK: Plus (no contract yet: synthetic words, previews only)

    enum NoteState: Hashable, Sendable { case fresh, fromDay, standardAnswer, consentOff }

    static func note(_ state: NoteState, locale: Locale = locale) -> NoteBlockContent {
        let segments: [NoteBlockContent.Segment] = [
            .text("Your load this week is "), .number("810"), .text(" against a usual of "), .number("600"),
            .text(", and you've eaten under your plan for "), .number("3"), .text(" days. Today asks for less."),
        ]
        switch state {
        case .fresh: return NoteBlockContent(kind: .fresh, segments: segments)
        case .fromDay:
            let yesterday = presentation(.stale, locale: locale)
            return NoteBlockContent(kind: .fromDay(yesterday.dayDate.map(yesterday.shortDate) ?? ""), segments: segments)
        case .standardAnswer:
            return NoteBlockContent(kind: .standardAnswer, segments: [
                .text("RYFT shows your numbers and how they compare with your usual. For questions about your health, talk to a doctor."),
            ])
        case .consentOff: return NoteBlockContent(kind: .consentOff, segments: [])
        }
    }

    static func proposal(_ state: ProposalCardContent.State) -> ProposalCardContent {
        ProposalCardContent(title: "An earlier bedtime", before: "22:30", after: "22:00",
                            reason: "Your last three nights ended short of your sleep need.", state: state)
    }

    // MARK: decoding

    private static func decode(_ json: String, _ name: String) -> CoachBrief {
        do {
            return try APIClient.jsonDecoder.decode(CoachBrief.self, from: Data(json.utf8))
        } catch {
            // Preview data only; `MockCoachFixtureTests` fails first.
            preconditionFailure("MockCoach: \(name) does not decode: \(error)")
        }
    }

    // MARK: the fixtures, verbatim

    static let maraJSON = """
    {
      "day": "2027-01-18",
      "as_of": "2027-01-18T06:42:17Z",
      "stale": false,
      "setup": { "state": "ready", "missing": [] },
      "stance": "build",
      "train": { "strain_target": { "min": 11.2, "max": 15.2 }, "shift": [] },
      "fuel": { "energy_kcal": 2395, "protein_g": 130, "carb_g": 300, "fat_g": 75,
                "deficit": "none", "deficit_reason": null, "deficit_signals": [],
                "session_class": "MODERATE", "session_class_source": "target",
                "delta": { "energy_kcal": 90, "protein_g": 0, "carb_g": 40, "fat_g": -8, "reason": "session_class" } },
      "recover": { "bedtime_from": "22:00", "bedtime_to": "22:30", "wake": "06:45", "need_min": 465 },
      "reasons": [
        { "code": "recovery_high", "pillar": "recovery", "value": 72, "usual": null, "unit": "score", "days": null, "quality": "measured" }
      ],
      "confidence": { "overall": "high", "training": "measured", "recovery": "measured", "fuel": "measured" },
      "calibration": null,
      "guardrails": [],
      "yesterday": { "strain": 11.6, "strain_target": { "min": 10.9, "max": 14.9 }, "energy_kcal": 2290, "energy_target_kcal": 2305,
                     "stance": "build", "effect": [] },
      "levers": []
    }
    """

    static let jonasJSON = """
    {
      "day": "2027-01-18",
      "as_of": "2027-01-18T07:05:44Z",
      "stale": false,
      "setup": { "state": "ready", "missing": [] },
      "stance": "ease",
      "train": { "strain_target": { "min": 6.7, "max": 10.7 }, "shift": ["load_above_usual", "fuel_low"] },
      "fuel": { "energy_kcal": 2900, "protein_g": 182, "carb_g": 398, "fat_g": 64,
                "deficit": "loosened", "deficit_reason": "signals", "deficit_signals": ["load_above_usual", "fuel_low"],
                "session_class": "ZONE2_LOW", "session_class_source": "target",
                "delta": { "energy_kcal": 250, "protein_g": 0, "carb_g": 50, "fat_g": 5, "reason": "deficit_loosened" } },
      "recover": { "bedtime_from": "21:15", "bedtime_to": "21:45", "wake": "06:30", "need_min": 495 },
      "reasons": [
        { "code": "recovery_medium", "pillar": "recovery", "value": 52, "usual": null, "unit": "score", "days": null, "quality": "estimated" },
        { "code": "load_above_usual", "pillar": "training", "value": 810, "usual": 600, "unit": "load_weekly", "days": null, "quality": "measured" },
        { "code": "fuel_low", "pillar": "fuel", "value": -640, "usual": null, "unit": "kcal_per_day", "days": 3, "quality": "measured" }
      ],
      "confidence": { "overall": "medium", "training": "measured", "recovery": "estimated", "fuel": "measured" },
      "calibration": null,
      "guardrails": [],
      "yesterday": { "strain": 15.8, "strain_target": { "min": 10.6, "max": 14.6 }, "energy_kcal": 2010, "energy_target_kcal": 2650,
                     "stance": "hold", "effect": ["target_lowered", "deficit_loosened"] },
      "levers": [ { "code": "eat_to_plan", "days": 2 }, { "code": "sleep_window", "days": null } ]
    }
    """

    static let calibratingJSON = """
    {
      "day": "2027-01-18",
      "as_of": "2027-01-18T06:58:03Z",
      "stale": false,
      "setup": { "state": "ready", "missing": [] },
      "stance": "hold",
      "train": { "strain_target": null, "shift": [] },
      "fuel": { "energy_kcal": 2020, "protein_g": 120, "carb_g": 250, "fat_g": 60,
                "deficit": "none", "deficit_reason": null, "deficit_signals": [],
                "session_class": "REST", "session_class_source": "none", "delta": null },
      "recover": { "bedtime_from": "21:45", "bedtime_to": "22:15", "wake": "06:45", "need_min": 480 },
      "reasons": [
        { "code": "recovery_medium", "pillar": "recovery", "value": 61, "usual": null, "unit": "score", "days": null, "quality": "estimated" }
      ],
      "confidence": { "overall": "low", "training": "missing", "recovery": "estimated", "fuel": "missing" },
      "calibration": { "load_days": 9, "load_days_needed": 21, "nights": 4, "nights_needed": 7 },
      "guardrails": [],
      "yesterday": { "strain": 7.4, "strain_target": null, "energy_kcal": null, "energy_target_kcal": null, "stance": null, "effect": [] },
      "levers": [ { "code": "sleep_window", "days": null } ]
    }
    """

    static let pausedJSON = """
    {
      "day": "2027-01-18",
      "as_of": "2027-01-18T06:35:50Z",
      "stale": false,
      "setup": { "state": "ready", "missing": [] },
      "stance": "paused",
      "train": { "strain_target": null, "shift": [] },
      "fuel": { "energy_kcal": 2190, "protein_g": 130, "carb_g": 260, "fat_g": 70,
                "deficit": "paused", "deficit_reason": "protective", "deficit_signals": [],
                "session_class": "REST", "session_class_source": "none",
                "delta": { "energy_kcal": 180, "protein_g": 0, "carb_g": 45, "fat_g": 0, "reason": "deficit_paused" } },
      "recover": { "bedtime_from": "21:00", "bedtime_to": "21:30", "wake": "06:30", "need_min": 510 },
      "reasons": [
        { "code": "recovery_low", "pillar": "recovery", "value": 31, "usual": null, "unit": "score", "days": null, "quality": "measured" },
        { "code": "status_sick", "pillar": null, "value": null, "usual": null, "unit": null, "days": null, "quality": "measured" }
      ],
      "confidence": { "overall": "medium", "training": "measured", "recovery": "measured", "fuel": "missing" },
      "calibration": null,
      "guardrails": [],
      "yesterday": { "strain": 8.4, "strain_target": { "min": 10.2, "max": 14.2 }, "energy_kcal": 1960, "energy_target_kcal": 2010,
                     "stance": "hold", "effect": [] },
      "levers": []
    }
    """

    static let guardrailJSON = """
    {
      "day": "2027-01-18",
      "as_of": "2027-01-18T06:47:29Z",
      "stale": false,
      "setup": { "state": "ready", "missing": [] },
      "stance": "recover",
      "train": { "strain_target": { "min": 6.0, "max": 10.0 }, "shift": ["fuel_low", "availability_red"] },
      "fuel": { "energy_kcal": 2480, "protein_g": 140, "carb_g": 300, "fat_g": 80,
                "deficit": "paused", "deficit_reason": "availability", "deficit_signals": [],
                "session_class": "ZONE2_LOW", "session_class_source": "target",
                "delta": { "energy_kcal": 80, "protein_g": 0, "carb_g": 20, "fat_g": 0, "reason": "other" } },
      "recover": { "bedtime_from": "21:30", "bedtime_to": "22:00", "wake": "06:45", "need_min": 495 },
      "reasons": [
        { "code": "recovery_medium", "pillar": "recovery", "value": 58, "usual": null, "unit": "score", "days": null, "quality": "measured" },
        { "code": "availability_red", "pillar": "fuel", "value": 24, "usual": null, "unit": "kcal_per_kg_ffm", "days": null, "quality": "measured" }
      ],
      "confidence": { "overall": "high", "training": "measured", "recovery": "measured", "fuel": "measured" },
      "calibration": null,
      "guardrails": [
        { "code": "availability_red", "since": "2027-01-16",
          "changed": ["target_capped", "deficit_paused", "energy_raised", "carb_floor"],
          "clears_when": { "code": "eat_to_plan", "days": null } }
      ],
      "yesterday": { "strain": 5.2, "strain_target": { "min": 6.0, "max": 10.0 }, "energy_kcal": 1890, "energy_target_kcal": 2400,
                     "stance": "recover", "effect": ["target_lowered", "deficit_paused"] },
      "levers": [ { "code": "eat_to_plan", "days": null }, { "code": "sleep_window", "days": null } ]
    }
    """

    static let noFoodLogJSON = """
    {
      "day": "2027-01-18",
      "as_of": "2027-01-18T06:31:48Z",
      "stale": false,
      "setup": { "state": "ready", "missing": [] },
      "stance": "build",
      "train": { "strain_target": { "min": 11.0, "max": 15.0 }, "shift": [] },
      "fuel": { "energy_kcal": 2540, "protein_g": 150, "carb_g": 305, "fat_g": 80,
                "deficit": "none", "deficit_reason": null, "deficit_signals": [],
                "session_class": "MODERATE", "session_class_source": "target",
                "delta": { "energy_kcal": 120, "protein_g": 0, "carb_g": 30, "fat_g": 0, "reason": "session_class" } },
      "recover": { "bedtime_from": "21:45", "bedtime_to": "22:15", "wake": "06:30", "need_min": 465 },
      "reasons": [
        { "code": "recovery_high", "pillar": "recovery", "value": 70, "usual": null, "unit": "score", "days": null, "quality": "measured" }
      ],
      "confidence": { "overall": "medium", "training": "measured", "recovery": "measured", "fuel": "missing" },
      "calibration": null,
      "guardrails": [],
      "yesterday": { "strain": 10.2, "strain_target": { "min": 10.6, "max": 14.6 }, "energy_kcal": null, "energy_target_kcal": 2420,
                     "stance": "hold", "effect": [] },
      "levers": []
    }
    """

    static let notSetUpJSON = """
    {
      "day": "2027-01-18",
      "as_of": "2027-01-18T06:50:12Z",
      "stale": false,
      "setup": { "state": "not_started", "missing": ["goal", "height", "weight"] },
      "stance": "hold",
      "train": { "strain_target": { "min": 9.5, "max": 13.5 }, "shift": [] },
      "fuel": null,
      "recover": { "bedtime_from": "21:45", "bedtime_to": "22:15", "wake": "07:00", "need_min": 495 },
      "reasons": [
        { "code": "recovery_medium", "pillar": "recovery", "value": 55, "usual": null, "unit": "score", "days": null, "quality": "measured" }
      ],
      "confidence": { "overall": "medium", "training": "measured", "recovery": "measured", "fuel": "missing" },
      "calibration": null,
      "guardrails": [],
      "yesterday": { "strain": 8.6, "strain_target": { "min": 9.2, "max": 13.2 }, "energy_kcal": null, "energy_target_kcal": null,
                     "stance": "hold", "effect": [] },
      "levers": [ { "code": "sleep_window", "days": null } ]
    }
    """

    static let staleJSON = """
    {
      "day": "2027-01-17",
      "as_of": "2027-01-18T05:10:00Z",
      "stale": true,
      "setup": { "state": "ready", "missing": [] },
      "stance": "build",
      "train": { "strain_target": { "min": 10.9, "max": 14.9 }, "shift": [] },
      "fuel": { "energy_kcal": 2305, "protein_g": 130, "carb_g": 260, "fat_g": 83,
                "deficit": "none", "deficit_reason": null, "deficit_signals": [],
                "session_class": "ZONE2_LOW", "session_class_source": "session", "delta": null },
      "recover": { "bedtime_from": "22:00", "bedtime_to": "22:30", "wake": "06:45", "need_min": 465 },
      "reasons": [
        { "code": "recovery_high", "pillar": "recovery", "value": 69, "usual": null, "unit": "score", "days": null, "quality": "measured" }
      ],
      "confidence": { "overall": "high", "training": "measured", "recovery": "measured", "fuel": "measured" },
      "calibration": null,
      "guardrails": [],
      "yesterday": { "strain": 10.4, "strain_target": { "min": 10.4, "max": 14.4 }, "energy_kcal": null, "energy_target_kcal": null,
                     "stance": "hold", "effect": [] },
      "levers": []
    }
    """

    static let nullRecoveryJSON = """
    {
      "day": "2027-01-18",
      "as_of": "2027-01-18T06:20:31Z",
      "stale": false,
      "setup": { "state": "ready", "missing": [] },
      "stance": "hold",
      "train": { "strain_target": null, "shift": [] },
      "fuel": { "energy_kcal": 2215, "protein_g": 125, "carb_g": 260, "fat_g": 75,
                "deficit": "active", "deficit_reason": null, "deficit_signals": [],
                "session_class": "REST", "session_class_source": "none",
                "delta": { "energy_kcal": -240, "protein_g": 0, "carb_g": -60, "fat_g": 0, "reason": "deficit_resumed" } },
      "recover": { "bedtime_from": "22:00", "bedtime_to": "22:30", "wake": "07:00", "need_min": 480 },
      "reasons": [],
      "confidence": { "overall": "low", "training": "measured", "recovery": "missing", "fuel": "measured" },
      "calibration": null,
      "guardrails": [],
      "yesterday": { "strain": 9.9, "strain_target": { "min": 9.8, "max": 13.8 }, "energy_kcal": 2390, "energy_target_kcal": 2455,
                     "stance": "hold", "effect": [] },
      "levers": [ { "code": "check_in", "days": null } ]
    }
    """
}
