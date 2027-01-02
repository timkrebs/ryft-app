import Foundation
import Testing
@testable import Ryft

struct ActivityGroupProgressTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func threeSportsAndTwoOverlapsCountOnce() {
        let host = [start..<(start + 1800)]
        let yoga = [(start + 300)..<(start + 600), (start + 900)..<(start + 2100)]
        let cycling = [(start + 1320)..<(start + 2400)]
        let end = start + 1800
        #expect(ActivityGroupProgress.sharedSeconds(own: host, others: yoga + cycling, until: end) == 1200)
        #expect(ActivityGroupProgress.sharedSeconds(own: yoga, others: cycling + host, until: end) == 1200)
        #expect(ActivityGroupProgress.sharedSeconds(own: cycling, others: host + yoga, until: end) == 480)
    }

    @Test func pausesNeverCreateTimeAndAdjacencyDoesNotOverlap() {
        let other = [(start + 600)..<(start + 1200)]
        #expect(ActivityGroupProgress.sharedSeconds(own: [start..<(start + 600)], others: other, until: start + 1200) == 0)
        let own = [start..<(start + 650), (start + 900)..<(start + 1800)]
        #expect(ActivityGroupProgress.sharedSeconds(own: own, others: other + other, until: start + 1000) == 150)
    }

    @Test func admissionIsNotActivityAndGuestPausesIndependently() {
        var group = ActivityGroupProgress()
        let id = "lisa"
        var round = ActivityInvitations(host: "tim", friends: [id], friendRequests: [])
        round.apply(.start, by: "tim", online: true, at: start)
        round.apply(.invite(id), by: "tim", online: true, at: start)
        group.change(.activate, guest: id, in: round, at: start)
        #expect(group.status(id) == .ready)
        round.apply(.acceptDirect(id), by: id, online: true, at: start + 60)
        group.change(.activate, guest: id, in: round, at: start + 30)
        #expect(group.status(id) == .ready)
        group.change(.activate, guest: id, in: round, at: start + 90)
        group.change(.activate, guest: id, in: round, at: start + 120)
        group.change(.pause, guest: id, in: round, at: start + 390)
        #expect(group.status(id) == .paused)
        group.change(.activate, guest: id, in: round, at: start + 450)
        group.change(.finish, guest: id, in: round, at: start + 750)
        group.change(.activate, guest: id, in: round, at: start + 760)
        #expect(group.status(id) == .finished)
        #expect(group.seconds(in: round, pauses: [], at: start + 800) == 600)
        let pause = PauseInterval(kind: .manual, start: start + 100, end: start + 101)
        #expect(group.seconds(in: round, pauses: [pause], at: start + 800) == 599)
    }

    @Test func offlineFreezesThenCatchesUpWithoutFillingAnInterruption() {
        var round = ActivityInvitations(host: "tim", friends: [], friendRequests: [])
        round.apply(.requestFromLink("max"), by: "max", online: true, at: start)
        round.apply(.approve("max"), by: "tim", online: true, at: start)
        round.apply(.start, by: "tim", online: true, at: start)
        var group = ActivityGroupProgress()
        group.change(.activate, guest: "max", in: round, at: start)
        group.setOnline(false, at: start + 120)
        group.setOnline(false, at: start + 140)
        group.change(.finish, guest: "max", in: round, at: start + 200)
        #expect(group.status("max") == .active)
        let pauses = [PauseInterval(kind: .interruption, start: start + 300, end: start + 600)]
        #expect(group.seconds(in: round, pauses: pauses, at: start + 900) == 120)
        group.setOnline(true, at: start + 900)
        #expect(group.seconds(in: round, pauses: pauses, at: start + 900) == 600)
        group.setOnline(true, at: start + 900)
        #expect(group.seconds(in: round, pauses: pauses, at: start + 900) == 600)
        round.apply(.end, by: "tim", online: true, at: start + 920)
        #expect(group.seconds(in: round, pauses: pauses, at: start + 980) == 620)
    }
}
