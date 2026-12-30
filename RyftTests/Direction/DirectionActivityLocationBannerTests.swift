#if DEBUG
import SwiftUI
import UIKit
import XCTest
@testable import Ryft

/// XCTest keeps the hosted pages and the standalone static art in the architect's result bundle.
final class DirectionActivityLocationBannerTests: XCTestCase {
    private let gpsPreview = ["-RyftRecordingPreview", "1", "-RyftGPSPreview", "1"]
    private let titleID = "onboarding.activityLocation.title"
    private let bodyID = "onboarding.activityLocation.body"
    private let continueID = "onboarding.activityLocation.continue"
    private let openID = "onboarding.allSet.openToday"

    @MainActor
    func testAllSetSmallScreenWithTracker() async throws {
        for language in ["en", "de"] {
            for height: CGFloat in [667, 568] {
                for tracker in [true, false] {
                    try await capture(language: language, tracker: tracker, height: height)
                }
            }
        }
    }

    @MainActor
    func testAllSetLargerTypeWithoutDevice() async throws {
        for language in ["en", "de"] {
            try await capture(language: language, tracker: false, height: 844, accessibility: true)
        }
    }

    @MainActor
    func testTimerAloneSkipsGPSExplanation() async throws {
        try await capture(language: "de", tracker: true, height: 667, gps: false)
    }

    @MainActor
    func testWithdrawalSkipsLocationWithoutFinishing() async throws {
        try await capture(language: "en", tracker: true, height: 667, withdraw: true)
    }

