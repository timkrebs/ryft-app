import Foundation
import Synchronization

enum MealPhotoUploadOutcome: Sendable {
    case draft(NutritionRecognitionDraft)
    case unavailable(Unavailable, requestID: String?)
    case quotaUsedUp(retryAfter: Int?, requestID: String?)
    case imageUnsupported(requestID: String?)
    case gate(Gate, requestID: String?)
    case featureOff
    case offline
    case signedOut
    case failed(APIError)
    case cancelled

    enum Unavailable: Equatable, Sendable {
        case busy, switchClosed, windowClosed, abandoned, appAttest, rateLimited, serverError
    }

    enum Gate: Equatable, Sendable {
        case aiConsent, healthConsent, plus, invite, consentChanged
    }
}

struct MealPhotoUpload: Sendable {
    let transport: any MealPhotoTransport
    let clock: any AppClock
    let window: Duration
    let dropPause: Duration

    init(transport: any MealPhotoTransport, clock: any AppClock, window: Duration = .seconds(45),
         dropPause: Duration = .seconds(1)) {
        self.transport = transport
        self.clock = clock
        self.window = window
        self.dropPause = dropPause
    }

    private final class SendStamp: Sendable {
        let uptime = Mutex<Duration?>(nil)
    }

    private struct WindowClosed: Error {}

    private enum Lap: Sendable {
        case done(MealPhotoUploadOutcome)
        case deadline
        case noSend
    }

    private enum Disposition {
        case finish(MealPhotoUploadOutcome)
        case retry(after: Duration, requestID: String?)
    }

    @concurrent
    func run(body: Data, canSend: @escaping MealPhotoFlowModel.SendGate = { true }) async -> MealPhotoUploadOutcome {
        let epoch = await transport.epoch()
        let (sent, markSent) = AsyncStream.makeStream(of: Duration.self)
        let outcome = await withTaskGroup(of: Lap.self) { group in
            group.addTask {
                defer { markSent.finish() }
                return .done(await attempts(body: body, epoch: epoch, markSent: markSent, canSend: canSend))
            }
            group.addTask {
                for await first in sent {
                    let remaining = first + window - clock.uptime()
                    if remaining > .zero {
                        do { try await clock.sleep(for: remaining) }
                        catch { return .noSend }
                    }
                    return .deadline
                }
                return .noSend
            }
            var lap = await group.next()
            // The stream can finish before the attempt that never sent has returned its outcome.
            if case .noSend = lap { lap = await group.next() }
            group.cancelAll()
            if case .done(let result) = lap { return result }
            if case .deadline = lap, case .done(.draft(let draft)) = await group.next() {
                discardLateDraft(draft.id, epoch: epoch)
            }
            return MealPhotoUploadOutcome.unavailable(.abandoned, requestID: nil)
        }
        return Task.isCancelled ? .cancelled : outcome
    }

    private func attempts(body: Data, epoch: Int, markSent: AsyncStream<Duration>.Continuation,
                          canSend: @escaping MealPhotoFlowModel.SendGate) async
        -> MealPhotoUploadOutcome {
        let first = SendStamp()
        let beforeAttempt: @Sendable () async throws -> Void = {
            try await checkAccount(epoch)
            guard await canSend() else { throw CancellationError() }
            try Task.checkCancellation()
            // Token acquisition precedes this hook. The same stamp bounds APIClient's own resends.
            try first.uptime.withLock { sent in
                let now = clock.uptime()
                if let sent {
                    guard now < sent + window else { throw WindowClosed() }
                } else {
                    sent = now
                    markSent.yield(now)
                }
            }
        }

        while true {
            do {
                try await checkAccount(epoch)
                let draft = try await transport.post(encodedBody: body, beforeAttempt: beforeAttempt)
                guard await transport.epoch() == epoch else { return .cancelled }
                if let sent = first.uptime.withLock({ $0 }), clock.uptime() >= sent + window {
                    discardLateDraft(draft.id, epoch: epoch)
                    return .unavailable(.abandoned, requestID: nil)
                }
                return .draft(draft)
            } catch is WindowClosed {
                return .unavailable(.windowClosed, requestID: nil)
            } catch {
                if Task.isCancelled || error.isCancellation { return .cancelled }
                guard await transport.epoch() == epoch else { return .cancelled }
                switch disposition(for: error) {
                case .finish(let outcome):
                    return outcome
                case .retry(let delay, let requestID):
                    guard let sent = first.uptime.withLock({ $0 }) else {
                        return .unavailable(.serverError, requestID: requestID)
                    }
                    guard clock.uptime() + delay < sent + window else {
                        return .unavailable(.windowClosed, requestID: requestID)
                    }
                    do { try await clock.sleep(for: delay) }
                    catch { return .cancelled }
                }
            }
        }
    }

    private func discardLateDraft(_ id: UUID, epoch: Int) {
        Task {
            guard await transport.epoch() == epoch else { return }
            try? await transport.discard(id: id)
        }
    }

    private func checkAccount(_ epoch: Int) async throws {
        guard await transport.epoch() == epoch else { throw CancellationError() }
        try Task.checkCancellation()
    }

    private func disposition(for error: any Error) -> Disposition {
        if let urlError = error as? URLError { return disposition(for: urlError) }
        guard let apiError = error as? APIError else { return .finish(.failed(.transport(error))) }

        switch apiError {
        case .signedOut:
            return .finish(.signedOut)
        case .transport(let error as URLError):
            return disposition(for: error)
        case .http(let status, _, let id, let code, let retryAfter):
            switch (status, code) {
            case (401, _): return .finish(.signedOut)
            case (403, .appAttestRequired): return .finish(.unavailable(.appAttest, requestID: id))
            case (403, .aiConsentRequired): return .finish(.gate(.aiConsent, requestID: id))
            case (403, .consentRequired): return .finish(.gate(.healthConsent, requestID: id))
            case (403, .plusRequired): return .finish(.gate(.plus, requestID: id))
            case (403, .inviteRequired): return .finish(.gate(.invite, requestID: id))
            case (409, .consentChanged): return .finish(.gate(.consentChanged, requestID: id))
            case (404, nil), (405, nil), (501, nil): return .finish(.featureOff)
            case (422, .imageUnsupported): return .finish(.imageUnsupported(requestID: id))
            case (429, .recognitionQuota): return .finish(.quotaUsedUp(retryAfter: retryAfter, requestID: id))
            case (429, _): return .finish(.unavailable(.rateLimited, requestID: id))
            case (503, _):
                let wait = max(1, retryAfter ?? 5)
                if wait >= 60 { return .finish(.unavailable(.switchClosed, requestID: id)) }
                return .retry(after: .seconds(wait), requestID: id)
            case (500..<600, _): return .finish(.unavailable(.serverError, requestID: id))
            default: return .finish(.failed(apiError))
            }
        default:
            return .finish(.failed(apiError))
        }
    }

    private func disposition(for error: URLError) -> Disposition {
        switch error.code {
        case .networkConnectionLost, .timedOut, .notConnectedToInternet, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
            return .retry(after: dropPause, requestID: nil)
        case .dataNotAllowed, .internationalRoamingOff:
            return .finish(.offline)
        default:
            return .finish(.unavailable(.serverError, requestID: nil))
        }
    }
}
