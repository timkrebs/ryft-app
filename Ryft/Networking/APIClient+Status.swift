import Foundation

extension APIClient {
    /// `GET /v1/me/status` (API.md → the status switch, D332): today's status and **every** stored period. Outside the beta
    /// gate (never `invite_required`) and answered whatever the flag, so a stored status can always be seen. A `404`
    /// without a `code` is a server that doesn't serve the route yet (`isEndpointMissing`): hide the switch.
    ///
    /// Reports no gate (review A6): a gate is the account's and `GET /v1/me/sync` reports it; a read made for Profile's
    /// switch or the data export must not close every upload gate or put up the consent screen on its own. The failure
    /// still reaches Sync details, and the caller sees the `403` with its code.
    func status() async throws -> StatusState {
        let answer = try await exchange("GET", path: "/v1/me/status", body: Optional<Int>.none, reportsGates: false)
        return try Self.decode(StatusState.self, from: answer)
    }

    /// `PUT /v1/me/status`: paints `[from, until]` with the status (`normal`: "no status"), answers the new state. The same
    /// body twice leaves the same periods, so a retry is safe. `404` without a `code` for a status other than `normal`
    /// while `today.recommendation` is off (hide the switch, drop nothing local); `403 consent_required` for a status
    /// other than `normal` without a consent that names it (show the consent screen); `422` outside the date limits.
    ///
    /// Reports no gate (design note K1, the `patchMe` body-details precedent): its `403 consent_required` asks for a consent
    /// that names the status, not for the policy in force, so it must never reach `APIStatus.observe` and close every upload
    /// gate. The caller maps it (`ConsentState.statusConsentCanHelp`); `invite_required` is learned from `GET /v1/me/sync`.
    func putStatus(_ body: StatusPut) async throws -> StatusState {
        let answer = try await exchange("PUT", path: "/v1/me/status", body: body, reportsGates: false)
        return try Self.decode(StatusState.self, from: answer)
    }

    /// `DELETE /v1/me/status`: `204`, removes every stored period. Idempotent, outside the beta gate, whatever the flag.
    func deleteStatus() async throws {
        // Reports gates: never refused for consent (removing needs none, D316), so any gate code here is the account's.
        _ = try await data("DELETE", path: "/v1/me/status", body: Optional<Int>.none)
    }
}
