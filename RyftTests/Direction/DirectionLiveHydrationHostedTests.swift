#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveHydrationHostedTests {
    enum Frame: String, CaseIterable {
        case logged = "255-3398"
        case read = "255-3551"
        case save = "255-3704"
        case portion = "255-3855"
        case duplicate = "255-4030"
        case setup = "255-4195"
        case overwrite = "255-4303"

        var control: String {
            switch self {
            case .logged: "hydration.adjust"
            case .read: "hydration.rescan"
            case .save: "hydration.retry"
            case .portion: "hydration.half"
            case .duplicate: "hydration.again"
            case .setup: "hydration.setup.close"
            case .overwrite: "hydration.overwrite"
            }
        }

        var toast: Bool { self == .logged || self == .read || self == .save }
    }

    actor Writer: NFCTagWriter {
        let contents: HydrationTagContents
        private(set) var writes: [HydrationTagContents?] = []

        init(other: UUID) { contents = HydrationTagContents([NDEFURIRecord(tagID: other).record]) }

        func write(tagID: UUID, confirming contents: HydrationTagContents?) async throws {
            writes.append(contents)
            guard contents == self.contents else { throw NFCTagWriteError.needsOverwrite(self.contents) }
        }
    }

    @Test(arguments: Frame.allCases) func germanAX5(_ frame: Frame) async throws {
        try await check(frame, german: true)
    }

    @Test(arguments: Frame.allCases) func englishDefault(_ frame: Frame) async throws {
        try await check(frame, german: false)
    }

    private func prepare(_ frame: Frame) async throws -> (DirectionScanRig, Writer) {
        let rig = try DirectionScanRig(enabled: frame == .read ? nil : true)
        let other = rig.base.tag(name: "Gym bottle")
        let writer = Writer(other: other.tagId)
        if frame == .read {
            // The router sends an unknown flag to Today. Exercise the coordinator's own config timeout directly.
            let task = Task { await rig.scan.scanned(UUID()) }
            try #require(await eventually { rig.base.clock.pendingSleeps > 0 })
            rig.base.clock.advance(by: .seconds(5))
            await task.value
            try #require(rig.scan.notice == .configUnavailable)
        } else {
            let tag = rig.base.tag(name: frame == .logged ? "Water" : "Desk bottle", mode: frame == .portion ? .askHalf : .instant)
            let setup = frame == .setup || frame == .overwrite
            await rig.seed(setup ? [other] : [tag], logs: frame == .logged ? [rig.base.log(volume: 1000)] : [])
            rig.disk.refusesWrites = frame == .save
            try await rig.open(tag.tagId)
            if frame == .duplicate { try await rig.open(tag.tagId) }
        }
        return (rig, writer)
    }

    private func today(_ rig: DirectionScanRig, writer: Writer, locale: Locale) -> some View {
        let studio = DirectionScenarioStore(options: .init(scenario: .device, start: .app), clock: .held)
        return DirectionAppShell(content: studio.content(.fixture(locale: locale)), state: studio.shellState, sheet: .constant(nil),
                                 selection: .constant(.today), actions: studio.shellActions())
            .directionPresented().hydrationScanSurface(writer: writer)
            .environment(\.hydrationScan, rig.scan).environment(\.appEnvironment, rig.env)
            .environment(\.locale, locale).environment(\.timeZone, DirectionDetailFormat.utcCalendar.timeZone)
    }

    private func check(_ frame: Frame, german: Bool) async throws {
        let (rig, writer) = try await prepare(frame)
        let locale = Locale(identifier: german ? "de_DE" : "en_US")
        let content = today(rig, writer: writer, locale: locale)
        try await HostedWindow.run(width: 393, height: 852, typeSize: german ? .accessibility5 : .large,
                                   category: german ? .accessibilityExtraExtraExtraLarge : .large,
                                   deviceInsets: .init(top: 52, left: 0, bottom: 34, right: 0), content) { window in
            if frame == .setup || frame == .overwrite {
                try await window.wait("Setup cover") { node("hydration.setup.close", window) != nil }
                try await window.waitForTransitions()
                try await enterName(window)
                if frame == .overwrite {
                    try await activate("hydration.sticker.write", window, scroll: true)
                }
            }
            try await window.wait(frame.control) { node(frame.control, window) != nil }
            try await window.waitForTransitions()
            try await window.settle()
            let control = try #require(node(frame.control, window))
            #expect(control.frame.width >= 44 && control.frame.height >= 44, "\(control.frame)")
            #expect(!control.label.isEmpty)
            if frame == .portion { #expect(control.value == "250 ml") }
            if frame == .logged {
                let message = try #require(node("hydration.scan.message", window))
                #expect(message.label.contains(german ? "Getränk erfasst" : "Drink logged"))
                #expect(message.label.contains("500 ml"))
                let tab = try #require(node("direction.tab.today", window))
                #expect(control.frame.maxY < tab.frame.minY)
            }
            if frame == .overwrite {
                #expect(window.nodes(in: window.presentedView).contains { $0.label.contains("Gym bottle") })
                #expect(await writer.writes.count == 1)
            }
            let bounds = window.window.bounds
            let image = UIGraphicsImageRenderer(bounds: bounds).image { _ in
                window.window.drawHierarchy(in: bounds, afterScreenUpdates: true)
            }
            try HostedShot.write(image, named: "\(frame.rawValue)-\(german ? "de-ax5" : "en")")
            if !german { try await exercise(frame, rig: rig, writer: writer, window: window) }
        }
        if german { try await checkLines(frame, locale: locale) }
    }

    /// Sheet preferences don't propagate to the presenter. Measure the same coordinator output at the device width.
    private func checkLines(_ frame: Frame, locale: Locale) async throws {
        let (rig, writer) = try await prepare(frame)
        let adapter = rig.adapter(locale)
        let lines = DirectionLiveImportHostedTests.Lines()
        let content = Group {
            if frame.toast {
                adapter.toast.padding(.horizontal, DirectionSpacing.cardPadding)
            } else if frame == .overwrite {
                adapter.overwrite(writer.contents, confirm: {}, cancel: {})
            } else if let item = adapter.presentation(cover: frame == .setup).wrappedValue {
                adapter.contents(item, writer: writer)
            }
        }
        .onPreferenceChange(Text.LayoutKey.self) { lines.record($0) }
        .directionPresented().environment(\.appEnvironment, rig.env).environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 852, typeSize: .accessibility5, category: .accessibilityExtraExtraExtraLarge, content) { window in
            try await window.wait("Scan labels") { lines.labels > 1 }
            try await lines.settle(window)
            #expect(lines.labels > 1)
            #expect(lines.problems.isEmpty, "\(lines.problems)")
        }
    }

    private func exercise(_ frame: Frame, rig: DirectionScanRig, writer: Writer, window: HostedWindow) async throws {
        switch frame {
        case .read:
            try await activate(frame.control, window)
            #expect(rig.scan.notice == nil && rig.base.api.calls.isEmpty && rig.store.todayLogs.isEmpty)
        case .save:
            let id = try #require(rig.store.todayLogs.first?.clientLogId)
            try await activate(frame.control, window)
            #expect(rig.scan.notice == .saveFailed && rig.scan.banner == nil)
            rig.disk.refusesWrites = false
            try await activate(frame.control, window)
            #expect(rig.queued.map(\.write.logID) == [id] && rig.scan.banner?.logID == id)
        case .portion, .logged, .duplicate:
            try await activate(frame == .duplicate ? "hydration.change" : frame.control, window)
            let id = try #require(rig.queued.first?.write.logID)
            #expect(rig.store.loggedVolume(id) == 250)
            #expect(rig.queued.count == 1 && rig.base.api.calls.isEmpty)
        case .setup:
            guard case .setup(let id, nil) = rig.scan.presented else {
                Issue.record("Expected a new sticker")
                return
            }
            try await activate("hydration.sticker.save", window, scroll: true)
            try await window.wait("Offline setup retained") { rig.queued.count == 1 && node("hydration.sticker.problem", window) != nil }
            #expect(nameField(window)?.text == "Desk bottle")
            #expect(rig.base.api.calls.isEmpty)
            rig.env.connectivityMonitor.update(true)
            try await activate("hydration.sticker.save", window, scroll: true)
            try await window.wait("Saved once") { rig.scan.banner != nil && rig.scan.presented == nil }
            await rig.store.sync()
            #expect(rig.base.api.calls.filter { $0 == .put(id, 0) }.count == 1)
            #expect(rig.base.api.creates.map(\.tagId) == [id] && rig.queued.isEmpty)
        case .overwrite:
            try await activate("hydration.confirm.cancel", window)
            try await window.wait("Cancelled overwrite") { node("hydration.sticker.write", window)?.isEnabled == true }
            try await window.waitForTransitions()
            #expect(await writer.writes == [nil])
            try await activate("hydration.sticker.write", window, scroll: true)
            try await activate(frame.control, window)
            try await window.wait("Overwrite returned to setup") {
                node("hydration.sticker.write", window)?.isEnabled == true
            }
            #expect(await writer.writes == [nil, nil, writer.contents])
            #expect(rig.store.todayLogs.isEmpty && rig.queued.isEmpty)
        }
    }

    @Test(arguments: [Frame.logged, .setup, .portion, .duplicate, .overwrite])
    func signOutClosesThePreviousAccountsScan(_ frame: Frame) async throws {
        let (rig, writer) = try await prepare(frame)
        let content = today(rig, writer: writer, locale: Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 393, height: 852, content) { window in
            if frame == .overwrite { try await activate("hydration.sticker.write", window, scroll: true) }
            try await window.wait(frame.control) { node(frame.control, window) != nil }
            try await window.waitForTransitions()
            await rig.env.auth.signOut()
            try await window.wait("Scan closed") { window.presentedView == nil && node(frame.control, window) == nil }
            #expect(rig.scan.presented == nil && rig.scan.banner == nil && rig.scan.notice == nil)
            if frame == .overwrite { #expect(await writer.writes.count == 1) }
        }
    }

    @Test func flagOffUsesTheLegacyBanner() async throws {
        let rig = try DirectionScanRig(direction: false)
        let tag = rig.base.tag()
        await rig.seed([tag])
        try await rig.open(tag.tagId)
        let view = Color.clear.hydrationScanSurface().environment(\.hydrationScan, rig.scan)
            .environment(\.appEnvironment, rig.env).environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 393, height: 852, view) { window in
            try await window.wait("Legacy undo") { window.node("Undo") != nil }
            #expect(node("hydration.adjust", window) == nil)
        }
    }

    private func node(_ id: String, _ window: HostedWindow) -> HostedWindow.Node? {
        window.nodes(in: window.presentedView).first { $0.identifier == id }
    }

    private func activate(_ id: String, _ window: HostedWindow, scroll: Bool = false) async throws {
        try await window.wait(id) {
            if scroll, let root = window.presentedView, let page = find(UIScrollView.self, in: root),
               page.contentSize.height > page.bounds.height {
                let end = page.contentSize.height + page.adjustedContentInset.bottom - page.bounds.height
                page.setContentOffset(CGPoint(x: 0, y: end), animated: false)
            }
            return node(id, window)?.isEnabled == true
        }
        let button = try #require(node(id, window))
        try #require(button.activate())
    }

    private func find<T: UIView>(_ type: T.Type, in view: UIView) -> T? {
        if let match = view as? T { return match }
        return view.subviews.lazy.compactMap { find(type, in: $0) }.first
    }

    private func nameField(_ window: HostedWindow) -> UITextField? {
        window.presentedView.flatMap { find(UITextField.self, in: $0) }
    }

    private func enterName(_ window: HostedWindow) async throws {
        let oldKey = window.window.windowScene?.keyWindow
        window.window.makeKey()
        defer { oldKey?.makeKey() }
        try await window.wait("Sticker name") { nameField(window) != nil }
        let field = try #require(nameField(window))
        try #require(window.window.isKeyWindow && field.becomeFirstResponder() && field.isFirstResponder)
        field.insertText("Desk bottle")
        field.resignFirstResponder()
        try await window.settle()
    }
}
#endif
