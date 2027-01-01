import Foundation
import Observation

struct LaunchRefusal: Decodable {
    let code: String
    let scope: String?
    let state: String?
}

/// Keep the refusal separate from the flag cache. Only a fresh config followed by a fresh
/// profile can reopen a blocked queue. Neither a cached config nor an export can do so.
@MainActor @Observable
final class LaunchControls {
    enum Scope: String, Codable { case training, sync, imports, connections }
    // Imports also create exercises and enroll plans through training routes.
    static func resumesImports(_ scopes: Set<Scope>) -> Bool {
        !scopes.isDisjoint(with: [.imports, .training])
    }

    struct Delay: Codable, Equatable {
        let due: Date
        let paused: Bool
    }

    struct Record: Codable, Equatable {
        var blocked = false
        var hard = false
        var waits: [Scope: Delay] = [:]
    }

    private let defaults: UserDefaults?
    private let key: String
    private(set) var record: Record {
        didSet {
            if oldValue != record { defaults?.set(try? JSONEncoder().encode(record), forKey: key) }
        }
    }

    private(set) var inviteRequired: Bool?
    private(set) var soft: String?
    private(set) var needsProfile = false
    private(set) var nextProbe: Date?
    private(set) var revision = 0
    private var lastConfig: Date?
    var locked: Bool { record.blocked || record.hard || needsProfile }
    var nextRetry: Date? { record.waits.values.map(\.due).min() }

    init(defaults: UserDefaults? = nil, account: String = "") {
        self.defaults = defaults
        key = "launch.control.v1." + account
        record = defaults?.data(forKey: key).flatMap { try? JSONDecoder().decode(Record.self, from: $0) } ?? Record()
    }

    func markPresented() {
        if let soft { defaults?.set(true, forKey: "launch.seen." + soft) }
    }

    func dismiss() {
        markPresented()
        soft = nil
    }

    func config(_ config: RemoteConfig, started: Int) {
        guard started == revision, lastConfig.map({ $0 <= config.evaluatedAt }) ?? true else { return }
        lastConfig = config.evaluatedAt
        inviteRequired = config.inviteRequired
        if record.blocked {
            needsProfile = true
            nextProbe = nil
        }
        let policy = config.appUpdate
        switch policy?.state {
        case "hard": record.hard = true
        case "none", "soft", nil: record.hard = false
        default: break
        }
        if policy?.state == "soft", let build = AppInfo.headerBuild(policy?.softMinBuild) {
            if soft != build { soft = defaults?.bool(forKey: "launch.seen." + build) == true ? nil : build }
        } else {
            soft = nil
        }
        revision += 1
    }

    func profileReceived(started: Int) {
        guard started == revision, needsProfile else { return }
        record.blocked = false
        needsProfile = false
        revision += 1
    }

    nonisolated static func scope(_ method: String, _ path: String) -> Scope? {
        if (method == "PUT" || method == "DELETE"), path.hasPrefix("/v1/activities/") { return .training }
        guard method != "GET", method != "DELETE" else { return nil }
        if path == "/v1/sync" || path == "/v1/wearables/healthkit/sync" { return .sync }
        if path.hasPrefix("/v1/sleep/manual/") { return .sync }
        if path == "/v1/train/import" { return .imports }
        if path.hasPrefix("/v1/me/connections/") { return .connections }
        if ["sessions", "plans", "exercises"].contains(where: { path == "/v1/" + $0 || path.hasPrefix("/v1/" + $0 + "/") }) {
            return .training
        }
        return nil
    }

    static func deletionOnly(_ data: Data?) -> Bool {
        guard let data, let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let deleted = json["deleted"] as? [Any], !deleted.isEmpty else { return false }
        return ["samples", "sleep", "workouts"].allSatisfy { json[$0] == nil || (json[$0] as? [Any])?.isEmpty == true }
    }

    func check(_ method: String, _ path: String, body: Data?, compressed: Bool = false, now: Date,
               admittedProbe: Bool = false) throws {
        let scope = Self.scope(method, path)
        if let scope, let wait = record.waits[scope], wait.due > now { throw CancellationError() }
        guard locked else { return }
        if method == "GET" {
            if path == "/v1/config" {
                if record.blocked && !admittedProbe {
                    guard !needsProfile, nextProbe.map({ $0 <= now }) ?? true else { throw CancellationError() }
                    nextProbe = now.addingTimeInterval(3600)
                }
                return
            }
            if path == "/v1/me" { return }
            if ["/v1/me/nutrition-export", "/v1/me/hydration-export", "/v1/coach/decisions", "/v1/coach/notes",
                "/v1/sessions", "/v1/workouts", "/v1/days", "/v1/age", "/v1/me/status", "/v1/recovery/checkins"].contains(path)
                || path.hasPrefix("/v1/sessions/") || path.hasPrefix("/v1/days/") { return }
        }
        if method == "DELETE" || path.hasPrefix("/v1/app-attest/") || path == "/v1/me/apple-authorization" { return }
        if path == "/v1/me/ai-consent", let body, let choice = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
           choice["choice"] as? String == "declined" { return }
        if method == "POST", path == "/v1/sync" || path == "/v1/wearables/healthkit/sync", !record.hard {
            let page = compressed ? body.flatMap { try? Gzip.decompress($0) } : body
            if Self.deletionOnly(page) { return }
        }
        throw CancellationError()
    }

    func refused(_ refusal: LaunchRefusal, status: Int, scope: Scope?, retry: Int?, now: Date, jitter: Double) -> Bool {
        switch (status, refusal.code) {
        case (403, "account_blocked"):
            if !record.blocked || needsProfile { nextProbe = now.addingTimeInterval(3600) }
            record.blocked = true
            needsProfile = false
            revision += 1
        case (403, "update_required"):
            record.hard = true
            revision += 1
        case (503, "maintenance"):
            guard let scope else { return true }
            let due = now.addingTimeInterval(Double(max(1, retry ?? 30)) * (1 + min(0.2, max(0, jitter))))
            if record.waits[scope].map({ $0.due < due }) ?? true {
                record.waits[scope] = Delay(due: due, paused: refusal.state == "paused")
            }
        default: return false
        }
        return true
    }

    func elapsed(at now: Date) -> Set<Scope> {
        let result = Set(record.waits.filter { $0.value.due <= now }.keys)
        for scope in result { record.waits[scope] = nil }
        return result
    }
}
