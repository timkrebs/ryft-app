// The coach's daily brief (D358-D361; RFT-170, RFT-171). Mirrors `docs/API.md` -> Coach: `GET /v1/coach/brief` and
// `GET /v1/coach/decisions`, behind `flags["today.recommendation"]`. Decoded with the shared decoder
// (`APIClient.jsonDecoder`: snake_case keys, RFC3339 dates).
//
// The brief carries codes and numbers, never display text: the app writes every sentence. Every field is always on
// the wire (a nullable one is `null`, a list is `[]`), so the lists here are not optional. Every string enum is OPEN:
// each is a struct that keeps the raw value, so a value a later server adds still decodes and the screen shows it
// like the nearest known one (the `RyftAgeStatus` pattern in `Models.swift`, written once in `CoachOpenCode`).
// Fractions are `Double`: a `6` decodes where the server wrote `6.0`. The phone never computes or rounds a figure.
import Foundation

// MARK: - Open codes

/// A string the server may extend. `rawValue` keeps whatever arrived, known or not.
protocol CoachOpenCode: RawRepresentable, Codable, Hashable, Sendable where RawValue == String {
    init(rawValue: String)
}

extension CoachOpenCode {
    init(from decoder: Decoder) throws {
        self.init(rawValue: try decoder.singleValueContainer().decode(String.self))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

/// `CoachBrief.stance`, `CoachYesterday.stance`: OPEN. An unknown value shows like `hold`: use `resolved`.
struct CoachStance: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let build = CoachStance(rawValue: "build")
    static let hold = CoachStance(rawValue: "hold")
    static let ease = CoachStance(rawValue: "ease")
    static let recover = CoachStance(rawValue: "recover")
    /// The athlete status is not normal: no range.
    static let paused = CoachStance(rawValue: "paused")

    static let known: [CoachStance] = [.build, .hold, .ease, .recover, .paused]

    var isKnown: Bool { Self.known.contains(self) }

    /// The stance to show: this one when the app knows it, else `hold` (API.md: "an unknown stance shows like
    /// `hold`", with the range when `train.strainTarget` is not nil, else no range). The raw value stays on `self`.
    var resolved: CoachStance { isKnown ? self : .hold }
}

/// `CoachSetup.state`: OPEN. An unknown value is treated as `incomplete`: use `resolved`.
struct CoachSetupState: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let ready = CoachSetupState(rawValue: "ready")
    static let incomplete = CoachSetupState(rawValue: "incomplete")
    /// No goal profile and no N2R profile.
    static let notStarted = CoachSetupState(rawValue: "not_started")

    var isKnown: Bool { self == .ready || self == .incomplete || self == .notStarted }

    /// The state to act on: this one when known, else `incomplete`.
    var resolved: CoachSetupState { isKnown ? self : .incomplete }
}

/// `CoachSetup.missing[]`: OPEN.
struct CoachSetupNeed: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let birthYear = CoachSetupNeed(rawValue: "birth_year")
    static let goal = CoachSetupNeed(rawValue: "goal")
    static let height = CoachSetupNeed(rawValue: "height")
    static let weight = CoachSetupNeed(rawValue: "weight")
    static let nutritionAccess = CoachSetupNeed(rawValue: "nutrition_access")
    /// No current consent to the privacy version in force.
    static let consent = CoachSetupNeed(rawValue: "consent")
}

/// `CoachTrain.shift[]`: OPEN. What moved the range from D331's base.
struct CoachShift: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let loadAboveUsual = CoachShift(rawValue: "load_above_usual")
    static let loadBelowUsual = CoachShift(rawValue: "load_below_usual")
    static let fuelLow = CoachShift(rawValue: "fuel_low")
    /// The range is capped to the light range.
    static let availabilityRed = CoachShift(rawValue: "availability_red")
}

/// `CoachFuel.deficit`: OPEN.
struct CoachDeficit: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let active = CoachDeficit(rawValue: "active")
    /// Half the deficit: two coinciding signals.
    static let loosened = CoachDeficit(rawValue: "loosened")
    static let paused = CoachDeficit(rawValue: "paused")
    static let noDeficit = CoachDeficit(rawValue: "none")
}

