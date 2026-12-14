#if DEBUG
import Foundation
import Testing

@MainActor
struct DirectionHostedWindowAdmissionTests {
    @Test("An existing waiter gets the next window before a suite can reacquire it")
    func queuedWindowGoesFirst() async throws {
        let gate = HostedWindowAdmission()
        try await gate.acquire()
        var waiting = false
        var order: [Int] = []
        let first = Task { @MainActor in
            waiting = true
            try await gate.acquire()
            order.append(1)
            gate.release()
        }
        while !waiting { await Task.yield() }
        gate.release()
        try await gate.acquire()
        order.append(2)
        gate.release()
        try await first.value
        #expect(order == [1, 2])
    }

    @Test("A cancelled window waiter leaves independently of the current owner")
    func cancelledWindowWaiter() async throws {
        let gate = HostedWindowAdmission()
        try await gate.acquire()
        defer { gate.release() }
        var waiting = false
        let waiter = Task { @MainActor in
            waiting = true
            try await gate.acquire()
            gate.release()
        }
        while !waiting { await Task.yield() }
        waiter.cancel()
        await #expect(throws: CancellationError.self) { try await waiter.value }
    }
}
#endif
