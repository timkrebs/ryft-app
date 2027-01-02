#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct ActivityFriendsSessionTests {
    private let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private let start = Calendar.current.startOfDay(for: .now) + 36000

    private func running() -> ActivityFriendsSession {
        let session = ActivityFriendsSession(file: file)
        session.restore(at: start)
        session.apply(.invite("lisa"), at: start)
        session.apply(.acceptDirect("lisa"), guest: "lisa", at: start)
        session.recorder.start(.yoga, gps: false, at: start)
        session.change(.activate, guest: "lisa", at: start)
        return session
    }

    @Test func interruptionRestoresPausedWithGroupAndGapsIntact() {
        defer { try? FileManager.default.removeItem(at: file) }
        let session = running()
        #expect(!session.failed)
        session.setOnline(false, at: start + 80)
        session.recorder.pause(at: start + 150)
        session.recorder.resume(at: start + 180)
        session.checkpoint(at: start + 240)
        let next = ActivityFriendsSession(file: file)
        next.restore(at: start + 400)
        #expect(next.restored && next.recorder.paused && !next.progress.online)
        #expect(next.recorder.sport == .yoga)
        #expect(next.round.admissions["lisa"] == .joined(start))
        #expect(next.seconds(at: start + 405) == 80)
        next.setOnline(true, at: start + 410)
        #expect(next.seconds(at: start + 420) == 210)
        next.recorder.resume(at: start + 450)
        #expect(!next.restored)
        #expect(next.seconds(at: start + 840) == 600)
        #expect(next.recorder.snapshot(at: start + 840)?.movingSec == 600)
        next.reset()
        next.checkpoint(at: start + 900)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func finishOfflineSurvivesRelaunchWithoutReopeningTheTimer() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let session = running()
        session.setOnline(false, at: start + 90)
        let end = start + 600
        session.recorder.finish(at: end)
        let snapshot = try #require(session.recorder.snapshot(at: end))
        #expect(session.finish(at: end, snapshot: snapshot))
        session.recorder.reset()
        let next = ActivityFriendsSession(file: file)
        next.restore(at: end + 100)
        #expect(next.completed && !next.progress.online)
        #expect(next.recorder.startedAt == nil)
        #expect(next.seconds(at: end + 100) == 90)
        next.setOnline(true, at: end + 604_800)
        #expect(next.seconds(at: end + 604_800) == 600)
        #expect(!FileManager.default.fileExists(atPath: file.path))
        let relaunched = ActivityFriendsSession(file: file)
        relaunched.restore(at: end + 604_800)
        #expect(!relaunched.completed && !relaunched.failed)
    }

    @Test func pendingResultExpiresWithoutSimulatedCredit() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let session = running()
        session.setOnline(false, at: start + 60)
        let end = start + 800
        session.recorder.finish(at: end)
        let snapshot = try #require(session.recorder.snapshot(at: end))
        #expect(session.finish(at: end, snapshot: snapshot))
        let next = ActivityFriendsSession(file: file)
        next.restore(at: end + 604_801)
        #expect(!next.completed)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func onlineFinishRemovesTheDraftAndClipsSharedTime() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let session = running()
        session.change(.finish, guest: "lisa", at: start + 599)
        let end = start + 650
        session.recorder.finish(at: end)
        let snapshot = try #require(session.recorder.snapshot(at: end))
        #expect(session.finish(at: end, snapshot: snapshot))
        session.checkpoint(at: end + 5)
        #expect(!FileManager.default.fileExists(atPath: file.path))
        #expect(session.seconds(at: end + 80) == 599)
    }

    @Test func expiredCorruptOrUnrelatedDraftCannotStartATimer() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        _ = running()
        let old = ActivityFriendsSession(file: file)
        old.restore(at: start + 6 * 3600)
        #expect(old.recorder.startedAt == nil)
        let other = try String(contentsOf: file, encoding: .utf8).replacingOccurrences(of: "friends-demo-v1", with: "unrelated")
        for data in [Data(other.utf8), Data("invalid".utf8)] {
            try data.write(to: file)
            let next = ActivityFriendsSession(file: file)
            next.restore(at: start + 10)
            #expect(next.failed)
            #expect(next.recorder.startedAt == nil)
        }
    }
}
#endif
