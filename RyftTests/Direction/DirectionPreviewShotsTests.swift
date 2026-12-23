#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Where the shots go: `RYFT_WEEK_SHOTS_DIR` (`TEST_RUNNER_RYFT_WEEK_SHOTS_DIR=… xcodebuild …`), or the checkout's
/// `build/scratch/week/shots` when that folder exists. `build/` is git-ignored, so a CI checkout never has it and the suite
/// is skipped there. At file scope: the suite's own trait can't name a member of the suite.
private let directionPreviewShotsFolder: URL? = {
    if let path = ProcessInfo.processInfo.environment["RYFT_WEEK_SHOTS_DIR"], !path.isEmpty {
        return URL(fileURLWithPath: path, isDirectory: true)
    }
    let scratch = DirectionSources.repo.appendingPathComponent("build/scratch/week/shots", isDirectory: true)
    var isDirectory: ObjCBool = false
    return FileManager.default.fileExists(atPath: scratch.path, isDirectory: &isDirectory) && isDirectory.boolValue ? scratch : nil
}()

/// Writes the preview before sign-in ("Your first week") as 3x PNGs for the comparison with Figma chapter R, when there is
/// a folder for them (`mkdir -p build/scratch/week/shots`, then `-only-testing:RyftTests/DirectionPreviewShotsTests`);
/// otherwise it does nothing. English and German, in groups that each stay under the plan's time limit:
/// - `questions`: both questions empty and answered and the five examples, at 393 x 852 with that iPhone's safe area;
/// - `weeks`: all fifteen results;
/// - `small` and `ax3`: five pages on a 375 x 667 screen and at accessibility 3, drawn whole (`PagedWindowShot`);
/// - `motion`: four pages with motion on, early in the build-up and after it, to see that it runs and where it ends;
/// - `walk`: one window walked with its buttons, a frame and the stage after each move.
/// Every other shot has quiet motion, so it is the final state. Each PNG has a text file beside it with the accessibility
/// tree. At 393 x 852 and the default text size nothing may scroll: that is the one thing this suite asserts.
@MainActor
@Suite("Direction preview shots", .serialized)
struct DirectionPreviewShotsTests {
    enum Batch: String, CaseIterable, Sendable {
        case questions, weeks, small, ax3, motion, walk
    }

    struct Screen {
        let size: CGSize
        let insets: UIEdgeInsets
        let typeSize: DynamicTypeSize
        let category: UIContentSizeCategory
        /// Whether the page has to fit without scrolling.
        let fits: Bool

        static var frame: Screen {
            Screen(size: CGSize(width: 393, height: 852), insets: UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0),
                   typeSize: .large, category: .large, fits: true)
        }

