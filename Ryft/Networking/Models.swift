// Wire types. Mirror the v1 API contract (plattform/docs/API.md, and
// backend/internal/model/model.go) — JSON keys are snake_case there; the
// shared decoder's .convertFromSnakeCase strategy maps them (see
// APIClient.jsonDecoder).
//
// Read-side types stay null-tolerant: every score can be null while the
// platform calibrates, and the on-disk cache may predate a field. Views render
// "–" for anything nil. Unknown response fields are ignored (API.md, v1 rule).
import Foundation

// MARK: - Sync (write side)

enum SampleType: String, Codable, CaseIterable, Sendable {
    case heartRate = "heart_rate"
    case hrvSDNN = "hrv_sdnn"
    case restingHR = "resting_hr"
    case respiratoryRate = "respiratory_rate"
    case spo2 = "spo2"
    case vo2max = "vo2max"
    case activeEnergy = "active_energy"
    case steps = "steps"
    case bodyMass = "body_mass"
}

/// HealthKit sleep stage as uploaded. See `SleepStageKind` for the four
/// display stages the API returns.
enum SleepStage: String, Codable {
    case inBed = "inbed", asleep, core, deep, rem, awake
}

struct Sample: Codable {
    let type: SampleType
    let start: Date
    let end: Date
    let value: Double
    let unit: String
    let source: String
    /// The HealthKit source's bundle identifier (`User.sources` shows it).
    var sourceBundleId: String? = nil
}

struct SleepSegment: Codable {
    let start: Date
    let end: Date
    let stage: SleepStage
    let source: String
    var sourceBundleId: String? = nil
}

struct Workout: Codable, Identifiable, Hashable {
    let id: UUID
    let activity: String
    let start: Date
    let end: Date
    let avgHr: Double?
    let maxHr: Double?
    let energyKcal: Double?
    let distanceM: Double?
    let source: String
    var strain: Double?
    /// Muscular load of the logged session attached to this workout (Train).
    var muscularLoad: Double? = nil
    /// The logged Train session this workout belongs to: the Strain list merges both into one row.
    var sessionId: UUID? = nil
    /// The scoring model that computed `strain` (`GET /v1/model`); `nil` before versions existed.
    var modelVersion: String? = nil
    var sourceBundleId: String? = nil
    var wasUserEntered: Bool? = nil
    var tzOffsetSec: Int? = nil

    /// The rating and its load are calculated or stored by the recovery endpoints.
    var sessionRpe: Double? = nil
    var sessionRpeLoad: Int? = nil

    var duration: TimeInterval { end.timeIntervalSince(start) }
}

struct SyncRequest: Codable {
    let deviceId: UUID
    var deviceName: String? = nil
    /// "1.0.0 (20261021.081500)", kept on the device row for support.
    var appVersion: String? = nil
    /// "iOS 27.1".
    var osVersion: String? = nil
    let samples: [Sample]
    let sleep: [SleepSegment]
    let workouts: [Workout]
}

struct SyncCounts: Codable, Hashable, Sendable {
    let samples: Int
    let sleep: Int
    let workouts: Int
}

/// Records not counted as stored, per reason (API.md → `POST /v1/sync`).
struct IgnoredCounts: Codable, Hashable, Sendable {
    let duplicate: Int
    let outsideWindow: Int
    let unknownType: Int

    static let none = IgnoredCounts(duplicate: 0, outsideWindow: 0, unknownType: 0)
}

struct SyncIgnored: Codable, Hashable, Sendable {
    let samples: IgnoredCounts
    let sleep: IgnoredCounts
    let workouts: IgnoredCounts

    static let none = SyncIgnored(samples: .none, sleep: .none, workouts: .none)
}

/// The days queued for rescoring and how long scoring has recently taken (p95).
struct SyncScoring: Codable, Hashable, Sendable {
    let queuedDays: [String]
    let expectedWithinSec: Int
}

struct SyncResponse: Codable, Sendable {
    /// Records stored new or changed (identical re-sends are in `ignored`).
    let samples: Int
    let sleep: Int
    let workouts: Int
    let daysTouched: [String]
    let accepted: SyncCounts
    let ignored: SyncIgnored
    let scoring: SyncScoring

    init(samples: Int, sleep: Int, workouts: Int, daysTouched: [String], accepted: SyncCounts? = nil,
         ignored: SyncIgnored = .none, scoring: SyncScoring? = nil) {
        self.samples = samples
        self.sleep = sleep
        self.workouts = workouts
        self.daysTouched = daysTouched
        self.accepted = accepted ?? SyncCounts(samples: samples, sleep: sleep, workouts: workouts)
        self.ignored = ignored
        // API.md: 30 s until the platform has measured scoring.
        self.scoring = scoring ?? SyncScoring(queuedDays: daysTouched, expectedWithinSec: 30)
    }
}

// MARK: - Daily score

enum ReadinessState: String, Codable, CaseIterable {
    case balanced, strained, depleted, calibrating
}

/// Whether a day's numbers are final (`DailyScore.scoring_state`, `SyncStatus.today.state`).
enum ScoringState: String, Codable, CaseIterable, Sendable {
    case scored
    /// Data newer than the score: scoring is queued or running.
    case pending
    /// Today, no night uploaded yet.
    case waitingForSleep = "waiting_for_sleep"
    /// Today, no new data for over 20 h.
    case stale
}

/// Why `DailyScore.calibrating` is true (API.md → `DailyScore` → `calibrating_reason`). Closed in v1.
enum CalibratingReason: String, Codable, CaseIterable, Sendable {
    /// Too little history (or a signal that just appeared): `7 − baseline_days` more nights end it.
    case shortHistory = "short_history"
    /// At least 7 days with data, none with an overnight HRV: waiting does not end it.
    case noHrv = "no_hrv"
    /// The same for resting heart rate.
    case noRhr = "no_rhr"
}

// MARK: - RYFT Age (D333–D336; GET /v1/age, behind flags["age.enabled"]; not served yet)
// API.md → `GET /v1/age`. The open sets are structs, not enums, so a value a later server adds still decodes (the app
// ignores or hides it). `{"status":"unavailable"}` has no other key: every other field is read with a default.
// The phone shows these numbers as given: it never adds, rounds or derives a year.

/// `RyftAge.status`, `RyftAgeWeek.status`: OPEN. An unknown value shows no card; `unavailable` shows nothing at all.
struct RyftAgeStatus: RawRepresentable, Codable, Hashable, Sendable {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
    func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
    static let ok = RyftAgeStatus(rawValue: "ok")
    static let preliminary = RyftAgeStatus(rawValue: "preliminary")
    static let locked = RyftAgeStatus(rawValue: "locked")
    static let notEnoughData = RyftAgeStatus(rawValue: "not_enough_data")
    /// `year(window.to) - birth_year < 19`: the body is `{"status":"unavailable"}` and nothing else.
    static let unavailable = RyftAgeStatus(rawValue: "unavailable")
}

/// `RyftAgeLocked.reason`: closed on the server in v1, OPEN for the app.
struct RyftAgeLockedReason: RawRepresentable, Codable, Hashable, Sendable {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
    func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
    /// The card asks for the birth year; `progress` is nil.
    static let birthYearMissing = RyftAgeLockedReason(rawValue: "birth_year_missing")
    /// `progress` says how far.
    static let notEnoughData = RyftAgeLockedReason(rawValue: "not_enough_data")
}

/// `RyftAgeComponent.input`, `RyftAgeOption.input`: OPEN (a later model may add an input; ignore one you do not know).
struct RyftAgeInput: RawRepresentable, Codable, Hashable, Sendable {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
    func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
    static let restingHr = RyftAgeInput(rawValue: "resting_hr")
    static let steps = RyftAgeInput(rawValue: "steps")
    static let sleepDuration = RyftAgeInput(rawValue: "sleep_duration")
    static let heartZoneMinutes = RyftAgeInput(rawValue: "heart_zone_minutes")
    static let vo2max = RyftAgeInput(rawValue: "vo2max")
    static let sleepRegularity = RyftAgeInput(rawValue: "sleep_regularity")
    /// The fixed order of `RyftAge.components`.
    static let all: [RyftAgeInput] = [.restingHr, .steps, .sleepDuration, .heartZoneMinutes, .vo2max, .sleepRegularity]
}

/// `RyftAgeComponent.source`: OPEN; nil exactly when the input is missing; never a device name.
struct RyftAgeSource: RawRepresentable, Codable, Hashable, Sendable {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
    func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
    static let appleHealth = RyftAgeSource(rawValue: "apple_health")
    static let checkIn = RyftAgeSource(rawValue: "check_in")
    static let both = RyftAgeSource(rawValue: "both")
}

/// `RyftAgeComponent.needs[]`: closed on the server in v1, OPEN for the app (ignore one you do not know).
struct RyftAgeNeed: RawRepresentable, Codable, Hashable, Sendable {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
    func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
    /// `vo2max`: `sex` `female` or `male` (`PATCH /v1/me`).
    static let sex = RyftAgeNeed(rawValue: "sex")
    /// `vo2max`.
    static let weight = RyftAgeNeed(rawValue: "weight")
    /// `vo2max`: no plausible reading in the 91 days.
    static let vo2maxReading = RyftAgeNeed(rawValue: "vo2max_reading")
    /// `vo2max`: cannot arise from a published privacy text.
    static let consent = RyftAgeNeed(rawValue: "consent")
    /// `resting_hr`: fewer than 4 counted days with a resting heart rate.
    static let watchRestingHr = RyftAgeNeed(rawValue: "watch_resting_hr")
    /// `sleep_duration`, `sleep_regularity`: the nights are mostly from the morning check-in.
    static let watchSleep = RyftAgeNeed(rawValue: "watch_sleep")
    /// `sleep_regularity`: fewer than 7 counted nights.
    static let moreNights = RyftAgeNeed(rawValue: "more_nights")
    /// `heart_zone_minutes`: fewer than 4 counted days carry the value.
    static let moreDays = RyftAgeNeed(rawValue: "more_days")
    /// `heart_zone_minutes`: `limited` or `missing`, little heart rate outside the main night.
    static let daytimeHeartRate = RyftAgeNeed(rawValue: "daytime_heart_rate")
}

/// `RyftAge.confidence`. Closed; nil while locked; said in words, never as a percent.
enum RyftAgeConfidence: String, Codable, Hashable, Sendable { case high, medium, low }
/// `RyftAgeComponent.state`. Closed; `limited` only for `heart_zone_minutes`.
enum RyftAgeState: String, Codable, Hashable, Sendable { case ok, limited, missing }
/// `RyftAgeComponent.quality`. Closed; `missing` exactly when `state` is `missing`.
enum RyftAgeQuality: String, Codable, Hashable, Sendable { case measured, estimated, missing }

/// The 90 % range of the age: `low` <= `age` <= `high`, one decimal, each at least 18.0.
struct RyftAgeInterval: Codable, Hashable, Sendable {
    let low: Double
    let high: Double
    /// 90.
    let level: Int
}

/// The days the age rests on; `to` is yesterday, never today.
struct RyftAgeWindow: Codable, Hashable, Sendable {
    let from: String   // YYYY-MM-DD
    let to: String
    /// 91.
    let days: Int
    /// 13.
    let weeks: Int
    /// Blocks with at least 2 complete days: `ok` needs 5, `preliminary` 2 to 4.
    let validWeeks: Int
    /// The complete days that lie in valid weeks.
    let countedDays: Int
}

/// `RyftAgeLocked.progress`: "1 of 2 weeks" and "4 more weeks to a full age" come from these three.
struct RyftAgeProgress: Codable, Hashable, Sendable {
    let validWeeks: Int
    /// 2.
    let weeksForPreliminary: Int
    /// 5.
    let weeksForFull: Int
}

/// `RyftAge.locked`, non-nil only while `status` is `locked`.
struct RyftAgeLocked: Codable, Hashable, Sendable {
    let reason: RyftAgeLockedReason
    /// nil for `birth_year_missing`.
    let progress: RyftAgeProgress?
}

/// `RyftAge.components` (always six, in the order of `RyftAgeInput.all`) and `RyftAgeWeek.components`.
struct RyftAgeComponent: Codable, Hashable, Sendable {
    let input: RyftAgeInput
    /// nil exactly when `quality` is `missing`. Steps, minutes and minutes a week arrive as whole numbers (`9000`).
    let value: Double?
    /// Open: `bpm`, `steps_per_day`, `min`, `min_per_week`, `ml_kg_min`. Always present, also when `value` is nil.
    let unit: String
    /// Tenths; positive older, negative younger; the six add up exactly to `RyftAge.delta`; 0 when missing.
    let years: Double
    let state: RyftAgeState
    let quality: RyftAgeQuality
    /// nil exactly when `quality` is `missing`.
    let source: RyftAgeSource?
    let needs: [RyftAgeNeed]
    /// `vo2max` only (ml/kg/min): omitted on every other input and when `value` is nil.
    var expected: Double? = nil
}

/// `RyftAge.options`: the static what-if, at most 3, best first. Never for `resting_hr`, `vo2max` or `sleep_regularity`.
struct RyftAgeOption: Codable, Hashable, Sendable {
    /// `steps`, `sleep_duration` or `heart_zone_minutes`.
    let input: RyftAgeInput
    let current: Double
    let target: Double
    let unit: String
    /// One decimal, at least 0.1, positive = younger.
    let yearsGained: Double
    /// The age it gives: `age - yearsGained`, not below 18.0.
    let age: Double
}

/// `RyftAge.history`: a stored closed week; the account's own export (GDPR Art. 15 and 20), every stored value but the digest.
struct RyftAgeWeek: Codable, Hashable, Sendable {
    /// The Sunday the 91 days end on.
    let weekEnd: String
    let windowFrom: String
    /// `ok` or `preliminary`; a locked week is never stored.
    let status: RyftAgeStatus
    let age: Double
    let chronologicalAge: Int
    let delta: Double
    /// Always present in v1; the table allows nil.
    let interval: RyftAgeInterval?
    let confidence: RyftAgeConfidence
    let validWeeks: Int
    let floorApplied: Bool
    let components: [RyftAgeComponent]
    let modelVersion: String
    let computedAt: Date
}

/// `GET /v1/age`.
struct RyftAge: Codable, Hashable, Sendable {
    let status: RyftAgeStatus
    /// One decimal, at least 18.0; nil while locked.
    var age: Double? = nil
    /// `year(window.to) - birth_year`, at least 19 when present; nil while locked.
    var chronologicalAge: Int? = nil
    /// Positive older, negative younger than `chronologicalAge`; the components add up to it.
    var delta: Double? = nil
    var interval: RyftAgeInterval? = nil
    /// nil while locked.
    var confidence: RyftAgeConfidence? = nil
    /// nil while preliminary or with fewer than 3 of the 4 newest weeks valid; negative = the recent weeks are younger.
    var trend: Double? = nil
    /// nil for `birth_year_missing`.
    var window: RyftAgeWindow? = nil
    /// `age` is 18.0 although `chronologicalAge + delta` is lower: no what-if then.
    var floorApplied: Bool = false
    var locked: RyftAgeLocked? = nil
    /// Six when `ok` or `preliminary`, else `[]`.
    var components: [RyftAgeComponent] = []
    var options: [RyftAgeOption] = []
    /// Newest first, at most 52; absent only for `unavailable`; `[]` for `birth_year_missing`.
    var history: [RyftAgeWeek] = []
    var modelVersion: String? = nil

    enum CodingKeys: String, CodingKey {
        case status, age, chronologicalAge, delta, interval, confidence, trend, window, floorApplied, locked,
             components, options, history, modelVersion
    }
}

// In an extension, so the memberwise initializer stays (previews and tests build a RyftAge by hand).
extension RyftAge {
    /// `{"status":"unavailable"}` has no other key, so every other field is read with a default.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        status = try c.decode(RyftAgeStatus.self, forKey: .status)
        age = try c.decodeIfPresent(Double.self, forKey: .age)
        chronologicalAge = try c.decodeIfPresent(Int.self, forKey: .chronologicalAge)
        delta = try c.decodeIfPresent(Double.self, forKey: .delta)
        interval = try c.decodeIfPresent(RyftAgeInterval.self, forKey: .interval)
        confidence = try c.decodeIfPresent(RyftAgeConfidence.self, forKey: .confidence)
        trend = try c.decodeIfPresent(Double.self, forKey: .trend)
        window = try c.decodeIfPresent(RyftAgeWindow.self, forKey: .window)
        floorApplied = try c.decodeIfPresent(Bool.self, forKey: .floorApplied) ?? false
        locked = try c.decodeIfPresent(RyftAgeLocked.self, forKey: .locked)
        components = try c.decodeIfPresent([RyftAgeComponent].self, forKey: .components) ?? []
        options = try c.decodeIfPresent([RyftAgeOption].self, forKey: .options) ?? []
        history = try c.decodeIfPresent([RyftAgeWeek].self, forKey: .history) ?? []
        modelVersion = try c.decodeIfPresent(String.self, forKey: .modelVersion)
    }
}

// MARK: - Fitness (D304; not served yet)
// The Fitness tab's fields (API.md → `GET /v1/days` → Fitness fields, `DayDetail.muscles`). Absent from today's
// server, so all optional. `TrainingLoad` is not `NutritionTrainingLoad` (`CoachingBriefing.training_load`).

/// `LoadPart.state`. Closed; `nil` while `daysWithData` < 21 (and for a value this build doesn't know).
enum LoadState: String, Codable, Hashable { case below, optimal, above }

/// `TrainingLoad.cardio` / `.muscular`: the last 7 days against the 28-day weekly average, with the optimal band
/// (`chronic28DWeekly` × 0.8 … × 1.3, a training guide, never an injury-risk claim).
struct LoadPart: Codable, Hashable {
    let acute7D: Double
    let chronic28DWeekly: Double
    let ratio: Double?
    let optimalLow: Double?
    let optimalHigh: Double?
    let state: LoadState?
    /// Days with data in the 28-day window, 0…`windowDays`. `nil` when missing or not an exact whole non-negative
    /// number (`20.5`, `-0.4`): unknown, never rounded and never 0 (the Fitness section shows the part as unavailable,
    /// not as baseline progress or a band).
    let daysWithData: Int?
    /// 28 when missing; `nil` when sent but not an exact whole non-negative number (the part is then unavailable).
    let windowDays: Int?

    private enum CodingKeys: String, CodingKey {
        case acute7D, chronic28DWeekly, ratio, optimalLow, optimalHigh, state, daysWithData, windowDays
    }
}

extension LoadPart {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        acute7D = try c.decode(Double.self, forKey: .acute7D)
        chronic28DWeekly = try c.decode(Double.self, forKey: .chronic28DWeekly)
        ratio = try c.decodeIfPresent(Double.self, forKey: .ratio)
        optimalLow = try c.decodeIfPresent(Double.self, forKey: .optimalLow)
        optimalHigh = try c.decodeIfPresent(Double.self, forKey: .optimalHigh)
        state = try? c.decodeIfPresent(LoadState.self, forKey: .state)
        daysWithData = c.decodeExactCount(.daysWithData)
        let windowMissing = !c.contains(.windowDays) || ((try? c.decodeNil(forKey: .windowDays)) ?? false)
        windowDays = windowMissing ? 28 : c.decodeExactCount(.windowDays)
    }
}

/// Each part decodes on its own: a malformed cardio part costs only cardio, never a valid muscular part.
struct TrainingLoad: Codable, Hashable {
    let cardio: LoadPart?
    let muscular: LoadPart?

    private enum CodingKeys: String, CodingKey { case cardio, muscular }

    init(cardio: LoadPart?, muscular: LoadPart?) {
        self.cardio = cardio
        self.muscular = muscular
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        cardio = (try? c.decodeIfPresent(LoadPart.self, forKey: .cardio)) ?? nil
        muscular = (try? c.decodeIfPresent(LoadPart.self, forKey: .muscular)) ?? nil
    }
}

/// `DayDetail.muscles[].state`: fresh ≥ 80, recovering 50–79, fatigued < 50. Closed.
enum FreshnessState: String, Codable, Hashable { case fresh, recovering, fatigued }

struct MuscleFreshness: Codable, Hashable {
    let muscle: String
    let freshness: Int
    let state: FreshnessState
    let lastTrainedAt: Date?
    let sets7D: Int

    var known: Muscle? { Muscle(rawValue: muscle) }
}

/// The daily strain recommendation (D331), served with the day's score.
struct StrainTarget: Codable, Hashable {
    enum RecoverySource: String, Codable { case wearable, checkin }
    enum FormState: String, Codable { case fresh, neutral, fatigued }

    let min: Double
    let max: Double
    let recovery: Int
    let recoverySource: RecoverySource
    let form: Double?
    let formState: FormState?
    let reasons: [String]
}

enum RestingSource: String, Codable, Hashable, Sendable {
    case healthkit, estimated
}

enum EnergyPart: String, Codable, Hashable, Sendable {
    case active, intake, resting
}

enum EnergyConfidence: String, Codable, Hashable, Sendable {
    case high, medium, low
}

struct DayEnergy: Codable, Hashable, Sendable {
    let intakeKcal: Int?
    let activeKcal: Int?
    let restingKcal: Int?
    let restingSource: RestingSource?
    let netKcal: Int?
    let missing: [EnergyPart]
    let confidence: EnergyConfidence?
    let partialDay: Bool

    private enum CodingKeys: String, CodingKey {
        case intakeKcal, activeKcal, restingKcal, restingSource, netKcal, missing, confidence, partialDay
    }

    /// A value this build doesn't know costs only its own field: an unknown source or confidence reads as nil, and an
    /// unknown part is left out of `missing`.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        intakeKcal = try c.decodeIfPresent(Int.self, forKey: .intakeKcal)
        activeKcal = try c.decodeIfPresent(Int.self, forKey: .activeKcal)
        restingKcal = try c.decodeIfPresent(Int.self, forKey: .restingKcal)
        restingSource = try? c.decodeIfPresent(RestingSource.self, forKey: .restingSource)
        netKcal = try c.decodeIfPresent(Int.self, forKey: .netKcal)
        missing = try c.decodeLenientList(EnergyPart.self, .missing)
        confidence = try? c.decodeIfPresent(EnergyConfidence.self, forKey: .confidence)
        partialDay = try c.decode(Bool.self, forKey: .partialDay)
    }
}

enum HRVMetric: String, Codable, Hashable, Sendable {
    case sdnn, rmssd
}

struct ScoreCoverage: Codable, Hashable, Sendable {
    /// Nil when the key is absent, null (no HRV) or a metric this build doesn't know, so nil alone never means SDNN.
    /// (API.md reads an absent key on an older row with HRV as SDNN; a reader that needs that checks the row's age.)
    let hrvMetric: HRVMetric?

    // Coverage can be a metric-only projection. Neither a provider nor finality follows from RMSSD.
    enum Status: String, Codable, Sendable { case provisional, final }
    let sleepSource: String?
    let sleepOrigin: UserSource.Origin?
    let status: Status?

    private enum CodingKeys: String, CodingKey { case hrvMetric, sleepSource, sleepOrigin, status }

    init(hrvMetric: HRVMetric?) {
        self.hrvMetric = hrvMetric
        sleepSource = nil
        sleepOrigin = nil
        status = nil
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        hrvMetric = try? c.decodeIfPresent(HRVMetric.self, forKey: .hrvMetric)
        sleepSource = try? c.decodeIfPresent(String.self, forKey: .sleepSource)
        sleepOrigin = try? c.decodeIfPresent(UserSource.Origin.self, forKey: .sleepOrigin)
        status = try? c.decodeIfPresent(Status.self, forKey: .status)
    }
}

enum DriverPosition: String, Codable, Hashable, Sendable {
    case below, within, above
}

struct DriverUsual: Codable, Hashable, Sendable {
    let low: Double
    let high: Double
    let days: Int

    init(low: Double, high: Double, days: Int) {
        self.low = low
        self.high = high
        self.days = days
    }
}

struct DayDriver: Codable, Hashable, Sendable {
    let metric: String
    let value: Double
    let unit: String
    let usual: DriverUsual?
    let position: DriverPosition?

    init(metric: String, value: Double, unit: String, usual: DriverUsual?, position: DriverPosition?) {
        self.metric = metric
        self.value = value
        self.unit = unit
        self.usual = usual
        self.position = position
    }
}

