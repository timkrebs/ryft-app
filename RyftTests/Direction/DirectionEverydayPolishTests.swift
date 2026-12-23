#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionEverydayPolishTests {
    @Test func quietOptionsRemoveTheAnimatorEvenOnACheckedRow() {
        for mask in 0..<16 {
            let quiet = DirectionInteractionMotion.shouldReduce(quiet: mask & 1 != 0, reduced: mask & 2 != 0,
                                                                voiceOver: mask & 4 != 0, lowPower: mask & 8 != 0)
            let confirmation = DirectionSetConfirmation(checked: true, sync: .saved, reduceMotion: quiet)
            #expect(confirmation.enabled == (mask == 0))
            #expect(confirmation.acknowledges(wasChecked: false) == (mask == 0))
        }
    }

    @Test func onlyNewLocalCompletionsPulse() {
        var checked = true
        var pulses = 0
        func update(_ next: Bool, _ sync: DirectionWorkoutSync) {
            let mark = DirectionSetConfirmation(checked: next, sync: sync, reduceMotion: false)
            if mark.acknowledges(wasChecked: checked) { pulses += 1 }
            checked = next
        }
        update(true, .saved)
        update(false, .saved)
        update(true, .failed)
        update(true, .saved)
        #expect(pulses == 0)
        for state in [DirectionWorkoutSync.offline, .pending, .saved] {
            update(false, state)
            update(true, state)
            update(true, .saved)
        }
        #expect(pulses == 3)
    }

    @Test func quickAddKeepsItsTargetAndAcceptsRepeatedActivation() async throws {
        var opens = 0
        let bar = DirectionTabBar(active: .constant(.today), backdrop: DirectionColor.cloud) { opens += 1 }
            .environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 393, height: 200, bottomInset: 0, bar) { host in
            let add = try #require(host.nodes().first { $0.identifier == "direction.quick-add" })
            #expect(add.frame.width >= 44 && add.frame.height >= 44 && add.traits.contains(.button))
            try #require(add.activate())
            try #require(add.activate())
            try await host.wait("both quick add actions") { opens == 2 }
        }
    }

    @Test func closingDayChooserPreservesOfflineDraft() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        let model = adapter.makeModel()
        await model.load()
        let row = try #require(model.groups.flatMap(\.rows).first)
        rig.env.connectivityMonitor.update(false)
        model.set(row.id, on: !row.on)
        try #require(model.isDirty)
        let draft = model.put
        let day = model.day
        let journal = DirectionLiveJournalPage(adapter: adapter, model: model) { model.isCurrent }
            .environment(\.directionQuietMotion, true)
        let page = rig.hosting(journal.directionPresented())
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, page) { host in
            let chip = try #require(host.nodes().first { $0.identifier == "direction.journal.day" })
            try #require(chip.activate())
            let selected = "direction.journal.day." + day
            try await host.wait("the selected day") { host.nodes().contains { $0.identifier == selected } }
            try #require(host.nodes().first { $0.identifier == selected }?.activate() == true)
            try await host.wait("back to the draft") { host.nodes().contains { $0.identifier == "direction.journal.day" } }
            #expect(model.day == day && model.isDirty && model.put == draft)
            #expect(rig.api.count("putJournal") == 0)
        }
    }
}
#endif
