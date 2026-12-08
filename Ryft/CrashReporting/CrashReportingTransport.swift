import Foundation
import os

/// The pinned SDK sees a URLSession façade. Only the backing ephemeral session creates network tasks.
final class CrashReportingTransport: URLSession, @unchecked Sendable {
    fileprivate typealias Completion = @Sendable (Data?, URLResponse?, (any Error)?) -> Void

    private let backing = OSAllocatedUnfairLock<URLSession?>(initialState: nil)

    static func make(session: URLSession = URLSession(configuration: .ephemeral)) -> CrashReportingTransport {
        let transport = makeFacade(CrashReportingTransport.self)
        transport.backing.withLock { $0 = session }
        return transport
    }

    override func dataTask(
        with request: URLRequest,
        completionHandler: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void
    ) -> URLSessionDataTask {
        let task = backing.withLock { $0?.dataTask(with: request, completionHandler: completionHandler) }
        if let task { return task }
        let rejected = Self.makeFacade(RejectedSend.self)
        rejected.completion.withLock { $0 = completionHandler }
        return rejected
    }

    func stop() {
        // 9.36.1 SentrySDKInternal.m close reaches SentryClient.m closeWithTimeout:, which disables capture and flushes.
        // SentryHttpTransport.m flush: schedules sendAllCachedEnvelopes even with shutdownTimeInterval = 0.
        // SentryNSURLRequestBuilder.createEnvelopeRequest builds the request; SentryQueueableRequestManager.m
        // addRequest:completionHandler: creates a SentryRequestOperation, whose initializer creates the task.
        // Detach the backing session under the task-creation lock before invalidating it. Any drain still running
        // or holding an envelope gets a local cancellation, including the drain scheduled by close.
        let session = backing.withLock { session in
            defer { session = nil }
            return session
        }
        session?.invalidateAndCancel()
    }

    // Both façades override the API Sentry uses. Initialize them as NSObject subclasses; only the backing session
    // uses a Foundation session factory and owns network resources.
    private static func makeFacade<Facade: NSObject>(_ type: Facade.Type) -> Facade {
        type.init()
    }

    private final class RejectedSend: URLSessionDataTask, @unchecked Sendable {
        let completion = OSAllocatedUnfairLock<Completion?>(initialState: nil)

        override func resume() { cancel() }

        override func cancel() {
            let callback = completion.withLock { completion in
                defer { completion = nil }
                return completion
            }
            callback?(nil, nil, URLError(.cancelled))
        }
    }
}