struct DailyScore: Codable, Identifiable, Hashable {
    let day: String // YYYY-MM-DD
    var readiness: Int?
    var state: ReadinessState?
    var recovery: Int?
    var strain: Double?
    var steps: Int?
    var activeKcal: Int?
    /// The balance assembled on read from the day's energy and diary.
    var energy: DayEnergy? {
        didSet { energyPartialDay = energy?.partialDay }
    }
    /// The display flag survives the cache round trip without any of the consent-dependent energy values.
    private(set) var energyPartialDay: Bool?
    /// Minutes of logged strength training that day.
    var strengthMin: Int?
    /// Σ reps × kg of the day's sessions.
    var volumeKg: Double?
    var sleepPerformance: Int?
    var sleepNeedMin: Int?
    var sleepActualMin: Int?
    var sleepDebtMin: Int?
    /// The need by term (M4): `need = base + strain + debt − nap`.
    var sleepNeedBaseMin: Int?
    var sleepNeedStrainMin: Int?
    var sleepNeedDebtMin: Int?
    var sleepNeedNapMin: Int?
    /// Naps that day (lowers the following night's need); `0` without one.
    var napMin: Int?
    /// The night's quality score, 0–100 (`DayDetail.sleep.quality`).
    var sleepQuality: Int?
    /// `sleep_estimated`: the night had only time in bed, so its minutes, performance and quality are estimates and it is
    /// no input to Recovery or Readiness. Sent only when true; absent is a measured night (or none).
    var sleepEstimated: Bool = false
    /// Bedtime / wake regularity over 7 nights, 0–100.
    var sleepConsistency: Int?
    var hrvMs: Double?
    var coverage: ScoreCoverage?
    /// D339. Persist only the provenance flag alongside the cached pulse, never the free-form breakdown.
    struct RestingPulseDetails: Codable, Hashable {
        let rhrCarried: Bool?
    }
    var details: RestingPulseDetails?
    var rhr: Double?
    var respRate: Double?
    /// Omitted on the list route and on older servers. An empty array is a served comparison with no rows.
    var drivers: [DayDriver]?
    var spo2: Double?
    /// The 30-day baselines `hrv_ms` and `rhr` were scored against.
    var hrvBaselineMs: Double?
    var rhrBaseline: Double?
    /// Nights of history behind the baselines, 0–30.
    var baselineDays: Int
    /// `baseline_days < 7`.
    var calibrating: Bool
    /// The N of each baseline (`baselineDays = min(...)`), 0–30. `nil` is unknown: a never-scored day,
    /// a row scored before the field existed, or a cached copy from before it.
    var baselineHrvDays: Int?
    var baselineRhrDays: Int?
    /// Why `calibrating` is true. `nil` when not calibrating, and also "unknown" for a legacy, never-scored
    /// or cached row (not a fourth reason). An unrecognised value decodes as `nil` too.
    var calibratingReason: CalibratingReason?
    /// `0001-01-01T00:00:00Z` for a day that hasn't been scored yet.
    var computedAt: Date?
    /// The scoring model that computed the row (`GET /v1/model`); `nil` before versions existed.
    var modelVersion: String?
    /// Always sent; `nil` only in a cached copy from before the field existed.
    var scoringState: ScoringState?
    /// The day-based load, computed on read.
    var trainingLoad: TrainingLoad? = nil
    var vo2max: Double? = nil
    var vo2maxDelta7D: Double? = nil
    var hrrBpm: Double? = nil
    var activeMin: Int? = nil
    /// D334, D336: whole minutes at 40–59 % of the heart-rate reserve counted once, from 60 % twice (0 to 2,880; 3,000 on a
    /// 25-hour day). RYFT Age's per-day basis, stored only under a consent that names RYFT Age, for an adult's day. `nil`,
    /// never `0`, when unknown (no such consent, an older model, a day not scored yet, a withdrawal since).
    var heartZoneMinutes: Int? = nil
    /// D334, D336: minutes with a heart rate outside the day's main night (0 to 1,440; 1,500 on a 25-hour day); the same
    /// `nil` rule as `heartZoneMinutes`.
    var hrMinutesAwake: Int? = nil
    /// D331, served behind `today.recommendation`. Absent or null when the day has no target.
    var strainTarget: StrainTarget? = nil
    /// D331, served behind `today.recommendation`: 0–100, how alike the main sleep windows of the last 8 nights were (an
    /// approximation of the Sleep Regularity Index). Not `sleepConsistency`. `nil` while the flag is off or on too few nights.
    var sleepRegularity: Int? = nil
    /// D331: minutes between the sleep midpoint of weekend and weekday nights over the last 28 nights; `nil` as above.
    var socialJetlagMin: Int? = nil
    /// D332: the status the user set for `day` (`sick`, `injured`, `travelling`, `on_break`; OPEN, see `AthleteStatus`),
    /// `nil` for normal, while the flag is off, or without a consent that names the status. Health data: decoded, never
    /// encoded, so the day cache never keeps one past a withdrawal (like `heartZoneMinutes`); `GET /v1/me/status` is the
    /// source to show. Not `state`, `scoringState` or `coverage.status`.
    var athleteStatus: String? = nil
    /// D434: why `recovery` is null for the day (`no_night`: no main night yet). Absent for a scored day; an unknown
    /// value decodes as `nil`. Kept in the day cache so Today can distinguish a missing night from other missing scores.
    var recoveryMissing: RecoveryMissing? = nil

    enum RecoveryMissing: String, Codable {
        case noNight = "no_night"
    }

    var id: String { day }
    var date: Date { DayFormat.date(from: day) ?? .now }

    /// A day nothing is known about (MockData's days outside the history): no state, never
    /// calibrating. Its `standing` is `.unscored`.
    static func empty(day: String) -> DailyScore {
        DailyScore(day: day)
    }

    init(day: String, readiness: Int? = nil, state: ReadinessState? = nil, recovery: Int? = nil,
         strain: Double? = nil, steps: Int? = nil, activeKcal: Int? = nil, strengthMin: Int? = nil,
         volumeKg: Double? = nil, sleepPerformance: Int? = nil,
         sleepNeedMin: Int? = nil, sleepActualMin: Int? = nil, sleepDebtMin: Int? = nil, hrvMs: Double? = nil,
         rhr: Double? = nil, respRate: Double? = nil, spo2: Double? = nil, hrvBaselineMs: Double? = nil,
         rhrBaseline: Double? = nil, baselineDays: Int = 0, calibrating: Bool = false, computedAt: Date? = nil,
         sleepNeedBaseMin: Int? = nil, sleepNeedStrainMin: Int? = nil, sleepNeedDebtMin: Int? = nil,
         sleepNeedNapMin: Int? = nil, napMin: Int? = nil, sleepQuality: Int? = nil, sleepConsistency: Int? = nil,
         modelVersion: String? = nil, scoringState: ScoringState? = nil,
         baselineHrvDays: Int? = nil, baselineRhrDays: Int? = nil, calibratingReason: CalibratingReason? = nil,
         trainingLoad: TrainingLoad? = nil, vo2max: Double? = nil, vo2maxDelta7D: Double? = nil,
         hrrBpm: Double? = nil, activeMin: Int? = nil, sleepRegularity: Int? = nil, socialJetlagMin: Int? = nil,
         athleteStatus: String? = nil, strainTarget: StrainTarget? = nil, energy: DayEnergy? = nil,
         coverage: ScoreCoverage? = nil, drivers: [DayDriver]? = nil, recoveryMissing: RecoveryMissing? = nil) {
        self.day = day
        self.recoveryMissing = recoveryMissing
        self.strainTarget = strainTarget
        self.sleepRegularity = sleepRegularity
        self.socialJetlagMin = socialJetlagMin
        self.athleteStatus = athleteStatus
        self.baselineHrvDays = baselineHrvDays
        self.baselineRhrDays = baselineRhrDays
        self.calibratingReason = calibratingReason
        self.modelVersion = modelVersion
        self.scoringState = scoringState
        self.readiness = readiness
        self.state = state
        self.recovery = recovery
        self.strain = strain
        self.steps = steps
        self.activeKcal = activeKcal
        self.energy = energy
        energyPartialDay = energy?.partialDay
        self.strengthMin = strengthMin
        self.volumeKg = volumeKg
        self.sleepPerformance = sleepPerformance
        self.sleepNeedMin = sleepNeedMin
        self.sleepActualMin = sleepActualMin
        self.sleepDebtMin = sleepDebtMin
        self.hrvMs = hrvMs
        self.coverage = coverage
        self.rhr = rhr
        self.respRate = respRate
        self.drivers = drivers
        self.spo2 = spo2
        self.hrvBaselineMs = hrvBaselineMs
        self.rhrBaseline = rhrBaseline
        self.baselineDays = baselineDays
        self.calibrating = calibrating
        self.computedAt = computedAt
        self.sleepNeedBaseMin = sleepNeedBaseMin
        self.sleepNeedStrainMin = sleepNeedStrainMin
        self.sleepNeedDebtMin = sleepNeedDebtMin
        self.sleepNeedNapMin = sleepNeedNapMin
        self.napMin = napMin
        self.sleepQuality = sleepQuality
        self.sleepConsistency = sleepConsistency
        self.trainingLoad = trainingLoad
        self.vo2max = vo2max
        self.vo2maxDelta7D = vo2maxDelta7D
        self.hrrBpm = hrrBpm
        self.activeMin = activeMin
    }

    enum CodingKeys: String, CodingKey {
        case day, readiness, state, recovery, strain, steps, activeKcal, strengthMin, volumeKg, sleepPerformance, sleepNeedMin,
             sleepActualMin, sleepDebtMin, hrvMs, rhr, respRate, spo2, hrvBaselineMs, rhrBaseline,
             baselineDays, calibrating, computedAt, sleepNeedBaseMin, sleepNeedStrainMin, sleepNeedDebtMin,
             sleepNeedNapMin, napMin, sleepQuality, sleepEstimated, sleepConsistency, modelVersion, scoringState,
             baselineHrvDays, baselineRhrDays, calibratingReason, trainingLoad, vo2max, vo2maxDelta7D, hrrBpm, activeMin,
             strainTarget, sleepRegularity, socialJetlagMin, coverage, energyPartialDay, drivers, recoveryMissing, details
    }

    /// Decoded, never encoded: the synthesized encoder writes the day cache (`CachedDay`), and a withdrawal strips these
    /// two from the platform's rows (D336), so this iPhone never stores them (Codex review of the RFT-142 follow-up).
    /// The export writes them itself (`DataExport.Day`).
    private enum HeartZoneKeys: String, CodingKey { case heartZoneMinutes, hrMinutesAwake }

    /// The same for the status (D332): a health value the day cache must not keep.
    private enum StatusKeys: String, CodingKey { case athleteStatus }

    /// The day cache must not keep an estimate that depends on consent being current at read time.
    private enum EnergyKeys: String, CodingKey { case energy }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        day = try c.decode(String.self, forKey: .day)
        readiness = try c.decodeLenientInt(.readiness)
        state = try? c.decodeIfPresent(ReadinessState.self, forKey: .state)
        recovery = try c.decodeLenientInt(.recovery)
        strain = try c.decodeIfPresent(Double.self, forKey: .strain)
        steps = try c.decodeLenientInt(.steps)
        activeKcal = try c.decodeLenientInt(.activeKcal)
        energy = try? decoder.container(keyedBy: EnergyKeys.self).decodeIfPresent(DayEnergy.self, forKey: .energy)
        energyPartialDay = energy?.partialDay ?? (try? c.decodeIfPresent(Bool.self, forKey: .energyPartialDay))
        strengthMin = try c.decodeLenientInt(.strengthMin)
        volumeKg = try c.decodeIfPresent(Double.self, forKey: .volumeKg)
        sleepPerformance = try c.decodeLenientInt(.sleepPerformance)
        sleepNeedMin = try c.decodeLenientInt(.sleepNeedMin)
        sleepActualMin = try c.decodeLenientInt(.sleepActualMin)
        sleepDebtMin = try c.decodeLenientInt(.sleepDebtMin)
        hrvMs = try c.decodeIfPresent(Double.self, forKey: .hrvMs)
        // An absent or null coverage belongs to the legacy SDNN contract. A malformed
        // object must stay ambiguous through the cache, even when hrv_ms is usable.
        do {
            coverage = try c.decodeIfPresent(ScoreCoverage.self, forKey: .coverage)
        } catch {
            coverage = ScoreCoverage(hrvMetric: nil)
        }
        if let source = try? c.decodeIfPresent(RestingPulseDetails.self, forKey: .details), source.rhrCarried == true {
            details = source
        }
        rhr = try c.decodeIfPresent(Double.self, forKey: .rhr)
        respRate = try c.decodeIfPresent(Double.self, forKey: .respRate)
        drivers = try? c.decodeIfPresent([DayDriver].self, forKey: .drivers)
        spo2 = try c.decodeIfPresent(Double.self, forKey: .spo2)
        hrvBaselineMs = try c.decodeIfPresent(Double.self, forKey: .hrvBaselineMs)
        rhrBaseline = try c.decodeIfPresent(Double.self, forKey: .rhrBaseline)
        baselineDays = try c.decodeLenientInt(.baselineDays) ?? 0
        calibrating = try c.decodeIfPresent(Bool.self, forKey: .calibrating) ?? false
        computedAt = try? c.decodeIfPresent(Date.self, forKey: .computedAt)
        sleepNeedBaseMin = try c.decodeLenientInt(.sleepNeedBaseMin)
        sleepNeedStrainMin = try c.decodeLenientInt(.sleepNeedStrainMin)
        sleepNeedDebtMin = try c.decodeLenientInt(.sleepNeedDebtMin)
        sleepNeedNapMin = try c.decodeLenientInt(.sleepNeedNapMin)
        napMin = try c.decodeLenientInt(.napMin)
        sleepQuality = try c.decodeLenientInt(.sleepQuality)
        // Only present when true: absent (or anything unreadable) is a measured night, never the day lost.
        sleepEstimated = (try? c.decodeIfPresent(Bool.self, forKey: .sleepEstimated)) ?? false
        sleepConsistency = try c.decodeLenientInt(.sleepConsistency)
        modelVersion = try c.decodeIfPresent(String.self, forKey: .modelVersion)
        scoringState = try? c.decodeIfPresent(ScoringState.self, forKey: .scoringState)
        baselineHrvDays = try c.decodeLenientInt(.baselineHrvDays)
        baselineRhrDays = try c.decodeLenientInt(.baselineRhrDays)
        calibratingReason = try? c.decodeIfPresent(CalibratingReason.self, forKey: .calibratingReason)
        // D304, not served yet: a field the server gets wrong costs only that field, never the day (or the
        // whole `GET /v1/days` list, which Today and Sleep read with the flag off too).
        trainingLoad = try? c.decodeIfPresent(TrainingLoad.self, forKey: .trainingLoad)
        vo2max = (try? c.decodeIfPresent(Double.self, forKey: .vo2max)) ?? nil
        vo2maxDelta7D = (try? c.decodeIfPresent(Double.self, forKey: .vo2maxDelta7D)) ?? nil
        hrrBpm = (try? c.decodeIfPresent(Double.self, forKey: .hrrBpm)) ?? nil
        activeMin = (try? c.decodeLenientInt(.activeMin)) ?? nil
        // D334, D336: the same leniency; a wrong value costs the field, never the day.
        let zones = try decoder.container(keyedBy: HeartZoneKeys.self)
        heartZoneMinutes = (try? zones.decodeLenientInt(.heartZoneMinutes)) ?? nil
        hrMinutesAwake = (try? zones.decodeLenientInt(.hrMinutesAwake)) ?? nil
        // D331, D332: served behind `today.recommendation`; absent or `null` while it is off, and a wrong value costs the field.
        strainTarget = try? c.decodeIfPresent(StrainTarget.self, forKey: .strainTarget)
        sleepRegularity = (try? c.decodeLenientInt(.sleepRegularity)) ?? nil
        socialJetlagMin = (try? c.decodeLenientInt(.socialJetlagMin)) ?? nil
        athleteStatus = (try? decoder.container(keyedBy: StatusKeys.self).decodeIfPresent(String.self, forKey: .athleteStatus)) ?? nil
        recoveryMissing = try? c.decodeIfPresent(RecoveryMissing.self, forKey: .recoveryMissing)
    }

    /// The server's state. `null` (an older cached payload) is read like the
    /// platform does (D4): no readiness → calibrating, else the readiness bands.
    var resolvedState: ReadinessState {
        if let state { return state }
        guard let r = readiness else { return .calibrating }
        switch r {
        case 67...: return .balanced
        case 34...: return .strained
        default: return .depleted
        }
    }

    static let baselineNightsRequired = 7

    /// "Calibrating — N nights to go" is `7 − baseline_days` (≥ 1 while calibrating).
    var nightsToGo: Int { max(1, Self.baselineNightsRequired - baselineDays) }
}

/// What a row says about its day (app-side, not a wire field). The platform's placeholder for a
/// day it hasn't scored (`computed_at` 0001, `state: calibrating`, `calibrating: false`) and
/// `DailyScore.empty` are `.unscored`, never calibrating. Presentation branches on this, never on
/// `state == .calibrating` or `calibrating` alone.
enum ScoreStanding: Equatable, Sendable {
    case unscored
    /// Scored while the baselines fill: the row's `baseline_days`.
    case calibrating(baselineDays: Int)
    case scored
}

extension DailyScore {
    /// `.unscored`: no readiness and `computed_at` nil or not after 1970. Else `calibrating`
    /// → `.calibrating`.
    var standing: ScoreStanding {
        if readiness == nil, (computedAt ?? .distantPast) <= Date(timeIntervalSince1970: 0) { return .unscored }
        return calibrating ? .calibrating(baselineDays: baselineDays) : .scored
    }
}

// MARK: - Sleep

/// The four display stages. HealthKit's "core" is reported as "light".
enum SleepStageKind: String, Codable, CaseIterable, Identifiable {
    case deep, light, rem, awake

    var id: String { rawValue }

    var title: String {
        switch self {
        case .deep: return String(localized: "Deep")
        // Own key, from when "Light" was also an Appearance option.
        case .light: return String(localized: "sleep.stage.light", defaultValue: "Light",
                                   comment: "Sleep stage (light / core sleep), in stage lists and the hypnogram.")
        case .rem: return String(localized: "REM")
        case .awake: return String(localized: "Awake")
        }
    }
}

/// A hypnogram segment's stage: the four display stages plus `asleep` (stage unknown).
enum SleepIntervalStage: String, Codable, CaseIterable {
    case deep, light, rem, awake, asleep
}

enum SleepQualityLabel: String, Codable {
    case good, fair, poor

    /// The platform's bands: good ≥ 80, fair 60–79, poor < 60.
    init(quality: Int) {
        self = quality >= 80 ? .good : quality >= 60 ? .fair : .poor
    }

    var title: String {
        switch self {
        case .good: return String(localized: "Good")
        case .fair: return String(localized: "Fair")
        case .poor: return String(localized: "Poor")
        }
    }
}

struct StageShare: Codable, Hashable, Identifiable {
    let stage: SleepStageKind
    let min: Int
    /// Whole percent 0–100. Deep/light/rem: share of staged sleep (sum 100);
    /// awake: share of time in bed.
    var pct: Double?

    var id: SleepStageKind { stage }

    init(stage: SleepStageKind, min: Int, pct: Double? = nil) {
        self.stage = stage
        self.min = min
        self.pct = pct
    }
}

/// One hypnogram block, oldest first; touching blocks of one stage are merged.
struct SleepInterval: Codable, Hashable {
    let stage: SleepIntervalStage
    let start: Date
    let end: Date
}

/// Why a night's need is what it is (`DayDetail.sleep.need`), minutes:
/// `total = base + strain + debt − napCredit`.
struct SleepNeed: Codable, Hashable {
    let base: Int
    let strain: Int
    let debt: Int
    let napCredit: Int
    let total: Int
}

/// `DayDetail.sleep`: the night ending on that day.
struct SleepDetail: Codable, Hashable {
    var start: Date?
    var end: Date?
    var totalMin: Int?
    /// Present only when totalMin was estimated from time in bed.
    var sleepEstimated: Bool?
    var inBedMin: Int?
    /// Whole percent 0–100.
    var efficiency: Int?
    var stages: [StageShare]
    var quality: Int?
    var qualityLabel: SleepQualityLabel?
    /// Deep + REM against 40 % of time asleep, 0–100.
    var restorative: Int?
    var hasStages: Bool
    /// The need behind the night (only on `GET /v1/days/{day}`).
    var need: SleepNeed?
    /// The hypnogram (only on `GET /v1/days/{day}`).
    var segments: [SleepInterval]

    init(start: Date? = nil, end: Date? = nil, totalMin: Int? = nil, inBedMin: Int? = nil,
         efficiency: Int? = nil, stages: [StageShare] = [], quality: Int? = nil,
         qualityLabel: SleepQualityLabel? = nil, hasStages: Bool = true, segments: [SleepInterval] = [],
         restorative: Int? = nil, need: SleepNeed? = nil) {
        self.start = start
        self.end = end
        self.totalMin = totalMin
        self.inBedMin = inBedMin
        self.efficiency = efficiency
        self.stages = stages
        self.quality = quality
        self.qualityLabel = qualityLabel
        self.hasStages = hasStages
        self.segments = segments
        self.restorative = restorative
        self.need = need
    }

    enum CodingKeys: String, CodingKey {
        case start, end, totalMin, sleepEstimated, inBedMin, efficiency, stages, quality, qualityLabel, hasStages, segments,
             restorative, need
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = try? c.decodeIfPresent(Date.self, forKey: .start)
        end = try? c.decodeIfPresent(Date.self, forKey: .end)
        totalMin = try c.decodeLenientInt(.totalMin)
        sleepEstimated = try c.decodeIfPresent(Bool.self, forKey: .sleepEstimated)
        inBedMin = try c.decodeLenientInt(.inBedMin)
        efficiency = try c.decodeLenientInt(.efficiency)
        stages = try c.decodeIfPresent([StageShare].self, forKey: .stages) ?? []
        quality = try c.decodeLenientInt(.quality)
        qualityLabel = try? c.decodeIfPresent(SleepQualityLabel.self, forKey: .qualityLabel)
        hasStages = try c.decodeIfPresent(Bool.self, forKey: .hasStages) ?? !stages.isEmpty
        segments = try c.decodeIfPresent([SleepInterval].self, forKey: .segments) ?? []
        restorative = try c.decodeLenientInt(.restorative)
        need = try? c.decodeIfPresent(SleepNeed.self, forKey: .need)
    }

    /// All four stages in display order (deep, light, rem, awake). The
    /// platform's percentages are used as sent; only a missing one is computed.
    var displayStages: [StageShare] {
        let computed = SleepMath.shares(stages.reduce(into: [:]) { $0[$1.stage, default: 0] += $1.min })
        return computed.map { share in
            stages.first { $0.stage == share.stage && $0.pct != nil } ?? share
        }
    }

    var efficiencyPercent: Double? {
        if let efficiency { return Double(efficiency) }
        if let t = totalMin, let b = timeInBedMin, b > 0 { return Double(t) / Double(b) * 100 }
        return nil
    }

    /// In-bed minutes from the server, else derived from start/end.
    var timeInBedMin: Int? {
        if let inBedMin, inBedMin > 0 { return inBedMin }
        if let start, let end { return Int(end.timeIntervalSince(start) / 60) }
        return nil
    }

    var resolvedQualityLabel: String? {
        (qualityLabel ?? quality.map(SleepQualityLabel.init(quality:)))?.title
    }
}

enum SleepRangeKind: String, Codable, CaseIterable, Identifiable {
    case week, month
    var id: String { rawValue }
    var days: Int { self == .week ? 7 : 30 }
}

/// `SleepRange.days[]` (API `SleepDay`): a night with data. Missing nights are absent.
struct SleepNight: Codable, Hashable, Identifiable {
    let day: String
    var start: Date?
    var end: Date?
    var totalMin: Int?
    var sleepEstimated: Bool?
    var inBedMin: Int?
    var efficiency: Int?
    var stages: [StageShare]
    var quality: Int?
    var qualityLabel: SleepQualityLabel?
    var restorative: Int?
    var hasStages: Bool
    /// That day's `score.sleep_consistency` and `score.nap_min`.
    var consistency: Int?
    var napMin: Int?

    var id: String { day }
    var date: Date { DayFormat.date(from: day) ?? .now }

