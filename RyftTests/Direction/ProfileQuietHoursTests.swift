#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct ProfileQuietHoursTests {
    @Test func oneOvernightPatchFeedsBothProfilePathsAndEqualTimesClearIt() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        let input = try #require(rig.input().live?.notifications.quietHours)
        #expect(input.current == nil)
        #expect(input.suggested == ProfileQuietWindow(from: 1350, to: 420))
        let categories = rig.api.prefs.categories
        await input.save(input.suggested)
        #expect(rig.api.count("patchNotifications") == 1)
        let stored = try #require(rig.api.prefs.quietHours)
        #expect(stored == QuietHours(from: "22:30", to: "07:00"))
        #expect(!QuietWindow.isQuiet(1349, quiet: stored))
        #expect(QuietWindow.isQuiet(1350, quiet: stored))
        #expect(QuietWindow.isQuiet(0, quiet: stored))
        #expect(QuietWindow.isQuiet(419, quiet: stored))
        #expect(!QuietWindow.isQuiet(420, quiet: stored))
        let shared = try #require(rig.input().live?.notifications.quietHours)
        #expect(shared.current == input.suggested)
        await shared.save(.init(from: 420, to: 420))
        #expect(rig.api.count("patchNotifications") == 2)
        #expect(rig.api.prefs.quietHours == nil)
        #expect(rig.input().live?.notifications.quietHours?.current == nil)
        #expect(rig.api.prefs.categories == categories)
    }

    @Test func explicitOffClearsThePairAndInvalidEditsNeverWrite() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        let input = try #require(rig.input().live?.notifications.quietHours)
        await input.save(.init(from: 0, to: 1440))
        await input.save(.init(from: -1, to: 1))
        #expect(rig.api.count("patchNotifications") == 0)
        await input.save(.init(from: 0, to: 5))
        #expect(rig.api.prefs.quietHours == QuietHours(from: "00:00", to: "00:05"))
        await input.save(nil)
        #expect(rig.api.prefs.quietHours == nil)
        #expect(rig.api.count("patchNotifications") == 2)
    }

    @Test func quietHoursRequireTheNotificationRollout() async {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: false])
        await rig.ready()
        #expect(rig.input().live?.notifications.quietHours == nil)
    }
}
#endif
