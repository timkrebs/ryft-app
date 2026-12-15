#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveInputsTests {
    @Test func scenarioPrecedence() {
        func scenario(session: AuthService.State = .signedIn, busy: Int = 0, online: Bool = true,
                      issue: DirectionScreenState? = nil, loading: Bool = false,
                      availability: DirectionLiveScenario.Availability = .init()) -> DirectionLiveScenario {
            .derive(session: session, busySeconds: busy, online: online, issue: issue,
                    loading: loading, availability: availability)
        }
        #expect(scenario(session: .signedOut, busy: 9, online: false) == .signedOut)
        #expect(scenario(session: .restoring, busy: 9, online: false) == .tabs(.loading))
        #expect(scenario(busy: 9, online: false, issue: .syncError) == .tabs(.busy))
        #expect(scenario(online: false, issue: .syncError, loading: true) == .tabs(.offline))
        #expect(scenario(issue: .syncError, loading: true) == .tabs(.syncError))
        #expect(scenario(issue: .pageError, loading: true) == .tabs(.pageError))
        #expect(scenario(loading: true, availability: .init(hasTracker: false)) == .tabs(.loading))
        #expect(scenario(availability: .init(hasTracker: false, calibrating: true, empty: true)) == .tabs(.noDevice))
        #expect(scenario(availability: .init(calibrating: true, empty: true)) == .tabs(.calibrating))
        #expect(scenario(availability: .init(empty: true)) == .tabs(.empty))
        #expect(scenario() == .tabs(.device))
    }

    /// Only "Just my iPhone" is no device; an account that never answered the tracker question keeps the device screens.
    @Test func noDeviceNeedsTheExplicitPhoneOnlyChoice() {
        #expect(!DirectionLiveInputs.hasTracker([TrackerSelectionStore.iPhone]))
        #expect(DirectionLiveInputs.hasTracker([]))
        #expect(DirectionLiveInputs.hasTracker(["apple_watch"]))
        #expect(DirectionLiveInputs.hasTracker([TrackerSelectionStore.iPhone, "garmin"]))
    }

    @Test func aNewDayAndFreshReadUpdateTheShellInputs() async throws {
        let calendar = Calendar.current
        let midnight = try #require(calendar.dateInterval(of: .day, for: MockData.today)?.end)
        let clock = TestClock(now: midnight.addingTimeInterval(-3 * 3600))
        let state = AppState(env: .test(clock: clock))
        _ = try await state.repository.refreshDay(clock.now(), mode: .latest)
        let before = inputs(state)
        #expect(before.content.staleSince == nil)

        clock.advance(by: .seconds(3 * 3600 - 1))
        await recordBusyRead(in: state, status: 503, id: "request-before-midnight")
        let cached = inputs(state)
        #expect(cached.content.staleSince != nil && cached.content.staleSince == state.staleSince)

        let boundary = state.pickerDayBoundary
        let followsDay = Task { await boundary.followWhileVisible() }
        defer { followsDay.cancel() }
        try #require(await eventually { clock.pendingDeadlines.contains(midnight) })
        clock.advance(by: .seconds(2))
        try #require(await eventually { boundary.today == midnight })

        let next = inputs(state)
        #expect(next.content.day == midnight)
        _ = try await state.repository.refreshDay(clock.now(), mode: .latest, userInitiated: true)
        let fresh = inputs(state)
        #expect(fresh.content.staleSince == nil && fresh.content.staleSince == state.staleSince)
        #expect(fresh.scenario != .tabs(.busy))
    }

    @Test func dayLabelUsesThePickerCalendarJustAfterMidnightInBerlin() async throws {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let now = try #require(berlin.date(from: DateComponents(year: 2026, month: 12, day: 14, minute: 1)))
        let clock = TestClock(now: now)
        let state = AppState(env: .test(clock: clock))
        let boundary = PickerDayBoundary(state: state, phoneCalendar: { berlin })
        let content = DirectionLiveInputs(state: state, trackers: [], online: true, dayBoundary: boundary).content

        #expect(content.day == berlin.startOfDay(for: now))
        #expect(content.calendar == berlin)
        let shell = DirectionShellState(screen: .device, loading: .none, busySecondsRemaining: 0,
                                        showsAnnouncement: false, showsWhatsNew: false, generation: 0)
        let tab = DirectionUnwiredTab(tab: .today, data: content, state: shell, actions: DirectionShellActions())
            .environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 393, height: 852, tab) { window in
            try await window.wait("the Berlin calendar day") { window.node("Mon, Dec 14", exactly: true) != nil }
        }
    }

    @Test(arguments: [429, 503])
    func retryAfterUsesTheActualHeaderAndClock(status: Int) async {
        let clock = TestClock(now: MockData.today)
        let state = AppState(env: .test(clock: clock))
        await recordBusyRead(in: state, status: status, id: "busy-request")
        #expect(inputs(state).scenario == .tabs(.busy))
        #expect(inputs(state).content.requestID == "busy-request")
        #expect(inputs(state).busySeconds == 30)
        clock.advance(by: .seconds(29))
        #expect(inputs(state).busySeconds == 1)
        clock.advance(by: .seconds(1))
        #expect(inputs(state).retryAt == nil && inputs(state).scenario == .tabs(.syncError))
    }

    private func inputs(_ state: AppState) -> DirectionLiveInputs {
        DirectionLiveInputs(state: state, trackers: ["apple_watch"], online: true)
    }
}

@MainActor
func recordBusyRead(in state: AppState, status: Int = 429, id: String) async {
    _ = try? await state.env.reads.run(ReadKey(.today)) { () -> Int in
        throw APIError.http(status, "test", requestID: id, retryAfter: 30)
    }
}
#endif
