import Foundation
import Testing
@testable import Ryft

/// A4: Quick log's Add sleep, across `app.structure_v2` × `recovery.checkin`.
@Suite("Quick log Add sleep route")
@MainActor
struct QuickLogSleepRouteTests {
    private static func route(structureV2: Bool, checkin: Bool, checkinOffered: Bool = true,
                              manualOffered: Bool = true) -> QuickLogSleepRoute? {
        QuickLogSleepRoute.resolve(structureV2: structureV2, checkinEnabled: checkin, checkinOffered: checkinOffered,
                                   manualOffered: manualOffered)
    }

    @Test func bothFlagsOffHasNoQuickLogSleep() {
        // No Quick log without `app.structure_v2`: today's main.
        #expect(Self.route(structureV2: false, checkin: false) == nil)
        #expect(Self.route(structureV2: false, checkin: false, checkinOffered: false, manualOffered: false) == nil)
    }

    @Test func checkinOnWithoutStructureV2StaysOnTodaysCard() {
        #expect(Self.route(structureV2: false, checkin: true) == nil)
        #expect(Self.route(structureV2: false, checkin: true, manualOffered: false) == nil)
    }

    @Test func structureV2OnlyOpensTheManualAddSleep() {
        #expect(Self.route(structureV2: true, checkin: false) == .manual)
        // An offered check-in can't matter with its flag off.
        #expect(Self.route(structureV2: true, checkin: false, checkinOffered: true, manualOffered: false) == nil)
        #expect(Self.route(structureV2: true, checkin: false, checkinOffered: false, manualOffered: false) == nil)
    }

    @Test func bothFlagsOnOpenTheCheckinUnlessATrackerHasTheNight() {
        #expect(Self.route(structureV2: true, checkin: true) == .checkin)
        #expect(Self.route(structureV2: true, checkin: true, manualOffered: false) == .checkin)
        // A tracker (wearable) night: no check-in, the manual Add sleep where My Day offers it.
        #expect(Self.route(structureV2: true, checkin: true, checkinOffered: false) == .manual)
        #expect(Self.route(structureV2: true, checkin: true, checkinOffered: false, manualOffered: false) == nil)
    }

    @Test func availabilityFollowsTheRoute() {
        for sleep in [QuickLogSleepRoute.checkin, .manual] {
            #expect(QuickLogAction.available(nutrition: false, train: false, myDay: false, canAddActivity: false,
                                            journal: false, sleep: sleep) == [.sleep])
        }
        #expect(QuickLogAction.available(nutrition: false, train: false, myDay: true, canAddActivity: false,
                                        journal: false, sleep: nil).isEmpty)
        // The old entry point keeps main's rule: My Day on and offering Add sleep.
        #expect(QuickLogAction.available(nutrition: false, train: false, myDay: true, canAddActivity: false,
                                        journal: false, offersAddSleep: true) == [.sleep])
        #expect(QuickLogAction.available(nutrition: false, train: false, myDay: false, canAddActivity: false,
                                        journal: false, offersAddSleep: true).isEmpty)
    }

    /// The store's side of "the night has no tracker sleep": a due night is offered, a wearable night isn't, and
    /// nothing is with the flag off.
    @Test func storeOffersTheCheckinOnlyForANightWithoutTrackerSleep() async {
        let date = Date(timeIntervalSince1970: 1_795_737_600)
        let now = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
        for flag in [false, true] {
            for wearable in [false, true] {
                let api = MockPlatformAPI()
                let env = AppEnvironment.test(api: api, clock: TestClock(now: now), flags: [.recoveryCheckin: flag])
                let store = RecoveryCheckinStore(env: env, apiStatus: APIStatus())
                if wearable {
                    api.recoveryStatusOverride = RecoveryStatus(date: store.today, source: .wearable, confidence: .high,
                                                                recoveryScore: 80, needsCheckin: false, checkin: nil,
                                                                suggestedBedtime: nil, suggestedWakeTime: nil,
                                                                suggestionBasis: nil)
                }
                await store.load()
                let offered = store.offersSheet && store.status != nil
                #expect(offered == (flag && !wearable), "flag \(flag), wearable \(wearable)")
                let route = QuickLogSleepRoute.resolve(structureV2: true, checkinEnabled: store.enabled,
                                                       checkinOffered: offered, manualOffered: true)
                #expect(route == (flag && !wearable ? .checkin : .manual), "flag \(flag), wearable \(wearable)")
            }
        }
    }
}
