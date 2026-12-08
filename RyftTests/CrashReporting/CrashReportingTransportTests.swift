import Foundation
import os
import Testing
@testable import Ryft

@Suite("Crash reporting: transport shutdown")
struct CrashReportingTransportTests {
    @Test(.timeLimit(.minutes(1)))
    func stopCancelsPendingAndRejectsLateSendsWithoutCreatingATaskOnTheSession() async throws {
        let delegate = SessionObserver()
        let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
        let transport = CrashReportingTransport.make(session: session)
        defer { transport.stop() }
        let url = try #require(URL(string: "https://example.invalid/envelope"))
        let request = URLRequest(url: url)
        let pending = transport.dataTask(with: request) { _, _, _ in }
        #expect(delegate.tasksCreated.withLock { $0 } == 1)
        transport.stop()
        #expect(await eventually(timeout: .seconds(5)) { pending.state == .canceling || pending.state == .completed })
        try #require(await eventually(timeout: .seconds(5)) { delegate.invalidated.withLock { $0 } })

        // The real backing session is invalidated. Forwarding this task creation would raise in Foundation.
        let cancelled = OSAllocatedUnfairLock(initialState: false)
        transport.dataTask(with: request) { _, response, error in
            cancelled.withLock { $0 = response == nil && (error as? URLError)?.code == .cancelled }
        }.resume()
        #expect(await eventually(timeout: .seconds(5)) { cancelled.withLock { $0 } })
        #expect(delegate.tasksCreated.withLock { $0 } == 1)
    }

    private final class SessionObserver: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
        let tasksCreated = OSAllocatedUnfairLock(initialState: 0)
        let invalidated = OSAllocatedUnfairLock(initialState: false)

        func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {
            tasksCreated.withLock { $0 += 1 }
        }

        func urlSession(_ session: URLSession, didBecomeInvalidWithError error: (any Error)?) {
            invalidated.withLock { $0 = true }
        }
    }
}
