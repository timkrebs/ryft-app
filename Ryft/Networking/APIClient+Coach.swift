import Foundation

extension APIClient {
    /// `GET /v1/coach/brief[?day=YYYY-MM-DD]` (API.md → Coach — the daily brief), behind `today.recommendation`.
    /// Today never sends `day`: the server picks today, or yesterday's with `stale: true` before the morning input.
    /// `day` is for a later history view (`422` outside today − 13 … today). A `404` without a `code` means the
    /// flag is off for the account or the server doesn't serve the route yet (`isEndpointMissing`): hide the brief.
    func coachBrief(day: String?) async throws -> CoachBrief {
        try await send("GET", path: "/v1/coach/brief" + (day.map { "?day=\($0)" } ?? ""), body: Optional<Int>.none)
    }
}