        static var small: Screen {
            Screen(size: CGSize(width: 375, height: 667), insets: UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0),
                   typeSize: .large, category: .large, fits: false)
        }

        static var ax3: Screen {
            Screen(size: frame.size, insets: frame.insets, typeSize: .accessibility3, category: .accessibilityExtraLarge, fits: false)
        }
    }

    static var goals: [(name: String, goal: DirectionProfileGoal)] {
        [("fitter", .fitter), ("strength", .strength), ("event", .event), ("sleep", .sleep), ("healthy", .healthy)]
    }

    @Test(.enabled(if: directionPreviewShotsFolder != nil), arguments: ["en_US", "de_DE"], Batch.allCases)
    func writes(language: String, group: Batch) async throws {
        let folder = try #require(directionPreviewShotsFolder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let locale = Locale(identifier: language)
        let lang = String(language.prefix(2))
        func shot(_ name: String, _ choice: DirectionPreviewChoice, on screen: Screen = .frame) async throws {
            try await Self.write(lang + "-" + name, choice, locale: locale, screen: screen, to: folder)
        }
        switch group {
        case .questions:
            try await shot("1-goal", DirectionPreviewChoice())
            try await shot("1-goal-selected", DirectionPreviewChoice(goal: .fitter))
            for (name, goal) in Self.goals {
                try await shot("2-example-" + name, DirectionPreviewChoice(stage: .goalExample, goal: goal))
            }
            try await shot("3-rhythm", DirectionPreviewChoice(stage: .rhythm, goal: .fitter))
            try await shot("3-rhythm-selected", DirectionPreviewChoice(stage: .rhythm, goal: .fitter, rhythm: .thrice))
        case .weeks:
            for (name, goal) in Self.goals {
                for rhythm in DirectionPreviewRhythm.allCases {
                    try await shot("4-week-\(name)-\(rhythm.rawValue)", DirectionPreviewChoice(stage: .week, goal: goal, rhythm: rhythm))
                }
            }
        case .small, .ax3:
            let screen = group == .small ? Screen.small : Screen.ax3
            let tag = group.rawValue
            try await shot("\(tag)-1-goal", DirectionPreviewChoice(goal: .strength), on: screen)
            try await shot("\(tag)-2-example-event", DirectionPreviewChoice(stage: .goalExample, goal: .event), on: screen)
            try await shot("\(tag)-2-example-sleep", DirectionPreviewChoice(stage: .goalExample, goal: .sleep), on: screen)
            try await shot("\(tag)-3-rhythm", DirectionPreviewChoice(stage: .rhythm, goal: .sleep, rhythm: .daily), on: screen)
            try await shot("\(tag)-4-week", DirectionPreviewChoice(stage: .week, goal: .event, rhythm: .twice), on: screen)
        case .motion:
            let pages: [(String, DirectionPreviewChoice)] = [
                ("1-goal", DirectionPreviewChoice()),
                ("2-example-fitter", DirectionPreviewChoice(stage: .goalExample, goal: .fitter)),
                ("2-example-event", DirectionPreviewChoice(stage: .goalExample, goal: .event)),
                ("4-week", DirectionPreviewChoice(stage: .week, goal: .fitter, rhythm: .thrice)),
            ]
            for (name, choice) in pages {
                try await Self.writeMotion(lang + "-motion-" + name, choice, locale: locale, to: folder)
            }
        case .walk:
            try await Self.writeWalk(lang + "-walk", locale: locale, to: folder)
        }
    }

    /// One window, motion on, walked with the buttons: goal, Continue, Continue, rhythm, Continue, then "Change rhythm" and
    /// Back. A frame after each move shows the stage that replaced the one before, in place.
    private static func writeWalk(_ name: String, locale: Locale, to folder: URL) async throws {
        let screen = Screen.frame
        let view = DirectionPreviewHost().environment(\.locale, locale)
        try await HostedWindow.run(width: screen.size.width, height: screen.size.height, typeSize: screen.typeSize,
                                   category: screen.category, deviceInsets: screen.insets, usesPreviewEnvironment: false, view) { window in
            window.window.overrideUserInterfaceStyle = .light
            let moves: [(String, String)] = [
                ("1-select", "direction.preview.goal.build_strength"), ("2-continue", "direction.preview.continue"),
                ("3-continue", "direction.preview.continue"), ("4-select", "direction.preview.rhythm.daily"),
                ("5-continue", "direction.preview.continue"), ("6-change-rhythm", "direction.preview.changeRhythm"),
                ("7-back", "direction.preview.back"), ("8-change-goal", "direction.preview.changeGoal"),
            ]
            var log: [String] = []
            for (step, identifier) in moves {
                try await window.wait(identifier) { window.nodes().contains { $0.identifier == identifier && $0.isEnabled } }
                let node = try #require(window.nodes().first { $0.identifier == identifier })
                try #require(node.activate(), "\(identifier) did not activate")
                try await Task.sleep(for: .milliseconds(1700))
                let stages = identifiers(in: window.host.view).filter { $0.hasPrefix("direction.preview.stage.") }.sorted()
                // A loop, not `filter`: two closures over `Node` in this scope trip the compiler ("function type mismatch").
                var selected: [String] = []
                for node in window.nodes() where node.isSelected {
                    if let selectedIdentifier = node.identifier { selected.append(selectedIdentifier) }
                }
                log.append("\(step): \(identifier) → \(stages.joined(separator: ", ")); selected: \(selected.sorted().joined(separator: ", "))")
                let format = UIGraphicsImageRendererFormat()
                format.scale = 3
                format.opaque = true
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds, format: format).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("\(name)-\(step).png"), options: .atomic)
            }
            try log.joined(separator: "\n").write(to: folder.appendingPathComponent(name + ".txt"), atomically: true, encoding: .utf8)
        }
    }

    private static func write(_ name: String, _ choice: DirectionPreviewChoice, locale: Locale, screen: Screen, to folder: URL) async throws {
        let view = DirectionPreviewHost(choice)
            .environment(\.locale, locale)
            .environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: screen.size.width, height: screen.size.height, typeSize: screen.typeSize,
                                   category: screen.category, deviceInsets: screen.insets, usesPreviewEnvironment: false, view) { window in
            window.window.overrideUserInterfaceStyle = .light
            try await window.settle()
            let stage = "direction.preview.stage." + String(choice.stage.step)
            let scroll = try #require(window.pageScrollView(), "\(name): no page scroll view")
            let overflow = scroll.contentSize.height - scroll.bounds.height
            if screen.fits {
                #expect(overflow <= 0.5, "\(name) scrolls by \(overflow) pt at 393 x 852")
            }
            var lines = ["stage container \(stage): \(identifiers(in: window.host.view).contains(stage) ? "found" : "MISSING")",
                         "scroll overflow: \(overflow) pt", ""]
            lines += window.nodes().map { node in
                let frame = node.frame
                let box = "\(Int(frame.minX.rounded())),\(Int(frame.minY.rounded())) \(Int(frame.width.rounded()))x\(Int(frame.height.rounded()))"
                var flags: [String] = []
                if node.isSelected { flags.append("selected") }
                if !node.isEnabled { flags.append("disabled") }
                if node.traits.contains(.header) { flags.append("header") }
                if node.traits.contains(.button) { flags.append("button") }
                return [node.identifier ?? "-", node.label, node.value ?? "", node.hint ?? "", flags.joined(separator: " "), box]
                    .joined(separator: " | ")
            }
            try lines.joined(separator: "\n").write(to: folder.appendingPathComponent(name + ".txt"), atomically: true, encoding: .utf8)
            let image = try await PagedWindowShot.image(window)
            try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"), options: .atomic)
        }
    }

    /// With motion on: one frame early in the build-up and one after everything has run (the explanation ends 1.21 s in).
    private static func writeMotion(_ name: String, _ choice: DirectionPreviewChoice, locale: Locale, to folder: URL) async throws {
        let screen = Screen.frame
        let view = DirectionPreviewHost(choice).environment(\.locale, locale)
        try await HostedWindow.run(width: screen.size.width, height: screen.size.height, typeSize: screen.typeSize,
                                   category: screen.category, deviceInsets: screen.insets, usesPreviewEnvironment: false, view) { window in
            window.window.overrideUserInterfaceStyle = .light
            for (tag, wait) in [("early", Duration.milliseconds(380)), ("late", Duration.milliseconds(2200))] {
                try await Task.sleep(for: wait)
                let format = UIGraphicsImageRendererFormat()
                format.scale = 3
                format.opaque = true
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds, format: format).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: false)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("\(name)-\(tag).png"), options: .atomic)
            }
        }
    }

    /// Every accessibility identifier under `root`, with or without a label: a container has none, so `nodes()` skips it.
    private static func identifiers(in root: NSObject) -> Set<String> {
        var found: Set<String> = []
        var seen: Set<ObjectIdentifier> = []
        func walk(_ object: NSObject, depth: Int) {
            guard depth < 40, seen.insert(ObjectIdentifier(object)).inserted else { return }
            if object.responds(to: NSSelectorFromString("accessibilityIdentifier")),
               let identifier = object.value(forKey: "accessibilityIdentifier") as? String, !identifier.isEmpty {
                found.insert(identifier)
            }
            if let elements = object.accessibilityElements {
                for case let child as NSObject in elements { walk(child, depth: depth + 1) }
            } else {
                let count = object.accessibilityElementCount()
                if count != NSNotFound, count > 0 {
                    for index in 0..<count {
                        if let child = object.accessibilityElement(at: index) as? NSObject { walk(child, depth: depth + 1) }
                    }
                }
            }
            if let view = object as? UIView {
                for sub in view.subviews { walk(sub, depth: depth + 1) }
            }
        }
        walk(root, depth: 0)
        return found
    }
}
#endif
