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

    @Test("The old-navigation sync button shares the avatar's square badge on a Ryft surface")
    func syncBadges() async throws {
        let states: [SyncIndicatorState] = [.upToDate, .error(.source), .syncing, .stale(.old)]
        let page = HStack {
            ForEach(states.indices, id: \.self) { i in
                SyncStatusButton(state: states[i], sources: [], now: .distantPast) { true }
            }
        }
        .ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, page) { w in
            try await w.settle()
            let pixels = try WindowPixels(w)
            for state in states {
                let status = SyncStatusText(state: state, sources: [], now: .distantPast)
                let button = try #require(w.nodes().first { $0.identifier == "today.header.sync" && $0.value == status.accessibilityValue })
                let x = button.frame.maxX - Theme.Ryft.grid - Theme.Ryft.space(2)
                let y = button.frame.minY + Theme.Ryft.grid
                let fill = AvatarSyncBadge(state: state).squareFill
                let corner = NocturneTokenTests.resolve(fill == nil ? Theme.Ryft.panel : Theme.Ryft.ink)
                #expect(NocturneTokenTests.matches(pixels.at(x + 0.5, y + 0.5), corner))
                #expect(NocturneTokenTests.matches(pixels.at(x + 4, y + 4), NocturneTokenTests.resolve(fill ?? Theme.Ryft.panel)))
            }
        }
    }

    @Test("At AX3 the four clock numerals fit at full size outside the handles", arguments: [0, 6, 12, 18])
    func hourLabelClearance(hour: Int) async throws {
        let minutes = hour * 60
        let page = VStack(spacing: 32) {
            Text(verbatim: String(hour)).ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
                .fixedSize().accessibilityIdentifier("reference")
            SleepDial(bed: .constant(minutes), wake: .constant(minutes), duration: 0)
        }
        .frame(width: 300)
        .ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, typeSize: .accessibility3, category: .accessibilityExtraLarge, page) { w in
            try await w.settle()
            let nodes = w.nodes()
            let reference = try #require(nodes.first { $0.identifier == "reference" }).frame
            let wake = try #require(nodes.first { $0.identifier == "checkin.dial.wake" }).frame
            let bed = try #require(nodes.first { $0.identifier == "checkin.dial.bed" }).frame
            // Search just beyond the outer handle in the direction of this hour.
            let gap = Theme.Ryft.grid
            var region = CGRect(origin: .zero, size: reference.size)
            region.origin.x = wake.midX - region.width / 2
            region.origin.y = wake.midY - region.height / 2
            switch hour {
            case 0: region.origin.y = wake.minY - gap - region.height
            case 6: region.origin.x = wake.maxX + gap
            case 12: region.origin.y = wake.maxY + gap
            default: region.origin.x = wake.minX - gap - region.width
            }
            let pixels = try WindowPixels(w)
            let muted = NocturneTokenTests.resolve(Theme.Ryft.muted)
            @MainActor func glyph(in rect: CGRect) throws -> CGRect {
                try #require(pixels.box(in: rect) { NocturneTokenTests.matches($0, muted) })
            }
            let actual = try glyph(in: region.insetBy(dx: -1, dy: -1))
            let expected = try glyph(in: reference)
            #expect(abs(actual.width - expected.width) <= 1 && abs(actual.height - expected.height) <= 1)
            #expect(!actual.intersects(wake) && !actual.intersects(bed))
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