    init(day: String, totalMin: Int?, stages: [StageShare], quality: Int?, start: Date? = nil, end: Date? = nil,
         inBedMin: Int? = nil, efficiency: Int? = nil, qualityLabel: SleepQualityLabel? = nil, hasStages: Bool = true,
         restorative: Int? = nil, consistency: Int? = nil, napMin: Int? = nil) {
        self.day = day
        self.start = start
        self.end = end
        self.totalMin = totalMin
        self.inBedMin = inBedMin
        self.efficiency = efficiency
        self.stages = stages
        self.quality = quality
        self.qualityLabel = qualityLabel
        self.hasStages = hasStages
        self.restorative = restorative
        self.consistency = consistency
        self.napMin = napMin
    }

    enum CodingKeys: String, CodingKey {
        case day, start, end, totalMin, sleepEstimated, inBedMin, efficiency, stages, quality, qualityLabel, hasStages,
             restorative, consistency, napMin
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        day = try c.decode(String.self, forKey: .day)
        start = try? c.decodeIfPresent(Date.self, forKey: .start)
        end = try? c.decodeIfPresent(Date.self, forKey: .end)
        totalMin = try c.decodeLenientInt(.totalMin)
        sleepEstimated = try c.decodeIfPresent(Bool.self, forKey: .sleepEstimated)
        inBedMin = try c.decodeLenientInt(.inBedMin)
        efficiency = try c.decodeLenientInt(.efficiency)
        stages = try c.decodeIfPresent([StageShare].self, forKey: .stages) ?? []
        quality = try c.decodeLenientInt(.quality)
        qualityLabel = try? c.decodeIfPresent(SleepQualityLabel.self, forKey: .qualityLabel)
        hasStages = try c.decodeIfPresent(Bool.self, forKey: .hasStages) ?? !stages.isEmpty
        restorative = try c.decodeLenientInt(.restorative)
        consistency = try c.decodeLenientInt(.consistency)
        napMin = try c.decodeLenientInt(.napMin)
    }

    func minutes(for stage: SleepStageKind) -> Int {
        stages.first { $0.stage == stage }?.min ?? 0
    }
}

/// A night's bed and wake time, for the bedtime / wake strip.
struct SleepBedtime: Codable, Hashable, Identifiable {
    let day: String
    let bed: Date
    let wake: Date
    var id: String { day }
}

/// `GET /v1/sleep?range=week|month`.
struct SleepRange: Codable, Hashable {
    let range: String
    var from: String?
    var to: String?
    /// Only nights with data, oldest first.
    var days: [SleepNight]
    var nights: Int
    var avgTotalMin: Int?
    var avgInBedMin: Int?
    var avgEfficiency: Int?
    var avgQuality: Int?
    var avgStages: [StageShare]
    var avgConsistency: Int?
    var bedtimes: [SleepBedtime]

    init(range: String, from: String? = nil, to: String? = nil, days: [SleepNight], avgTotalMin: Int?,
         avgQuality: Int?, avgInBedMin: Int? = nil, avgEfficiency: Int? = nil, avgStages: [StageShare] = [],
         avgConsistency: Int? = nil, bedtimes: [SleepBedtime] = []) {
        self.range = range
        self.from = from
        self.to = to
        self.days = days
        self.nights = days.count
        self.avgTotalMin = avgTotalMin
        self.avgInBedMin = avgInBedMin
        self.avgEfficiency = avgEfficiency
        self.avgQuality = avgQuality
        self.avgStages = avgStages
        self.avgConsistency = avgConsistency
        self.bedtimes = bedtimes
    }

    enum CodingKeys: String, CodingKey {
        case range, from, to, days, nights, avgTotalMin, avgInBedMin, avgEfficiency, avgQuality, avgStages,
             avgConsistency, bedtimes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        range = try c.decodeIfPresent(String.self, forKey: .range) ?? ""
        from = try c.decodeIfPresent(String.self, forKey: .from)
        to = try c.decodeIfPresent(String.self, forKey: .to)
        days = try c.decodeIfPresent([SleepNight].self, forKey: .days) ?? []
        nights = try c.decodeLenientInt(.nights) ?? days.count
        avgTotalMin = try c.decodeLenientInt(.avgTotalMin)
        avgInBedMin = try c.decodeLenientInt(.avgInBedMin)
        avgEfficiency = try c.decodeLenientInt(.avgEfficiency)
        avgQuality = try c.decodeLenientInt(.avgQuality)
        avgStages = try c.decodeIfPresent([StageShare].self, forKey: .avgStages) ?? []
        avgConsistency = try c.decodeLenientInt(.avgConsistency)
        bedtimes = try c.decodeIfPresent([SleepBedtime].self, forKey: .bedtimes) ?? []
    }
}

/// `GET /v1/sleep/plan?wake=HH:MM`: what tonight's bedtimes rest on.
struct SleepPlanBasis: Codable, Hashable {
    let base: Int
    /// Today's strain so far × 3 min, at most 60.
    let strainTopup: Int
    let debtTopup: Int
    let napCredit: Int
    let efficiency: Int
}

/// `GET /v1/sleep/plan?wake=HH:MM`: bedtimes for 100 / 85 / 70 % of tonight's need.
struct SleepPlan: Codable, Hashable {
    let wake: Date
    let needMin: Int
    let inBedMin: Int
    let efficiency: Int
    let bedtime100: Date
    let bedtime85: Date
    let bedtime70: Date
    let basis: SleepPlanBasis
}

// MARK: - Day detail

/// `DayDetail.strain`: the heart-rate load behind `score.strain`. `null`
/// exactly when `score.strain` is.
struct DayStrain: Codable, Hashable {
    let trimp: Int
    /// Minutes of usable heart-rate data (watch worn).
    let hrMin: Int
    /// Minutes at 50–60, 60–70, 70–80, 80–90, ≥ 90 % of heart-rate reserve.
    let zoneMin: [Int]
    var steps: Int?
    var activeKcal: Int?
    /// Muscular load of the day's sessions (TRIMP-equivalent), part of `trimp`.
    var muscularTrimp: Int? = nil
    /// Train sessions logged that day.
    var sessions: [SessionSummary]? = nil
}

struct DayDetail: Codable, Hashable {
    var score: DailyScore
    var sleep: SleepDetail?
    var strain: DayStrain?
    var workouts: [Workout]
    var muscles: [MuscleFreshness]? = nil

    init(score: DailyScore, sleep: SleepDetail?, strain: DayStrain? = nil, workouts: [Workout], muscles: [MuscleFreshness]? = nil) {
        self.score = score
        self.sleep = sleep
        self.strain = strain
        self.workouts = workouts
        self.muscles = muscles
    }

    enum CodingKeys: String, CodingKey { case score, sleep, strain, workouts, muscles }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        score = try c.decode(DailyScore.self, forKey: .score)
        sleep = try c.decodeIfPresent(SleepDetail.self, forKey: .sleep)
        strain = try c.decodeIfPresent(DayStrain.self, forKey: .strain)
        workouts = try c.decodeIfPresent([Workout].self, forKey: .workouts) ?? []
        muscles = c.decodeLossyArray(MuscleFreshness.self, .muscles)?.filter { $0.known != nil }
    }
}

// MARK: - Recovery without a watch

enum RecoverySource: String, Codable, Hashable, Sendable { case wearable, checkin, none }
enum RecoveryConfidence: String, Codable, Hashable, Sendable { case high, medium, low }

enum SuggestionBasis: String, Codable, Hashable, Sendable {
    case checkins7d = "checkins_7d"
    case expectedBedtime = "expected_bedtime"
}

struct RecoveryCheckinPut: Codable, Hashable, Sendable {
    let bedtime: Date
    let wakeTime: Date
    let tzOffsetSec: Int
    let perceivedSleepQuality: Int
    let perceivedFreshness: Int
    let soreness: Bool
}

struct RecoveryComponents: Codable, Hashable, Sendable {
    let wellness: Int
    let wellnessAbsolute: Int
    let wellnessPersonal: Int?
    let duration: Int
    let regularity: Int?
    let n2r: Int?
}

struct RecoveryCheckin: Codable, Hashable, Sendable {
    let date: String
    let bedtime: Date
    let wakeTime: Date
    let tzOffsetSec: Int
    let perceivedSleepQuality: Int
    let perceivedFreshness: Int
    let soreness: Bool
    let sleepDurationMin: Int
    let recoveryScore: Int
    let components: RecoveryComponents
    let acuteDrop: Bool
    let confounders: [String]
    let confidence: RecoveryConfidence
    let superseded: Bool
    let n2rBedtimeApplied: Bool
    let modelVersion: String
    let createdAt: Date
    let updatedAt: Date
}

struct RecoveryStatus: Codable, Hashable, Sendable {
    let date: String
    let source: RecoverySource
    let confidence: RecoveryConfidence?
    let recoveryScore: Int?
    let needsCheckin: Bool
    let checkin: RecoveryCheckin?
    let suggestedBedtime: String?
    let suggestedWakeTime: String?
    let suggestionBasis: SuggestionBasis?
}

struct WorkoutRPEPut: Codable, Hashable, Sendable {
    let sessionRpe: Double
}

// MARK: - Workouts

struct HRPoint: Codable, Hashable {
    let t: Date
    let bpm: Double
}

/// `GET /v1/workouts/{id}`: a Workout plus its HR series, zone minutes and TRIMP.
struct WorkoutDetail: Codable, Hashable {
    var workout: Workout
    var hr: [HRPoint]
    var zoneMin: [Double]
    var trimp: Double?

    init(workout: Workout, hr: [HRPoint] = [], zoneMin: [Double] = [], trimp: Double? = nil) {
        self.workout = workout
        self.hr = hr
        self.zoneMin = zoneMin
        self.trimp = trimp
    }

    private enum Extra: String, CodingKey { case hr, zoneMin, trimp }

    init(from decoder: Decoder) throws {
        workout = try Workout(from: decoder)
        let c = try decoder.container(keyedBy: Extra.self)
        hr = (try? c.decodeIfPresent([HRPoint].self, forKey: .hr)) ?? []
        zoneMin = (try? c.decodeIfPresent([Double].self, forKey: .zoneMin)) ?? []
        trimp = try c.decodeIfPresent(Double.self, forKey: .trimp)
    }

    func encode(to encoder: Encoder) throws {
        try workout.encode(to: encoder)
        var c = encoder.container(keyedBy: Extra.self)
        try c.encode(hr, forKey: .hr)
        try c.encode(zoneMin, forKey: .zoneMin)
        try c.encodeIfPresent(trimp, forKey: .trimp)
    }
}

// MARK: - Trends

/// `GET /v1/trends?metric=…`. `sleep` is sleep performance (%); minutes asleep is `sleep_min`.
enum TrendMetric: String, Codable, CaseIterable, Identifiable {
    case readiness, recovery, strain, sleep
    case sleepMin = "sleep_min"
    case hrv, rhr, steps
    case activeKcal = "active_kcal"
    case strengthMin = "strength_min"
    case volumeKg = "volume_kg"
    case sleepQuality = "sleep_quality"
    case sleepConsistency = "sleep_consistency"
    case napMin = "nap_min"
    var id: String { rawValue }
}

enum TrendRange: String, Codable, CaseIterable, Identifiable {
    case week = "7d", month = "30d", quarter = "90d"
    var id: String { rawValue }
    var days: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        }
    }
}

struct TrendPoint: Codable, Hashable, Identifiable {
    let day: String
    var value: Double?
    var id: String { day }
    var date: Date { DayFormat.date(from: day) ?? .now }
}

struct TrendSeries: Codable, Hashable {
    let metric: String
    let range: String
    var from: String? = nil
    var to: String? = nil
    var points: [TrendPoint]
    var avg: Double?
    var min: Double?
    var max: Double?
    var baseline: Double?
    /// D332, served behind `today.recommendation`: the status periods that overlap `[from, to]`, unclipped, newest `from`
    /// first, so the chart can mark sick, injured, travelling and break days. `[]` without one, with the flag off or
    /// without a consent that names the status; `nil` on a server that doesn't send it. Health data, **encoded** (design
    /// note K2): Insights paints from the cache (`CachedTrend`), so marks that weren't kept would never reach a card.
    /// `Repository.forgetStatusMarks()` strips them from every cached series when the confirmed grant changes (§3.4).
    var statusPeriods: [StatusPeriod]? = nil

    init(metric: String, range: String, points: [TrendPoint], avg: Double?, min: Double?, max: Double?, baseline: Double?,
         statusPeriods: [StatusPeriod]? = nil) {
        self.statusPeriods = statusPeriods
        self.metric = metric
        self.range = range
        self.points = points
        self.avg = avg
        self.min = min
        self.max = max
        self.baseline = baseline
    }

    enum CodingKeys: String, CodingKey { case metric, range, from, to, points, avg, min, max, baseline }

    private enum StatusKeys: String, CodingKey { case statusPeriods }

    /// The served fields, and `status_periods` when there are any to keep (`nil` writes no key, so it reads back `nil`).
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(metric, forKey: .metric)
        try c.encode(range, forKey: .range)
        try c.encodeIfPresent(from, forKey: .from)
        try c.encodeIfPresent(to, forKey: .to)
        try c.encode(points, forKey: .points)
        try c.encodeIfPresent(avg, forKey: .avg)
        try c.encodeIfPresent(min, forKey: .min)
        try c.encodeIfPresent(max, forKey: .max)
        try c.encodeIfPresent(baseline, forKey: .baseline)
        var status = encoder.container(keyedBy: StatusKeys.self)
        try status.encodeIfPresent(statusPeriods, forKey: .statusPeriods)
    }

    init(from decoder: Decoder) throws {
        // A missing or malformed list is `nil`; in a valid list only the periods that fail are skipped.
        statusPeriods = (try? decoder.container(keyedBy: StatusKeys.self))?.decodeLossyArray(StatusPeriod.self, .statusPeriods)
        let c = try decoder.container(keyedBy: CodingKeys.self)
        metric = try c.decodeIfPresent(String.self, forKey: .metric) ?? ""
        range = try c.decodeIfPresent(String.self, forKey: .range) ?? ""
        from = try c.decodeIfPresent(String.self, forKey: .from)
        to = try c.decodeIfPresent(String.self, forKey: .to)
        points = try c.decodeIfPresent([TrendPoint].self, forKey: .points) ?? []
        avg = try c.decodeIfPresent(Double.self, forKey: .avg)
        min = try c.decodeIfPresent(Double.self, forKey: .min)
        max = try c.decodeIfPresent(Double.self, forKey: .max)
        baseline = try c.decodeIfPresent(Double.self, forKey: .baseline)
    }
}

// MARK: - Insights

enum InsightSeverity: String, Codable, CaseIterable {
    case info, notice, warn

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = InsightSeverity(rawValue: raw.lowercased()) ?? .info
    }
}

struct Insight: Codable, Hashable, Identifiable {
    let id: String
    let severity: InsightSeverity
    let title: String
    let body: String
    var metric: String?
    var day: String?

    init(id: String, severity: InsightSeverity, title: String, body: String, metric: String? = nil, day: String? = nil) {
        self.id = id
        self.severity = severity
        self.title = title
        self.body = body
        self.metric = metric
        self.day = day
    }

    enum CodingKeys: String, CodingKey { case id, severity, title, body, metric, day }

    /// The rule behind the card. Ids are open: new rules decode as `.other`.
    var kind: InsightKind { InsightKind(rawValue: id) }
    /// The trend metric the card deep-links to, when the app knows it.
    var trendMetric: TrendMetric? { metric.flatMap(TrendMetric.init(rawValue:)) }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let s = try? c.decode(String.self, forKey: .id) {
            id = s
        } else {
            id = String(try c.decode(Int.self, forKey: .id))
        }
        severity = try c.decodeIfPresent(InsightSeverity.self, forKey: .severity) ?? .info
        title = try c.decode(String.self, forKey: .title)
        body = try c.decodeIfPresent(String.self, forKey: .body) ?? ""
        metric = try c.decodeIfPresent(String.self, forKey: .metric)
        day = try c.decodeIfPresent(String.self, forKey: .day)
    }
}

/// `Insight.id`, one per platform rule (API.md → Insights). Open: an id the app
/// doesn't know yet is `.other` and shows generically.
enum InsightKind: Hashable {
    case hrvLow3d, rhrElevated, strainNoRecovery, sleepDebt, bedtimeIrregular, readinessUp, hrvBest30d
    case pr, behaviorImpact, sleepConsistencyLow, napCredit, baselineLearned
    case other(String)

    private static let known: [String: InsightKind] = [
        "hrv-low-3d": .hrvLow3d, "rhr-elevated": .rhrElevated, "strain-no-recovery": .strainNoRecovery,
        "sleep-debt": .sleepDebt, "bedtime-irregular": .bedtimeIrregular, "readiness-up": .readinessUp,
        "hrv-best-30d": .hrvBest30d, "pr": .pr, "behavior-impact": .behaviorImpact,
        "sleep-consistency-low": .sleepConsistencyLow, "nap-credit": .napCredit, "baseline-learned": .baselineLearned,
    ]

    init(rawValue: String) {
        self = Self.known[rawValue] ?? .other(rawValue)
    }

    /// SF Symbol for the card; unknown kinds get `info.circle`.
    var systemImage: String {
        switch self {
        case .hrvLow3d: return "waveform.path.ecg"
        case .rhrElevated: return "heart"
        case .strainNoRecovery: return "bolt.heart"
        case .sleepDebt: return "moon.zzz"
        case .bedtimeIrregular: return "bed.double"
        case .readinessUp: return "chart.line.uptrend.xyaxis"
        case .hrvBest30d: return "star"
        case .pr: return "trophy"
        case .behaviorImpact: return "list.bullet.clipboard"
        case .sleepConsistencyLow: return "clock.badge.exclamationmark"
        case .napCredit: return "powersleep"
        case .baselineLearned: return "brain"
        case .other: return "info.circle"
        }
    }
}

// MARK: - User

enum SleepBaseSource: String, Codable, Hashable { case `default`, learned, manual }

enum Sex: String, Codable, CaseIterable, Hashable, Sendable {
    case female, male, unspecified
}

enum UserGoal: RawRepresentable, Codable, Hashable, Sendable {
    case health, endurance, strength, bodyComposition, performance, other(String)

    init(rawValue: String) {
        switch rawValue {
        case "health": self = .health
        case "endurance": self = .endurance
        case "strength": self = .strength
        case "body_composition": self = .bodyComposition
        case "performance": self = .performance
        default: self = .other(rawValue)
        }
    }

    var rawValue: String {
        switch self {
        case .health: return "health"
        case .endurance: return "endurance"
        case .strength: return "strength"
        case .bodyComposition: return "body_composition"
        case .performance: return "performance"
        case .other(let raw): return raw
        }
    }
}

enum WeightSource: String, Codable, Hashable, Sendable {
    case manual, healthkit
}

struct RecognitionMemorySetting: Codable, Hashable, Sendable {
    let enabled: Bool
    let applies: Bool
}

struct RecognitionMemoryPatch: Codable, Sendable {
    let enabled: Bool
}

struct User: Codable, Hashable {
    let id: UUID
    /// `""` until the sign-in provided a name (`user_metadata.full_name`).
    let name: String
    /// From the token; for Sign in with Apple possibly a private relay address.
    var email: String? = nil
    /// Sign-in provider, e.g. `apple` or `email`.
    var provider: String? = nil
    let tz: String
    let maxHr: Int
    let sleepBaseMin: Int
    var sleepBaseSource: SleepBaseSource = .default
    var sleepBaseLearnedMin: Int? = nil
    var sleepBaseLearnedAt: Date? = nil
    var notifications: NotificationPrefs = .allOn
    /// Redeemed an invite code (or existed before the gate). Whether the gate is on at
    /// all is `GET /v1/me/sync` → `gate`, so `false` alone doesn't mean "ask for a code".
    var betaAccess: Bool = true
    /// The latest consent that wasn't withdrawn; syncing needs its `policyVersion` to be
    /// `RemoteConfig.privacyPolicyVersion`.
    var consent: Consent? = nil
    var birthYear: Int? = nil
    var maxHrSource: MaxHRSource = .default
    /// Apps and devices that sent data in the last 30 days, newest first.
    var sources: [UserSource] = []
    /// This account has no data and this phone synced another account recently.
    var accountHint: AccountHint? = nil
    var goal: UserGoal? = nil
    var goalDetail: String? = nil
    var focusMetrics: [String]? = nil
    var sex: Sex? = nil
    var weightKg: Double? = nil
    var weightSource: WeightSource? = nil
    var weightMeasuredAt: Date? = nil
    var plus: Plus? = nil
    /// Per-purpose AI consent. A missing map means the server does not serve this state yet.
    var aiConsents: [String: AIConsentPurposeState]? = nil
    var mealPhotoConsent: AIConsentPurposeState? { aiConsents?["meal_photo"] }
    var recognitionMemory: RecognitionMemorySetting? = nil
    // The presence of "goal", including an explicit null, is the server capability.
    var servesBodyFields = false
    var servesGoalDetail = false

    enum CodingKeys: String, CodingKey {
        case id, name, email, provider, tz, maxHr, sleepBaseMin, sleepBaseSource, sleepBaseLearnedMin
        case sleepBaseLearnedAt, notifications, betaAccess, consent, birthYear, maxHrSource, sources, accountHint
        case goal, goalDetail, focusMetrics, sex, weightKg, weightSource, weightMeasuredAt, plus, aiConsents, recognitionMemory
    }

    private struct DecodedAIConsent: Decodable {
        let state: AIConsentPurposeState?

        init(from decoder: Decoder) {
            state = try? AIConsentPurposeState(from: decoder)
        }
    }

    init(id: UUID, name: String, email: String? = nil, provider: String? = nil, tz: String, maxHr: Int,
         sleepBaseMin: Int, sleepBaseSource: SleepBaseSource = .default, sleepBaseLearnedMin: Int? = nil,
         sleepBaseLearnedAt: Date? = nil, notifications: NotificationPrefs = .allOn, betaAccess: Bool = true,
         consent: Consent? = nil, birthYear: Int? = nil, maxHrSource: MaxHRSource = .default,
         sources: [UserSource] = [], accountHint: AccountHint? = nil,
         goal: UserGoal? = nil, sex: Sex? = nil, weightKg: Double? = nil, weightSource: WeightSource? = nil,
         weightMeasuredAt: Date? = nil, servesBodyFields: Bool = false, plus: Plus? = nil,
         aiConsents: [String: AIConsentPurposeState]? = nil, recognitionMemory: RecognitionMemorySetting? = nil,
         goalDetail: String? = nil, focusMetrics: [String]? = nil, servesGoalDetail: Bool = false) {
        self.plus = plus
        self.aiConsents = aiConsents
        self.recognitionMemory = recognitionMemory
        self.goal = goal
        self.goalDetail = goalDetail
        self.focusMetrics = focusMetrics
        self.servesGoalDetail = servesGoalDetail
        self.sex = sex
        self.weightKg = weightKg
        self.weightSource = weightSource
        self.weightMeasuredAt = weightMeasuredAt
        self.servesBodyFields = servesBodyFields
        self.betaAccess = betaAccess
        self.consent = consent
        self.birthYear = birthYear
        self.maxHrSource = maxHrSource
        self.sources = sources
        self.accountHint = accountHint
        self.id = id
        self.name = name
        self.email = email
        self.provider = provider
        self.tz = tz
        self.maxHr = maxHr
        self.sleepBaseMin = sleepBaseMin
        self.sleepBaseSource = sleepBaseSource
        self.sleepBaseLearnedMin = sleepBaseLearnedMin
        self.sleepBaseLearnedAt = sleepBaseLearnedAt
        self.notifications = notifications
    }

