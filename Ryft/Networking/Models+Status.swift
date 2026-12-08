// The status switch (D332; RFT-171). Mirrors `docs/API.md` -> `GET` · `PUT` · `DELETE /v1/me/status`, served behind
// `flags["today.recommendation"]` (platform PR #287). Decoded with the shared decoder (`APIClient.jsonDecoder`: snake_case
// keys, RFC3339 dates).
//
// A status says something about the user's health. Which one the user chose is never logged or sent to analytics;
// analytics records only that a status was set (`coach_action` with `status_set`). `DailyScore` never writes it back
// (see `DailyScore.athleteStatus`); `TrendSeries` does, because Insights paints from its cache, and
// `Repository.forgetStatusMarks()` strips the cached marks when the confirmed grant changes (design note K2, §3.4).
//
// Responses are OPEN (`AthleteStatus` keeps whatever arrived, like `CoachOpenCode`; an unknown value shows like
// `on_break`), the request is CLOSED (`StatusInput`: another value is a `422`).
import Foundation

// MARK: - The status

/// `StatusState.status`, `StatusPeriod.status`, `DailyScore.athleteStatus`: OPEN in responses. An unknown value shows
/// like `on_break` (hide the target, mark the day): use `resolved`. `StatusPeriod.status` is never `normal`.
struct AthleteStatus: CoachOpenCode {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let normal = AthleteStatus(rawValue: "normal")
    static let sick = AthleteStatus(rawValue: "sick")
    static let injured = AthleteStatus(rawValue: "injured")
    static let travelling = AthleteStatus(rawValue: "travelling")
    static let onBreak = AthleteStatus(rawValue: "on_break")

    static let known: [AthleteStatus] = [.normal, .sick, .injured, .travelling, .onBreak]

    var isKnown: Bool { Self.known.contains(self) }

    /// No status is set (anything else hides the strain target and marks the day).
    var isNormal: Bool { self == .normal }

    /// The status to show: this one when the app knows it, else `on_break` (API.md). The raw value stays on `self`.
    var resolved: AthleteStatus { isKnown ? self : .onBreak }
}

/// The body's status, `StatusPut.status`: CLOSED, five values (`422` for another).
enum StatusInput: String, Codable, CaseIterable, Hashable, Sendable {
    case normal, sick, injured, travelling
    case onBreak = "on_break"

    /// The same status as a response value.
    var status: AthleteStatus { AthleteStatus(rawValue: rawValue) }
}

// MARK: - Responses

/// One stretch of one status: `from` and `until` are local days (`users.tz`), both inclusive; `until: nil` is "until I
/// change it". Periods never overlap.
struct StatusPeriod: Codable, Hashable, Sendable, Identifiable {
    /// Never `normal`.
    let status: AthleteStatus
    /// `YYYY-MM-DD`.
    let from: String
    /// `YYYY-MM-DD`, inclusive; `nil` = open.
    let until: String?
    /// The last write that created or changed this period (a neighbour a write shortened or moved gets that write's time).
    let updatedAt: Date

    /// Periods never overlap, so the first day names one.
    var id: String { from }

    init(status: AthleteStatus, from: String, until: String?, updatedAt: Date) {
        self.status = status
        self.from = from
        self.until = until
        self.updatedAt = updatedAt
    }

    /// Whether `day` (`YYYY-MM-DD`, the account's local day) lies in `[from, until]`. ISO dates order as strings.
    func covers(_ day: String) -> Bool {
        guard day >= from else { return false }
        guard let until else { return true }
        return day <= until
    }
}

/// `GET`, `PUT /v1/me/status`.
struct StatusState: Codable, Hashable, Sendable {
    /// Today's status (the user's local today): `normal` when no period covers today.
    let status: AthleteStatus
    /// The period that covers today; `nil` when `status` is `normal`.
    let current: StatusPeriod?
    /// **Every** stored period, newest `from` first (the user's own health data: nothing is left out).
    let periods: [StatusPeriod]

    init(status: AthleteStatus, current: StatusPeriod?, periods: [StatusPeriod]) {
        self.status = status
        self.current = current
        self.periods = periods
    }

    /// No status today and nothing stored.
    static let empty = StatusState(status: .normal, current: nil, periods: [])

    private enum CodingKeys: String, CodingKey { case status, current, periods }

    /// Tolerant: a period that can't be read is skipped (a list is `[]` when missing), a missing `status` is read from
    /// `current`, else `normal`.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let current = (try? c.decodeIfPresent(StatusPeriod.self, forKey: .current)) ?? nil
        self.current = current
        periods = c.decodeLossyArray(StatusPeriod.self, .periods) ?? []
        status = ((try? c.decodeIfPresent(AthleteStatus.self, forKey: .status)) ?? nil) ?? current?.status ?? .normal
    }
}

// MARK: - Request

/// `PUT /v1/me/status`: paints `[from, until]` with the status (`normal` paints "no status"). The same body twice leaves the
/// same periods, so a retry is safe.
///
/// `from` absent = today; never after today (`422`); at most 30 days back for a status, any earlier day for `normal`.
/// `until` absent = open; not before `from`, at most today + 180 (`422`). Absent and `null` mean the same on the wire; a
/// `nil` here is left out of the body.
struct StatusPut: Codable, Hashable, Sendable {
    let status: StatusInput
    var from: String?
    var until: String?

    init(status: StatusInput, from: String? = nil, until: String? = nil) {
        self.status = status
        self.from = from
        self.until = until
    }
}

// MARK: - On other reads

extension DailyScore {
    /// `athlete_status` as a typed value (`nil` = normal, or the flag is off). Open: use `resolved` to show it.
    var athleteStatusValue: AthleteStatus? { athleteStatus.map(AthleteStatus.init(rawValue:)) }
}
