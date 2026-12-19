#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Expose the scroll content in a tall host. Compare actual accessibility frames to untruncated SwiftUI
/// typography, including each word on its own (a taller box alone can hide a mid-word break).
@MainActor
@Suite(.serialized)
struct DirectionActivityLayoutTests {
    private let locale = Locale(identifier: "de_DE")
    private let english = Locale(identifier: "en_AU") // English with metric distances.
    private let width: CGFloat = 393
    private let size = DynamicTypeSize.accessibility5

    @Test(arguments: ["en_AU", "de_DE"])
    func activityDurationUsesSpacedUnits(_ identifier: String) {
        let locale = Locale(identifier: identifier)
        #expect(DirectionDetailFormat.activityDuration(.seconds(32 * 60), locale: locale) == "32 min")
        #expect(DirectionDetailFormat.activityDuration(.seconds(16 * 3600), locale: locale) == "16 h")
        #expect(DirectionDetailFormat.activityDuration(.seconds(65 * 60), locale: locale) == "1 h 5 min")
        #expect(DirectionDetailFormat.activityDuration(.zero, locale: locale) == "0 min")
    }

    @Test(arguments: [false, true])
    func formShowsGermanLabelsAndTheWholeSpeedWarning(tooFast: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.activitiesManual: true, .designDirection: true])
        let model = AddActivityModel(env: rig.env, day: rig.clock.now().addingTimeInterval(-2 * 86_400))
        model.end = model.start.addingTimeInterval(32 * 60)
        model.distanceText = tooFast ? "25" : "5"
        model.effort = 7
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let sheet = DirectionAddActivity { live.form(locale: locale) }
        let frame = tooFast ? "255-3230" : "253-3094"
        var warningCenter: CGFloat?
        try await hosted(sheet, height: 2800, name: frame) { window in
            let heading = try label("Aktivität erfassen", in: window)
            let sport = try label("Sportart", in: window)
            let start = try label("Start", in: window)
            let end = try label("Ende", in: window)
            let duration = try label("Dauer", in: window)
            #expect(duration.value == "32 Minuten")
            check("32 min", in: duration.frame.insetBy(dx: DirectionSpacing.controlPadding, dy: DirectionActivityMetrics.rowInset), style: .bodyM)
            let save = try label("Speichern", in: window)
            check(heading.label, in: heading.frame, style: .button)
            check(save.label, in: save.frame.insetBy(dx: DirectionSpacing.controlPadding, dy: 0), style: .button)
            #expect(sport.value == "Outdoor-Lauf" && save.isEnabled)
            for row in [sport, start, end, duration] {
                let box = row.frame.insetBy(dx: DirectionSpacing.controlPadding, dy: DirectionActivityMetrics.rowInset)
                check(row.label, in: box, style: .bodyLMedium)
                if row.identifier != "addActivity.duration", let value = row.value {
                    check(value, in: box.insetBy(dx: DirectionSurfaceMetrics.settingsIcon, dy: 0), style: .bodyM)
                }
            }
            let scale = try #require(window.nodes().first { $0.identifier == "direction.effort.scale" })
            let contentWidth = width - 2 * (DirectionSpacing.cardPadding + DirectionSpacing.controlPadding)
            let upper = try tooFast ? label("Das Tempo ist für diese Sportart ungewöhnlich hoch. Prüfe die Distanz.", in: window) : duration
            if tooFast {
                check(upper.label, in: upper.frame, style: .labelMedium)
                #expect(upper.frame.minY > duration.frame.maxY && upper.frame.maxY < scale.frame.minY)
                let viewport = try #require(window.pageViewport())
                warningCenter = upper.frame.midY - viewport.minY
            }
            let distance = CGRect(x: 0, y: 0, width: contentWidth, height: upper.frame.minY - duration.frame.maxY)
            let effort = CGRect(x: 0, y: 0, width: contentWidth, height: scale.frame.minY - upper.frame.maxY)
            check("Gefühlte Anstrengung (optional)", in: effort, style: .labelMedium)
            if tooFast { check("Distanz (optional)", in: distance, style: .smallMedium) }
            #expect(scale.frame.height >= 44 && scale.frame.maxY < save.frame.minY)
            for node in [sport, start, end, save] {
                #expect(node.frame.height >= 44 && node.frame.width >= 44)
            }
        }
        try await phone(sheet, frame: frame, german: true, warningCenter: warningCenter)
    }

    @Test func measuredDistanceHasReadableLabelAndValue() async throws {
        let rig = DirectionProfileTestRig(flags: [.activitiesManual: true, .designDirection: true])
        let end = rig.clock.now()
        let run = SportActivity(id: UUID(), sport: .running, origin: .recorded, start: end.addingTimeInterval(-1920), end: end,
                                movingSec: 1920, distanceM: 5000, perceivedEffort: 7, notes: nil, clientUpdatedAt: end)
        let model = AddActivityModel(env: rig.env, editing: run, merged: false)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let sheet = DirectionAddActivity { live.form(locale: locale) }
        try await hosted(sheet, height: 2800, name: "255-3312") { window in
            let field = try label("Distanz (optional)", in: window)
            let value = try #require(field.value)
            #expect(field.identifier == "addActivity.measuredDistance" && value == Fmt.distance(meters: 5000, locale: locale))
            let box = field.frame.insetBy(dx: DirectionControlMetrics.textInset, dy: 0)
            check(field.label, in: box, style: .smallMedium)
            check(value, in: box, style: .button)
        }
        try await phone(sheet, frame: "255-3312", german: true)
        let page = sheet.directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: width, height: 1100, typeSize: .large, page) { window in
            try await window.settle()
            let field = try label("Distanz (optional)", in: window)
            let pixels = try WindowPixels(window)
            let box = field.frame.insetBy(dx: DirectionControlMetrics.textInset, dy: 0)
            let background = pixels.at(box.maxX, box.midY)
            let (title, value) = box.divided(atDistance: DirectionControlMetrics.fieldReadoutTop, from: .minYEdge)
            for line in [title, value] {
                #expect(pixels.count(in: line) { NocturneTokenTests.ratio($0, on: background) >= 4.5 } > 10, "Low contrast in \(line)")
            }
        }
    }

    @Test func pickerShowsWholeGermanNamesAndSections() async throws {
        let picker = try sportPicker(locale: locale)
        try await hosted(picker, height: 4000, name: "253-3281") { window in
            let title = try label("Sportart", in: window)
            check(title.label, in: title.frame, style: .button)
            for section in ["Zuletzt", "Laufen", "Rad", "Gehen"] {
                let header = try #require(window.nodes().first { $0.label == section && $0.traits.contains(.header) })
                check(section, in: header.frame, style: .labelMedium)
            }
            let names = ["Krafttraining", "Outdoor-Lauf", "Spaziergang", "Laufband", "Trailrun", "Outdoor-Rad", "Indoor-Rad"]
            for name in names {
                let row = try label(name, in: window)
                #expect(row.isSelected == (name == "Outdoor-Lauf"))
                #expect(row.frame.height >= 44 && row.frame.width >= 44)
                check(name, in: row.frame.insetBy(dx: DirectionSpacing.cardPadding, dy: DirectionSpacing.cardGap), style: .bodyLMedium)
            }
            let chip = try #require(window.nodes().first { $0.label == "Laufen" && $0.traits.contains(.button) })
            check(chip.label, in: chip.frame.insetBy(dx: DirectionControlMetrics.chipInset, dy: 0), style: .bodyMMedium)
        }
        try await phone(picker, frame: "253-3281", german: true)
    }

    private func sportPicker(locale: Locale, query: String = "") throws -> DirectionSportPicker {
        let rig = DirectionProfileTestRig(flags: [.activitiesManual: true, .designDirection: true])
        let preferences = ActivityPreferences(env: rig.env)
        for sport in [Sport.walking, .running, .strength] { preferences.noteUsed(sport) }
        let model = AddActivityModel(env: rig.env, day: rig.clock.now().addingTimeInterval(-86_400))
        model.sport = .running
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let selection = try #require(live.form(locale: locale)?.picker)
        #expect(selection.catalog(query, nil).groups.isEmpty == !query.isEmpty)
        return DirectionSportPicker(selection: selection, query: query)
    }

    @Test func englishPickerAndNoResults() async throws {
        try await phone(sportPicker(locale: english), frame: "253-3281")
        // Padel from the reference is an available sport in the live catalog.
        try await phone(sportPicker(locale: english, query: "curling"), frame: "253-3429")
    }

    enum FormFrame: String, CaseIterable {
        case run = "253-3094"
        case invalidTime = "255-3148"
        case tooFast = "255-3230"
        case measured = "255-3312"
        case strength = "253-3208"
    }

    @Test(arguments: FormFrame.allCases)
    func englishForm(_ frame: FormFrame) async throws {
        let rig = DirectionProfileTestRig(flags: [.activitiesManual: true, .designDirection: true, .trainEnabled: true])
        let sample = DirectionActivityForm.sample
        // The model checks midnight in local time. Recreate the fixture's wall time in that
        // same zone so 07:40–23:40 stays on one day everywhere the test runs.
        let calendar = Calendar(identifier: .gregorian)
        let parts = DirectionDetailFormat.utcCalendar.dateComponents([.year, .month, .day, .hour, .minute], from: sample.start.wrappedValue)
        let start = try #require(calendar.date(from: parts))
        let end = start.addingTimeInterval(sample.duration)
        rig.clock.set(start.addingTimeInterval(3600))
        let model: AddActivityModel
        if frame == .measured {
            let run = SportActivity(id: UUID(), sport: .running, origin: .recorded, start: start, end: end,
                                    movingSec: sample.duration, distanceM: 5_000, perceivedEffort: 7, notes: nil, clientUpdatedAt: start)
            model = AddActivityModel(env: rig.env, editing: run, merged: false)
        } else {
            model = AddActivityModel(env: rig.env, day: start)
            model.sport = frame == .strength ? .strength : .running
            model.start = start
            model.end = frame == .invalidTime ? start.addingTimeInterval(16 * 3600) : end
            model.distanceText = frame == .tooFast ? "25.0" : "5.0"
            model.effort = 7
        }
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let form = try #require(live.form(locale: english))
        #expect(form.nextDay == nil)
        #expect(model.issues == (frame == .invalidTime ? [.endInFuture] : []))
        #expect(form.canSave == (frame != .invalidTime))
        #expect((form.distance?.warning != nil) == (frame == .tooFast))
        #expect(form.suggestsTrain == (frame == .strength))
        #expect((form.measured != nil) == (frame == .measured))
        try await phone(DirectionAddActivity { form }, frame: frame.rawValue, calendar: calendar)
    }

    private func hosted(_ view: some View, height: CGFloat, name: String, body: (HostedWindow) throws -> Void) async throws {
        let content = view.directionPresented().environment(\.locale, locale).environment(\.timeZone, .gmt)
            .onPreferenceChange(Text.LayoutKey.self) { layouts in
                for item in layouts where item.layout.isTruncated {
                    Issue.record("A label was truncated in \(name): \(item.layout)")
                }
            }
        try await HostedWindow.run(width: width, height: height, typeSize: size, category: .accessibilityExtraExtraExtraLarge,
                                   deviceInsets: .zero, content) { window in
            try await window.settle()
            try body(window)
        }
    }

    // The tall hosts expose offscreen accessibility nodes but can exceed drawHierarchy's render limit.
    private func phone(_ view: some View, frame: String, german: Bool = false, calendar: Calendar = DirectionDetailFormat.utcCalendar,
                       warningCenter: CGFloat? = nil) async throws {
        let content = view.directionPresented().environment(\.locale, german ? locale : english)
            .environment(\.calendar, calendar).environment(\.timeZone, calendar.timeZone)
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        let name = frame + (german ? "-de-ax5" : "-en")
        try await HostedWindow.run(width: width, height: 852, typeSize: german ? size : .large,
                                   category: german ? .accessibilityExtraExtraExtraLarge : .large, deviceInsets: insets, content) { window in
            try await window.settle()
            let title = try #require(window.nodes().first { $0.traits.contains(.header) })
            let viewport = try #require(window.pageViewport())
            #expect(title.frame.maxY <= viewport.minY + 1, "The cover header must sit above the scroll view")
            try capture(window, name: name, title: title.frame)
            if let warningCenter {
                let scroll = try #require(window.pageScrollView())
                scroll.setContentOffset(CGPoint(x: 0, y: warningCenter - viewport.height / 2), animated: false)
                try await window.settle()
                let warning = try #require(window.nodes().first { $0.identifier == "addActivity.tooFast" })
                #expect(viewport.contains(warning.frame))
                try capture(window, name: name + "-warning", title: title.frame)
            }
        }
    }

    private func label(_ text: String, in window: HostedWindow) throws -> HostedWindow.Node {
        try #require(window.node(text, exactly: true), "Missing \(text) in \(window.nodes().map(\.label))")
    }

    private func check(_ text: String, in frame: CGRect, style: DirectionTextStyle) {
        func natural(_ string: String, width: CGFloat) -> CGSize {
            let view = Text(verbatim: string).directionText(style).fixedSize(horizontal: false, vertical: true)
                .environment(\.dynamicTypeSize, size).environment(\.locale, locale)
            return UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 10000))
        }
        let needed = natural(text, width: frame.width + 1)
        #expect(frame.height + 1 >= needed.height, "Truncated \(text) in \(frame), needs \(needed)")
        for word in text.split(separator: " ") {
            let single = natural(String(word), width: 10000)
            #expect(frame.width + 1 >= single.width, "Broken word \(word) needs \(single.width), has \(frame.width)")
        }
        #expect(frame.minX >= -1 && frame.maxX <= width + 1)
    }

    private func capture(_ window: HostedWindow, name: String, title: CGRect) throws {
        guard let path = ProcessInfo.processInfo.environment["DIRECTION_ACTIVITY_SHOTS"] else { return }
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
            window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
        }
        let pixels = try WindowPixels(image: image)
        try #require(pixels.brightest(in: title) > 0.8 && pixels.count(in: title, where: { $0.r < 0.25 }) > 0,
                     "Missing title ink or background in \(name)")
        if name == "253-3281-en" {
            // Walking sits under the magnifier. Compare the gap before the prompt with the opposite end of the glass.
            let metrics = DirectionCoverMetrics.self
            let x = DirectionSpacing.controlPadding + metrics.searchInset + DirectionControlMetrics.circleIcon + metrics.searchGap / 2
            let y = window.host.view.safeAreaLayoutGuide.layoutFrame.maxY - DirectionSpacing.cardGap - metrics.searchHeight / 2
            #expect(abs(pixels.at(x, y).r - pixels.at(width - x, y).r) < 0.08, "A grey box shows through the search field")
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"), options: .atomic)
    }
}
#endif
