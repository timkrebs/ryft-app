#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionHigAShotsTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"] != nil))
    func capturesHigA() async throws {
        let environment = ProcessInfo.processInfo.environment
        let path = try #require(environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"])
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let language = environment["RYFT_SHOT_LANG"] ?? "en"
        let ax5 = environment["RYFT_SHOT_AX5"] == "1"
        let locale = Locale(identifier: language)
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true, .pushEnabled: true])
        await rig.ready()
        let profile = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: locale)
            .input(prompts: ProfilePrompts(), appIcons: DirectionAppIconPicker(client: DirectionMemoryAppIcons()), policy: {}, signInMethods: {})
        let device = DirectionDeviceFixtures.device
        let edit = try #require(profile.live?.baselines.first { $0.id == "sleepNeed" })

        func capture(_ name: String, _ page: some View) async throws {
            let view = page.directionPresented()
                .environment(\.directionComingSoon, [.fuel, .plus, .nutrition, .garmin, .ryftAge, .activities])
                .environment(\.timeZone, .gmt)
            try await HostedWindow.run(width: 402, height: 874, typeSize: ax5 ? .accessibility5 : .large,
                                       category: ax5 ? .accessibilityExtraExtraExtraLarge : .large, usesPreviewEnvironment: false,
                                       rig.hosting(view, locale: locale)) { window in
                try await window.waitForTransitions()
                try await window.settle()
                window.window.layoutIfNeeded()
                let renderer = UIGraphicsImageRenderer(bounds: window.window.bounds)
                let image = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
                let png = try #require(image.pngData())
                try png.write(to: folder.appendingPathComponent("\(name)-\(language)\(ax5 ? "-ax5" : "").png"), options: .atomic)
            }
        }

        try await capture("plus", DirectionRyftPlus(profile: profile, comingSoon: true))
        try await capture("profile", DirectionProfile(profile: profile))
        try await capture("fuel", DirectionTabPage(.fuel, day: MockData.today) {
            DirectionFuel(data: .comingSoon, isComingSoon: true)
        }.directionTabScroll())
        try await capture("quickadd", DirectionQuickAdd(data: nil) {})
        try await capture("notifications", DirectionProfilePage(.notifications, profile: profile))
        try await capture("bedtime", DirectionProfilePage(.bedtime, profile: profile))
        try await capture("trainload", DirectionTrainLoad(data: device.loadData))
        try await capture("musclegroups", DirectionMuscleGroups(data: device.muscleData))
        try await capture("health", DirectionTabPage(.health, day: MockData.today) {
            DirectionHealth(data: device.healthData, selected: .constant(.hrv))
        }.directionTabScroll())
        try await capture("train", DirectionTabPage(.train, day: MockData.today) {
            DirectionTrain(data: device.trainData(locale: locale))
        }.directionTabScroll())
        try await capture("workout", DirectionWorkoutFixtures.screen(locale: locale))
        let detail = MockData.todayDetail
        let sleep = DirectionLiveSleep(day: MockData.today, calendar: DirectionDetailFormat.utcCalendar,
                                       detail: detail.sleep, rangeNight: nil, entered: nil)
        let night = sleep.night(score: detail.score, minutes: detail.sleep?.totalMin, bedtime: nil, wake: nil)
        let data = sleep.page(score: detail.score, night: night, hrv: device.hrv, hrvMetric: nil, hrvDelta: device.delta,
                              changes: .init(efficiency: 2, debt: -25))
        try await capture("sleepdetail", DirectionSleepDetail(data: data))
        try await capture("editor", DirectionProfileEditor(edit: edit))
        try await capture("report", DirectionLiveReport(model: rig.screens.profile.report, owner: AccountBinding(rig.env), initialCategory: .idea))
    }
}
#endif