    // Cached copies from before these fields existed decode with their defaults.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        email = try c.decodeIfPresent(String.self, forKey: .email)
        provider = try c.decodeIfPresent(String.self, forKey: .provider)
        tz = try c.decode(String.self, forKey: .tz)
        maxHr = try c.decode(Int.self, forKey: .maxHr)
        sleepBaseMin = try c.decode(Int.self, forKey: .sleepBaseMin)
        sleepBaseSource = try c.decodeIfPresent(SleepBaseSource.self, forKey: .sleepBaseSource) ?? .default
        sleepBaseLearnedMin = try c.decodeIfPresent(Int.self, forKey: .sleepBaseLearnedMin)
        sleepBaseLearnedAt = try c.decodeIfPresent(Date.self, forKey: .sleepBaseLearnedAt)
        notifications = try c.decodeIfPresent(NotificationPrefs.self, forKey: .notifications) ?? .allOn
        betaAccess = try c.decodeIfPresent(Bool.self, forKey: .betaAccess) ?? true
        consent = try c.decodeIfPresent(Consent.self, forKey: .consent)
        birthYear = try c.decodeIfPresent(Int.self, forKey: .birthYear)
        maxHrSource = (try? c.decodeIfPresent(MaxHRSource.self, forKey: .maxHrSource)) ?? .default
        sources = try c.decodeIfPresent([UserSource].self, forKey: .sources) ?? []
        accountHint = try? c.decodeIfPresent(AccountHint.self, forKey: .accountHint)
        goal = try c.decodeIfPresent(UserGoal.self, forKey: .goal)
        goalDetail = try c.decodeIfPresent(String.self, forKey: .goalDetail)
        focusMetrics = try c.decodeIfPresent([String].self, forKey: .focusMetrics)
        servesGoalDetail = c.contains(.goalDetail)
        sex = try c.decodeIfPresent(Sex.self, forKey: .sex)
        weightKg = try c.decodeIfPresent(Double.self, forKey: .weightKg)
        weightSource = try c.decodeIfPresent(WeightSource.self, forKey: .weightSource)
        weightMeasuredAt = try c.decodeIfPresent(Date.self, forKey: .weightMeasuredAt)
        plus = try? c.decodeIfPresent(Plus.self, forKey: .plus)
        // Dictionary keys are wire purpose names, so keep their spelling through the decoder's key conversion.
        let purposes = try? c.decodeIfPresent([String: DecodedAIConsent?].self, forKey: .aiConsents)
        aiConsents = purposes?.compactMapValues { $0?.state }
        recognitionMemory = try c.decodeIfPresent(RecognitionMemorySetting.self, forKey: .recognitionMemory)
        servesBodyFields = c.contains(.goal)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encodeIfPresent(email, forKey: .email)
        try c.encodeIfPresent(provider, forKey: .provider)
        try c.encode(tz, forKey: .tz)
        try c.encode(maxHr, forKey: .maxHr)
        try c.encode(sleepBaseMin, forKey: .sleepBaseMin)
        try c.encode(sleepBaseSource, forKey: .sleepBaseSource)
        try c.encodeIfPresent(sleepBaseLearnedMin, forKey: .sleepBaseLearnedMin)
        try c.encodeIfPresent(sleepBaseLearnedAt, forKey: .sleepBaseLearnedAt)
        try c.encode(notifications, forKey: .notifications)
        try c.encode(betaAccess, forKey: .betaAccess)
        try c.encodeIfPresent(consent, forKey: .consent)
        try c.encodeIfPresent(birthYear, forKey: .birthYear)
        try c.encode(maxHrSource, forKey: .maxHrSource)
        try c.encode(sources, forKey: .sources)
        try c.encodeIfPresent(accountHint, forKey: .accountHint)
        if servesBodyFields { try c.encode(goal, forKey: .goal) }
        if servesGoalDetail { try c.encode(goalDetail, forKey: .goalDetail) }
        try c.encodeIfPresent(focusMetrics, forKey: .focusMetrics)
        try c.encodeIfPresent(sex, forKey: .sex)
        try c.encodeIfPresent(weightKg, forKey: .weightKg)
        try c.encodeIfPresent(weightSource, forKey: .weightSource)
        try c.encodeIfPresent(weightMeasuredAt, forKey: .weightMeasuredAt)
        try c.encodeIfPresent(plus, forKey: .plus)
        // A revision is valid only for the flow that read it from the server.
        let cachedConsents = aiConsents?.mapValues { consent in
            AIConsentPurposeState(choice: consent.choice, policyVersion: consent.policyVersion,
                                  decidedAt: consent.decidedAt, revision: "")
        }
        try c.encodeIfPresent(cachedConsents, forKey: .aiConsents)
        try c.encodeIfPresent(recognitionMemory, forKey: .recognitionMemory)
    }

    /// Consent to the policy in force, or no policy version known yet (no config).
    func hasConsented(to policyVersion: String?) -> Bool {
        guard let policyVersion else { return consent != nil }
        return consent?.policyVersion == policyVersion
    }
}

enum MaxHRSource: String, Codable, Hashable, Sendable {
    /// 190, nothing known.
    case `default`
    /// 208 − 0.7 · age (Tanaka), from `birth_year`.
    case estimated
    case manual
}

/// What a source provides (`UserSource.kinds`); `hr` covers heart rate, resting HR and VO₂max.
enum SourceKind: String, Codable, CaseIterable, Hashable, Sendable {
    case energy, hr, hrv, resp, sleep, spo2, steps, workout
}

struct Consent: Codable, Hashable, Sendable {
    let policyVersion: String
    let grantedAt: Date
    /// The grant's identity: `granted_at` exactly as RYFT sent it (microseconds included; `Date` parsing and the store's
    /// whole-second dates would lose them). The contract has no grant ID (`docs/API_REQUESTS.md`, CB7): a same-version
    /// grant after a withdrawal is a new row with a later `granted_at`. Kept through the store (`encode(to:)`).
    let grant: String

    /// Built here (the demo platform, previews, tests): the time as RFC 3339, fractions only when it has some, as the
    /// platform writes a whole second.
    init(policyVersion: String, grantedAt: Date) {
        self.policyVersion = policyVersion
        self.grantedAt = grantedAt
        let seconds = grantedAt.timeIntervalSinceReferenceDate
        grant = Date.ISO8601FormatStyle(includingFractionalSeconds: seconds != seconds.rounded(.down)).format(grantedAt)
    }

    private enum CodingKeys: String, CodingKey { case policyVersion, grantedAt }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        policyVersion = try c.decode(String.self, forKey: .policyVersion)
        grantedAt = try c.decode(Date.self, forKey: .grantedAt)
        grant = try c.decode(String.self, forKey: .grantedAt)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(policyVersion, forKey: .policyVersion)
        try c.encode(grant, forKey: .grantedAt)
    }

    /// The same server grant: the same policy version and the same `granted_at` as served.
    static func == (a: Consent, b: Consent) -> Bool { a.policyVersion == b.policyVersion && a.grant == b.grant }
    func hash(into hasher: inout Hasher) {
        hasher.combine(policyVersion)
        hasher.combine(grant)
    }
}

struct UserSource: Codable, Hashable, Sendable {
    enum Origin: String, Codable, Sendable { case healthkit, direct }

    let origin: Origin?
    let name: String
    let bundleId: String?
    let kinds: [SourceKind]
    let lastSeen: Date
    /// Counts keyed by sample type as spelled on the wire. Absent on older servers.
    let samples7D: [String: Int]?

    private enum CodingKeys: String, CodingKey {
        case origin, name, bundleId, kinds, lastSeen
        // The shared encoder would otherwise write "samples7_d".
        case samples7D = "samples_7d"
    }

    private enum SampleCountReadKeys: String, CodingKey { case samples7D }

    init(name: String, bundleId: String?, kinds: [SourceKind], lastSeen: Date, origin: Origin? = .healthkit,
         samples7D: [String: Int]? = nil) {
        self.origin = origin
        self.name = name
        self.bundleId = bundleId
        self.kinds = kinds
        self.lastSeen = lastSeen
        self.samples7D = samples7D
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        bundleId = try c.decodeIfPresent(String.self, forKey: .bundleId)
        if let rawOrigin = try c.decodeIfPresent(String.self, forKey: .origin) {
            origin = Origin(rawValue: rawOrigin)
        } else {
            origin = .healthkit
        }
        kinds = try c.decodeLenientList(SourceKind.self, .kinds)
        lastSeen = try c.decode(Date.self, forKey: .lastSeen)
        samples7D = try? decoder.container(keyedBy: SampleCountReadKeys.self).decodeIfPresent([String: Int].self, forKey: .samples7D)
    }
}

/// `GET /v1/me` → `account_hint`: probably the same person, signed in another way.
struct AccountHint: Codable, Hashable, Sendable {
    /// `other_account_on_device` (the only value so far).
    let kind: String
    /// `apple`, `email`.
    let otherProvider: String?
    let otherLastSync: Date
}

struct UserPatch: Codable {   // PATCH /v1/me, every field optional
    var tz: String? = nil
    var maxHr: Int? = nil
    /// `false` goes back to the estimate (or 190 without a birth year).
    var maxHrManual: Bool? = nil
    var birthYear: Int? = nil
    var sleepBaseMin: Int? = nil
    var sleepBaseManual: Bool? = nil
    // nil leaves the key out; .some(nil) clears the value.
    var goal: UserGoal?? = nil
    var goalDetail: String?? = nil
    var sex: Sex?? = nil
    var weightKg: Double?? = nil
    var recognitionMemory: RecognitionMemoryPatch? = nil

    var carriesBodyDetails: Bool { sex != nil || weightKg != nil }
    var setsBodyDetails: Bool { (sex ?? nil) != nil || (weightKg ?? nil) != nil }
    var isEmpty: Bool {
        tz == nil && maxHr == nil && maxHrManual == nil && birthYear == nil
            && sleepBaseMin == nil && sleepBaseManual == nil && goal == nil && goalDetail == nil
            && !carriesBodyDetails && recognitionMemory == nil
    }

    init(tz: String? = nil, maxHr: Int? = nil, maxHrManual: Bool? = nil, birthYear: Int? = nil,
         sleepBaseMin: Int? = nil, sleepBaseManual: Bool? = nil, goal: UserGoal?? = nil, goalDetail: String?? = nil,
         sex: Sex?? = nil, weightKg: Double?? = nil, recognitionMemory: RecognitionMemoryPatch? = nil) {
        self.tz = tz
        self.maxHr = maxHr
        self.maxHrManual = maxHrManual
        self.birthYear = birthYear
        self.sleepBaseMin = sleepBaseMin
        self.sleepBaseManual = sleepBaseManual
        self.goal = goal
        self.goalDetail = goalDetail
        self.sex = sex
        self.weightKg = weightKg
        self.recognitionMemory = recognitionMemory
    }

    enum CodingKeys: String, CodingKey {
        case tz, maxHr, maxHrManual, birthYear, sleepBaseMin, sleepBaseManual, goal, goalDetail, sex, weightKg, recognitionMemory
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tz = try c.decodeIfPresent(String.self, forKey: .tz)
        maxHr = try c.decodeIfPresent(Int.self, forKey: .maxHr)
        maxHrManual = try c.decodeIfPresent(Bool.self, forKey: .maxHrManual)
        birthYear = try c.decodeIfPresent(Int.self, forKey: .birthYear)
        sleepBaseMin = try c.decodeIfPresent(Int.self, forKey: .sleepBaseMin)
        sleepBaseManual = try c.decodeIfPresent(Bool.self, forKey: .sleepBaseManual)
        if c.contains(.goal) { goal = .some(try c.decodeIfPresent(UserGoal.self, forKey: .goal)) }
        if c.contains(.goalDetail) { goalDetail = .some(try c.decodeIfPresent(String.self, forKey: .goalDetail)) }
        if c.contains(.sex) { sex = .some(try c.decodeIfPresent(Sex.self, forKey: .sex)) }
        if c.contains(.weightKg) { weightKg = .some(try c.decodeIfPresent(Double.self, forKey: .weightKg)) }
        recognitionMemory = try c.decodeIfPresent(RecognitionMemoryPatch.self, forKey: .recognitionMemory)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(tz, forKey: .tz)
        try c.encodeIfPresent(maxHr, forKey: .maxHr)
        try c.encodeIfPresent(maxHrManual, forKey: .maxHrManual)
        try c.encodeIfPresent(birthYear, forKey: .birthYear)
        try c.encodeIfPresent(sleepBaseMin, forKey: .sleepBaseMin)
        try c.encodeIfPresent(sleepBaseManual, forKey: .sleepBaseManual)
        switch goal {
        case nil, .some(.some(.other)): break
        case .some(let value): try c.encode(value, forKey: .goal)
        }
        if let goalDetail { try c.encode(goalDetail, forKey: .goalDetail) }
        try c.encodeIfPresent(sex, forKey: .sex)
        try c.encodeIfPresent(weightKg, forKey: .weightKg)
        try c.encodeIfPresent(recognitionMemory, forKey: .recognitionMemory)
    }
}

struct ConsentPost: Encodable {   // POST /v1/me/consent
    let policyVersion: String
    var appVersion: String? = nil
}

struct InvitePost: Encodable {   // POST /v1/me/invite
    let code: String
}

// MARK: accounts and sync state (API.md → GET /v1/me/sync)

struct TodayState: Codable, Hashable, Sendable {
    let day: String
    let state: ScoringState
    let scoredAt: Date?
    let modelVersion: String
}

enum SyncFreshness: String, Codable, Hashable, Sendable {
    case current
    case scoresPending = "scores_pending"
}

enum SyncSourceStatus: String, Codable, Hashable, Sendable {
    case ok, pending, error
}

struct SyncSource: Codable, Hashable, Sendable {
    let source: String
    let lastSyncAt: Date?
    let status: SyncSourceStatus
    let reason: String?
}

struct ImportCoverage: Codable, Hashable, Sendable {
    let from: String?
    let to: String?
    let sleepNights: Int
    let workouts: Int
    let heartRateDays: Int
    let complete: Bool

    init(from: String?, to: String?, sleepNights: Int, workouts: Int, heartRateDays: Int, complete: Bool) {
        self.from = from
        self.to = to
        self.sleepNights = sleepNights
        self.workouts = workouts
        self.heartRateDays = heartRateDays
        self.complete = complete
    }
}

/// `GET /v1/me/sync`: what the server has, and what scoring is doing with it.
struct SyncStatus: Codable, Hashable, Sendable {
    /// The gate between this account and its scores, also while it only warns. `nil`: none.
    let gate: APIErrorCode?
    let lastSyncAt: Date?
    let lastSyncDevice: String?
    /// The newest record per kind (`SourceKind` raw values); missing keys never arrived.
    let latest: [String: Date]
    let today: TodayState
    /// Days a sync queued that scoring hasn't finished, oldest first.
    let pendingDays: [String]
    let expectedWithinSec: Int
    let resyncRequestedAt: Date?
    let sources: [SyncSource]?
    let freshness: SyncFreshness?
    let scoresPendingSince: Date?
    let importCoverage: ImportCoverage?

    init(gate: APIErrorCode?, lastSyncAt: Date?, lastSyncDevice: String?, latest: [String: Date], today: TodayState,
         pendingDays: [String], expectedWithinSec: Int, resyncRequestedAt: Date?,
         sources: [SyncSource]? = nil, freshness: SyncFreshness? = nil, scoresPendingSince: Date? = nil,
         importCoverage: ImportCoverage? = nil) {
        self.gate = gate
        self.lastSyncAt = lastSyncAt
        self.lastSyncDevice = lastSyncDevice
        self.latest = latest
        self.today = today
        self.pendingDays = pendingDays
        self.expectedWithinSec = expectedWithinSec
        self.resyncRequestedAt = resyncRequestedAt
        self.sources = sources
        self.freshness = freshness
        self.scoresPendingSince = scoresPendingSince
        self.importCoverage = importCoverage
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // Closed enum, but a code this build doesn't know is no gate it could show.
        gate = try? c.decodeIfPresent(APIErrorCode.self, forKey: .gate)
        lastSyncAt = try c.decodeIfPresent(Date.self, forKey: .lastSyncAt)
        lastSyncDevice = try c.decodeIfPresent(String.self, forKey: .lastSyncDevice)
        latest = try c.decodeIfPresent([String: Date].self, forKey: .latest) ?? [:]
        today = try c.decode(TodayState.self, forKey: .today)
        pendingDays = try c.decodeIfPresent([String].self, forKey: .pendingDays) ?? []
        expectedWithinSec = try c.decode(Int.self, forKey: .expectedWithinSec)
        resyncRequestedAt = try c.decodeIfPresent(Date.self, forKey: .resyncRequestedAt)
        sources = try c.decodeIfPresent([SyncSource].self, forKey: .sources)
        freshness = try c.decodeIfPresent(SyncFreshness.self, forKey: .freshness)
        scoresPendingSince = try c.decodeIfPresent(Date.self, forKey: .scoresPendingSince)
        importCoverage = try? c.decodeIfPresent(ImportCoverage.self, forKey: .importCoverage)
    }

    func effectiveFreshness(now: Date, calendar: Calendar = .current) -> SyncFreshness {
        if let freshness { return freshness }
        guard !pendingDays.isEmpty else { return .current }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        let end = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -29, to: end) ?? end
        let range = formatter.string(from: start)...formatter.string(from: end)
        return pendingDays.contains(where: range.contains) ? .scoresPending : .current
    }
}

// MARK: scoring model and feedback (API.md → GET /v1/model, POST /v1/feedback)

struct ModelChange: Codable, Hashable {
    let version: String
    let date: String
    let summary: String
    let summaryEn: String
    let summaryDe: String
    let affects: [String]
}

struct ModelInfo: Codable, Hashable {   // GET /v1/model
    let current: String
    let changelog: [ModelChange]
}

enum FeedbackCategory: String, Codable, CaseIterable { case bug, idea, data, other }

struct FeedbackPost: Encodable {   // POST /v1/feedback
    let message: String
    var category: FeedbackCategory? = nil
    var appVersion: String? = nil
    var build: String? = nil
    var deviceModel: String? = nil
    var osVersion: String? = nil
    var requestIds: [String] = []
    /// The server takes any JSON object up to 32 KiB.
    var diagnostics: [String: String]? = nil
}

// MARK: journal and behavior impact (API.md → Journal)

enum BehaviorKind: String, Codable, CaseIterable, Identifiable {
    case yesNo = "yes_no", count, time
    var id: String { rawValue }
}

enum BehaviorCategory: String, Codable, CaseIterable, Identifiable {
    case substances, sleep, recovery, supplements, health, lifestyle, custom
    var id: String { rawValue }
}

enum ImpactStatus: String, Codable { case locked, unlocked }

/// `GET /v1/behaviors`: the catalog with the user's choice.
struct Behavior: Codable, Hashable, Identifiable {
    let id: UUID
    let slug: String
    /// In the request's language.
    let name: String
    let nameEn: String
    let nameDe: String
    let category: BehaviorCategory
    let kind: BehaviorKind
    let defaultOn: Bool
    var enabled: Bool
    let isCustom: Bool
    let sort: Int
}

/// `PATCH /v1/behaviors`: behavior id (lowercase) → on.
struct BehaviorsPatch: Encodable {
    let enabled: [String: Bool]

    init(_ enabled: [UUID: Bool]) {
        self.enabled = Dictionary(uniqueKeysWithValues: enabled.map { ($0.key.uuidString.lowercased(), $0.value) })
    }
}

/// `POST /v1/behaviors`: a custom behavior with an app-generated id.
struct BehaviorInput: Encodable, Hashable {
    let id: UUID
    let name: String
    var nameDe: String? = nil
    let kind: BehaviorKind
    var category: BehaviorCategory? = nil
}

struct JournalEntry: Codable, Hashable {
    let behaviorId: UUID
    /// Did it happen (always present).
    let valueBool: Bool
    /// `count` behaviors: how many, ≥ 1 when `valueBool`.
    var valueNum: Int? = nil
    /// `time` behaviors: local "HH:MM" when `valueBool`.
    var valueTime: String? = nil

    /// `nil` values are sent as `null`, as the API's example shows.
    enum CodingKeys: String, CodingKey { case behaviorId, valueBool, valueNum, valueTime }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(behaviorId, forKey: .behaviorId)
        try c.encode(valueBool, forKey: .valueBool)
        try c.encode(valueNum, forKey: .valueNum)
        try c.encode(valueTime, forKey: .valueTime)
    }
}

/// `GET` / `PUT /v1/journal/{day}`: the day the behaviors happened.
struct JournalDay: Codable, Hashable {
    let day: String
    /// Saved at least once; a day never saved is unknown, not "no".
    let answered: Bool
    let answeredAt: Date?
    /// Within the last 14 days and not in the future.
    let editable: Bool
    let entries: [JournalEntry]
}

/// `PUT /v1/journal/{day}`: replaces the day; every behavior shown is sent.
struct JournalPut: Encodable, Hashable {
    let entries: [JournalEntry]
}

/// Yes − no of the mean the morning after, with a 90 % interval.
struct BehaviorEffect: Codable, Hashable {
    let delta: Double
    let ciLo: Double
    let ciHi: Double
    let significant: Bool
    let nYes: Int
    let nNo: Int
}

struct ImpactNeeded: Codable, Hashable {
    let yes: Int
    let no: Int
}

struct BehaviorImpact: Codable, Hashable, Identifiable {
    let behaviorId: UUID
    let slug: String
    let name: String
    let kind: BehaviorKind
    let status: ImpactStatus
    let nYes: Int
    let nNo: Int
    let needed: ImpactNeeded
    /// Recovery points; `nil` while locked.
    let recovery: BehaviorEffect?
    /// HRV in % of the "no" mean; `nil` while locked or with too few HRV nights.
    let hrvPct: BehaviorEffect?
    let sleepPerformance: BehaviorEffect?
    var id: UUID { behaviorId }
}

/// `GET /v1/behaviors/impact`: unlocked first by effect size, then locked by days needed.
struct BehaviorImpacts: Codable, Hashable {
    let windowDays: Int
    let computedAt: Date
    let impacts: [BehaviorImpact]
}

// MARK: remote config and push (API.md → GET /v1/config, push)

struct ServiceMaintenance: Codable, Hashable, Sendable {
    struct Pause: Codable, Hashable, Sendable {
        let scope: String
        let retryAfterSec: Int
        let since: Date
    }

    let state: String
    let paused: [Pause]
    var knownPauses: [Pause]? { state == "known" ? paused : nil }
}

struct BuildPolicy: Codable, Hashable, Sendable {
    let state: String
    let softMinBuild: String?
    let hardMinBuild: String?
}

// GET /v1/config, D478. Unknown purposes are ignored and unfamiliar states cannot enable a write.
struct PurposeStates: Codable, Hashable, Sendable {
    let foodDiary: PurposeState
    let hydration: PurposeState
}

struct PurposeState: Codable, Hashable, Sendable {
    let read: Bool
    let write: PurposeWrite
}

enum PurposeWrite: String, Codable, Hashable, Sendable {
    case open, off, unknown
    case consentRequired = "consent_required"
    case notSupported = "not_supported"

    init(from decoder: Decoder) throws {
        self = try PurposeWrite(rawValue: decoder.singleValueContainer().decode(String.self)) ?? .unknown
    }
}

struct RemoteConfig: Codable, Hashable {   // GET /v1/config
    let flags: [String: Bool]     // open keys
    let evaluatedAt: Date
    let ttlSec: Int
    /// The privacy policy in force; consent is given to this version. Always sent;
    /// `nil` only in a config cached before the Beta.
    var privacyPolicyVersion: String? = nil
    var privacyPolicyUrl: String? = nil
    /// Where opted-in usage analytics go (PostHog EU), or `null` while none may be sent. A config cached before
    /// it existed decodes as nil too. Never logged with its key (`AnalyticsConfig`'s descriptions redact it).
    var analytics: AnalyticsConfig? = nil
    /// API.md → `app_attest` (AA2, D247): "off" | "warn" | "on", absent before D247. A string, so an unknown
    /// value can't fail the whole config; read it through `appAttestMode`.
    var appAttest: String? = nil
    var inviteRequired: Bool? = nil
    var maintenance: ServiceMaintenance? = nil
    var appUpdate: BuildPolicy? = nil
    var plus: PlusConfig? = nil
    var purposes: PurposeStates? = nil

    var appAttestMode: AppAttestMode? { appAttest.flatMap(AppAttestMode.init(rawValue:)) }
}

extension RemoteConfig {
    private enum CodingKeys: String, CodingKey {
        case flags, evaluatedAt, ttlSec, privacyPolicyVersion, privacyPolicyUrl, analytics, appAttest, plus, inviteRequired, maintenance, appUpdate, purposes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        flags = try c.decode([String: Bool].self, forKey: .flags)
        evaluatedAt = try c.decode(Date.self, forKey: .evaluatedAt)
        ttlSec = try c.decode(Int.self, forKey: .ttlSec)
        privacyPolicyVersion = try c.decodeIfPresent(String.self, forKey: .privacyPolicyVersion)
        privacyPolicyUrl = try c.decodeIfPresent(String.self, forKey: .privacyPolicyUrl)
        analytics = try c.decodeIfPresent(AnalyticsConfig.self, forKey: .analytics)
        appAttest = try c.decodeIfPresent(String.self, forKey: .appAttest)
        inviteRequired = try c.decodeIfPresent(Bool.self, forKey: .inviteRequired)
        maintenance = try c.decodeIfPresent(ServiceMaintenance.self, forKey: .maintenance)
        appUpdate = try c.decodeIfPresent(BuildPolicy.self, forKey: .appUpdate)
        plus = try? c.decodeIfPresent(PlusConfig.self, forKey: .plus)
        purposes = try c.decodeIfPresent(PurposeStates.self, forKey: .purposes)
    }
}