/// `CoachFuel.deficitReason`: OPEN. Set exactly when `deficit` is `paused` or `loosened`.
struct CoachDeficitReason: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let availability = CoachDeficitReason(rawValue: "availability")
    static let raceWindow = CoachDeficitReason(rawValue: "race_window")
    static let protective = CoachDeficitReason(rawValue: "protective")
    static let rapidWeightLoss = CoachDeficitReason(rawValue: "rapid_weight_loss")
    static let macroFloors = CoachDeficitReason(rawValue: "macro_floors")
    /// The brief's own: two signals loosened the deficit, three paused it.
    static let signals = CoachDeficitReason(rawValue: "signals")
}

/// `CoachFuel.deficitSignals[]`: OPEN. In this order; non-empty only with reason `signals`.
struct CoachDeficitSignal: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let loadAboveUsual = CoachDeficitSignal(rawValue: "load_above_usual")
    static let recoveryLow = CoachDeficitSignal(rawValue: "recovery_low")
    static let fuelLow = CoachDeficitSignal(rawValue: "fuel_low")
}

/// `CoachFuel.sessionClass`: OPEN. The coaching plan's classes.
struct CoachSessionClass: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let rest = CoachSessionClass(rawValue: "REST")
    static let zone2Low = CoachSessionClass(rawValue: "ZONE2_LOW")
    static let moderate = CoachSessionClass(rawValue: "MODERATE")
    static let keyHighIntensity = CoachSessionClass(rawValue: "KEY_HIGH_INTENSITY")
    static let taperCarbLoad = CoachSessionClass(rawValue: "TAPER_CARB_LOAD")
    static let race = CoachSessionClass(rawValue: "RACE")
}

/// `CoachFuel.sessionClassSource`: OPEN.
struct CoachSessionClassSource: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let session = CoachSessionClassSource(rawValue: "session")
    static let race = CoachSessionClassSource(rawValue: "race")
    /// Follows the day's strain range.
    static let target = CoachSessionClassSource(rawValue: "target")
    /// No range: REST.
    static let noSource = CoachSessionClassSource(rawValue: "none")
}

/// `CoachFuelDelta.reason`: OPEN.
struct CoachFuelDeltaReason: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let deficitPaused = CoachFuelDeltaReason(rawValue: "deficit_paused")
    static let deficitLoosened = CoachFuelDeltaReason(rawValue: "deficit_loosened")
    static let deficitResumed = CoachFuelDeltaReason(rawValue: "deficit_resumed")
    static let sessionClass = CoachFuelDeltaReason(rawValue: "session_class")
    static let raceWindow = CoachFuelDeltaReason(rawValue: "race_window")
    static let other = CoachFuelDeltaReason(rawValue: "other")
}

/// `CoachReason.pillar`: OPEN. `nil` on the reason for a status code.
struct CoachPillar: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let training = CoachPillar(rawValue: "training")
    static let recovery = CoachPillar(rawValue: "recovery")
    static let fuel = CoachPillar(rawValue: "fuel")
}

/// `CoachReason.code`: OPEN. Leave an unknown one out of the Why sheet (`isKnown`).
struct CoachReasonCode: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let recoveryHigh = CoachReasonCode(rawValue: "recovery_high")
    static let recoveryMedium = CoachReasonCode(rawValue: "recovery_medium")
    static let recoveryLow = CoachReasonCode(rawValue: "recovery_low")
    static let loadAboveUsual = CoachReasonCode(rawValue: "load_above_usual")
    static let loadBelowUsual = CoachReasonCode(rawValue: "load_below_usual")
    static let fuelLow = CoachReasonCode(rawValue: "fuel_low")
    static let availabilityYellow = CoachReasonCode(rawValue: "availability_yellow")
    static let availabilityRed = CoachReasonCode(rawValue: "availability_red")
    static let underfueledYesterday = CoachReasonCode(rawValue: "underfueled_yesterday")
    static let statusSick = CoachReasonCode(rawValue: "status_sick")
    static let statusInjured = CoachReasonCode(rawValue: "status_injured")
    static let statusTravelling = CoachReasonCode(rawValue: "status_travelling")
    static let statusOnBreak = CoachReasonCode(rawValue: "status_on_break")

    static let known: [CoachReasonCode] = [
        .recoveryHigh, .recoveryMedium, .recoveryLow, .loadAboveUsual, .loadBelowUsual, .fuelLow,
        .availabilityYellow, .availabilityRed, .underfueledYesterday, .statusSick, .statusInjured,
        .statusTravelling, .statusOnBreak
    ]

    var isKnown: Bool { Self.known.contains(self) }
}

