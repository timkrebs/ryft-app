import Foundation
import Testing
@testable import Ryft

struct ActivityInvitationsTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 86_400

    private func round() -> ActivityInvitations {
        ActivityInvitations(host: "tim", friends: ["lisa"], friendRequests: ["noa"])
    }

    @Test func friendRequestAloneIsNeitherFriendshipNorAdmission() {
        var group = round()
        #expect(group.apply(.invite("noa"), by: "tim", online: true, at: start) == false)
        #expect(group.apply(.acceptFriend("noa"), by: "lisa", online: true, at: start) == false)
        #expect(group.apply(.acceptFriend("noa"), by: "tim", online: true, at: start) == true)
        #expect(group.friends.contains("noa"))
        #expect(group.admissions.isEmpty)
        #expect(group.apply(.acceptFriend("noa"), by: "tim", online: true, at: start) == false)
        #expect(group.apply(.invite("noa"), by: "tim", online: true, at: start) == true)
    }

    @Test func directInvitationBindsItsRecipientAndFirstJoinTime() {
        var group = round()
        #expect(group.apply(.acceptDirect("lisa"), by: "lisa", online: true, at: start) == false)
        #expect(group.apply(.invite("lisa"), by: "tim", online: true, at: start) == true)
        #expect(group.apply(.acceptDirect("lisa"), by: "max", online: true, at: start) == false)
        #expect(group.apply(.acceptDirect("lisa"), by: "lisa", online: false, at: start) == false)
        #expect(group.admissions["lisa"] == .invited)
        #expect(group.apply(.acceptDirect("lisa"), by: "lisa", online: true, at: start) == true)
        #expect(group.apply(.acceptDirect("lisa"), by: "lisa", online: true, at: start + 60) == false)
        #expect(group.apply(.start, by: "tim", online: false, at: start + 60) == true)
        #expect(group.admissions["lisa"] == .joined(start))
    }

    @Test(arguments: ["max", "lisa"])
    func linkAlwaysNeedsApprovalEvenForAFriend(_ id: String) {
        var group = round()
        #expect(group.apply(.start, by: "tim", online: true, at: start) == true)
        #expect(group.apply(.requestFromLink(id), by: id, online: false, at: start) == false)
        #expect(group.apply(.requestFromLink(id), by: id, online: true, at: start) == true)
        #expect(group.apply(.approve(id), by: id, online: true, at: start) == false)
        #expect(group.apply(.approve(id), by: "tim", online: false, at: start) == false)
        #expect(group.admissions[id] == .requested)
        #expect(group.apply(.approve(id), by: "tim", online: true, at: start + 120) == true)
        #expect(group.admissions[id] == .joined(start + 120))
        #expect(group.friends == ["lisa"])
    }

    @Test func rejectedRequestsDoNotGrantAccess() {
        var group = round()
        #expect(group.apply(.declineFriend("noa"), by: "tim", online: true, at: start) == true)
        #expect(group.apply(.acceptFriend("noa"), by: "tim", online: true, at: start) == false)
        #expect(group.apply(.requestFromLink("max"), by: "max", online: true, at: start) == true)
        #expect(group.apply(.decline("max"), by: "tim", online: true, at: start) == true)
        #expect(group.apply(.approve("max"), by: "tim", online: true, at: start) == false)
        #expect(group.admissions.isEmpty)
    }

    @Test func onlyHostEndsAndPendingInvitesStopEvenWhenOffline() {
        var group = round()
        #expect(group.apply(.invite("lisa"), by: "tim", online: true, at: start) == true)
        #expect(group.apply(.start, by: "tim", online: true, at: start) == true)
        #expect(group.apply(.end, by: "lisa", online: true, at: start + 10) == false)
        #expect(group.apply(.end, by: "tim", online: false, at: start + 30) == true)
        #expect(group.apply(.acceptDirect("lisa"), by: "lisa", online: true, at: start + 40) == false)
        #expect(group.apply(.start, by: "tim", online: true, at: start + 50) == false)
        #expect(group.phase == .ended(start + 30))
    }

    @Test(arguments: [false, true])
    func hostCanEndExactlyWhenAdmissionsClose(refreshFirst: Bool) {
        var group = round()
        #expect(group.apply(.start, by: "tim", online: true, at: start) == true)
        let deadline = start + day
        #expect(group.liveDeadline == deadline)
        if refreshFirst {
            group.refresh(at: deadline)
            #expect(group.liveDeadline == nil)
            #expect(!group.accepting)
        }
        #expect(group.apply(.end, by: "tim", online: false, at: deadline) == true)
        #expect(group.phase == .ended(deadline))
        #expect(group.liveDeadline == nil)
        #expect(group.apply(.invite("lisa"), by: "tim", online: true, at: deadline) == false)
    }

    @Test func foregroundRefreshClosesAForgottenGroupWithoutInventingAnEnd() {
        var group = round()
        #expect(group.apply(.start, by: "tim", online: true, at: start) == true)
        group.refresh(at: start + day + 1)
        #expect(!group.accepting)
        #expect(group.liveDeadline == nil)
        #expect(group.phase == .waitingForEnd(start))
        #expect(group.apply(.end, by: "tim", online: false, at: start + day + 1) == false)
        #expect(group.confirmEnd(start + 1800, by: "tim", receivedAt: start + day + 2) == true)
    }

    @Test func lateConfirmationDoesNotMoveTheContributionDeadline() {
        var group = round()
        let end = start + 1800
        #expect(group.apply(.start, by: "tim", online: true, at: start) == true)
        group.refresh(at: start + day - 1)
        #expect(group.accepting)
        #expect(group.apply(.invite("lisa"), by: "tim", online: true, at: start + day) == false)
        #expect(group.phase == .waitingForEnd(start))
        #expect(group.confirmEnd(start + day + 1, by: "tim", receivedAt: start + 2 * day) == false)
        #expect(group.confirmEnd(end, by: "tim", receivedAt: start + 8 * day) == true)
        #expect(group.acceptsContribution(receivedAt: end + 7 * day))
        #expect(!group.acceptsContribution(receivedAt: end + 7 * day + 1))
        #expect(group.confirmEnd(end + 1, by: "tim", receivedAt: start + 8 * day) == false)
        #expect(group.phase == .ended(end))
    }

    @Test func missedDeadlineNeverReopensEvenAfterDelayedWake() {
        var group = round()
        #expect(group.apply(.start, by: "tim", online: true, at: start) == true)
        #expect(group.confirmEnd(start + 60, by: "tim", receivedAt: start + 8 * day + 1) == false)
        #expect(group.phase == .expired)
        #expect(!group.acceptsContribution(receivedAt: start + 60))
        #expect(group.apply(.start, by: "tim", online: true, at: start) == false)
    }
}