enum PlusSource: String, Codable, Hashable, Sendable {
    case appStore = "app_store", grant
}

enum PlusEnvironment: String, Codable, Hashable, Sendable {
    case production, sandbox
}

/// The platform's entitlement, from the user or a confirmed transaction submission.
struct Plus: Codable, Hashable, Sendable {
    let active: Bool
    let source: PlusSource?
    let product: String?
    let expiresAt: Date?
    let willRenew: Bool
    let inGrace: Bool
    let environment: PlusEnvironment?
}

extension Plus {
    /// `source` and `environment` are closed enums: a value this build doesn't know reads as nil, and the rest of the
    /// entitlement (`active` above all) still decodes.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        active = try c.decode(Bool.self, forKey: .active)
        source = try? c.decodeIfPresent(PlusSource.self, forKey: .source)
        product = try c.decodeIfPresent(String.self, forKey: .product)
        expiresAt = try c.decodeIfPresent(Date.self, forKey: .expiresAt)
        willRenew = try c.decode(Bool.self, forKey: .willRenew)
        inGrace = try c.decode(Bool.self, forKey: .inGrace)
        environment = try? c.decodeIfPresent(PlusEnvironment.self, forKey: .environment)
    }
}

struct PlusConfig: Codable, Hashable, Sendable {
    let productIds: [String]
    let subscriptionGroupId: String?
    let features: [String: Bool]
}

struct PlusToken: Codable, Hashable, Sendable {
    let appAccountToken: UUID
}

struct PlusTransactionPost: Encodable, Hashable, Sendable {
    let signedTransaction: String
    var signedRenewalInfo: String? = nil
}

/// The server's App Attest mode (`RemoteConfig.app_attest`). Closed, exact match: "OFF" is unknown, read as absent.
enum AppAttestMode: String, Equatable, Sendable {
    case off, warn, on
}

/// `GET /v1/config` → `analytics`: the PostHog host and the project's public key. `Analytics` checks both before
/// anything is sent (`AnalyticsDestination`); every description of it redacts the key.
struct AnalyticsConfig: Codable, Hashable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    let host: String
    let projectKey: String

    var description: String { "AnalyticsConfig(host: \(host), project_key: <redacted>)" }
    var debugDescription: String { description }
    var customMirror: Mirror {
        Mirror(self, children: ["host": host, "project_key": "<redacted>"], displayStyle: .struct)
    }
}

extension AnalyticsConfig {
    private enum CodingKeys: String, CodingKey { case host, projectKey }

    /// Never throws: a malformed `analytics` (a field missing or mistyped, not an object) decodes with empty fields,
    /// which `AnalyticsDestination` refuses like `null`, so the rest of the config (the kill switch included) still
    /// arrives.
    init(from decoder: Decoder) throws {
        let c = try? decoder.container(keyedBy: CodingKeys.self)
        host = (try? c?.decodeIfPresent(String.self, forKey: .host)) ?? ""
        projectKey = (try? c?.decodeIfPresent(String.self, forKey: .projectKey)) ?? ""
    }
}

/// Every category the app knows, in the order the settings list them. Which of them the account is served is the keys of
/// `User.notifications.categories` (`NotificationPrefs.shownCategories`), never this list: `COACH_GUARDRAIL` is served
/// only while `today.recommendation` is on for the account, and `PATCH /v1/me/notifications` answers `422` for it
/// otherwise (API.md → Push notifications).
enum NotificationCategory: String, Codable, CaseIterable, Identifiable {
    case morningScore = "MORNING_SCORE", sessionScored = "SESSION_SCORED", pr = "PR", syncStale = "SYNC_STALE"
    case coachGuardrail = "COACH_GUARDRAIL"
    var id: String { rawValue }
}

struct QuietHours: Codable, Equatable, Hashable {
    var from: String   // local "HH:MM"
    var to: String
}

struct NotificationPrefs: Codable, Hashable {   // User.notifications, PATCH /v1/me/notifications
    let categories: [String: Bool]    // keyed by NotificationCategory.rawValue
    let quietHours: QuietHours?

    /// The platform's default for a user without `notifications` (an older server, no user yet): the four base categories
    /// on, no quiet hours. Never `COACH_GUARDRAIL`: only a server that serves it lists it.
    static let allOn = NotificationPrefs(
        categories: Dictionary(uniqueKeysWithValues: [NotificationCategory.morningScore, .sessionScored, .pr, .syncStale]
            .map { ($0.rawValue, true) }),
        quietHours: nil)

    /// The categories to show a switch for: the server's keys the app knows, in the app's order. A key the app doesn't
    /// know is skipped; a case the server doesn't list gets no switch.
    var shownCategories: [NotificationCategory] {
        NotificationCategory.allCases.filter { categories[$0.rawValue] != nil }
    }

    func isOn(_ c: NotificationCategory) -> Bool { categories[c.rawValue] ?? true }
}

struct NotificationPatch: Encodable {   // PATCH /v1/me/notifications
    var categories: [String: Bool]? = nil
    /// nil: leave unchanged; .some(nil): clear; .some(q): set.
    var quietHours: QuietHours?? = nil

    enum CodingKeys: String, CodingKey { case categories, quietHours = "quiet_hours" }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(categories, forKey: .categories)
        if let q = quietHours { try c.encode(q, forKey: .quietHours) }   // .some(nil) encodes null
    }
}

enum PushEnvironment: String, Codable { case sandbox, production }

struct PushRegistration: Encodable {   // POST /v1/devices/{id}/push
    let token: String                   // hex
    let env: PushEnvironment
    let locale: String
    var pushNonce: UUID? = nil
}

struct RyftPushInfo: Decodable {   // userInfo["ryft"] of a notification
    let account: String?           // recipient since D429
    let category: String?          // absent on the silent refresh
    let kind: String?              // "refresh" on the silent refresh
    let day: String
    let url: String?
}

struct RecomputeRequest: Codable {
    let from: String
    let to: String
}

/// What the client should do about an error (API.md → Errors). Also the `X-RYFT-Gate`
/// header's values and `SyncStatus.gate`.
enum APIErrorCode: String, Codable, CaseIterable, Sendable {
    /// No beta access: the invite screen, `POST /v1/me/invite`.
    case inviteRequired = "invite_required"
    /// Sync without consent to the current policy: the consent screen, `POST /v1/me/consent`.
    case consentRequired = "consent_required"
    /// `429` on `POST /v1/train/import` while another import of the account runs: wait `Retry-After` (10 s) and send
    /// the same request again; nothing of it was processed.
    case importInProgress = "import_in_progress"
    /// `403` on `POST /v1/train/import` when the flag `train.import` is off for the account: hide the import. Not a gate.
    case importNotEnabled = "import_not_enabled"
    /// `412` on `PUT` or `DELETE /v1/users/goal-profile`: the condition failed and nothing was written.
    case preconditionFailed = "precondition_failed"
    /// `403` on every route the App Attest check covers: `APIClient` gets a new app token and sends the request again
    /// once. Not a gate: a refused write stays queued, and no HealthKit anchor is committed for a refused page.
    case appAttestRequired = "app_attest_required"
    /// `422` on `POST /v1/app-attest/keys` and `/token`: the challenge is unknown, used up, expired or another
    /// account's. A new challenge, then the same step again, once.
    case appAttestChallengeInvalid = "app_attest_challenge_invalid"
    /// `422` on `POST /v1/app-attest/keys` and `/token`: the attestation or the assertion fails a check. A new key,
    /// once; refused again, no attestation until the pause ends.
    case appAttestInvalid = "app_attest_invalid"
    /// `404` on `POST /v1/app-attest/token` only: the key isn't the account's (any more). A new key, then a token.
    case appAttestKeyUnknown = "app_attest_key_unknown"
    case unknownProvider = "unknown_provider"
    case connectionLimit = "connection_limit"
    case connectTicketInvalid = "connect_ticket_invalid"
    case connectExpired = "connect_expired"
    case plusRequired = "plus_required"
    case plusOtherAccount = "plus_other_account"
    case plusUnlinked = "plus_unlinked"
    case plusPurchaseNotFound = "plus_purchase_not_found"
    /// `409` for a stale consent revision. Read `GET /v1/me` and ask the user to answer again or choose a new photo.
    case consentChanged = "consent_changed"
    /// `403` when meal-photo AI consent is missing, outdated or withdrawn. Show the photo consent ask if eligible.
    case aiConsentRequired = "ai_consent_required"
    /// `429` when the recognition quota is exhausted. Honor `Retry-After` and offer search without retrying.
    case recognitionQuota = "recognition_quota"
    /// `422` when the image fails the JPEG checks. Ask for a different photo.
    case imageUnsupported = "image_unsupported"
    /// `409` when the draft cannot be confirmed. Fetch its current state and offer manual logging.
    case recognitionNotOpen = "recognition_not_open"
    case hydrationTagLimit = "hydration_tag_limit"
    case hydrationTagDeleted = "hydration_tag_deleted"
    case hydrationSyncReset = "hydration_sync_reset"
    case hydrationConflict = "hydration_conflict"
    case revisionConflict = "revision_conflict"

    /// The two beta gates (`X-RYFT-Gate`, `SyncStatus.gate`, the onboarding screens). The import and App Attest codes
    /// are not gates.
    var isGate: Bool { self == .inviteRequired || self == .consentRequired }
}

/// `{"error": "…"}` bodies.
struct APIErrorBody: Codable {
    let error: String
    /// Closed enum; a code this build doesn't know decodes as `nil`.
    var code: APIErrorCode? = nil
    /// The code as sent when it looks like one (`^[a-z0-9_]{1,64}$`), else "other": it is logged `.public` and lands in
    /// Report a problem's diagnostics. Nil when the body has none.
    var rawCode: String? = nil
    /// What `rawCode` keeps of a sent code.
    static func sanitized(_ code: String) -> String {
        code.utf8.count <= 64 && !code.isEmpty
            && code.utf8.allSatisfy { (0x61...0x7A).contains($0) || (0x30...0x39).contains($0) || $0 == 0x5F }
            ? code : "other"
    }
    /// Same as the `X-Request-ID` header; optional because a proxy may answer on its own.
    var requestId: String? = nil

    private enum CodingKeys: String, CodingKey { case error, code, requestId }

    init(error: String, code: APIErrorCode? = nil, requestId: String? = nil) {
        self.error = error
        self.code = code
        self.requestId = requestId
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        error = try c.decode(String.self, forKey: .error)
        rawCode = (try? c.decodeIfPresent(String.self, forKey: .code)).map(Self.sanitized)
        code = rawCode.flatMap(APIErrorCode.init(rawValue:))
        requestId = try c.decodeIfPresent(String.self, forKey: .requestId)
    }
}

/// `DELETE /v1/me`.
struct AccountDeleted: Codable, Equatable {
    let status: String
    /// `false` if Supabase couldn't be reached; the platform retries on its own.
    let authUserDeleted: Bool
    /// `nil` without a stored Apple token; `false` if Apple couldn't be reached (retried later).
    var appleTokenRevoked: Bool? = nil
}

/// `POST /v1/me/apple-authorization`: the Sign in with Apple authorization code.
struct AppleAuthorization: Codable {
    let code: String
}

// MARK: - App Attest
//
// API.md → Conventions → App Attest (D245; not served yet: `404` until the server ships it, `501` until it is set
// up). Every value here is a secret or an identifier of the install: never logged, recorded or shown (`AppAttestor`).

/// `POST /v1/app-attest/challenge` (no body).
struct AppAttestChallenge: Codable {
    /// Opaque; `clientDataHash` is the SHA-256 of its UTF-8 bytes. Sent back as is, never decoded.
    let challenge: String
    /// 5 minutes; used at once, never compared with the device's clock.
    let expiresAt: Date
}

/// `POST /v1/app-attest/keys`.
struct AppAttestKeyPost: Encodable {
    /// As `DCAppAttestService.generateKey` returned it: standard base64, 44 characters.
    let keyId: String
    /// `attestKey`'s `Data`, `.base64EncodedString()`.
    let attestation: String
    let challenge: String
}

/// `201` of `POST /v1/app-attest/keys`.
struct AppAttestKey: Codable {
    let keyId: String
}

/// `POST /v1/app-attest/token`.
struct AppAttestTokenPost: Encodable {
    let keyId: String
    /// A new one for every call.
    let challenge: String
    /// `generateAssertion`'s `Data`, `.base64EncodedString()`.
    let assertion: String
}

/// `200` of `POST /v1/app-attest/token`.
struct AppAttestToken: Codable {
    /// Opaque: the `X-RYFT-App-Token` header. Never parsed, logged or shown.
    let token: String
    let expiresAt: Date
    /// 3600. The next token when under 300 s are left, on the app's own clock.
    let ttlSec: Int
}

// Interpolated or printed (a log line, a test's failure message), they show no secret.
extension AppAttestToken: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { "AppAttestToken(token: <redacted>, ttlSec: \(ttlSec))" }
    var debugDescription: String { description }
}

extension AppAttestKeyPost: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { "AppAttestKeyPost(keyId: <redacted>, attestation: <redacted>, challenge: <redacted>)" }
    var debugDescription: String { description }
}

extension AppAttestTokenPost: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { "AppAttestTokenPost(keyId: <redacted>, challenge: <redacted>, assertion: <redacted>)" }
    var debugDescription: String { description }
}

// MARK: - Train
//
// Exercises, plans and logged sessions: API.md → Train and its Swift mirror.
// Every id is a UUID; sessions, their exercises and sets, custom exercises and
// plans get theirs from the app. Two names differ from the mirror: `Session`
// is `TrainSession` here (Supabase's `Session` is the auth session), and
// `SessionComplete` keeps the mirror's name. Closed enums decode leniently: an
// unknown value falls back to a neutral case (or is dropped from a list), so a
// new server value never breaks a screen.

enum ExerciseKind: String, Codable, CaseIterable, Identifiable {
    case barbell, dumbbell, kettlebell, bodyweight, machine, cable, cardio
    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        self = ExerciseKind(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .machine
    }
}

enum LoadType: String, Codable {
    case weight, bodyweight, time, distance

    init(from decoder: Decoder) throws {
        self = LoadType(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .weight
    }
}

/// The platform's muscle names (`primary_muscles`, `secondary_muscles`, `?muscle=`).
enum Muscle: String, Codable, CaseIterable, Identifiable {
    case chest, lats, traps, biceps, triceps, forearms, abs, obliques, glutes, quads, hamstrings, adductors, calves
    case upperBack = "upper_back", frontDelts = "front_delts", sideDelts = "side_delts", rearDelts = "rear_delts"
    case lowerBack = "lower_back"
    var id: String { rawValue }
}

extension KeyedDecodingContainer {
    /// A list of closed-enum values; unknown ones are dropped.
    func decodeLenientList<T: RawRepresentable & Decodable>(_ type: T.Type, _ key: Key) throws -> [T]
    where T.RawValue == String {
        (try decodeIfPresent([String].self, forKey: key) ?? []).compactMap(T.init(rawValue:))
    }

    /// A missing or malformed array is nil. In a valid array, skip only the entries that fail to decode.
    func decodeLossyArray<T: Decodable>(_ type: T.Type, _ key: Key) -> [T]? {
        guard var array = try? nestedUnkeyedContainer(forKey: key) else { return nil }
        var elements: [T] = []
        while !array.isAtEnd {
            // Take the element's decoder first so a failed T.init(from:) can't leave the cursor on that element.
            guard let decoder = try? array.superDecoder() else { break }
            if let element = try? T(from: decoder) { elements.append(element) }
        }
        return elements
    }
}

struct Exercise: Codable, Hashable, Identifiable {
    let id: UUID
    var slug: String
    /// In the request's `Accept-Language`.
    var name: String
    var nameEn: String
    var nameDe: String
    var kind: ExerciseKind
    var primaryMuscles: [Muscle]
    var secondaryMuscles: [Muscle]
    var equipment: [String]
    var loadType: LoadType
    var bodyweightFactor: Double
    var isUnilateral: Bool
    var isCustom: Bool
    var archived: Bool

    init(id: UUID = UUID(), slug: String, name: String, nameDe: String? = nil, kind: ExerciseKind,
         primaryMuscles: [Muscle], secondaryMuscles: [Muscle] = [], equipment: [String] = [],
         loadType: LoadType = .weight, bodyweightFactor: Double = 0, isUnilateral: Bool = false,
         isCustom: Bool = false, archived: Bool = false) {
        self.id = id
        self.slug = slug
        self.name = name
        self.nameEn = name
        self.nameDe = nameDe ?? name
        self.kind = kind
        self.primaryMuscles = primaryMuscles
        self.secondaryMuscles = secondaryMuscles
        self.equipment = equipment
        self.loadType = loadType
        self.bodyweightFactor = bodyweightFactor
        self.isUnilateral = isUnilateral
        self.isCustom = isCustom
        self.archived = archived
    }

    enum CodingKeys: String, CodingKey {
        case id, slug, name, nameEn, nameDe, kind, primaryMuscles, secondaryMuscles, equipment, loadType,
             bodyweightFactor, isUnilateral, isCustom, archived
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        slug = try c.decodeIfPresent(String.self, forKey: .slug) ?? ""
        name = try c.decode(String.self, forKey: .name)
        nameEn = try c.decodeIfPresent(String.self, forKey: .nameEn) ?? name
        nameDe = try c.decodeIfPresent(String.self, forKey: .nameDe) ?? name
        kind = try c.decodeIfPresent(ExerciseKind.self, forKey: .kind) ?? .machine
        primaryMuscles = try c.decodeLenientList(Muscle.self, .primaryMuscles)
        secondaryMuscles = try c.decodeLenientList(Muscle.self, .secondaryMuscles)
        equipment = try c.decodeIfPresent([String].self, forKey: .equipment) ?? []
        loadType = try c.decodeIfPresent(LoadType.self, forKey: .loadType) ?? .weight
        bodyweightFactor = try c.decodeIfPresent(Double.self, forKey: .bodyweightFactor) ?? 0
        isUnilateral = try c.decodeIfPresent(Bool.self, forKey: .isUnilateral) ?? false
        isCustom = try c.decodeIfPresent(Bool.self, forKey: .isCustom) ?? false
        archived = try c.decodeIfPresent(Bool.self, forKey: .archived) ?? false
    }
}

/// `POST /v1/exercises` (create a custom exercise; same `id` again updates it).
struct ExerciseInput: Codable {
    let id: UUID
    let name: String
    var nameDe: String?
    let kind: ExerciseKind
    let primaryMuscles: [Muscle]
    var secondaryMuscles: [Muscle]?
    var equipment: [String]?
    let loadType: LoadType
    var bodyweightFactor: Double?
    var isUnilateral: Bool?

    init(_ e: Exercise) {
        id = e.id
        name = e.name
        nameDe = e.nameDe == e.name ? nil : e.nameDe
        kind = e.kind
        primaryMuscles = e.primaryMuscles
        secondaryMuscles = e.secondaryMuscles
        equipment = e.equipment
        loadType = e.loadType
        bodyweightFactor = e.loadType == .bodyweight ? e.bodyweightFactor : nil
        isUnilateral = e.isUnilateral
    }
}

enum PlanGoal: String, Codable, CaseIterable, Identifiable {
    case strength, hypertrophy, weightlifting, general
    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        self = PlanGoal(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .general
    }
}

enum ProgressionType: String, Codable, CaseIterable, Identifiable {
    case linear, percent, none
    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        self = ProgressionType(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .none
    }
}

/// `{"type":"linear","increment_kg":2.5,"on_fail":"repeat","deload_after":3}`, `{"type":"percent"}`, `{"type":"none"}`.
struct Progression: Codable, Hashable {
    var type: ProgressionType
    var incrementKg: Double? = nil
    var onFail: String? = nil
    var deloadAfter: Int? = nil

    static let none = Progression(type: .none)
    static let linear = Progression(type: .linear, incrementKg: 2.5, onFail: "repeat", deloadAfter: 3)
    static let percent = Progression(type: .percent)

    static func of(_ type: ProgressionType) -> Progression {
        switch type {
        case .linear: return .linear
        case .percent: return .percent
        case .none: return .none
        }
    }
}

/// How a plan exercise's load is prescribed.
enum TargetKind: String, Codable, CaseIterable, Identifiable {
    case pct1rm = "pct_1rm", rpe, kg, bodyweight
    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        self = TargetKind(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .kg
    }
}

struct PlanExercise: Codable, Hashable, Identifiable {
    let id: UUID
    var exerciseId: UUID
    /// Resolved, read-only (ignored on `PUT`).
    var exercise: Exercise
    var position: Int
    var sets: Int
    var repsMin: Int
    var repsMax: Int
    var targetKind: TargetKind
    var targetValue: Double?
    var restSec: Int
    var supersetGroup: Int?
    var notes: String

    init(id: UUID = UUID(), exercise: Exercise, position: Int, sets: Int, repsMin: Int, repsMax: Int,
         targetKind: TargetKind, targetValue: Double?, restSec: Int, supersetGroup: Int? = nil, notes: String = "") {
        self.id = id
        self.exerciseId = exercise.id
        self.exercise = exercise
        self.position = position
        self.sets = sets
        self.repsMin = repsMin
        self.repsMax = repsMax
        self.targetKind = targetKind
        self.targetValue = targetValue
        self.restSec = restSec
        self.supersetGroup = supersetGroup
        self.notes = notes
    }

    enum CodingKeys: String, CodingKey {
        case id, exerciseId, exercise, position, sets, repsMin, repsMax, targetKind, targetValue, restSec,
             supersetGroup, notes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        exercise = try c.decode(Exercise.self, forKey: .exercise)
        exerciseId = try c.decodeIfPresent(UUID.self, forKey: .exerciseId) ?? exercise.id
        position = try c.decodeLenientInt(.position) ?? 0
        sets = try c.decodeLenientInt(.sets) ?? 1
        repsMin = try c.decodeLenientInt(.repsMin) ?? 1
        repsMax = try c.decodeLenientInt(.repsMax) ?? repsMin
        targetKind = try c.decodeIfPresent(TargetKind.self, forKey: .targetKind) ?? .kg
        targetValue = try c.decodeIfPresent(Double.self, forKey: .targetValue)
        restSec = try c.decodeLenientInt(.restSec) ?? 120
        supersetGroup = try c.decodeLenientInt(.supersetGroup)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
    }
}

struct PlanDay: Codable, Hashable, Identifiable {
    let id: UUID
    /// `nil`: the same day every week.
    var week: Int?
    var dayIndex: Int
    var name: String
    var exercises: [PlanExercise]

    init(id: UUID = UUID(), week: Int? = nil, dayIndex: Int, name: String, exercises: [PlanExercise]) {
        self.id = id
        self.week = week
        self.dayIndex = dayIndex
        self.name = name
        self.exercises = exercises
    }

    enum CodingKeys: String, CodingKey { case id, week, dayIndex, name, exercises }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        week = try c.decodeLenientInt(.week)
        dayIndex = try c.decodeLenientInt(.dayIndex) ?? 0
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        exercises = try c.decodeIfPresent([PlanExercise].self, forKey: .exercises) ?? []
    }
}

/// `GET /v1/plans/{id}`; `PUT` sends the same document.
struct Plan: Codable, Hashable, Identifiable {
    let id: UUID
    /// Built-in plans only.
    var slug: String?
    var name: String
    var goal: PlanGoal
    /// `nil`: repeating.
    var weeks: Int?
    var daysPerWeek: Int
    var description: String
    /// `nil` = none.
    var progression: Progression?
    var isBuiltin: Bool
    var archived: Bool
    var days: [PlanDay]

    init(id: UUID = UUID(), slug: String? = nil, name: String, goal: PlanGoal, weeks: Int?, daysPerWeek: Int,
         description: String, progression: Progression?, isBuiltin: Bool, archived: Bool = false, days: [PlanDay]) {
        self.id = id
        self.slug = slug
        self.name = name
        self.goal = goal
        self.weeks = weeks
        self.daysPerWeek = daysPerWeek
        self.description = description
        self.progression = progression
        self.isBuiltin = isBuiltin
        self.archived = archived
        self.days = days
    }

