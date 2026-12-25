#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// A local review folder opts into native screenshots. No login or system permission is requested.
@MainActor
@Suite(.serialized)
struct DawnSetupReviewTests {
    @Test(arguments: ["de", "en"])
    func authenticatedSetup(language: String) async throws {
        let directory = DirectionSources.repo.appendingPathComponent("build/DawnReview", isDirectory: true)
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        let locale = Locale(identifier: language)
        for step in 6...12 {
            let view = page(step, rig: rig, locale: locale)
                .environment(\.locale, locale)
                .environment(\.appEnvironment, rig.env)
                .environment(\.directionQuietMotion, true)
                .directionPresented()
            let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
            try await HostedWindow.run(width: 393, height: 852, deviceInsets: insets, view) { host in
                host.window.overrideUserInterfaceStyle = .light
                try await host.settle()
                let bounds = host.window.bounds
                let shot = UIGraphicsImageRenderer(bounds: bounds).image { _ in
                    host.window.drawHierarchy(in: bounds, afterScreenUpdates: true)
                }
                #expect(shot.size == bounds.size)
                let name = String(format: "setup-%02d-", step) + language + ".png"
                try #require(shot.pngData()).write(to: directory.appendingPathComponent(name), options: .atomic)
            }
        }
        #expect(rig.notifier.authorizationPrompts == 0)
        #expect(rig.api.count("patchNotifications") == 0)
    }

    @ViewBuilder private func page(_ step: Int, rig: DirectionProfileTestRig, locale: Locale) -> some View {
        switch step {
        case 6:
            DirectionConsentGate(header: .init(back: {}), title: nil, lead: nil, earlierConsent: nil,
                                 policy: Text("read_the_privacy_policy", tableName: "Direction"), version: "preview",
                                 error: DirectionGateError(message: nil), policyFailure: nil, retry: nil, reconsentCrashChoice: nil,
                                 busy: false, loadPolicy: {}, openPolicy: {}, agree: { _, _ in })
        case 7:
            DirectionAboutYouHost()
        case 8:
            DirectionWearGate(rows: DirectionWearRouting.rows(direct: []), back: {}) { _ in }
        case 9:
            DirectionActivityLocationPage(back: {}, step: 5, proceed: {})
        case 10:
            DirectionLiveNotifications(push: rig.screens.push, back: {}, isCurrent: { true }, preferences: rig.screens.profileNotifications)
        case 11:
            DirectionSetupOverview(data: .init(goal: .strength, source: .waiting, recordings: true, notificationsAllowed: false),
                                   title: nil, back: nil, timeline: DirectionOnboardingCopy.wearableTimeline(locale: locale),
                                   tour: {}, openToday: {})
        default:
            ScrollView {
                DirectionToday(data: DirectionDeviceFixtures.device.today, states: DirectionStateFixtures.data, state: .device)
            }.background(DirectionColor.cloud.ignoresSafeArea())
        }
    }
}
#endif