/// `CoachReason.unit`: OPEN.
struct CoachReasonUnit: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let score = CoachReasonUnit(rawValue: "score")
    static let loadWeekly = CoachReasonUnit(rawValue: "load_weekly")
    static let kcalPerDay = CoachReasonUnit(rawValue: "kcal_per_day")
    static let kcalPerKgFfm = CoachReasonUnit(rawValue: "kcal_per_kg_ffm")
}

/// `CoachReason.quality` and `CoachConfidence.training` / `recovery` / `fuel`: OPEN.
struct CoachQuality: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let measured = CoachQuality(rawValue: "measured")
    static let estimated = CoachQuality(rawValue: "estimated")
    static let missing = CoachQuality(rawValue: "missing")
}

/// `CoachConfidence.overall`: OPEN. `low` is never `build`.
struct CoachOverallConfidence: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let high = CoachOverallConfidence(rawValue: "high")
    static let medium = CoachOverallConfidence(rawValue: "medium")
    static let low = CoachOverallConfidence(rawValue: "low")
}

/// `CoachGuardrail.code`: OPEN.
struct CoachGuardrailCode: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let availabilityRed = CoachGuardrailCode(rawValue: "availability_red")
    static let availabilityYellow = CoachGuardrailCode(rawValue: "availability_yellow")
}

/// `CoachGuardrail.changed[]`: OPEN.
struct CoachGuardrailChange: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let targetCapped = CoachGuardrailChange(rawValue: "target_capped")
    static let deficitPaused = CoachGuardrailChange(rawValue: "deficit_paused")
    static let energyRaised = CoachGuardrailChange(rawValue: "energy_raised")
    static let carbFloor = CoachGuardrailChange(rawValue: "carb_floor")
}

/// `CoachStep.code`: OPEN. Leave an unknown one out (`isKnown`).
struct CoachStepCode: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    /// `days`: how many days.
    static let eatToPlan = CoachStepCode(rawValue: "eat_to_plan")
    static let sleepWindow = CoachStepCode(rawValue: "sleep_window")
    static let easyDay = CoachStepCode(rawValue: "easy_day")
    static let checkIn = CoachStepCode(rawValue: "check_in")

    static let known: [CoachStepCode] = [.eatToPlan, .sleepWindow, .easyDay, .checkIn]

    var isKnown: Bool { Self.known.contains(self) }
}

/// `CoachYesterday.effect[]`: OPEN.
struct CoachEffect: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let targetLowered = CoachEffect(rawValue: "target_lowered")
    static let targetRaised = CoachEffect(rawValue: "target_raised")
    static let deficitPaused = CoachEffect(rawValue: "deficit_paused")
    static let deficitLoosened = CoachEffect(rawValue: "deficit_loosened")
    static let carbsRaised = CoachEffect(rawValue: "carbs_raised")
}

// MARK: - The brief

/// `CoachBrief.setup`: whether the account has what the coaching plan needs.
struct CoachSetup: Codable, Equatable, Sendable {
    let state: CoachSetupState
    let missing: [CoachSetupNeed]
}

/// A strain range on the 0-21 scale, one decimal; `max` = `min` + 4.0. Shown as a suggested range, never recomputed.
struct CoachRange: Codable, Equatable, Sendable {
    let min: Double
    let max: Double
}

/// `CoachBrief.train`.
struct CoachTrain: Codable, Equatable, Sendable {
    /// `nil`: no target (paused, no recovery, a wearable recovery still calibrating).
    let strainTarget: CoachRange?
    let shift: [CoachShift]
}

/// `CoachFuel.delta`: today's plan minus yesterday's plan as the server serves it now. Signed.
struct CoachFuelDelta: Codable, Equatable, Sendable {
    let energyKcal: Int
    let proteinG: Int
    let carbG: Int
    let fatG: Int
    let reason: CoachFuelDeltaReason
}

/// `CoachBrief.fuel`: the day's coaching plan. `nil` without a plan (`setup.missing` says why).
struct CoachFuel: Codable, Equatable, Sendable {
    let energyKcal: Int
    let proteinG: Int
    let carbG: Int
    let fatG: Int
    let deficit: CoachDeficit
    /// Non-nil exactly when `deficit` is `paused` or `loosened`.
    let deficitReason: CoachDeficitReason?
    /// Always present; `[]` unless `deficitReason` is `signals`.
    let deficitSignals: [CoachDeficitSignal]
    let sessionClass: CoachSessionClass
    let sessionClassSource: CoachSessionClassSource
    /// `nil` without yesterday's plan.
    let delta: CoachFuelDelta?
}

