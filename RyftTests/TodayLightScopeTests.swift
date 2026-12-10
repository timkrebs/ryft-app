import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Today light scope", .serialized)
struct TodayLightScopeTests {
    @Test("Shared rows use their Ryft inks only with both the flag and scope", arguments: [false, true], [false, true])
    func sharedRows(flag: Bool, scope: Bool) async throws {
        let session = LocalSession(title: "Upper A", startedAt: .distantFuture)
        var resumed = false
        let rows = VStack(alignment: .leading, spacing: Theme.Ryft.space(4)) {
            NeedDisclosure(plan: MockJournal.sleepPlan(wake: "06:30"), identifier: "need")
            WillSyncNote()
            MyDayStaleLine(since: MockData.todayScore.date)
            WorkoutInProgressBanner(session: session) { resumed = true }
        }
        .padding(Theme.Ryft.space(4))
        .background(Theme.Ryft.panel)
        .environment(\.designRyft, flag)
        .environment(\.ryftScope, scope)
        .environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 375, height: 667, rows) { w in
            try await w.settle()
            let pixels = try WindowPixels(w)
            let light = flag && scope
            let need = try #require(w.node("Why this need")).frame
            let banner = try #require(w.nodes().first { $0.identifier == "train.resume" })
            @MainActor func has(_ color: Color, in rect: CGRect) -> Bool {
                let target = NocturneTokenTests.resolve(color)
                return pixels.count(in: rect) { NocturneTokenTests.matches($0, target) } > 0
            }
            #expect(has(Theme.Ryft.ink, in: need) == light)
            #expect(has(Theme.Ryft.muted, in: need) == light)
            for label in ["Saved on this phone", "Showing the list from"] {
                let frame = try #require(w.node(label)).frame
                #expect(has(Theme.Ryft.muted, in: frame) == light)
            }
            let corner = CGRect(origin: banner.frame.origin, size: CGSize(width: 4, height: 4))
            #expect(has(Theme.Ryft.paper, in: corner) == light)
            #expect(has(Theme.Ryft.line, in: corner) == light)
            #expect(banner.value == WorkoutInProgressBanner.spoken(title: session.title, minutes: 0, sets: 0))
            banner.activate()
            try await w.wait("the resume action") { resumed }
        }
    }

    @Test("Coincident and diagonally adjacent clock handles retain two whole 44 pt targets",
          arguments: [0, 180, 540, 900, 1260, 1435], [0, 100])
    func squareHandles(bed: Int, offset: Int) async throws {
        let wake = SleepDialMath.wrapped(bed + offset)
        let dial = SleepDial(bed: .constant(bed), wake: .constant(wake), duration: SleepDialMath.duration(bed: bed, wake: wake))
            .ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, dial) { w in
            try await w.settle()
            let handles = try ["checkin.dial.bed", "checkin.dial.wake"].map { id in
                try #require(w.nodes().first { $0.identifier == id }).frame
            }
            for frame in handles {
                #expect(abs(frame.width - 44) < 0.5 && abs(frame.height - 44) < 0.5)
            }
            let overlap = handles[0].intersection(handles[1])
            #expect(overlap.isNull || overlap.isEmpty)
        }
    }
}
