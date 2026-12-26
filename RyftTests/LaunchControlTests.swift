import Foundation
import SwiftUI
import UIKit
import Testing
@testable import Ryft

@MainActor
struct LaunchControlTests {
    private let fixture = """
    { "flags": { "sync.gzip": true }, "evaluated_at": "2026-12-25T09:00:00Z", "ttl_sec": 21600,
      "privacy_policy_version": "2026-12-17", "privacy_policy_url": "https://example.test/privacy",
      "analytics": null, "app_attest": "off", "invite_required": false,
      "maintenance": { "state": "known", "paused": [ { "scope": "sync", "retry_after_sec": 300, "since": "2026-12-25T08:40:00Z" } ] },
      "app_update": { "state": "none", "soft_min_build": null, "hard_min_build": null } }
    """

    @Test func importResumeIncludesTrainingPrerequisites() {
        #expect(LaunchControls.resumesImports([.training]))
        #expect(LaunchControls.resumesImports([.imports]))
        #expect(!LaunchControls.resumesImports([.connections, .sync]))
    }

    @Test func configCompatibility() throws {
        let c = try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data(fixture.utf8))
        #expect(c.inviteRequired == false)
        #expect(c.maintenance?.knownPauses?.first?.retryAfterSec == 300)
        #expect(c.appUpdate?.state == "none")
        let old = try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data("""
        {"flags":{},"evaluated_at":"2026-12-25T09:00:00Z","ttl_sec":21600}
        """.utf8))
        #expect(old.inviteRequired == nil && old.appUpdate == nil && old.maintenance == nil)
    }

    @Test func accountIsolationAndOrderedRelease() throws {
        let name = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let first = LaunchControls(defaults: defaults, account: "A")
        let c = try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data(fixture.utf8))
        let refusal = LaunchRefusal(code: "account_blocked", scope: nil, state: nil)
        #expect(first.refused(refusal, status: 403, scope: nil, retry: nil, now: .now, jitter: 0))
        first.config(c, started: 0)
        #expect(first.locked && !first.needsProfile)
        let next = LaunchControls(defaults: defaults, account: "A")
        #expect(next.locked && !LaunchControls(defaults: defaults, account: "B").locked)
        try next.check("GET", "/v1/config", body: nil, now: .now)
        try next.check("GET", "/v1/config", body: nil, now: .now, admittedProbe: true)
        #expect(throws: CancellationError.self) { try next.check("GET", "/v1/config", body: nil, now: .now) }
        try next.check("DELETE", "/v1/me/consent", body: nil, now: .now)
        try next.check("GET", "/v1/me/nutrition-export", body: nil, now: .now)
        try next.check("POST", "/v1/sync", body: Data(#"{"deleted":["example"]}"#.utf8), now: .now)
        #expect(throws: CancellationError.self) {
            try next.check("POST", "/v1/sync", body: Data(#"{"deleted":["example"],"samples":[{}]}"#.utf8), now: .now)
        }
        next.config(c, started: next.revision)
        #expect(next.locked && next.needsProfile)
        next.profileReceived(started: next.revision)
        #expect(!next.locked)
    }

    @Test func unknownIsNotAnUnlockAndSoftOnlyOnce() throws {
        let name = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let controls = LaunchControls(defaults: defaults)
        var c = try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data(fixture.utf8))
        for state in ["hard", "future", "unknown", "soft"] {
            c.appUpdate = BuildPolicy(state: state, softMinBuild: "2", hardMinBuild: nil)
            controls.config(c, started: controls.revision)
            #expect(controls.locked == (state != "soft"))
        }
        #expect(controls.soft == "2")
        controls.markPresented()
        controls.config(c, started: controls.revision)
        #expect(controls.soft == "2")
        let next = LaunchControls(defaults: defaults)
        next.config(c, started: 0)
        #expect(next.soft == nil)
        controls.dismiss()
        #expect(controls.soft == nil)
        c.appUpdate = BuildPolicy(state: "soft", softMinBuild: "3", hardMinBuild: nil)
        controls.config(c, started: controls.revision)
        #expect(controls.soft == "3")
    }

    @Test func onlyAnExplicitReleaseReopensAfterRestart() throws {
        let name = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let start = Date.now
        let wait = LaunchRefusal(code: "maintenance", scope: "sync", state: "paused")
        let controls = LaunchControls(defaults: defaults)
        #expect(controls.refused(wait, status: 503, scope: .sync, retry: 300, now: start, jitter: 0))
        let restored = LaunchControls(defaults: defaults)
        let config = try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data(fixture.utf8))
        restored.config(config, started: 0)
        #expect(throws: CancellationError.self) { try restored.check("POST", "/v1/sync", body: nil, now: start) }
        #expect(restored.elapsed(at: start.addingTimeInterval(300)) == [.sync])
        try restored.check("POST", "/v1/sync", body: nil, now: start.addingTimeInterval(300))
    }

    @Test func unknownScopeHoldsOnlyTheRequestQueue() throws {
        let controls = LaunchControls()
        let start = Date.now
        let wait = LaunchRefusal(code: "maintenance", scope: "future", state: "future")
        #expect(controls.refused(wait, status: 503, scope: .training, retry: 300, now: start, jitter: 0.2))
        #expect(controls.nextRetry == start.addingTimeInterval(360))
        #expect(controls.notice == String(localized: "Uploads are delayed. Your data is safe on this device and uploads later."))
        #expect(throws: CancellationError.self) { try controls.check("PUT", "/v1/sessions/b", body: nil, now: start) }
        try controls.check("POST", "/v1/sync", body: nil, now: start)
        #expect(controls.elapsed(at: start.addingTimeInterval(359)).isEmpty)
        #expect(controls.elapsed(at: start.addingTimeInterval(360)) == [.training])
    }
}

@MainActor
@Suite(.serialized)
struct LaunchControlScreenTests {
    @Test(arguments: [true, false])
    func controlsRemainReadable(blocked: Bool) async throws {
        for (locale, size, category) in [("de", DynamicTypeSize.large, UIContentSizeCategory.large),
                                         ("en", .large, .large), ("de", .accessibility3, .accessibilityExtraLarge)] {
            let state = AppState.preview()
            let view = LaunchControlView(blocked: blocked)
                .previewEnvironment(state).environment(\.locale, Locale(identifier: locale)).preferredColorScheme(.light)
            try await HostedWindow.run(width: 375, height: 812, bottomInset: 34, typeSize: size, category: category, view) { window in
                try await window.settle()
                let image = try await PagedWindowShot.image(window)
                let suffix = size == .large ? "" : "-ax3"
                #expect(image.size.width >= 375)
                if let folder = ProcessInfo.processInfo.environment["LAUNCH_SHOTS_DIR"] {
                    try image.pngData()?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("control-\(blocked)-\(locale)\(suffix).png"))
                }
            }
        }
    }
}