/// `CoachBrief.recover`: tonight's sleep window. `nil` without a usual wake time. Times are local `HH:MM`.
struct CoachRecover: Codable, Equatable, Sendable {
    /// The earliest bedtime that gives `needMin` before `wake`.
    let bedtimeFrom: String
    /// Later than `bedtimeFrom`; can be after midnight.
    let bedtimeTo: String
    let wake: String
    let needMin: Int
}

/// `CoachBrief.reasons[]`: one input behind the brief, as a code and numbers. Recovery first, then training, fuel,
/// then the rest. May be `[]`.
struct CoachReason: Codable, Equatable, Sendable {
    let code: CoachReasonCode
    /// `nil` for a status code.
    let pillar: CoachPillar?
    /// In `unit`: recovery 0-100; `fuel_low` is negative below the plan.
    let value: Double?
    /// The account's usual, in `unit`.
    let usual: Double?
    let unit: CoachReasonUnit?
    /// Days the value rests on.
    let days: Int?
    /// `measured` or `estimated`; `missing` is reserved.
    let quality: CoachQuality
}

/// `CoachBrief.confidence`: how sure the brief is, per pillar and overall.
struct CoachConfidence: Codable, Equatable, Sendable {
    let overall: CoachOverallConfidence
    let training: CoachQuality
    let recovery: CoachQuality
    let fuel: CoachQuality
}

/// `CoachBrief.calibration`: non-nil while the baselines calibrate. Carries its own progress.
struct CoachCalibration: Codable, Equatable, Sendable {
    let loadDays: Int
    /// 21.
    let loadDaysNeeded: Int
    let nights: Int
    /// 7.
    let nightsNeeded: Int
}

/// `CoachBrief.levers[]`, `CoachGuardrail.clearsWhen`: one behaviour the account can do.
struct CoachStep: Codable, Equatable, Sendable {
    let code: CoachStepCode
    /// `eat_to_plan`: how many days; `nil` otherwise.
    let days: Int?
}

/// `CoachBrief.guardrails[]`: a fuel guardrail in force on the day, and what it changed.
struct CoachGuardrail: Codable, Equatable, Sendable {
    let code: CoachGuardrailCode
    /// YYYY-MM-DD: the first day of the period.
    let since: String
    let changed: [CoachGuardrailChange]
    let clearsWhen: CoachStep
}

/// `CoachBrief.yesterday`: how yesterday went against what the brief asked. `nil` without a score row and a plan.
struct CoachYesterday: Codable, Equatable, Sendable {
    let strain: Double?
    let strainTarget: CoachRange?
    /// `nil` without a food log or without the Nutrition consent check.
    let energyKcal: Int?
    /// The target the day closed with; the plan `fuel.delta` is measured against.
    let energyTargetKcal: Int?
    /// From the decision log; `nil` before it, without a row, without the Nutrition consent check.
    let stance: CoachStance?
    let effect: [CoachEffect]
}

/// `GET /v1/coach/brief[?day=YYYY-MM-DD]`: one account's brief for one local day, computed on read.
struct CoachBrief: Codable, Equatable, Sendable {
    /// The brief's local day, YYYY-MM-DD.
    let day: String
    /// When the server computed it.
    let asOf: Date
    /// `day` is before the account's local today: show it as yesterday's.
    let stale: Bool
    let setup: CoachSetup
    let stance: CoachStance
    let train: CoachTrain
    let fuel: CoachFuel?
    let recover: CoachRecover?
    let reasons: [CoachReason]
    let confidence: CoachConfidence
    let calibration: CoachCalibration?
    let guardrails: [CoachGuardrail]
    let yesterday: CoachYesterday?
    /// At most two, behaviours only, most useful first.
    let levers: [CoachStep]
}

// MARK: - The decision log

/// `CoachDecision.outcome`: what the day turned out to be.
struct CoachOutcome: Codable, Equatable, Sendable {
    let strain: Double?
    let energyKcal: Int?
    let energyTargetKcal: Int?
    /// OPEN; `nil` for normal.
    let athleteStatus: String?
    let finalAt: Date
}

/// One row of `GET /v1/coach/decisions?from&to` (oldest day first; also the data export).
struct CoachDecision: Codable, Equatable, Sendable {
    let day: String
    /// As produced and stored; `stale` is `false`.
    let brief: CoachBrief
    let modelVersion: String
    let coachingVersion: String
    let writtenAt: Date
    /// `nil` until the day is over.
    let outcome: CoachOutcome?
}