    var progressionType: ProgressionType { progression?.type ?? .none }

    enum CodingKeys: String, CodingKey {
        case id, slug, name, goal, weeks, daysPerWeek, description, progression, isBuiltin, archived, days
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        slug = try c.decodeIfPresent(String.self, forKey: .slug)
        name = try c.decode(String.self, forKey: .name)
        goal = try c.decodeIfPresent(PlanGoal.self, forKey: .goal) ?? .general
        weeks = try c.decodeLenientInt(.weeks)
        daysPerWeek = try c.decodeLenientInt(.daysPerWeek) ?? 3
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        progression = try? c.decodeIfPresent(Progression.self, forKey: .progression)
        isBuiltin = try c.decodeIfPresent(Bool.self, forKey: .isBuiltin) ?? false
        archived = try c.decodeIfPresent(Bool.self, forKey: .archived) ?? false
        days = try c.decodeIfPresent([PlanDay].self, forKey: .days) ?? []
    }
}

/// `GET /v1/plans` list entries: a plan without its days, plus counts.
struct PlanSummary: Codable, Hashable, Identifiable {
    let id: UUID
    var slug: String?
    var name: String
    var goal: PlanGoal
    var weeks: Int?
    var daysPerWeek: Int
    var description: String
    var isBuiltin: Bool
    var archived: Bool
    var dayCount: Int
    var exerciseCount: Int

    init(_ p: Plan) {
        id = p.id
        slug = p.slug
        name = p.name
        goal = p.goal
        weeks = p.weeks
        daysPerWeek = p.daysPerWeek
        description = p.description
        isBuiltin = p.isBuiltin
        archived = p.archived
        dayCount = p.days.count
        exerciseCount = p.days.reduce(0) { $0 + $1.exercises.count }
    }

    enum CodingKeys: String, CodingKey {
        case id, slug, name, goal, weeks, daysPerWeek, description, isBuiltin, archived, dayCount, exerciseCount
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        slug = try c.decodeIfPresent(String.self, forKey: .slug)
        name = try c.decode(String.self, forKey: .name)
        goal = try c.decodeIfPresent(PlanGoal.self, forKey: .goal) ?? .general
        weeks = try c.decodeLenientInt(.weeks)
        daysPerWeek = try c.decodeLenientInt(.daysPerWeek) ?? 3
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        isBuiltin = try c.decodeIfPresent(Bool.self, forKey: .isBuiltin) ?? false
        archived = try c.decodeIfPresent(Bool.self, forKey: .archived) ?? false
        dayCount = try c.decodeLenientInt(.dayCount) ?? 0
        exerciseCount = try c.decodeLenientInt(.exerciseCount) ?? 0
    }
}

enum EnrollmentStatus: String, Codable {
    case active, paused, completed

    init(from decoder: Decoder) throws {
        self = EnrollmentStatus(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .active
    }
}

struct Enrollment: Codable, Hashable, Identifiable {
    let id: UUID
    let planId: UUID
    var startedAt: Date
    /// 1-based.
    var currentWeek: Int
    /// 0-based: the next plan day to train.
    var currentDayIndex: Int
    var status: EnrollmentStatus
}

/// `GET /v1/plans`.
struct PlansOverview: Codable, Hashable {
    var builtin: [PlanSummary]
    var mine: [PlanSummary]
    var active: Enrollment?

    init(builtin: [PlanSummary], mine: [PlanSummary], active: Enrollment?) {
        self.builtin = builtin
        self.mine = mine
        self.active = active
    }

    enum CodingKeys: String, CodingKey { case builtin, mine, active }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        builtin = try c.decodeIfPresent([PlanSummary].self, forKey: .builtin) ?? []
        mine = try c.decodeIfPresent([PlanSummary].self, forKey: .mine) ?? []
        active = try c.decodeIfPresent(Enrollment.self, forKey: .active)
    }

    func summary(id: UUID) -> PlanSummary? { (builtin + mine).first { $0.id == id } }
}

/// One logged set (`Set` in API.md). `updated_at` is the app's clock and decides conflicts.
struct SessionSet: Codable, Hashable, Identifiable {
    let id: UUID
    var setIndex: Int
    var reps: Int?
    var weightKg: Double?
    /// `bodyweight` exercises only: the support that makes the movement lighter, in kg (0–200); `nil` = none.
    var assistKg: Double?
    var rpe: Double?
    var durationSec: Int?
    var distanceM: Double?
    var isWarmup: Bool
    var completedAt: Date?
    var updatedAt: Date

    init(id: UUID = UUID(), setIndex: Int, reps: Int? = nil, weightKg: Double? = nil, assistKg: Double? = nil,
         rpe: Double? = nil, durationSec: Int? = nil, distanceM: Double? = nil, isWarmup: Bool = false,
         completedAt: Date? = nil, updatedAt: Date = .now) {
        self.id = id
        self.setIndex = setIndex
        self.reps = reps
        self.weightKg = weightKg
        self.assistKg = assistKg
        self.rpe = rpe
        self.durationSec = durationSec
        self.distanceM = distanceM
        self.isWarmup = isWarmup
        self.completedAt = completedAt
        self.updatedAt = updatedAt
    }

    enum CodingKeys: String, CodingKey {
        case id, setIndex, reps, weightKg, assistKg, rpe, durationSec, distanceM, isWarmup, completedAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        setIndex = try c.decodeLenientInt(.setIndex) ?? 0
        reps = try c.decodeLenientInt(.reps)
        weightKg = try c.decodeIfPresent(Double.self, forKey: .weightKg)
        assistKg = try c.decodeIfPresent(Double.self, forKey: .assistKg)
        rpe = try c.decodeIfPresent(Double.self, forKey: .rpe)
        durationSec = try c.decodeLenientInt(.durationSec)
        distanceM = try c.decodeIfPresent(Double.self, forKey: .distanceM)
        isWarmup = try c.decodeIfPresent(Bool.self, forKey: .isWarmup) ?? false
        completedAt = try? c.decodeIfPresent(Date.self, forKey: .completedAt)
        updatedAt = (try? c.decodeIfPresent(Date.self, forKey: .updatedAt)) ?? .distantPast
    }
}

/// `GET /v1/plans/today` → `targets[]`: the prescription for one plan exercise.
struct PlanTarget: Codable, Hashable {
    let planExerciseId: UUID
    var exerciseId: UUID
    var sets: Int
    var repsMin: Int
    var repsMax: Int
    var targetKind: TargetKind
    /// Rounded to 2.5 kg; `nil` for RPE and bodyweight targets (and % 1RM without history).
    var targetKg: Double?
    var restSec: Int
    var lastTime: [SessionSet]

    init(planExerciseId: UUID, exerciseId: UUID, sets: Int, repsMin: Int, repsMax: Int, targetKind: TargetKind,
         targetKg: Double?, restSec: Int, lastTime: [SessionSet] = []) {
        self.planExerciseId = planExerciseId
        self.exerciseId = exerciseId
        self.sets = sets
        self.repsMin = repsMin
        self.repsMax = repsMax
        self.targetKind = targetKind
        self.targetKg = targetKg
        self.restSec = restSec
        self.lastTime = lastTime
    }

    enum CodingKeys: String, CodingKey {
        case planExerciseId, exerciseId, sets, repsMin, repsMax, targetKind, targetKg, restSec, lastTime
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        planExerciseId = try c.decode(UUID.self, forKey: .planExerciseId)
        exerciseId = try c.decodeIfPresent(UUID.self, forKey: .exerciseId) ?? planExerciseId
        sets = try c.decodeLenientInt(.sets) ?? 1
        repsMin = try c.decodeLenientInt(.repsMin) ?? 1
        repsMax = try c.decodeLenientInt(.repsMax) ?? repsMin
        targetKind = try c.decodeIfPresent(TargetKind.self, forKey: .targetKind) ?? .kg
        targetKg = try c.decodeIfPresent(Double.self, forKey: .targetKg)
        restSec = try c.decodeLenientInt(.restSec) ?? 120
        lastTime = try c.decodeIfPresent([SessionSet].self, forKey: .lastTime) ?? []
    }
}

/// `GET /v1/plans/today`; `204` (no active enrolment) is `nil` on the client.
struct PlanToday: Codable, Hashable {
    var enrollment: Enrollment
    var day: PlanDay
    var targets: [PlanTarget]

    func target(for planExercise: PlanExercise) -> PlanTarget? {
        targets.first { $0.planExerciseId == planExercise.id }
    }
}

/// `Session.origin`: closed enum, read-only. A missing value is `app` (servers before 2026-10-26); a value this
/// build doesn't know reads as `app` too.
enum SessionOrigin: String, Codable, Hashable, Sendable {
    case app
    case `import`

    init(from decoder: Decoder) throws {
        self = SessionOrigin(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .app
    }
}

enum SessionStatus: String, Codable {
    case inProgress = "in_progress", completed, discarded

    init(from decoder: Decoder) throws {
        self = SessionStatus(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .completed
    }
}

struct SessionExercise: Codable, Hashable, Identifiable {
    let id: UUID
    var exerciseId: UUID
    /// The plan exercise it fulfils, for progression.
    var planExerciseId: UUID?
    var position: Int
    var notes: String
    var sets: [SessionSet]

    init(id: UUID = UUID(), exerciseId: UUID, planExerciseId: UUID? = nil, position: Int, notes: String = "",
         sets: [SessionSet]) {
        self.id = id
        self.exerciseId = exerciseId
        self.planExerciseId = planExerciseId
        self.position = position
        self.notes = notes
        self.sets = sets
    }

    enum CodingKeys: String, CodingKey { case id, exerciseId, planExerciseId, position, notes, sets }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        exerciseId = try c.decode(UUID.self, forKey: .exerciseId)
        planExerciseId = try c.decodeIfPresent(UUID.self, forKey: .planExerciseId)
        position = try c.decodeLenientInt(.position) ?? 0
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        sets = try c.decodeIfPresent([SessionSet].self, forKey: .sets) ?? []
    }
}

enum PRKind: String, Codable, CaseIterable {
    case e1rm
    case maxWeight = "max_weight"
    case maxReps = "max_reps"
    case maxVolume = "max_volume"

    init(from decoder: Decoder) throws {
        self = PRKind(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .e1rm
    }
}

struct PersonalRecord: Codable, Hashable {
    let exerciseId: UUID
    let kind: PRKind
    let value: Double
    /// The set that set the record (the first one, on a tie).
    var setId: UUID?
    var sessionId: UUID?
    let achievedAt: Date
}

/// `Session` in API.md: the `PUT /v1/sessions/{id}` body and every session
/// response, the `409` body included. After `…/complete` it carries
/// `muscular_trimp`, `strain`, `volume_kg`, `prs` and `workout_id`.
struct TrainSession: Codable, Hashable, Identifiable {
    let id: UUID
    var title: String
    var startedAt: Date
    var endedAt: Date?
    var status: SessionStatus
    var planDayId: UUID?
    var workoutId: UUID?
    var notes: String
    /// Read-only. `nil` when absent (servers before 2026-10-26, and sessions the app builds): read `resolvedOrigin`,
    /// which is `.app` then. Leave it `nil` in `POST /v1/train/import` (the endpoint answers `400` on it).
    var origin: SessionOrigin?
    /// The import's `source` when `origin` is `import`, else `nil`. Open string; read-only, `nil` in an import request.
    var importSource: String?
    var bodyweightKg: Double?
    var muscularTrimp: Double?
    /// 0–21: the muscular load alone on the strain scale.
    var strain: Double?
    var volumeKg: Double?
    var deviceId: UUID?
    var exercises: [SessionExercise]
    /// Records this session set; `[]` before completion.
    var prs: [PersonalRecord]
    /// Server time of the last change (ignored on `PUT`).
    var updatedAt: Date?

    /// `origin` as the contract reads it: a missing value is `app`.
    var resolvedOrigin: SessionOrigin { origin ?? .app }

    init(id: UUID = UUID(), title: String, startedAt: Date, endedAt: Date? = nil, status: SessionStatus,
         planDayId: UUID? = nil, workoutId: UUID? = nil, notes: String = "", bodyweightKg: Double? = nil,
         muscularTrimp: Double? = nil, strain: Double? = nil, volumeKg: Double? = nil, deviceId: UUID? = nil,
         exercises: [SessionExercise], prs: [PersonalRecord] = [], updatedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.status = status
        self.planDayId = planDayId
        self.workoutId = workoutId
        self.notes = notes
        self.bodyweightKg = bodyweightKg
        self.muscularTrimp = muscularTrimp
        self.strain = strain
        self.volumeKg = volumeKg
        self.deviceId = deviceId
        self.exercises = exercises
        self.prs = prs
        self.updatedAt = updatedAt
    }

    enum CodingKeys: String, CodingKey {
        case id, title, startedAt, endedAt, status, planDayId, workoutId, notes, origin, importSource, bodyweightKg,
             muscularTrimp, strain, volumeKg, deviceId, exercises, prs, updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        startedAt = try c.decode(Date.self, forKey: .startedAt)
        endedAt = try? c.decodeIfPresent(Date.self, forKey: .endedAt)
        status = try c.decodeIfPresent(SessionStatus.self, forKey: .status) ?? .completed
        planDayId = try c.decodeIfPresent(UUID.self, forKey: .planDayId)
        workoutId = try c.decodeIfPresent(UUID.self, forKey: .workoutId)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        origin = try c.decodeIfPresent(SessionOrigin.self, forKey: .origin)
        importSource = try c.decodeIfPresent(String.self, forKey: .importSource)
        bodyweightKg = try c.decodeIfPresent(Double.self, forKey: .bodyweightKg)
        muscularTrimp = try c.decodeIfPresent(Double.self, forKey: .muscularTrimp)
        strain = try c.decodeIfPresent(Double.self, forKey: .strain)
        volumeKg = try c.decodeIfPresent(Double.self, forKey: .volumeKg)
        deviceId = try c.decodeIfPresent(UUID.self, forKey: .deviceId)
        exercises = try c.decodeIfPresent([SessionExercise].self, forKey: .exercises) ?? []
        prs = try c.decodeIfPresent([PersonalRecord].self, forKey: .prs) ?? []
        updatedAt = try? c.decodeIfPresent(Date.self, forKey: .updatedAt)
    }
}

/// `GET /v1/sessions` entries and `DayStrain.sessions`.
struct SessionSummary: Codable, Hashable, Identifiable {
    let id: UUID
    var title: String
    var startedAt: Date
    var endedAt: Date?
    var status: SessionStatus
    var planDayId: UUID?
    var workoutId: UUID?
    /// `nil` while in progress.
    var durationMin: Int?
    var exerciseCount: Int
    /// Completed working sets.
    var setCount: Int
    var volumeKg: Double?
    var muscularTrimp: Double?
    var strain: Double?
    var prCount: Int
    var origin: SessionOrigin?
    var importSource: String?

    init(_ s: TrainSession) {
        id = s.id
        title = s.title
        startedAt = s.startedAt
        endedAt = s.endedAt
        status = s.status
        planDayId = s.planDayId
        workoutId = s.workoutId
        durationMin = s.endedAt.map { Int(($0.timeIntervalSince(s.startedAt) / 60).rounded(Rounding.rule)) }
        exerciseCount = s.exercises.count
        setCount = s.exercises.flatMap(\.sets).filter { !$0.isWarmup && $0.completedAt != nil }.count
        volumeKg = s.volumeKg
        muscularTrimp = s.muscularTrimp
        strain = s.strain
        prCount = s.prs.count
        origin = s.origin
        importSource = s.importSource
    }

    enum CodingKeys: String, CodingKey {
        case id, title, startedAt, endedAt, status, planDayId, workoutId, durationMin, exerciseCount, setCount,
             volumeKg, muscularTrimp, strain, prCount, origin, importSource
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        startedAt = try c.decode(Date.self, forKey: .startedAt)
        endedAt = try? c.decodeIfPresent(Date.self, forKey: .endedAt)
        status = try c.decodeIfPresent(SessionStatus.self, forKey: .status) ?? .completed
        planDayId = try c.decodeIfPresent(UUID.self, forKey: .planDayId)
        workoutId = try c.decodeIfPresent(UUID.self, forKey: .workoutId)
        durationMin = try c.decodeLenientInt(.durationMin)
        exerciseCount = try c.decodeLenientInt(.exerciseCount) ?? 0
        setCount = try c.decodeLenientInt(.setCount) ?? 0
        volumeKg = try c.decodeIfPresent(Double.self, forKey: .volumeKg)
        muscularTrimp = try c.decodeIfPresent(Double.self, forKey: .muscularTrimp)
        strain = try c.decodeIfPresent(Double.self, forKey: .strain)
        prCount = try c.decodeLenientInt(.prCount) ?? 0
        origin = try c.decodeIfPresent(SessionOrigin.self, forKey: .origin)
        importSource = try c.decodeIfPresent(String.self, forKey: .importSource)
    }

    /// `origin` as the contract reads it: a missing value is `app`.
    var resolvedOrigin: SessionOrigin { origin ?? .app }
}

/// `POST /v1/plans/{id}/enroll` body; the body is optional and nil fields take their defaults (none are encoded).
struct EnrollPost: Codable, Hashable, Sendable {
    var startedAt: Date? = nil
    var currentWeek: Int? = nil
    var currentDayIndex: Int? = nil
}

/// `TrainImportRequest.source`. Request enum, closed; extended additively, and the app only sends one it knows.
enum TrainImportSource: String, Codable, Hashable, Sendable {
    case alphaProgression = "alpha_progression"
}

/// `POST /v1/train/import`: body up to 1 MiB, at most 5 plans and 50 sessions. The sessions must not carry `origin`
/// or `import_source` (the endpoint answers `400`): leave both `nil` so they are not encoded.
struct TrainImportRequest: Codable, Sendable {
    let source: TrainImportSource
    let plans: [Plan]
    let sessions: [TrainSession]

    enum CodingKeys: String, CodingKey { case source, plans, sessions }

    /// A decoded session reads a missing `origin` as `.app`; the request must never carry one, so encoding drops both.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(source, forKey: .source)
        try c.encode(plans, forKey: .plans)
        try c.encode(sessions.map { session -> TrainSession in
            var s = session
            s.origin = nil
            s.importSource = nil
            return s
        }, forKey: .sessions)
    }
}

/// `ImportResult.kind`. `exercise` is reserved; a kind this build doesn't know decodes as `.unknown`.
enum ImportKind: String, Codable, Hashable, Sendable {
    case plan, session, exercise
    case unknown

    init(from decoder: Decoder) throws {
        self = ImportKind(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .unknown
    }
}

/// `ImportResult.status`. Closed enum.
enum ImportStatus: String, Codable, Hashable, Sendable { case created, unchanged, updated, rejected }

/// One entry per submitted item: the plans in request order, then the sessions.
struct ImportResult: Codable, Hashable, Sendable {
    let kind: ImportKind
    let id: UUID
    let status: ImportStatus
    /// `rejected` only. Open string: `invalid`, `unknown_exercise`, `unknown_plan_reference`, `id_taken`,
    /// `newer_on_server`; treat an unknown one as a generic rejection.
    let code: String?
    /// `rejected` only. English text for logs and support.
    let message: String?

    init(kind: ImportKind, id: UUID, status: ImportStatus, code: String? = nil, message: String? = nil) {
        self.kind = kind
        self.id = id
        self.status = status
        self.code = code
        self.message = message
    }
}

/// `200` of `POST /v1/train/import`, whenever the request was understood, even when every item is rejected.
struct TrainImportResponse: Codable, Equatable, Sendable {
    let results: [ImportResult]
    /// Local days queued for rescoring, oldest first.
    let daysTouched: [String]
    let scoring: SyncScoring
    /// `X-Request-ID` of the answer (not in the body): the client sets it, so a `rejected` item can show it.
    var requestID: String?

    init(results: [ImportResult], daysTouched: [String] = [], scoring: SyncScoring? = nil, requestID: String? = nil) {
        self.results = results
        self.daysTouched = daysTouched
        self.scoring = scoring ?? SyncScoring(queuedDays: daysTouched, expectedWithinSec: 30)
        self.requestID = requestID
    }

    enum CodingKeys: String, CodingKey { case results, daysTouched, scoring }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        results = try c.decodeIfPresent([ImportResult].self, forKey: .results) ?? []
        daysTouched = try c.decodeIfPresent([String].self, forKey: .daysTouched) ?? []
        scoring = try c.decodeIfPresent(SyncScoring.self, forKey: .scoring)
            ?? SyncScoring(queuedDays: daysTouched, expectedWithinSec: 30)
        requestID = nil
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(results, forKey: .results)
        try c.encode(daysTouched, forKey: .daysTouched)
        try c.encode(scoring, forKey: .scoring)
    }
}

/// `POST /v1/sessions/{id}/complete` body. Send `ended_at` when completing from the offline queue.
struct SessionComplete: Codable {
    var bodyweightKg: Double?
    var endedAt: Date?
}

struct E1RMPoint: Codable, Hashable, Identifiable {
    let day: String
    let value: Double
    var id: String { day }
    var date: Date { DayFormat.date(from: day) ?? .now }
}

struct ExerciseHistorySession: Codable, Hashable {
    let sessionId: UUID
    /// The session's local day, `YYYY-MM-DD`.
    let date: String
    let startedAt: Date
    var sets: [SessionSet]
}

/// `GET /v1/exercises/{id}/history`: sessions newest first, e1RM oldest first.
struct ExerciseHistory: Codable, Hashable {
    let exerciseId: UUID
    var prs: [PersonalRecord]
    var sessions: [ExerciseHistorySession]
    var e1rm: [E1RMPoint]

    init(exerciseId: UUID, prs: [PersonalRecord], sessions: [ExerciseHistorySession], e1rm: [E1RMPoint]) {
        self.exerciseId = exerciseId
        self.prs = prs
        self.sessions = sessions
        self.e1rm = e1rm
    }

    enum CodingKeys: String, CodingKey { case exerciseId, prs, sessions, e1rm }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        exerciseId = try c.decode(UUID.self, forKey: .exerciseId)
        prs = try c.decodeIfPresent([PersonalRecord].self, forKey: .prs) ?? []
        sessions = try c.decodeIfPresent([ExerciseHistorySession].self, forKey: .sessions) ?? []
        e1rm = try c.decodeIfPresent([E1RMPoint].self, forKey: .e1rm) ?? []
    }
}

// MARK: - Activities (D480, D481)

/// Summary-only wire contract. Separate from ActivityKit and the local SportActivity document.
/// No endpoint is enabled by these types. See docs/work/2026-12-28-training-delivery/A2.md.
enum ActivityContract {
    struct ActivityPause: Codable, Equatable, Sendable, ActivityContractPayload {
        let start: Date
        let end: Date
    }

    struct ActivityPut: Codable, Sendable, ActivityContractPayload {
        enum Input: String, Codable, Sendable { case manual, timer, gps }
        enum Format: String, Codable, Sendable { case intervals }
        enum DistanceSource: String, Codable, Sendable {
            case entered, gps
            case gpsPartial = "gps_partial"
        }

        let baseRevision: Int
        let sport: String
        let variant: String?
        let input: Input
        let format: Format?
        let start: Date
        let end: Date
        let timezone: String
        let activeSec: Int
        let pauses: [ActivityPause]?
        let distanceM: Double?
        let distanceSource: DistanceSource?
        let rpe: Double?
        let note: String?
        let clientCreatedAt: Date
        let clientUpdatedAt: Date

