// Train endpoints (exercises, plans, sessions): API.md → Train.
import Foundation

/// Result of `PUT /v1/sessions/{id}`.
enum SessionPutResult: Equatable {
    /// `2xx`: stored. Its body isn't read (nothing uses it), so an answer this build can't decode is still delivered
    /// (ADR 0022 §1).
    case saved
    /// `409`: the server holds a newer set; the body is its copy. `requestID`: its `X-Request-ID`, for Details when the
    /// merge rounds run out (O2).
    case conflict(TrainSession, requestID: String? = nil)
}

protocol TrainDataSource {
    func exercises() async throws -> [Exercise]
    /// Same `id` again updates it (safe to retry).
    func createExercise(_ e: Exercise) async throws -> Exercise
    func exerciseHistory(id: UUID) async throws -> ExerciseHistory

    func plans() async throws -> PlansOverview
    func plan(id: UUID) async throws -> Plan
    func savePlan(_ p: Plan) async throws -> Plan
    func deletePlan(id: UUID) async throws
    /// Makes the plan the active one, or resumes it where it stopped if it was paused.
    func enroll(planID: UUID) async throws -> Enrollment
    /// Pauses the active enrolment (also fine when there is none).
    func pauseEnrollment() async throws
    /// `nil` without an active enrolment (`204`).
    func planToday() async throws -> PlanToday?

    func sessions(from: Date, to: Date) async throws -> [SessionSummary]
    func session(id: UUID) async throws -> TrainSession
    func putSession(_ s: TrainSession) async throws -> SessionPutResult
    /// The session with `muscular_trimp`, `strain`, `volume_kg`, `prs` and `workout_id`.
    func completeSession(id: UUID, _ body: SessionComplete) async throws -> TrainSession
    func deleteSession(id: UUID) async throws
}

enum TrainSource {
    /// The platform, or the in-memory mock in demo mode.
    @MainActor static var current: TrainDataSource { AppEnvironment.live.api }
}

extension APIClient: TrainDataSource {
    /// Train's outbox, plan editor and import each supply their own binding and consent checks.
    @TaskLocal static var trainWriteCheck: (@Sendable () async throws -> Void)?

    private static func idPath(_ id: UUID) -> String { id.uuidString.lowercased() }

    /// Archived exercises included (`include_archived=true`, API.md): the outbox needs them as evidence that a custom
    /// exercise is on the platform (a `POST` of an archived one's id un-archives it). The library hides them itself
    /// (`TrainLibrary.refresh`, `TrainStore.exercises`).
    func exercises() async throws -> [Exercise] {
        try await send("GET", path: "/v1/exercises?include_archived=true", body: Optional<Int>.none)
    }

    func createExercise(_ e: Exercise) async throws -> Exercise {
        try await send("POST", path: "/v1/exercises", body: ExerciseInput(e), beforeAttempt: Self.trainWriteCheck)
    }

    func exerciseHistory(id: UUID) async throws -> ExerciseHistory {
        try await send("GET", path: "/v1/exercises/\(Self.idPath(id))/history?limit=50", body: Optional<Int>.none)
    }

    func plans() async throws -> PlansOverview {
        try await send("GET", path: "/v1/plans", body: Optional<Int>.none)
    }

    func plan(id: UUID) async throws -> Plan {
        try await send("GET", path: "/v1/plans/\(Self.idPath(id))", body: Optional<Int>.none)
    }

    func savePlan(_ p: Plan) async throws -> Plan {
        try await send("PUT", path: "/v1/plans/\(Self.idPath(p.id))", body: p, beforeAttempt: Self.trainWriteCheck)
    }

    func deletePlan(id: UUID) async throws {
        _ = try await data("DELETE", path: "/v1/plans/\(Self.idPath(id))", body: Optional<Int>.none)
    }

    func enroll(planID: UUID) async throws -> Enrollment {
        try await send("POST", path: "/v1/plans/\(Self.idPath(planID))/enroll", body: Optional<Int>.none, beforeAttempt: Self.trainWriteCheck)
    }

    func pauseEnrollment() async throws {
        _ = try await data("DELETE", path: "/v1/plans/enrollment", body: Optional<Int>.none)
    }

    func planToday() async throws -> PlanToday? {
        let r = try await exchange("GET", path: "/v1/plans/today", body: Optional<Int>.none)
        guard r.status != 204, !r.data.isEmpty else { return nil }
        return try Self.decode(PlanToday.self, from: r)
    }

    func sessions(from: Date, to: Date) async throws -> [SessionSummary] {
        try await send("GET", path: "/v1/sessions?from=\(Self.dayString(from))&to=\(Self.dayString(to))",
                       body: Optional<Int>.none)
    }

    func session(id: UUID) async throws -> TrainSession {
        try await send("GET", path: "/v1/sessions/\(Self.idPath(id))", body: Optional<Int>.none)
    }

    func putSession(_ s: TrainSession) async throws -> SessionPutResult {
        let r = try await exchange("PUT", path: "/v1/sessions/\(Self.idPath(s.id))", body: s, accepting: [409],
                                   beforeAttempt: Self.trainWriteCheck)
        guard r.status == 409 else { return .saved }
        return .conflict(try Self.decode(TrainSession.self, from: r), requestID: r.requestID)
    }

    func completeSession(id: UUID, _ body: SessionComplete) async throws -> TrainSession {
        try await send("POST", path: "/v1/sessions/\(Self.idPath(id))/complete", body: body, beforeAttempt: Self.trainWriteCheck)
    }

    func deleteSession(id: UUID) async throws {
        _ = try await data("DELETE", path: "/v1/sessions/\(Self.idPath(id))", body: Optional<Int>.none)
    }
}
