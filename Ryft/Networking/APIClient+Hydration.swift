import Foundation

protocol HydrationAPI {
    func hydrationTag(id: UUID) async throws -> HydrationTag
    func hydrationTags() async throws -> HydrationTagList
    func putHydrationTag(id: UUID, input: HydrationTagInput) async throws -> HydrationTag
    func restoreHydrationTag(id: UUID, input: HydrationTagInput) async throws -> HydrationTag
    func deleteHydrationTag(id: UUID, revision: Int) async throws
    func createHydrationLog(_ input: HydrationLogInput) async throws -> HydrationLog
    func patchHydrationLog(id: UUID, patch: HydrationLogPatch) async throws -> HydrationLog
    func deleteHydrationLog(id: UUID) async throws
    func hydrationChanges(since: String?, limit: Int) async throws -> HydrationChanges
    func hydrationDaily(date: String) async throws -> HydrationDay
}

extension APIClient: HydrationAPI {
    @TaskLocal static var hydrationDeletionLookup: UUID?

    private static let hydrationCursorCharacters = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    static let hydrationExportPath = "/v1/me/hydration-export"

    func hydrationExport(after cursor: String?, beforeAttempt: @escaping @Sendable () async throws -> Void) async throws -> HydrationExportPage {
        var path = Self.hydrationExportPath
        if let cursor {
            guard let encoded = cursor.addingPercentEncoding(withAllowedCharacters: Self.hydrationCursorCharacters) else {
                throw URLError(.badURL)
            }
            path += "?after=\(encoded)"
        }
        return try await send("GET", path: path, body: Optional<Int>.none, beforeAttempt: beforeAttempt)
    }

    func hydrationTag(id: UUID) async throws -> HydrationTag {
        try await send("GET", path: hydrationTagPath(id), body: Optional<Int>.none)
    }

    func hydrationTags() async throws -> HydrationTagList {
        try await send("GET", path: "/v1/hydration/tags", body: Optional<Int>.none)
    }

    func putHydrationTag(id: UUID, input: HydrationTagInput) async throws -> HydrationTag {
        try await send("PUT", path: hydrationTagPath(id), body: input)
    }

    func restoreHydrationTag(id: UUID, input: HydrationTagInput) async throws -> HydrationTag {
        try await send("POST", path: hydrationTagPath(id) + "/restore", body: input)
    }

    func deleteHydrationTag(id: UUID, revision: Int) async throws {
        _ = try await data("DELETE", path: hydrationTagPath(id) + "?revision=\(revision)", body: Optional<Int>.none)
    }

    func createHydrationLog(_ input: HydrationLogInput) async throws -> HydrationLog {
        try await send("POST", path: "/v1/hydration/logs", body: input)
    }

    func patchHydrationLog(id: UUID, patch: HydrationLogPatch) async throws -> HydrationLog {
        try await send("PATCH", path: hydrationLogPath(id), body: patch)
    }

    func deleteHydrationLog(id: UUID) async throws {
        _ = try await data("DELETE", path: hydrationLogPath(id), body: Optional<Int>.none)
    }

    func hydrationChanges(since: String?, limit: Int) async throws -> HydrationChanges {
        // Encode all reserved characters, including +, which form-style query parsing reads as a space.
        let cursor = since.flatMap { $0.addingPercentEncoding(withAllowedCharacters: Self.hydrationCursorCharacters) }
        let prefix = cursor.flatMap { $0.isEmpty ? nil : "since=\($0)&" } ?? ""
        return try await send("GET", path: "/v1/hydration/changes?\(prefix)limit=\(limit)", body: Optional<Int>.none)
    }

    func hydrationDaily(date: String) async throws -> HydrationDay {
        try await send("GET", path: "/v1/hydration/daily?date=\(date)", body: Optional<Int>.none)
    }

    private func hydrationTagPath(_ id: UUID) -> String { "/v1/hydration/tags/\(id.uuidString.lowercased())" }

    private func hydrationLogPath(_ id: UUID) -> String { "/v1/hydration/logs/\(id.uuidString.lowercased())" }
}