        // Every nullable field must be written, including null for unknown pauses and [] for none.
        // The id belongs in the path. Do not reuse the local document's coding keys here.
        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(baseRevision, forKey: .baseRevision)
            try c.encode(sport, forKey: .sport)
            try c.encode(variant, forKey: .variant)
            try c.encode(input, forKey: .input)
            try c.encode(format, forKey: .format)
            try c.encode(start, forKey: .start)
            try c.encode(end, forKey: .end)
            try c.encode(timezone, forKey: .timezone)
            try c.encode(activeSec, forKey: .activeSec)
            try c.encode(pauses, forKey: .pauses)
            try c.encode(distanceM, forKey: .distanceM)
            try c.encode(distanceSource, forKey: .distanceSource)
            try c.encode(rpe, forKey: .rpe)
            try c.encode(note, forKey: .note)
            try c.encode(clientCreatedAt, forKey: .clientCreatedAt)
            try c.encode(clientUpdatedAt, forKey: .clientUpdatedAt)
        }
    }

    struct ActivityDay: Codable, Equatable, Sendable, ActivityContractPayload {
        let day: String
        let activeSec: Int?
    }

    struct ActivityScoring: Codable, Equatable, Sendable, ActivityContractPayload {
        let state: String
        let reason: String?
        let rpeLoad: Int?
        let strain: Double?
        let modelVersion: String?
    }

    struct ActivityLink: Codable, Equatable, Sendable, ActivityContractPayload {
        let state: String
        let workoutId: UUID?
        let workoutSource: String?
    }

    /// A tombstone carries only id, revision and deletedAt. Read-side values remain open.
    struct Activity: Codable, Equatable, Sendable, ActivityContractPayload {
        let id: UUID
        let revision: Int
        let sport: String?
        let variant: String?
        let input: String?
        let format: String?
        let start: Date?
        let end: Date?
        let timezone: String?
        let activeSec: Int?
        let elapsedSec: Int?
        let pauses: [ActivityPause]?
        let distanceM: Double?
        let distanceSource: String?
        let avgPaceSecPerKm: Double?
        let rpe: Double?
        let note: String?
        let days: [ActivityDay]?
        let clientCreatedAt: Date?
        let clientUpdatedAt: Date?
        let createdAt: Date?
        let updatedAt: Date?
        let deletedAt: Date?
        let scoring: ActivityScoring?
        let link: ActivityLink?
    }

    struct ActivityList: Decodable, Sendable, ActivityContractPayload {
        let activities: [Activity]
        let nextCursor: String?

        private enum CodingKeys: String, CodingKey { case activities, nextCursor }

        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            activities = try values.decode([Activity].self, forKey: .activities)
            // Only explicit null ends a list. A missing cursor must not silently truncate the export or history.
            nextCursor = try values.decode(String?.self, forKey: .nextCursor)
        }
    }

    struct ActivityChanges: Decodable, Sendable, ActivityContractPayload {
        let activities: [Activity]
        let nextCursor: String
        let hasMore: Bool
    }

    struct ActivityConflict: Decodable, Sendable, ActivityContractPayload {
        let error: String
        let code: String
        let requestId: String?
        let current: Activity?
    }

    struct ActivityGone: Decodable, Sendable, ActivityContractPayload {
        let error: String
        let code: String
        let requestId: String?
        let deletedAt: Date
    }
}

/// Keep health details, free text and cursors out of descriptions and debug mirrors.
protocol ActivityContractPayload: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {}

extension ActivityContractPayload {
    var description: String { "\(Self.self)(redacted)" }
    var debugDescription: String { description }
    var customMirror: Mirror { Mirror(self, children: [:]) }
}

// MARK: - Activities (local draft)
//
// Local data, demo endpoints and manual sleep still use the original platform brief.
// D480 uses ActivityContract above. Never send these legacy documents to the summary endpoints.
// Two names differ from the brief: `Activity` is `SportActivity` here (ActivityKit owns `Activity`), and
// `strain_source: "none"` is `StrainSource.noSource` (a case called `none` would read as `Optional.none`).
// The closed `sport` enum lives here so the contract check, which compiles this file alone, can decode an
// activity; its catalogue (symbols, HealthKit types, tracking) is `Ryft/Activities/Sport.swift`.

/// `sport`: one entry of the app's catalogue (`Sport.swift`). The raw value is the API's; an unknown
/// value decodes as `.other`.
enum Sport: String, CaseIterable, Codable, Identifiable, Sendable {
    case running
    case trailRunning = "trail_running"
    case walking
    case hiking
    case cycling
    case mountainBiking = "mountain_biking"
    case gravel
    case indoorRunning = "indoor_running"
    case indoorCycling = "indoor_cycling"
    case rowing
    case swimming
    case strength
    case hiit
    case yoga
    case pilates
    case mobility
    case climbing
    case skiing
    case skiTouring = "ski_touring"
    case football
    case tennis
    case padel
    case other

    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        self = Sport(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .other
    }
}

/// `origin`: typed in by the user, or recorded by RYFT with GPS (or the pedometer). Unknown → `manual`.
enum ActivityOrigin: String, Codable, Sendable {
    case manual, recorded

    init(from decoder: Decoder) throws {
        self = ActivityOrigin(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .manual
    }
}

/// `strain_source`: where the platform took the activity's strain from.
enum StrainSource: String, Codable, Sendable {
    case heartRate = "heart_rate"
    case perceivedEffort = "perceived_effort"
    /// `"none"`: no heart rate for the window and no effort mapping, so no strain.
    case noSource = "none"
}

/// One entry of `splits`: a kilometre (the last one partial) of a recorded activity.
struct ActivitySplit: Codable, Hashable, Sendable {
    let index: Int
    let distanceM: Double
    /// Moving time in the split.
    let durationSec: Double
    let ascentM: Double?
}

/// Local activity and demo read model. The draft's SportActivityPut omits the demo's derived fields.
///
/// This type's own encoding is what the read model caches: it keeps the platform's fields and never writes
/// `route` or `hr_samples` (ADR 0006, review S5), whichever path caches it. Decoding reads them, for the detail
/// screen's memory. Its descriptions and mirror leave out the route, the samples and the notes (design.md §8.3).
struct SportActivity: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    /// `.other` for a value this build doesn't know; `unknownSport` keeps what was sent. Choosing a sport drops it.
    var sport: Sport {
        didSet { unknownSport = nil }
    }
    /// `.manual` for a value this build doesn't know; `unknownOrigin` keeps what was sent.
    var origin: ActivityOrigin
    var start: Date
    var end: Date
    var movingSec: Double
    var distanceM: Double?
    var ascentM: Double?
    var descentM: Double?
    /// 1–10.
    var perceivedEffort: Int?
    /// At most 500 characters.
    var notes: String?
    var splits: [ActivitySplit]?
    /// Encoded polyline, trimmed on the device; only with the route opt-in. Never encoded but by `SportActivityPut`.
    var route: String?
    /// Live heart rate from a Bluetooth sensor. Never encoded but by `SportActivityPut`.
    var hrSamples: [HRPoint]?
    var clientUpdatedAt: Date
    // Set by the platform, never sent.
    var strain: Double?
    var strainSource: StrainSource?
    /// The heart-rate source's name, verbatim.
    var hrSource: String?
    /// The tracker workout this activity was merged with: that workout's row is hidden (ADR 0006).
    var mergedWith: UUID?
    /// Values not specified yet (API request R2).
    var scoringState: String?
    // Not wire fields: what an unknown `sport` or `origin` said, so nothing this build can't name is lost on a round
    // trip (A1 review, code nit 7; API request R21). The cache and a `PUT` send them back as received.
    /// The `sport` as sent, when this build doesn't know it (`sport` is then `.other`).
    private(set) var unknownSport: String?
    /// The `origin` as sent, when this build doesn't know it (`origin` is then `.manual`): such an activity is
    /// read-only here (`isEditable`), since this build can't tell which fields it may change.
    private(set) var unknownOrigin: String?

    init(id: UUID, sport: Sport, origin: ActivityOrigin, start: Date, end: Date, movingSec: Double,
         distanceM: Double? = nil, ascentM: Double? = nil, descentM: Double? = nil, perceivedEffort: Int? = nil,
         notes: String? = nil, splits: [ActivitySplit]? = nil, route: String? = nil, hrSamples: [HRPoint]? = nil,
         clientUpdatedAt: Date, strain: Double? = nil, strainSource: StrainSource? = nil, hrSource: String? = nil,
         mergedWith: UUID? = nil, scoringState: String? = nil, unknownSport: String? = nil) {
        self.id = id
        self.sport = sport
        self.origin = origin
        self.start = start
        self.end = end
        self.movingSec = movingSec
        self.distanceM = distanceM
        self.ascentM = ascentM
        self.descentM = descentM
        self.perceivedEffort = perceivedEffort
        self.notes = notes
        self.splits = splits
        self.route = route
        self.hrSamples = hrSamples
        self.clientUpdatedAt = clientUpdatedAt
        self.strain = strain
        self.strainSource = strainSource
        self.hrSource = hrSource
        self.mergedWith = mergedWith
        self.scoringState = scoringState
        // Only for `.other`: any other sport is one this build knows.
        self.unknownSport = sport == .other ? unknownSport : nil
    }

    /// Manual and recorded activities can be edited and deleted (design.md §7.3); one whose `origin` this build
    /// doesn't know can't.
    var isEditable: Bool { unknownOrigin == nil }

    enum CodingKeys: String, CodingKey {
        case id, sport, origin, start, end, movingSec, distanceM, ascentM, descentM, perceivedEffort, notes, splits
        case route, hrSamples, clientUpdatedAt, strain, strainSource, hrSource, mergedWith, scoringState
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        let sportValue = try c.decode(String.self, forKey: .sport)
        sport = Sport(rawValue: sportValue) ?? .other
        unknownSport = Sport(rawValue: sportValue) == nil ? sportValue : nil
        let originValue = try c.decode(String.self, forKey: .origin)
        origin = ActivityOrigin(rawValue: originValue) ?? .manual
        unknownOrigin = ActivityOrigin(rawValue: originValue) == nil ? originValue : nil
        start = try c.decode(Date.self, forKey: .start)
        end = try c.decode(Date.self, forKey: .end)
        movingSec = try c.decode(Double.self, forKey: .movingSec)
        distanceM = try c.decodeIfPresent(Double.self, forKey: .distanceM)
        ascentM = try c.decodeIfPresent(Double.self, forKey: .ascentM)
        descentM = try c.decodeIfPresent(Double.self, forKey: .descentM)
        perceivedEffort = try c.decodeLenientInt(.perceivedEffort)
        notes = try c.decodeIfPresent(String.self, forKey: .notes)
        splits = try c.decodeIfPresent([ActivitySplit].self, forKey: .splits)
        route = try c.decodeIfPresent(String.self, forKey: .route)
        hrSamples = try c.decodeIfPresent([HRPoint].self, forKey: .hrSamples)
        clientUpdatedAt = try c.decode(Date.self, forKey: .clientUpdatedAt)
        strain = try c.decodeIfPresent(Double.self, forKey: .strain)
        // A source this build doesn't know is shown like a missing one, never as "no heart rate".
        strainSource = try c.decodeIfPresent(String.self, forKey: .strainSource).flatMap(StrainSource.init(rawValue:))
        hrSource = try c.decodeIfPresent(String.self, forKey: .hrSource)
        mergedWith = try c.decodeIfPresent(UUID.self, forKey: .mergedWith)
        scoringState = try c.decodeIfPresent(String.self, forKey: .scoringState)
    }

    /// Everything but `route` and `hr_samples`: the cached copy. An unknown `sport` or `origin` as received.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(unknownSport ?? sport.rawValue, forKey: .sport)
        try c.encode(unknownOrigin ?? origin.rawValue, forKey: .origin)
        try c.encode(start, forKey: .start)
        try c.encode(end, forKey: .end)
        try c.encode(movingSec, forKey: .movingSec)
        try c.encodeIfPresent(distanceM, forKey: .distanceM)
        try c.encodeIfPresent(ascentM, forKey: .ascentM)
        try c.encodeIfPresent(descentM, forKey: .descentM)
        try c.encodeIfPresent(perceivedEffort, forKey: .perceivedEffort)
        try c.encodeIfPresent(notes, forKey: .notes)
        try c.encodeIfPresent(splits, forKey: .splits)
        try c.encode(clientUpdatedAt, forKey: .clientUpdatedAt)
        try c.encodeIfPresent(strain, forKey: .strain)
        try c.encodeIfPresent(strainSource, forKey: .strainSource)
        try c.encodeIfPresent(hrSource, forKey: .hrSource)
        try c.encodeIfPresent(mergedWith, forKey: .mergedWith)
        try c.encodeIfPresent(scoringState, forKey: .scoringState)
    }

    /// What list and day reads keep (API request R16): no route and no heart-rate samples. The detail screen
    /// fetches a route on demand and holds it in memory only (ADR 0005, 0006). The encoding drops both anyway;
    /// this keeps them out of values held in memory too.
    var withoutRouteOrHeartRate: SportActivity {
        var copy = self
        copy.route = nil
        copy.hrSamples = nil
        return copy
    }
}

extension SportActivity: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    /// Times, totals and the platform's fields; of the route, the samples and the notes only whether they're
    /// there. `print`, interpolation, `dump`, `debugPrint` and the debugger show this (design.md §8.3).
    var description: String {
        var parts = ["\(id.uuidString)", sport.rawValue, origin.rawValue, start.ISO8601Format(), "\(Int(movingSec)) s"]
        if let distanceM { parts.append("\(Int(distanceM)) m") }
        if let strain { parts.append("strain \(strain)") }
        if let scoringState { parts.append(scoringState) }
        if route != nil { parts.append("route") }
        if let hrSamples { parts.append("\(hrSamples.count) hr samples") }
        if let notes { parts.append("notes \(notes.count) chars") }
        return "SportActivity(\(parts.joined(separator: ", ")))"
    }

    var debugDescription: String { description }

    var customMirror: Mirror {
        Mirror(self, children: ["id": id, "sport": sport, "origin": origin, "start": start, "end": end,
                                "movingSec": movingSec, "distanceM": distanceM as Any, "ascentM": ascentM as Any,
                                "descentM": descentM as Any, "perceivedEffort": perceivedEffort as Any,
                                "splits": splits as Any, "clientUpdatedAt": clientUpdatedAt, "strain": strain as Any,
                                "strainSource": strainSource as Any, "hrSource": hrSource as Any,
                                "mergedWith": mergedWith as Any, "scoringState": scoringState as Any],
               displayStyle: .struct)
    }
}

/// Legacy draft for local use only. The D480 endpoint rejects this shape. A field the
/// user can clear goes as `null` when it's empty, so the platform clears it; `route`, `hr_samples` and
/// `splits` are left out when there are none, so the platform keeps what it has (API request R19).
struct SportActivityPut: Encodable, Sendable {
    let activity: SportActivity

    init(_ activity: SportActivity) {
        self.activity = activity
    }

    private typealias Keys = SportActivity.CodingKeys

    func encode(to encoder: Encoder) throws {
        let a = activity
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(a.id, forKey: .id)
        // A sport this build doesn't know goes back as it came, unless the user picked one.
        try c.encode(a.unknownSport ?? a.sport.rawValue, forKey: .sport)
        try c.encode(a.unknownOrigin ?? a.origin.rawValue, forKey: .origin)
        try c.encode(a.start, forKey: .start)
        try c.encode(a.end, forKey: .end)
        try c.encode(a.movingSec, forKey: .movingSec)
        // Editable: an empty one is sent as null.
        try c.encode(a.distanceM, forKey: .distanceM)
        try c.encode(a.ascentM, forKey: .ascentM)
        try c.encode(a.descentM, forKey: .descentM)
        try c.encode(a.perceivedEffort, forKey: .perceivedEffort)
        try c.encode(a.notes, forKey: .notes)
        // Measured or sent once: left out when there are none.
        try c.encodeIfPresent(a.splits, forKey: .splits)
        try c.encodeIfPresent(a.route, forKey: .route)
        try c.encodeIfPresent(a.hrSamples, forKey: .hrSamples)
        try c.encode(a.clientUpdatedAt, forKey: .clientUpdatedAt)
    }
}

/// The body of `PUT /v1/sleep/manual/{day}`: a night the user added ("Add sleep").
struct ManualSleepPut: Codable, Hashable, Sendable {
    let bed: Date
    let wake: Date
}

// MARK: - Helpers

extension KeyedDecodingContainer {
    /// Decodes an optional Int that may be sent as a JSON float (e.g. 82.0). A number outside Int's range (`1e20`)
    /// throws like a wrong type does: `Int(_:)` would trap on it.
    func decodeLenientInt(_ key: Key) throws -> Int? {
        if let i = try? decodeIfPresent(Int.self, forKey: key) { return i }
        guard let d = try decodeIfPresent(Double.self, forKey: key) else { return nil }
        guard let i = Int(exactly: d.rounded()) else {
            throw DecodingError.dataCorruptedError(forKey: key, in: self, debugDescription: "\(d) is outside Int's range")
        }
        return i
    }

    /// A day count that gates a band: an exact whole non-negative number or `nil`. Unlike `decodeLenientInt` it never
    /// rounds (`20.5` must not become 21 and unlock a band), and a negative, fractional, out-of-range or wrongly typed
    /// value is `nil` without throwing, so it costs only itself.
    func decodeExactCount(_ key: Key) -> Int? {
        if let i = try? decodeIfPresent(Int.self, forKey: key) { return i >= 0 ? i : nil }
        guard let d = try? decodeIfPresent(Double.self, forKey: key), d >= 0, let i = Int(exactly: d) else {
            return nil
        }
        return i
    }
}

// MARK: - Nutrition catalog (API.md → Nutrition)

struct NutritionFoodSearch: Encodable, Hashable {
    let query: String
    var language: String?
    var market: String?
    var limit: Int?
    var offset: Int?
}

struct NutritionFoodMatch: Decodable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let brand: String
    let type: String
    let quality: String
    var subtitle: String?
    var defaultPortion: NutritionCatalogSelection?
    var lastUsedPortion: NutritionCatalogSelection?
    var referencePortion: NutritionCatalogSelection?
    var favorited: Bool?
}

/// A measured catalog selection with optional nutrient preview, also used for account-specific reuse.
struct NutritionCatalogSelection: Codable, Hashable, Sendable {
    var portionId: UUID?
    let quantity: Double
    let unit: String
    var label: String?
    var shortLabel: String?
    var gramWeight: Double?
    var volumeMl: Double?
    var kcal: Double?
    var proteinG: Double?
    var carbsG: Double?
    var fatG: Double?
}

struct NutritionFoodSearchPage: Decodable, Equatable {
    let foods: [NutritionFoodMatch]
    let nextOffset: Int?
}

struct NutritionBarcodeQuery: Encodable, Hashable {
    let barcode: String
    var market: String?
}

struct NutritionBarcodeResult: Decodable, Equatable {
    let gtin: String
    let matches: [NutritionFoodMatch]
    let conflicted: Bool
    let truncated: Bool
}

struct NutritionFoodName: Decodable, Equatable {
    let language: String
    let label: String
    let alias: Bool
}

struct NutritionFoodSource: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let provider: String
    let externalId: String
    let datasetVersion: String
    let sourceUrl: String
    let licenseIdentifier: String
    let sourceUpdatedAt: Date?
    var attribution: String?
}

struct NutritionFoodPortion: Decodable, Equatable, Identifiable {
    let id: UUID
    let sourceId: UUID
    let label: String
    let labels: [String: String]?
    let quantity: Double
    let unit: String
    let weightG: Double?
    let volumeMl: Double?
    let estimated: Bool
    var portionKey: String?
    var shortLabelEn: String?
    var shortLabelDe: String?
    var isDefault: Bool?
    var sortOrder: Int?
}

struct NutritionFoodNutrient: Decodable, Equatable {
    let code: String
    let amount: Double
    let unit: String
    let referenceAmount: Double
    let referenceUnit: String
    let sourceId: UUID
    let method: String
    let quality: String
}

struct NutritionFoodDetail: Decodable, Equatable, Identifiable {
    let id: UUID
    let name: String
    let brand: String
    let type: String
    let quality: String
    let densityGMl: Double?
    let qualityProfile: NutritionQualityProfile?
    let names: [NutritionFoodName]
    let sources: [NutritionFoodSource]
    let portions: [NutritionFoodPortion]
    let nutrients: [NutritionFoodNutrient]
    var subtitle: String?
    var defaultPortion: NutritionCatalogSelection?
    var lastUsedSelection: NutritionCatalogSelection?
    var referencePortion: NutritionCatalogSelection?
    var favorited: Bool?
}

// MARK: Direct wearable connections

struct DirectConnectionsResponse: Decodable, Sendable {
    let connections: [DirectConnection]
    let available: [DirectConnectionOffer]
    let providers: [DirectConnectionProvider]
}

struct DirectConnectionProvider: Decodable, Sendable {
    let provider: String
    let availability: String
}

struct DirectConnection: Decodable, Sendable {
    let provider: String
    let status: String
    let connectedAt: Date
    let lastDataAt: Date?
    let provides: [String]
    let history: String
    var deliveries: ConnectionDeliveries?
}

struct ConnectionDeliveries: Decodable, Sendable {
    let state: String
    let kinds: [DeliveryKindState]
    let lastAppliedAt: Date?
}

struct DeliveryKindState: Decodable, Sendable {
    let kind: String
    let state: DeliveryState
    let at: Date
}

enum DeliveryState: String, Decodable, Sendable {
    case pending, processing, held, failed, applied

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = DeliveryState(rawValue: raw) ?? .pending
    }
}

struct DirectConnectionOffer: Decodable, Sendable {
    let provider: String
    let provides: [String]
    let history: String
    let accepting: Bool
}

struct DirectConnectionStart: Decodable, Sendable {
    let authorizeUrl: URL
    let expiresAt: Date
}

struct DirectConnectionConfirmation: Encodable, Sendable {
    let ticket: String
}

struct DirectConnectionDeleted: Decodable, Sendable {
    let status: String
    let deregistered: Bool?
    let dataDeleted: Bool
}

// MARK: - Meal recognition from a photo (D370–D374)

enum AIConsentChoice: String, Codable, Sendable {
    case granted, declined
}

enum AIConsentPurpose: String, Codable, Sendable {
    case coach
    case mealPhoto = "meal_photo"
}

struct AIConsentPost: Encodable, Sendable {
    let choice: AIConsentChoice
    let policyVersion: String
    let appVersion: String
    /// A grant sends the purpose's revision as read when the user was asked.
    var revision: String? = nil
    /// Omitting the purpose selects the server's default, coach.
    var purpose: AIConsentPurpose? = nil

    private enum CodingKeys: String, CodingKey { case choice, policyVersion, appVersion, revision, purpose }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(choice, forKey: .choice)
        try c.encode(policyVersion, forKey: .policyVersion)
        try c.encode(appVersion, forKey: .appVersion)
        try c.encodeIfPresent(revision, forKey: .revision)
        try c.encodeIfPresent(purpose, forKey: .purpose)
    }
}

struct AIConsentState: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let granted = AIConsentState(rawValue: "granted")
    static let declined = AIConsentState(rawValue: "declined")
}

struct AIConsentPurposeState: Codable, Hashable, Sendable {
    /// Nil until the user answers for this purpose.
    let choice: AIConsentState?
    let policyVersion: String?
    let decidedAt: Date?
    let revision: String
}

enum NutritionRecognitionInputMethod: String, Codable, Sendable {
    case photoCapture = "photo_capture"
    case photoImport = "photo_import"
}

struct NutritionRecognitionState: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let ready = NutritionRecognitionState(rawValue: "ready")
    static let noFood = NutritionRecognitionState(rawValue: "no_food")
    static let failed = NutritionRecognitionState(rawValue: "failed")
    static let expired = NutritionRecognitionState(rawValue: "expired")
    static let confirmed = NutritionRecognitionState(rawValue: "confirmed")
    static let discarded = NutritionRecognitionState(rawValue: "discarded")
}

struct NutritionRecognitionFailureReason: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let unclear = NutritionRecognitionFailureReason(rawValue: "unclear")
    static let invalidAnswer = NutritionRecognitionFailureReason(rawValue: "invalid_answer")
    static let timeout = NutritionRecognitionFailureReason(rawValue: "timeout")
    static let providerError = NutritionRecognitionFailureReason(rawValue: "provider_error")
}

struct NutritionRecognitionGeneratedBy: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let ai = NutritionRecognitionGeneratedBy(rawValue: "ai")
}

struct NutritionItemKind: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let food = NutritionItemKind(rawValue: "food")
    static let drink = NutritionItemKind(rawValue: "drink")
}

struct NutritionRecognitionUnit: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let g = NutritionRecognitionUnit(rawValue: "g")
    static let ml = NutritionRecognitionUnit(rawValue: "ml")
    static let l = NutritionRecognitionUnit(rawValue: "l")
    static let glass = NutritionRecognitionUnit(rawValue: "glass")
    static let cup = NutritionRecognitionUnit(rawValue: "cup")
    static let piece = NutritionRecognitionUnit(rawValue: "piece")
    static let slice = NutritionRecognitionUnit(rawValue: "slice")
    static let tbsp = NutritionRecognitionUnit(rawValue: "tbsp")
    static let tsp = NutritionRecognitionUnit(rawValue: "tsp")
    static let bowl = NutritionRecognitionUnit(rawValue: "bowl")
    static let plate = NutritionRecognitionUnit(rawValue: "plate")
    static let portion = NutritionRecognitionUnit(rawValue: "portion")
}

