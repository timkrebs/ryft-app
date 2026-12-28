#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct ActivityRecoveryTests {
    @Test(arguments: [ActivityReadAccess.available, .offline, .unavailable])
    func statusAndRetryKeepTheVisibleDay(access: ActivityReadAccess) async throws {
        let calendar = DirectionDetailFormat.utcCalendar
        let date = calendar.startOfDay(for: .now)
        var requests: [Bool] = []
        let row = DirectionTrainActivity(id: "cached", title: "Morning walk", detail: "10 min", icon: .dumbbell, strength: false)
        let source = DirectionTrainBrowserSource(
            calendar: calendar, historyDays: date...date, isCurrent: { true },
            access: { access }, includesActivities: { true },
            rows: { _ in [DirectionTrainBrowserRow(row: row, destination: nil)] },
            refresh: { day, manual in
                #expect(day == date)
                requests.append(manual)
                return manual || access == .offline
            },
            history: Text(""), activities: Text(""), date: Text(""), empty: Text("")
        )
        let view = ScrollView {
            DirectionTodayWeek().padding(14)
        }
        .background(DirectionColor.cloud)
        .directionPresented()
        .environment(\.locale, Locale(identifier: "de_DE"))
        .environment(\.todayAgenda, TodayAgenda(source: source, canAdd: false))
        try await HostedWindow.run(width: 375, height: 812, view) { host in
            let identifier = access == .available ? "activities.retry" : access == .offline ? "activities.offline" : "activities.unavailable"
            try await host.wait("Activity notice") { host.nodes().contains { $0.identifier == identifier } && !requests.isEmpty }
            #expect(host.nodes().contains { $0.label.contains(row.title) })
            try await capture(host, name: identifier)
            let retry = host.nodes().first { $0.identifier == "activities.retry" }
            if access == .available {
                try #require(retry?.activate() == true)
                try await host.wait("Retry completed") {
                    requests == [false, true] && !host.nodes().contains { $0.identifier == identifier }
                }
            } else {
                #expect(retry == nil)
            }
        }
    }

    @Test func waterRetryDoesNotHideUndo() async throws {
        var retries = 0
        var undos = 0
        var data = FuelHomeData.orchardPreview
        data.notice = "Synchronisierung fehlgeschlagen."
        let actions = FuelHomeActions(undo: { undos += 1 }, retryWater: { retries += 1 })
        let view = ScrollView {
            DirectionFuelHome(data: data, actions: actions).padding(14)
        }
        .background(DirectionColor.cloud)
        .directionPresented()
        .environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 320, height: 900, typeSize: .accessibility2, category: .accessibilityLarge, view) { host in
            try await host.wait("Undo") { host.nodes().contains { $0.identifier == "fuel.undoWater" } }
            try await capture(host, name: "water")
            let undo = try #require(host.nodes().first { $0.identifier == "fuel.undoWater" })
            let retry = try #require(host.nodes().first { $0.identifier == "fuel.retryWater" })
            #expect(undo.frame.height >= 44 && retry.frame.height >= 44)
            #expect(undo.activate())
            #expect(undos == 1 && retries == 0)
            #expect(retry.activate())
            #expect(retries == 1 && undos == 1)
        }
    }

    private func capture(_ host: HostedWindow, name: String) async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/RecoveryReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.settle()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }
}
#endif
