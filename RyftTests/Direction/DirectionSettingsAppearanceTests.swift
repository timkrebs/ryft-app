#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// HostedWindow supplies dark system traits. Exercise the live adapter with an isolated account.
@MainActor
@Suite(.serialized)
struct DirectionSettingsAppearanceTests {
    @Test(arguments: DirectionProfileRoute.allCases)
    func settings(_ route: DirectionProfileRoute) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.state.openProfile()
        let content = DirectionProfilePage(route, profile: rig.input()).directionPresented()
        try await check(rig.hosting(content), name: route.rawValue)
    }

    @Test(arguments: [DirectionProfilePresentation.age, .syncDetails, .licences, .problem, .feature])
    func destinations(_ destination: DirectionProfilePresentation) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.state.openProfile()
        let resources = try #require(rig.input().resources)
        let page = NavigationStack { resources.destination(destination) }.directionPresented()
        try await check(rig.hosting(page), name: destination.rawValue)
    }

    @Test func sharedSettingsSheets() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.state.openProfile()
        let methods = NavigationStack { SignInMethodsView(isSheet: true, directionEntry: true) }.presentedRoot()
        try await check(rig.hosting(methods.directionPresented()), name: "signInMethods")
        let picker = TrackerPickerSheet(model: rig.screens.profile.devices, isCurrentAccount: { true }).presentedRoot()
        try await check(rig.hosting(picker.directionPresented()), name: "addDevice")
        let schedule = SleepScheduleView(planner: rig.screens.bedtime).presentedRoot()
        try await check(rig.hosting(schedule.directionPresented()), name: "wakeSchedule")
    }

    private func check(_ view: some View, name: String) async throws {
        try await HostedWindow.run(width: 390, height: 844, usesPreviewEnvironment: false, view) { window in
            try await window.settle()
            let frame = window.window.bounds
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let image = UIGraphicsImageRenderer(bounds: frame, format: format).image { _ in
                window.window.drawHierarchy(in: frame, afterScreenUpdates: true)
            }
            let pixels = try WindowPixels(image: image)
            let light = pixels.count(in: frame) { min($0.r, $0.g, $0.b) > 0.85 }
            #expect(light > Int(frame.width * frame.height * 0.5), "Expected light page chrome on \\(name)")
            #expect(!window.nodes().isEmpty, "Missing content on \\(name)")
            let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent().appendingPathComponent("build/CabinReview")
            if FileManager.default.fileExists(atPath: folder.path) {
                try image.pngData()?.write(to: folder.appendingPathComponent("route-" + name + ".png"))
            }
        }
    }
}
#endif
