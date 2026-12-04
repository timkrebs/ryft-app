import Foundation

extension APIClient {
    /// `GET /v1/me/status` (API.md → the status switch, D332): today's status and **every** stored period. Outside the beta
    /// gate (never `invite_required`) and answered whatever the flag, so a stored status can always be seen. A `404`
    /// without a `code` is a server that doesn't serve the route yet (`isEndpointMissing`): hide the switch.
    func status() async throws -> StatusState {
        try await send("GET", path: "/v1/me/status", body: Optional<Int>.none)
    }

    /// `PUT /v1/me/status`: paints `[from, until]` with the status (`normal`: "no status"), answers the new state. The same
    /// body twice leaves the same periods, so a retry is safe. `404` without a `code` for a status other than `normal`
    /// while `today.recommendation` is off (hide the switch, drop nothing local); `403 consent_required` for a status
    /// other than `normal` without a consent that names it (show the consent screen); `422` outside the date limits.
    func putStatus(_ body: StatusPut) async throws -> StatusState {
        try await send("PUT", path: "/v1/me/status", body: body)
    }

    /// `DELETE /v1/me/status`: `204`, removes every stored period. Idempotent, outside the beta gate, whatever the flag.
    func deleteStatus() async throws {
        _ = try await data("DELETE", path: "/v1/me/status", body: Optional<Int>.none)
    }
}
