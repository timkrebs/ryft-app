#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor @Suite(.serialized) struct ProfileReviewTests {
    private var folder: URL { DirectionSources.repo.appendingPathComponent("build/CabinReview") }

    @Test func profileSurfaces() async throws {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        let profile = DirectionProfileStore().input()
        let overview = DirectionProfile(profile: profile)
        try await check(overview, "settings", via: "direction.profile.gear", target: "direction.profile.row.body_and_baselines")
        try await check(overview, "buddy", via: "direction.profile.hero.buddy", target: "direction.profile.companion.pli")
        try await check(overview, "progress", via: "direction.profile.week", target: "direction.profile.week.link.goal")
        let routes: [DirectionProfileRoute] = [
            .body, .goal, .account, .notifications, .units, .appIcon, .training, .journal, .bedtime,
            .devices, .appleHealth, .privacy, .whatsNew, .scores, .help, .legal, .advanced
        ]
        for route in routes {
            try await check(overview.environment(\.directionProfileEntry, .path([route])), route.rawValue)
        }
        try await check(DirectionRyftPlus(profile: profile, comingSoon: false), "plus")
    }

    private func check<V: View>(_ view: V, _ name: String, via button: String? = nil, target: String? = nil) async throws {
        let page = view.directionPresented()
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.directionQuietMotion, true)
            .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated, motion: false)))
        try await HostedWindow.run(width: 393, height: 852, page) { host in
            if let button, let target {
                try await host.wait(button) { host.nodes().contains { $0.identifier == button } }
                if button == "direction.profile.gear" { try await save(host, "overview") }
                let row = try #require(host.nodes().first { $0.identifier == button })
                try #require(row.activate())
                try await host.wait(target) { host.nodes().contains { $0.identifier == target } }
            }
            try await save(host, name)
        }
    }

    private func save(_ host: HostedWindow, _ name: String) async throws {
        try await host.waitForTransitions()
        try await host.settle()
        #expect(!host.nodes().isEmpty)
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent("profile-" + name + ".png"))
    }
}
#endif