    @MainActor
    private func capture(language: String, tracker: Bool, height: CGFloat, accessibility: Bool = false,
                         withdraw: Bool = false, gps: Bool = true) async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .activitiesRecording: true], ownTrain: true)
        let signedIn = await eventually { rig.auth.isSignedIn }
        XCTAssertTrue(signedIn)
        await rig.ready()
        try await rig.state.repository.refreshUser(mode: .latest)
        let owner = AccountBinding(rig.env)
        rig.env.consent.received(rig.api.remoteConfig, at: rig.clock.now(), binding: owner)
        // A selected maker alone cannot stand in for access after an Apple Health refusal.
        rig.env.settings.healthIntroDeclined = !tracker
        rig.screens.devices.setDirectionWear(tracker ? DirectionWearable.garmin.rawValue : TrackerSelectionStore.iPhone)
        XCTAssertEqual(DirectionLiveInputs.hasDataSource(state: rig.state, screens: rig.screens), tracker)
        let model = rig.screens.onboarding
        XCTAssertNil(model.pendingGate)
        XCTAssertNotNil(DirectionRecordingAccess(env: rig.env, train: rig.train, onboarding: model))

        let locale = Locale(identifier: language)
        let suffix = "\(language)-" + (tracker ? "tracker" : "no-device") + (accessibility ? "-AX3" : "-375x\(Int(height))")
        let page = DirectionLiveMilestone(milestone: .allSet, model: model, arguments: gps ? gpsPreview : []) { owner.isCurrent(in: rig.env) }
            .environment(rig.state)
            .environment(rig.screens)
            .environment(rig.train)
            .environment(\.appEnvironment, rig.env)
            .environment(\.locale, locale)
            .environment(\.directionQuietMotion, true)
            .directionPresented()
        let width: CGFloat = accessibility ? 390 : 375
        let insets = UIEdgeInsets(top: accessibility ? 47 : 20, left: 0, bottom: accessibility ? 34 : 0, right: 0)
        try await HostedWindow.run(width: width, height: height, typeSize: accessibility ? .accessibility3 : .large,
                                   category: accessibility ? .accessibilityExtraLarge : .large, deviceInsets: insets,
                                   usesPreviewEnvironment: false, page) { window in
            window.window.overrideUserInterfaceStyle = .light
            try await window.settle()
            if !gps {
                XCTAssertFalse(window.nodes().contains { $0.identifier == titleID })
                _ = try await timeline(in: window, locale: locale)
                return
            }
            let action = try await location(in: window, locale: locale, accessibility: accessibility,
                                            name: withdraw ? nil : "ActivityLocation-" + suffix)
            XCTAssertNil(window.presentedView)
            if withdraw {
                rig.env.consent.withdrawalRequestStarted()
            } else {
                XCTAssertTrue(action.activate())
            }
            defer { if withdraw { rig.env.consent.withdrawalRequestEnded() } }
            try await waitForTimeline(window)
            _ = try await timeline(in: window, locale: locale, accessibility: accessibility,
                                   name: withdraw ? nil : "AllSet-" + suffix)
            XCTAssertNil(window.presentedView)
            XCTAssertNil(model.directionIntroPage)
            let key = tracker ? "wear_your_device_to_bed" : "onboarding_all_set_today"
            let detail = DirectionUnwiredNotice.localized(key, locale: locale)
            XCTAssertTrue(window.nodes().contains { $0.label.contains(detail) }, key)
        }
    }

    @MainActor
    private func node(_ id: String, key: String, in window: HostedWindow, locale: Locale,
                      fullyVisible: Bool = true) throws -> HostedWindow.Node {
        let matches = window.nodes(exposedOnly: true).filter { $0.identifier == id }
        XCTAssertEqual(matches.count, 1, id)
        let item = try XCTUnwrap(matches.first, id)
        let copy = DirectionUnwiredNotice.localized(key, locale: locale)
        XCTAssertFalse(copy.isEmpty || copy == key)
        XCTAssertEqual(item.label, copy, id)
        XCTAssertFalse(item.frame.isEmpty, id)
        if fullyVisible {
            let viewport = window.window.bounds.inset(by: window.host.view.safeAreaInsets)
            XCTAssertTrue(viewport.contains(item.frame), "\(id) at \(item.frame) outside \(viewport)")
        }
        if id == continueID || id == openID {
            XCTAssertTrue(item.isEnabled && item.traits.contains(.button), id)
            XCTAssertGreaterThanOrEqual(item.frame.height, 44, id)
        } else {
            XCTAssertFalse(item.traits.contains(.button) || item.traits.contains(.link) || item.isAdjustable)
        }
        return item
    }

    @MainActor
    private func location(in window: HostedWindow, locale: Locale, accessibility: Bool = false,
                          name: String? = nil) async throws -> HostedWindow.Node {
        XCTAssertFalse(window.nodes().contains { $0.identifier == openID })
        let title = try node(titleID, key: "onboarding_activity_location_title", in: window, locale: locale)
        let body = try node(bodyID, key: "onboarding_activity_location_body", in: window, locale: locale,
                            fullyVisible: !accessibility)
        XCTAssertLessThan(title.frame.midY, body.frame.midY)
        try await screenshot(window, name: name, accessibility: accessibility)
        let viewport = window.window.bounds.inset(by: window.host.view.safeAreaInsets)
        let textArea = pageScroll(in: window.host.view).map {
            viewport.intersection($0.convert($0.bounds, to: window.window))
        } ?? viewport
        XCTAssertTrue(textArea.contains(title.frame), "Heading \(title.frame) outside \(textArea)")
        XCTAssertGreaterThanOrEqual(body.frame.minX, textArea.minX)
        XCTAssertLessThanOrEqual(body.frame.maxX, textArea.maxX)
        let last = try node(bodyID, key: "onboarding_activity_location_body", in: window, locale: locale,
                            fullyVisible: !accessibility)
        XCTAssertLessThanOrEqual(last.frame.maxY, textArea.maxY)
        return try node(continueID, key: "continue", in: window, locale: locale)
    }

    @MainActor
    private func waitForTimeline(_ window: HostedWindow) async throws {
        try await window.wait("Continue opens All Set") {
            window.nodes().contains { $0.identifier == self.openID }
        }
        try await window.settle()
    }

    @MainActor
    private func timeline(in window: HostedWindow, locale: Locale, accessibility: Bool = false,
                          name: String? = nil) async throws -> HostedWindow.Node {
        for id in [titleID, bodyID, continueID] {
            XCTAssertFalse(window.nodes().contains { $0.identifier == id }, id)
        }
        try await screenshot(window, name: name, accessibility: accessibility)
        return try node(openID, key: "open_today", in: window, locale: locale)
    }

    // HostedWindow.pageScrollView requires full width. The location copy scrolls inside padded margins.
    @MainActor
    private func pageScroll(in view: UIView) -> UIScrollView? {
        guard !view.isHidden, view.alpha > 0 else { return nil }
        if let scroll = view as? UIScrollView, scroll.bounds.height > 0, scroll.contentSize.height > 0 {
            return scroll
        }
        for child in view.subviews {
            if let scroll = pageScroll(in: child) { return scroll }
        }
        return nil
    }

    @MainActor
    private func screenshot(_ window: HostedWindow, name: String?, accessibility: Bool) async throws {
        guard let name else { return }
        let bounds = window.window.bounds
        func captureViewport(_ label: String) {
            let shot = UIGraphicsImageRenderer(bounds: bounds).image { _ in
                window.window.drawHierarchy(in: bounds, afterScreenUpdates: true)
            }
            XCTAssertEqual(shot.size, bounds.size)
            attach(shot, name: label)
        }
        captureViewport(name)
        guard let scroll = pageScroll(in: window.host.view) else { return }
        let inset = scroll.adjustedContentInset
        XCTAssertEqual(scroll.contentOffset.y, -inset.top, accuracy: 0.5, name)
        guard accessibility else { return }
        let end = scroll.contentSize.height + inset.bottom - scroll.bounds.height
        guard end > scroll.contentOffset.y + 0.5 else { return }
        XCTAssertTrue(scroll.isScrollEnabled)
        scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: end), animated: false)
        try await window.settle()
        captureViewport(name + "-bottom")
    }

    @MainActor
    func testDebugAllSetRequiresRecordingAndKeepsOpenTodayAction() async throws {
        let key = "-RyftRecordingPreview"
        for args in [[], [key], [key, "0"], [key, "true"], [key, "1", key, "1"]] {
            XCTAssertFalse(DirectionRecordingAccess.previewOptions(args).gps)
        }
        XCTAssertFalse(DirectionRecordingAccess.previewOptions([key, "1"]).gps)
        XCTAssertTrue(DirectionRecordingAccess.previewOptions(gpsPreview).gps)
        for enabled in [false, true] {
            var opens = 0
            let available = DirectionRecordingAccess.previewOptions(enabled ? gpsPreview : []).gps
            let page = DirectionOnboardingPage(route: .allSet, data: DirectionOnboardingFixtures.data,
                                                flow: .constant(.init()), signInFailed: false,
                                                handlers: .init(finish: { opens += 1 }))
                .environment(\.directionOnboardingRecordingAvailable, available)
                .environment(\.directionQuietMotion, true)
                .environment(\.locale, Locale(identifier: "en"))
                .directionPresented()
            let insets = UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0)
            try await HostedWindow.run(width: 375, height: 667, deviceInsets: insets,
                                       usesPreviewEnvironment: false, page) { window in
                try await window.settle()
                let locale = Locale(identifier: "en")
                if enabled {
                    let action = try await location(in: window, locale: locale)
                    XCTAssertEqual(opens, 0)
                    XCTAssertTrue(action.activate())
                    try await waitForTimeline(window)
                }
                let open = try await timeline(in: window, locale: locale)
                XCTAssertEqual(opens, 0)
                XCTAssertTrue(open.activate())
                try await window.wait("Open Today finishes once") { opens == 1 }
                try await window.settle()
                XCTAssertEqual(opens, 1)
            }
        }
    }

    @MainActor
    func testStaticLocationPageFallback() async throws {
        for language in ["en", "de"] {
            var advances = 0
            let locale = Locale(identifier: language)
            let page = DirectionActivityLocationPage(proceed: { advances += 1 })
                .environment(\.locale, locale)
                .environment(\.directionQuietMotion, true)
                .environment(\.scenePhase, .inactive)
                .directionPresented()
            let insets = UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0)
            try await HostedWindow.run(width: 375, height: 568, deviceInsets: insets,
                                       usesPreviewEnvironment: false, page) { window in
                window.window.overrideUserInterfaceStyle = .light
                try await window.settle()
                let action = try await location(in: window, locale: locale, name: "ActivityLocation-\(language)-static")
                XCTAssertEqual(advances, 0)
                XCTAssertTrue(action.activate())
                try await window.settle()
                XCTAssertEqual(advances, 1)
                XCTAssertNil(window.presentedView)
            }
        }
    }

    @MainActor
    private func attach(_ image: UIImage, name: String) {
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