struct NutritionRecognitionConfidence: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let low = NutritionRecognitionConfidence(rawValue: "low")
    static let medium = NutritionRecognitionConfidence(rawValue: "medium")
    static let high = NutritionRecognitionConfidence(rawValue: "high")
}

struct NutritionMatchBasis: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let name = NutritionMatchBasis(rawValue: "name")
    static let alias = NutritionMatchBasis(rawValue: "alias")
    static let language = NutritionMatchBasis(rawValue: "language")
    static let market = NutritionMatchBasis(rawValue: "market")
    static let favorite = NutritionMatchBasis(rawValue: "favorite")
    static let recent = NutritionMatchBasis(rawValue: "recent")
    static let personal = NutritionMatchBasis(rawValue: "personal")
}

struct NutritionRecognitionCandidate: Codable, Hashable, Sendable {
    let foodId: UUID
    let name: String
    let brand: String
    let matchConfidence: NutritionRecognitionConfidence
    let matchBasis: [NutritionMatchBasis]
    /// The catalog's preview, with nil when the amount cannot be mapped to this food.
    let proposedPortion: NutritionCatalogSelection?
}

struct NutritionRecognitionItem: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let label: String
    let kind: NutritionItemKind
    let quantity: Double?
    let unit: NutritionRecognitionUnit?
    let assumptions: [String]
    let alternatives: [String]
    let recognitionConfidence: NutritionRecognitionConfidence
    let portionConfidence: NutritionRecognitionConfidence
    let candidates: [NutritionRecognitionCandidate]
}

struct NutritionRecognitionDraft: Codable, Hashable, Identifiable, Sendable {
    /// The saved meal uses this ID as its client request ID.
    let id: UUID
    let state: NutritionRecognitionState
    let failureReason: NutritionRecognitionFailureReason?
    // Tombstones clear all five request echoes.
    let inputMethod: String?
    let consumedAt: Date?
    let timezone: String?
    let mealType: String?
    let language: String?
    let items: [NutritionRecognitionItem]
    let clarifications: [String]
    let generatedBy: NutritionRecognitionGeneratedBy?
    let model: String?
    let generatedAt: Date?
    let createdAt: Date
    let expiresAt: Date
    let mealId: UUID?
}

struct NutritionRecognitionImagePost: Encodable, Sendable {
    let clientRequestId: UUID
    let inputMethod: NutritionRecognitionInputMethod
    let consumedAt: Date
    let timezone: String
    let mealType: String
    let language: String
    var market: String? = nil
    let aiConsentRevision: String
    /// One upright, metadata-free JPEG. JSONEncoder writes padded standard base64.
    let image: Data
}

struct NutritionRecognitionConfirmItem: Encodable, Sendable {
    /// Nil for an item added by the user.
    var draftItemId: UUID? = nil
    let foodId: UUID
    let quantity: Double
    let unit: String
    var portionId: UUID? = nil
    var language: String? = nil

    private enum CodingKeys: String, CodingKey { case draftItemId, foodId, quantity, unit, portionId, language }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(draftItemId, forKey: .draftItemId)
        try c.encode(foodId, forKey: .foodId)
        try c.encode(quantity, forKey: .quantity)
        try c.encode(unit, forKey: .unit)
        try c.encodeIfPresent(portionId, forKey: .portionId)
        try c.encodeIfPresent(language, forKey: .language)
    }
}

struct NutritionRecognitionConfirm: Encodable, Sendable {
    let items: [NutritionRecognitionConfirmItem]
    var consumedAt: Date? = nil
    var timezone: String? = nil
    var mealType: String? = nil
    var name: String? = nil
    var notes: String? = nil

    private enum CodingKeys: String, CodingKey { case items, consumedAt, timezone, mealType, name, notes }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(items, forKey: .items)
        try c.encodeIfPresent(consumedAt, forKey: .consumedAt)
        try c.encodeIfPresent(timezone, forKey: .timezone)
        try c.encodeIfPresent(mealType, forKey: .mealType)
        try c.encodeIfPresent(name, forKey: .name)
        try c.encodeIfPresent(notes, forKey: .notes)
    }
}

// MARK: - Nutrition diary and coaching (API.md → Nutrition)

struct NutritionQualityProfile: Codable, Equatable, Sendable {
    var nonStarchyVegetableFraction: Double?
    var wholeFruitFraction: Double?
    var nutsLegumesFraction: Double?
    var redProcessedMeatFraction: Double?
    var sugaryDrink: Bool?
}

struct NutritionNutrientWrite: Encodable, Sendable {
    let code: String
    let amount: Double
    let unit: String
    let referenceAmount: Double
    let referenceUnit: String
}

struct NutritionCustomFood: Encodable, Sendable {
    let clientRequestId: UUID
    let name: String
    let brand: String
    let nutrients: [NutritionNutrientWrite]
    let qualityProfile: NutritionQualityProfile?
}

struct NutritionFoodSubmission: Codable, Sendable {
    let foodId: UUID
    let status: String
}

struct NutritionMealSelection: Codable, Equatable, Sendable {
    var itemId: UUID?
    var foodId: UUID?
    var quantity: Double?
    var unit: String?
    var portionId: UUID?
    var language: String?
}

struct NutritionMealWrite: Codable, Equatable, Sendable {
    let clientRequestId: UUID
    let consumedAt: Date
    let timezone: String
    let mealType: String
    let inputMethod: String
    let name: String
    let notes: String
    let items: [NutritionMealSelection]

    init(clientRequestId: UUID, consumedAt: Date, timezone: String, mealType: String, inputMethod: String,
         name: String, notes: String, items: [NutritionMealSelection]) {
        self.clientRequestId = clientRequestId
        // The API and draft store encode whole seconds. Use that precision for retry comparisons too.
        self.consumedAt = Date(timeIntervalSince1970: consumedAt.timeIntervalSince1970.rounded(.down))
        self.timezone = timezone
        self.mealType = mealType
        self.inputMethod = inputMethod
        self.name = name
        self.notes = notes
        self.items = items
    }
}

struct NutritionMealPatch: Encodable, Sendable {
    let revision: Int
    var consumedAt: Date?
    var timezone: String?
    var mealType: String?
    var name: String?
    var notes: String?
    var items: [NutritionMealSelection]?
}

struct NutritionSnapshot: Codable, Sendable {
    let amount: Double
    let unit: String
    let sourceId: UUID
    var referenceAmount: Double?
    var referenceUnit: String?
    var method: String?
    var quality: String?
}

struct NutritionMealItem: Codable, Identifiable, Sendable {
    let id: UUID
    let foodId: UUID?
    let foodName: String
    let brand: String
    let quantity: Double
    let unit: String
    let portionId: UUID?
    let weightG: Double?
    let nutrients: [String: NutritionSnapshot]
    let qualityProfile: NutritionQualityProfile?
    var volumeMl: Double?
    var sources: [NutritionFoodSource]?
    var calculationVersion: Int?
    var createdAt: Date?
    var portionLabel: String?
    var portionShortLabel: String?
}

struct NutritionMeal: Codable, Identifiable, Sendable {
    let id: UUID
    let clientRequestId: UUID
    let consumedAt: Date
    let timezone: String
    let localDate: String
    let mealType: String
    let inputMethod: String
    let name: String
    let notes: String
    let revision: Int
    let items: [NutritionMealItem]
    var createdAt: Date?
    var updatedAt: Date?
}

struct NutritionMealPage: Decodable, Sendable {
    let meals: [NutritionMeal]
    let nextOffset: Int?
}

struct RecognitionMemoryRow: Codable, Sendable {
    let label: String
    let language: String
    let foodId: UUID
    let quantity: Double
    let unit: String
    let portionId: UUID?
    let timesChosen: Int64
    let lastChosenAt: Date
    let createdAt: Date
    // The export preserves the original RFC 3339 precision.
    private let wireTimestamps: (lastChosenAt: String, createdAt: String)?

    enum CodingKeys: String, CodingKey {
        case label, language, foodId, quantity, unit, portionId, timesChosen, lastChosenAt, createdAt
    }

    init(label: String, language: String, foodId: UUID, quantity: Double, unit: String, portionId: UUID?,
         timesChosen: Int64, lastChosenAt: Date, createdAt: Date) {
        self.label = label
        self.language = language
        self.foodId = foodId
        self.quantity = quantity
        self.unit = unit
        self.portionId = portionId
        self.timesChosen = timesChosen
        self.lastChosenAt = lastChosenAt
        self.createdAt = createdAt
        wireTimestamps = nil
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = try c.decode(String.self, forKey: .label)
        language = try c.decode(String.self, forKey: .language)
        foodId = try c.decode(UUID.self, forKey: .foodId)
        quantity = try c.decode(Double.self, forKey: .quantity)
        unit = try c.decode(String.self, forKey: .unit)
        portionId = try c.decode(UUID?.self, forKey: .portionId)
        timesChosen = try c.decode(Int64.self, forKey: .timesChosen)
        lastChosenAt = try c.decode(Date.self, forKey: .lastChosenAt)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        wireTimestamps = (try c.decode(String.self, forKey: .lastChosenAt), try c.decode(String.self, forKey: .createdAt))
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(label, forKey: .label)
        try c.encode(language, forKey: .language)
        try c.encode(foodId.uuidString.lowercased(), forKey: .foodId)
        try c.encode(quantity, forKey: .quantity)
        try c.encode(unit, forKey: .unit)
        try c.encode(portionId?.uuidString.lowercased(), forKey: .portionId)
        try c.encode(timesChosen, forKey: .timesChosen)
        if let wireTimestamps {
            try c.encode(wireTimestamps.lastChosenAt, forKey: .lastChosenAt)
            try c.encode(wireTimestamps.createdAt, forKey: .createdAt)
        } else {
            try c.encode(lastChosenAt, forKey: .lastChosenAt)
            try c.encode(createdAt, forKey: .createdAt)
        }
    }
}

struct RecognitionCorrectionContribution: Codable, Sendable {
    let weekStart: String
    let label: String
    let language: String
    let outcome: String
}

/// A saved food favourite in the account's data export (D284).
struct NutritionFavorite: Codable, Sendable {
    let foodId: UUID
    let foodName: String
    let favoritedAt: Date
    // Keep the server timestamp's original RFC 3339 precision in the shared file.
    private let wireFavoritedAt: String

    enum CodingKeys: String, CodingKey { case foodId, foodName, favoritedAt }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        foodId = try c.decode(UUID.self, forKey: .foodId)
        foodName = try c.decode(String.self, forKey: .foodName)
        favoritedAt = try c.decode(Date.self, forKey: .favoritedAt)
        wireFavoritedAt = try c.decode(String.self, forKey: .favoritedAt)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(foodId.uuidString.lowercased(), forKey: .foodId)
        try c.encode(foodName, forKey: .foodName)
        try c.encode(wireFavoritedAt, forKey: .favoritedAt)
    }
}

struct NutritionMealExportPage: Decodable, Sendable {
    static let pageSize = 25
    let meals: [NutritionMeal]
    let nextAfter: UUID?
    var recognitionMemory: [RecognitionMemoryRow]? = nil
    var recognitionCorrectionContributions: [RecognitionCorrectionContribution]? = nil
    var favorites: [NutritionFavorite]? = nil
}

struct NutritionTotal: Decodable, Sendable {
    let knownSubtotal: Double
    let unit: String
    let knownItems: Int
    let completeForLoggedItems: Bool
}

struct NutritionMealGlucose: Decodable, Identifiable, Sendable {
    var id: UUID { mealId }
    let mealId: UUID
    let windowEnd: Date
    let sampleCount: Int
    let baselineMgDl: Double
    let peakDeltaMgDl: Double
    let iaucMgDlMin: Double
    let endDeltaMgDl: Double
    let peakScore: Double
    let aucScore: Double
    let recoveryScore: Double
    let glucoseScore: Double
}

/// Component keys are matched against the published labels. A null value stays unknown.
struct NutritionComponents: Decodable, Sendable {
    private let scores: [String: Double?]

    init(from decoder: Decoder) throws {
        scores = try decoder.singleValueContainer().decode([String: Double?].self)
    }

    subscript(_ key: String) -> Double? {
        // A dictionary decodes dynamic keys literally, including the nutrient units.
        scores[key] ?? nil
    }
}

struct NutritionDaily: Decodable, Identifiable, Sendable {
    var id: String { localDate }
    let localDate: String
    let mealCount: Int
    let itemCount: Int
    let nutrients: [String: NutritionTotal]
    let scoreVersion: String
    let nutritionScore: Double?
    let qualityScore: Double?
    let glucoseScore: Double?
    let breakdown: NutritionComponents
    let mealGlucoseScores: [NutritionMealGlucose]
    let chrononutritionPenalty: Double
    let n2r: NutritionRecoveryScore?
}

struct NutritionGoals: Codable, Sendable {
    let revision: Int
    let targets: [String: Double]
}

struct NutritionGlucoseReading: Codable, Equatable, Sendable {
    let timestamp: Date
    let glucoseMgDl: Double
}

struct NutritionGlucoseBatch: Codable, Sendable {
    let samples: [NutritionGlucoseReading]
}

struct NutritionRecoveryProfile: Codable, Equatable, Sendable {
    var bodyMassKg: Double
    var sex: String
    var sweatRateLPerH: Double?
    var sweatNaMgPerL: Double?
    var caffeineHalfLifeH: Double?
    var expectedBedtime: String
    var nextWorkoutStartAt: Date?
}

struct NutritionRecoveryBudget: Decodable, Sendable {
    let strain: String
    let workoutMinutes: Double?
    let energyTargetKcal: Double
    let workoutEnergyKcal: Double?
    let carbTargetG: Double
    let sweatSodiumMg: Double?
    let sodiumExemptionMg: Double?
    let postWorkoutCarbBudgetG: Double?
}

struct NutritionRecoveryScore: Decodable, Sendable {
    let version: String
    let n2rScore: Double?
    let qualityScore: Double?
    let components: NutritionComponents?
    let glucoseScore: Double?
    let budget: NutritionRecoveryBudget
    let loggedKcal: Double?
    let loggedCarbG: Double?
    let loggedCarbComplete: Bool?
    let coveredCarbG: Double?
    let coveredAddedSugarG: Double?
    let netAddedSugarG: Double?
    let omega3DepotMg: Double?
    let fuelMultiplier: Double
    let alcoholGKg: Double?
    let alcoholPenalty: Double?
    let caffeineBedMg: Double?
    let effectiveCaffeineHalfLifeH: Double?
    let caffeinePenalty: Double?
    let lateMealPenalty: Double?
    let autonomicPenalty: Double?
    let bedtime: Date?
    let tags: [String]

    private enum CodingKeys: String, CodingKey {
        case version, n2rScore, qualityScore, components, glucoseScore, budget, loggedKcal, loggedCarbG, loggedCarbComplete
        case coveredCarbG, coveredAddedSugarG, netAddedSugarG, omega3DepotMg, fuelMultiplier
        case alcoholGKg, alcoholPenalty, caffeineBedMg, effectiveCaffeineHalfLifeH, caffeinePenalty, lateMealPenalty, autonomicPenalty, bedtime, tags
    }
}

struct NutritionMorningBiometrics: Decodable, Sendable {
    let wakeDate: String
    let lnRmssd7dMean: Double?
    let lnRmssd7dSd: Double?
    let lnRmssd7dCv: Double?
    let swc: Double?
    let lnRmssdDelta: Double?
    let rhrDelta: Double?
    let change: String

    /// The server reports a difference of natural logs. Convert it to the relative change in RMSSD.
    var relativeHRVPercent: Double? {
        guard let lnRmssdDelta else { return nil }
        let percent = expm1(lnRmssdDelta) * 100
        return percent.isFinite ? percent : nil
    }

    private enum CodingKeys: String, CodingKey {
        case wakeDate, lnRmssd7dMean = "lnRmssd7DMean", lnRmssd7dSd = "lnRmssd7DSd", lnRmssd7dCv = "lnRmssd7DCv"
        case swc, lnRmssdDelta, rhrDelta, change
    }
}

struct NutritionGuidanceCard: Decodable, Sendable {
    let code: String
    let actions: [String]
    let targets: [String: Double]?
    let foods: [NutritionFoodMatch]
}

struct NutritionGuidance: Decodable, Sendable {
    let localDate: String
    let score: NutritionRecoveryScore?
    let morningBiometrics: NutritionMorningBiometrics?
    let cards: [NutritionGuidanceCard]
}

enum NutritionTrainingGoal: String, Codable, CaseIterable, Identifiable, Sendable {
    case hypertrophy = "HYPERTROPHY"
    case marathon = "MARATHON"
    case cyclingRace = "CYCLING_RACE"
    case recomposition = "FAT_LOSS_RECOMP"

    var id: Self { self }
}

struct NutritionGoalProfile: Codable, Equatable, Sendable {
    var goal: NutritionTrainingGoal
    var raceDate: String?
    var heightCm: Double
    var bodyFatPct: Double?
    var ftpW: Double?
    var hrMax: Double?
    var hrRest: Double?
    var gutTrained: Bool
    var recreational: Bool
    var sweatNaMgPerL: Double?
    var goalAdjustment: Double?
    var trainLow: Bool
    /// Opaque version used for conditional writes (D381). Older servers omit it.
    var version: String? = nil
}

enum GoalProfilePrecondition: Equatable, Sendable {
    case unconditional
    case ifMatch(String)
    case ifAbsent

    init(replacing profile: NutritionGoalProfile?) {
        if let profile {
            self = profile.version.map(Self.ifMatch) ?? .unconditional
        } else {
            self = .ifAbsent
        }
    }
}

/// A conditional goal-profile write that the server refused (D381).
struct GoalProfilePreconditionFailed: Decodable, Error {
    enum Current: Equatable, Sendable {
        /// Read access was unavailable when the write was refused.
        case omitted
        /// The account can read the profile, and none exists.
        case missing
        case profile(NutritionGoalProfile)
    }

    let error: String
    let code: APIErrorCode
    let requestId: String?
    let current: Current

    private enum CodingKeys: String, CodingKey { case error, code, requestId, current }

    init(error: String, requestId: String? = nil, current: Current) {
        self.error = error
        code = .preconditionFailed
        self.requestId = requestId
        self.current = current
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        error = try container.decode(String.self, forKey: .error)
        code = try container.decode(APIErrorCode.self, forKey: .code)
        requestId = try container.decodeIfPresent(String.self, forKey: .requestId)
        if !container.contains(.current) {
            current = .omitted
        } else if try container.decodeNil(forKey: .current) {
            current = .missing
        } else {
            current = .profile(try container.decode(NutritionGoalProfile.self, forKey: .current))
        }
    }
}

struct NutritionPlannedSession: Codable, Sendable {
    let startAt: Date
    let sportType: String
    let durationMin: Double
    let classification: String

    private enum CodingKeys: String, CodingKey {
        case startAt, sportType, durationMin
        case classification = "class"
    }
}

struct NutritionCoachingFeedback: Codable, Sendable {
    var intakeComplete = false
    var isFastingDay = false
    var plannedSession: NutritionPlannedSession?
    var workoutMinutes: Double?
    var preWorkoutMassKg: Double?
    var postWorkoutMassKg: Double?
    var fluidDuringWorkoutL: Double?
    var urineDuringWorkoutL: Double?
    var sweatPatchNaMgPerL: Double?
    var intraWorkoutCarbsG: Double?
    var giDistress: Double?
    var rpe: Double?
    var fatigue: Double?
    var measuredRmrKcal: Double?
    var cycleWaterKg: Double?
    var reportedOvernightConfounder: Bool?
    var trackedCycles: Int?

    private enum CodingKeys: String, CodingKey {
        case intakeComplete, isFastingDay, plannedSession, workoutMinutes, preWorkoutMassKg, postWorkoutMassKg
        case fluidDuringWorkoutL, urineDuringWorkoutL, sweatPatchNaMgPerL, intraWorkoutCarbsG
        case giDistress = "giDistress010", rpe = "rpe010", fatigue = "fatigue010"
        case measuredRmrKcal, cycleWaterKg, reportedOvernightConfounder, trackedCycles
    }

    // The three scales have numeric path segments. Encode using their literal contract keys.
    private enum ScaleKeys: String, CodingKey {
        case giDistress = "gi_distress_0_10", rpe = "rpe_0_10", fatigue = "fatigue_0_10"
    }

    func encode(to encoder: Encoder) throws {
        var data = encoder.container(keyedBy: CodingKeys.self)
        try data.encode(intakeComplete, forKey: .intakeComplete)
        try data.encode(isFastingDay, forKey: .isFastingDay)
        try data.encodeIfPresent(plannedSession, forKey: .plannedSession)
        try data.encodeIfPresent(workoutMinutes, forKey: .workoutMinutes)
        try data.encodeIfPresent(preWorkoutMassKg, forKey: .preWorkoutMassKg)
        try data.encodeIfPresent(postWorkoutMassKg, forKey: .postWorkoutMassKg)
        try data.encodeIfPresent(fluidDuringWorkoutL, forKey: .fluidDuringWorkoutL)
        try data.encodeIfPresent(urineDuringWorkoutL, forKey: .urineDuringWorkoutL)
        try data.encodeIfPresent(sweatPatchNaMgPerL, forKey: .sweatPatchNaMgPerL)
        try data.encodeIfPresent(intraWorkoutCarbsG, forKey: .intraWorkoutCarbsG)
        try data.encodeIfPresent(measuredRmrKcal, forKey: .measuredRmrKcal)
        try data.encodeIfPresent(cycleWaterKg, forKey: .cycleWaterKg)
        try data.encodeIfPresent(reportedOvernightConfounder, forKey: .reportedOvernightConfounder)
        try data.encodeIfPresent(trackedCycles, forKey: .trackedCycles)
        var scales = encoder.container(keyedBy: ScaleKeys.self)
        try scales.encodeIfPresent(giDistress, forKey: .giDistress)
        try scales.encodeIfPresent(rpe, forKey: .rpe)
        try scales.encodeIfPresent(fatigue, forKey: .fatigue)
    }
}

struct NutritionFuelingPlan: Decodable, Sendable {
    let carbMinGPerH: Double
    let carbMaxGPerH: Double
    let glucoseFructoseRatio: String?
    let preRaceMinG: Double?
    let preRaceMaxG: Double?
    let postWorkoutFluidsL: Double?
    let sweatSodiumMg: Double?
}

struct NutritionEnergyAvailability: Decodable, Sendable {
    let state: String
    let energyKcalPerKgFfm: Double?
    let carbsGPerKg: Double?
    let markers: [String]?
}

struct NutritionCoachingPlan: Decodable, Sendable {
    let energyTargetKcal: Double
    let proteinTargetG: Double
    let carbTargetG: Double
    let fatTargetG: Double
    let netExerciseKcal: Double
    let sessionClass: String
    let deficitSuspended: Bool
    let trainLow: Bool
    let fueling: NutritionFuelingPlan?
    let availability: NutritionEnergyAvailability
}

struct NutritionTrainingLoad: Decodable, Sendable {
    let acute7d: Double
    let chronic28dWeekly: Double
    let acwr: Double?
    let tsb: Double

    private enum CodingKeys: String, CodingKey {
        case acute7d = "acute7D"
        case chronic28dWeekly = "chronic28DWeekly"
        case acwr, tsb
    }
}

struct NutritionBriefing: Decodable, Sendable {
    let localDate: String
    let plan: NutritionCoachingPlan?
    let readiness: String
    let readinessDisplay: String?
    let recovery: RecoveryStatus?
    var displayedReadiness: String { readinessDisplay ?? readiness }
    let readinessReasons: [String]
    let trainingLoad: NutritionTrainingLoad
    let n2r: NutritionRecoveryScore?
    let yesterdayN2r: NutritionRecoveryScore?
    let morningBiometrics: NutritionMorningBiometrics?
    let cards: [NutritionGuidanceCard]

    private enum CodingKeys: String, CodingKey {
        case localDate, plan, readiness, readinessDisplay, recovery, readinessReasons, trainingLoad, n2r, morningBiometrics, cards
        case yesterdayN2r = "yesterdayN2R"
    }
}
