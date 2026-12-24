#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Ticket T6 (docs/work/2026-12-23-direction-week/plan.md, decision 2 and motion-coverage.md): the week's motion has the
/// values of the owner's recording, its reduced form is the final state at once, the shared controls that speak it are
/// named, and it stays out of what has its own approved motion. The source rules read `Ryft/Direction` and
/// `Ryft/DirectionLive` with comments and strings blanked; the planted cases are their own control.
@MainActor
@Suite("Direction week motion")
struct DirectionWeekMotionTests {
    private typealias Week = DirectionMotion.Week

    // MARK: the recording's values

    @Test("The durations and the rise are the recording's")
    func values() {
        #expect(Week.titleCrossfadeDuration == 0.09)
        #expect(Week.selectionDuration == 0.105)
        #expect(Week.riseDistance == 9)
        #expect(Week.buildUpDuration == 0.46)
        #expect(Week.chartDelay == 0.19)
        #expect(Week.chartMarkDuration == 0.42)
        #expect(Week.chartDuration == 0.78)
        #expect(Week.explanationDuration == 0.24)
        #expect(Week.highlightDuration == 0.32)
        #expect(Week.firstStepDuration == 0.23)
    }

    @Test("Every animation eases out, with the waits of the recording")
    func animations() {
        #expect(Week.titleCrossfade(reduceMotion: false) == Animation.easeOut(duration: 0.09))
        #expect(Week.selection(reduceMotion: false) == Animation.easeOut(duration: 0.105))
        #expect(Week.rise(index: 0, count: 5, reduceMotion: false) == Animation.easeOut(duration: Week.riseDuration).delay(0))
        #expect(Week.chartReveal(reduceMotion: false) == Animation.easeOut(duration: 0.78).delay(0.19))
        #expect(Week.chartMark(reduceMotion: false) == Animation.easeOut(duration: 0.42).delay(0.19))
        #expect(Week.highlight(reduceMotion: false) == Animation.easeOut(duration: 0.32))
        // The first step follows the highlight; a disclosure's group has nothing before it.
        #expect(Week.firstStep(reduceMotion: false) == Animation.easeOut(duration: 0.23).delay(0.32))
        #expect(Week.followUp(reduceMotion: false) == Animation.easeOut(duration: 0.23))
        // The explanation starts when the chart stands: 190 ms and the chart's own 420 to 780 ms.
        #expect(Week.explanation(reduceMotion: false) == Animation.easeOut(duration: 0.24).delay(0.19 + 0.78))
        #expect(Week.explanation(after: 0.42, reduceMotion: false) == Animation.easeOut(duration: 0.24).delay(0.19 + 0.42))
        #expect(Week.explanation(after: 5, reduceMotion: false) == Week.explanation(reduceMotion: false))
        #expect(Week.explanation(after: 0, reduceMotion: false) == Week.explanation(after: 0.42, reduceMotion: false))
    }

    @Test("A list builds up top to bottom within 460 ms, a chart within 780 ms after its 190 ms")
    func staggers() {
        for count in 1...12 {
            let delays = (0..<count).map { Week.riseDelay(index: $0, count: count) }
            #expect(delays.first == 0, "\(count) rows")
            #expect(delays == delays.sorted(), "\(count) rows")
            #expect(zip(delays, delays.dropFirst()).allSatisfy { $1 - $0 <= Week.riseStep + 1e-9 }, "\(count) rows")
            #expect((delays.last ?? 0) + Week.riseDuration <= Week.buildUpDuration + 1e-9, "\(count) rows")

            let marks = (0..<count).map { Week.chartMarkDelay(index: $0, count: count) }
            #expect(marks.first == Week.chartDelay, "\(count) marks")
            #expect(marks == marks.sorted(), "\(count) marks")
            #expect((marks.last ?? 0) + Week.chartMarkDuration <= Week.chartDelay + Week.chartDuration + 1e-9, "\(count) marks")
        }
        // An index outside the list takes the nearest row's place; it never starts later than the last one.
        #expect(Week.riseDelay(index: -3, count: 5) == 0)
        #expect(Week.riseDelay(index: 99, count: 5) == Week.riseDelay(index: 4, count: 5))
        #expect(Week.riseDelay(index: 0, count: 0) == 0)
        #expect(Week.chartMarkDelay(index: 99, count: 7) == Week.chartMarkDelay(index: 6, count: 7))
    }

    // MARK: the reduced form

    @Test("Reduced, every helper returns no animation")
    func reducedHelpers() {
        let reduced: [(String, Animation?)] = [
            ("titleCrossfade", Week.titleCrossfade(reduceMotion: true)), ("selection", Week.selection(reduceMotion: true)),
            ("rise", Week.rise(index: 3, count: 5, reduceMotion: true)), ("chartMark", Week.chartMark(index: 2, count: 7, reduceMotion: true)),
            ("chartReveal", Week.chartReveal(reduceMotion: true)), ("explanation", Week.explanation(reduceMotion: true)),
            ("highlight", Week.highlight(reduceMotion: true)), ("firstStep", Week.firstStep(reduceMotion: true)),
            ("followUp", Week.followUp(reduceMotion: true)),
        ]
        for (name, animation) in reduced {
            #expect(animation == nil, "\(name)")
        }
        #expect(DirectionMotion.bannerChange(reduceMotion: true) == nil)
        #expect(DirectionValueMotion.animation(reduceMotion: true) == nil)
    }

    @Test("Reduce Motion, VoiceOver, Low Power and the quiet flag each give the reduced form; none of them, the motion")
    func reducedFolds() {
        for mask in 0..<16 {
            let reduced = DirectionInteractionMotion.shouldReduce(quiet: mask & 1 != 0, reduced: mask & 2 != 0,
                                                                  voiceOver: mask & 4 != 0, lowPower: mask & 8 != 0)
            #expect(reduced == (mask != 0), "mask \(mask)")
        }
    }

    @Test("The shapes at their final state fill their frame, and draw nothing before they start")
    func shapes() {
        let rect = CGRect(x: 4, y: 6, width: 30, height: 50)
        #expect(DirectionLeadingRevealShape(progress: 1).path(in: rect).boundingRect == rect)
        #expect(DirectionLeadingRevealShape(progress: 0).path(in: rect).boundingRect.width == 0)
        #expect(DirectionLeadingRevealShape(progress: 7).path(in: rect).boundingRect == rect)
        #expect(DirectionLeadingRevealShape(progress: 1, bleed: 2).path(in: rect).boundingRect == rect.insetBy(dx: -2, dy: -2))
        let full = DirectionRisingBarShape(progress: 1, radius: 4).path(in: rect).boundingRect
        #expect(Self.near(full, rect), "\(full)")
        #expect(DirectionRisingBarShape(progress: 0, radius: 4).path(in: rect).isEmpty)
        let half = DirectionRisingBarShape(progress: 0.5, radius: 4).path(in: rect).boundingRect
        #expect(Self.near(half, CGRect(x: 4, y: 31, width: 30, height: 25)), "the bar stands on its baseline: \(half)")
    }

    private static func near(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) < 0.001 && abs(a.minY - b.minY) < 0.001 && abs(a.width - b.width) < 0.001 && abs(a.height - b.height) < 0.001
    }

    /// The simulator's own settings are the environment of a view drawn here.
    private static func systemKeepsMotion() -> Bool {
        !UIAccessibility.isReduceMotionEnabled && !UIAccessibility.isVoiceOverRunning && !ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    /// A red 20 x 40 pt block under one of the week's modifiers, with `active` false: what a row, a chart or a follow-up is
    /// before its build-up starts.
    private static func waiting() -> [(name: String, view: AnyView)] {
        let block = Color.red.frame(width: 20, height: 40)
        return [
            ("staggered appear", AnyView(block.directionStaggeredAppear(index: 2, count: 5, active: false))),
            ("leading reveal", AnyView(block.directionLeadingReveal(active: false))),
            ("leading reveal of a mark", AnyView(block.directionLeadingReveal(active: false, index: 1, count: 3))),
            ("fade", AnyView(block.directionWeekFade(active: false) { Week.firstStep(reduceMotion: $0) })),
            ("rising bar", AnyView(DirectionRisingBar(active: false, index: 1, count: 7, radius: 0, fill: .red).frame(width: 20, height: 40))),
        ]
    }

    @Test("Reduced, each modifier draws its content as it rests before its build-up has started")
    func reducedFinalState() throws {
        for (name, view) in Self.waiting() {
            let drawn = try #require(Drawn(view.environment(\.directionQuietMotion, true)), "\(name)")
            #expect(drawn.width == 20 && drawn.height == 40, "\(name): \(drawn.width) x \(drawn.height)")
            // Top, middle and bottom, at the trailing side: not faded, not shifted down, not clipped from the leading edge.
            for y in [1, 20, 38] {
                #expect(drawn.alpha(x: 18, y: y) == 255, "\(name) at y \(y): \(drawn.alpha(x: 18, y: y))")
            }
        }
    }

    @Test("Control: with motion, the same content is not drawn until its build-up starts",
          .enabled("needs a simulator that does not reduce motion") { await DirectionWeekMotionTests.systemKeepsMotion() })
    func waitingIsHidden() async throws {
        // Compare the actual composited pixels against the quiet version in the same window.
        // Each column pairs a waiting mark above its fully visible control on a black ground.
        let marks = Self.waiting()
        let width = marks.count * 20
        let rows = HStack(spacing: 0) {
            ForEach(marks.indices, id: \.self) { index in
                VStack(spacing: 0) {
                    marks[index].view
                    marks[index].view.environment(\.directionQuietMotion, true)
                }
            }
        }.background(Color.black).ignoresSafeArea()
        try await HostedWindow.run(width: CGFloat(width), height: 80, deviceInsets: .zero, usesPreviewEnvironment: false, rows) { window in
            try await window.settle()
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let image = UIGraphicsImageRenderer(bounds: window.window.bounds, format: format).image { _ in
                window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
            }
            let drawn = try #require(Drawn(image.cgImage))
            try #require(drawn.width == width && drawn.height == 80)
            for (index, mark) in marks.enumerated() {
                let x = index * 20 + 18
                for y in [1, 20, 38] {
                    #expect(drawn.red(x: x, y: y) == 0, "\(mark.name) at \(y)")
                    #expect(drawn.red(x: x, y: y + 40) == 255, "\(mark.name) control at \(y)")
                }
            }
        }
    }

    /// A view drawn once at 1x on a clear ground, as bytes.
    private struct Drawn {
        let width: Int
        let height: Int
        private let bytes: [UInt8]

        @MainActor init?(_ view: some View) {
            let renderer = ImageRenderer(content: view)
            renderer.scale = 1
            self.init(renderer.cgImage)
        }

        init?(_ source: CGImage?) {
            guard let image = source,
                  let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                                          bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            context.clear(CGRect(x: 0, y: 0, width: image.width, height: image.height))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            guard let data = context.data else { return nil }
            width = image.width
            height = image.height
            bytes = Array(UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self), count: image.width * image.height * 4))
        }

        /// 0 to 255, with y counted from the top.
        func red(x: Int, y: Int) -> Int { Int(bytes[(y * width + x) * 4]) }
        func alpha(x: Int, y: Int) -> Int { Int(bytes[(y * width + x) * 4 + 3]) }
    }

    // MARK: the shared controls

    private static let controls = "Ryft/Direction/Components/Controls/"

    @Test("The switch, the segments, the select row, the chip and the palette button take the 105 ms selection step")
    func controlsThatSpeakIt() throws {
        for (control, steps) in [("DirectionToggleStyle", 1), ("DirectionSegmentedSwitch", 1), ("DirectionSelectRow", 2),
                                 ("DirectionFilterChip", 2), ("DirectionActionButtons", 1)] {
            let code = try DirectionSources.file(Self.controls + control + ".swift").bare
            #expect(code.components(separatedBy: ".directionSelectionStep(").count - 1 == steps, "\(control)")
        }
        // Only the press feedback keeps the 150 ms token among them.
        for control in ["DirectionToggleStyle", "DirectionSegmentedSwitch", "DirectionSelectRow", "DirectionFilterChip", "DirectionDisclosure"] {
            let code = try DirectionSources.file(Self.controls + control + ".swift").bare
            #expect(!code.contains("DirectionMotion.select") && !code.contains("DirectionMotion.collapse"), "\(control)")
            #expect(!code.contains("accessibilityReduceMotion"), "\(control) reads the folded reduced form, not Reduce Motion alone")
        }
        let disclosure = try DirectionSources.file(Self.controls + "DirectionDisclosure.swift").bare
        #expect(disclosure.components(separatedBy: "DirectionMotion.Week.followUp(").count - 1 == 2, "opening, and the scroll that reveals the group")
    }

    @Test("The step is one animation keyed to a value, on the folded reduced form, with no timer and no hit-testing change")
    func stepSource() throws {
        let step = try DirectionSources.file("Ryft/Direction/Design/DirectionMotion+Controls.swift").bare
        #expect(step.contains("DirectionInteractionMotion()"))
        #expect(step.contains("DirectionMotion.Week.selection(reduceMotion:"))
        #expect(step.components(separatedBy: ".animation(").count - 1 == 1)
        for file in ["Ryft/Direction/Design/DirectionMotion+Controls.swift", "Ryft/Direction/Design/DirectionMotion+Week.swift"] {
            let code = try DirectionSources.file(file).bare
            for banned in ["Timer", "asyncAfter", "Task.sleep", "TimelineView", "allowsHitTesting", ".disabled("] {
                #expect(!code.contains(banned), "\(file) uses \(banned)")
            }
        }
    }

    /// The motion the brief keeps as it is: the launch and its reveal, the looping Welcome, the tab shell and its bar, the sync
    /// line, pull to refresh, the loading shimmer, value roll-ups, the workout, the recording and the route art.
    private static let approved = [
        "Ryft/Direction/Root/DirectionRoot.swift", "Ryft/Direction/Root/DirectionLaunchOverlay.swift",
        "Ryft/Direction/Design/DirectionReveal.swift", "Ryft/Direction/Design/DirectionValueMotion.swift",
        "Ryft/Direction/Screens/DirectionAppShell.swift", "Ryft/Direction/Components/Controls/DirectionTabBar.swift",
        "Ryft/Direction/Screens/DirectionSyncLine.swift", "Ryft/Direction/Components/Controls/DirectionPullToRefresh.swift",
        "Ryft/Direction/Screens/States/DirectionSkeleton.swift",
        "Ryft/Direction/Screens/Onboarding/DirectionOnboardingWelcome.swift", "Ryft/Direction/Screens/Onboarding/DirectionActivityRouteArt.swift",
        "Ryft/Direction/Screens/Workout/DirectionWorkout.swift", "Ryft/Direction/Screens/Workout/DirectionWorkoutControls.swift",
        "Ryft/Direction/Screens/Activity/DirectionRecordingPage.swift",
        "Ryft/DirectionLive/DirectionLiveRoot.swift", "Ryft/DirectionLive/DirectionLiveSyncLine.swift",
        "Ryft/DirectionLive/DirectionLiveRefresh.swift", "Ryft/DirectionLive/DirectionLiveRecording.swift",
        "Ryft/DirectionLive/DirectionLiveWorkout.swift",
    ]

    private static let weekNames = ["DirectionMotion.Week", "directionSelectionStep", "directionStaggeredAppear", "directionLeadingReveal",
                                    "directionWeekFade", "DirectionRisingBar"]

    @Test("The week's motion is not written into the root, the shell, the tab bar, the sync line, the workout or the recording")
    func approvedMotionKeepsItsOwn() throws {
        for path in Self.approved {
            let code = try DirectionSources.file(path).bare
            for name in Self.weekNames {
                #expect(!code.contains(name), "\(path) uses \(name)")
            }
        }
    }

    @Test("A list that builds up is built once: no file staggers rows next to a lazy container")
    func noStaggerInLazyLists() throws {
        var staggering = 0
        for file in try Self.sources() where file.bare.contains(".directionStaggeredAppear(") {
            staggering += 1
            for lazy in ["LazyVStack", "LazyHStack", "LazyVGrid", "LazyHGrid", "List(", "List {"] {
                #expect(!file.bare.contains(lazy), "\(file.path) staggers rows and has a \(lazy)")
            }
        }
        #expect(staggering >= 1, "the week pages stagger their options")
    }

    // MARK: no animation without a value

    private static func sources() throws -> [DirectionSources.File] {
        try DirectionSources.files(under: "Ryft/Direction") + DirectionSources.files(under: "Ryft/DirectionLive")
    }

    /// The `.animation(` modifiers in `bare` (comments and strings blanked): how many, and the 1-based lines of the ones
    /// without a `value:`. Not counted: `TimelineView(.animation…)`, a schedule, and a function of a type that is named
    /// `animation` (`DirectionValueMotion.animation(reduceMotion:)`).
    static func animationModifiers(in bare: String) -> (count: Int, valueless: [Int]) {
        var count = 0
        var valueless: [Int] = []
        var scanned = bare.startIndex
        for match in bare.matches(of: #/\.animation\(/#) {
            // A call's own arguments are not scanned again.
            guard match.range.lowerBound >= scanned else { continue }
            let before = bare[..<match.range.lowerBound]
            if before.hasSuffix("TimelineView(") { continue }
            let receiver = String(before.reversed().prefix { $0.isLetter || $0.isNumber || $0 == "_" }.reversed())
            if receiver.first?.isUppercase == true { continue }
            let list = ReduceMotionScanTests.argumentList(bare, from: match.range.upperBound)
            scanned = list.end
            count += 1
            if !ReduceMotionScanTests.topLevel(list.text).contains(where: { $0.hasPrefix("value:") }) {
                valueless.append(before.filter { $0 == "\n" }.count + 1)
            }
        }
        return (count, valueless)
    }

    @Test("Every .animation( in Ryft/Direction and Ryft/DirectionLive names the value it follows")
    func everyAnimationHasAValue() throws {
        var seen = 0
        var found: [String] = []
        for file in try Self.sources() {
            let scan = Self.animationModifiers(in: file.bare)
            seen += scan.count
            found += scan.valueless.map { "\(file.path):\($0)" }
        }
        #expect(found.isEmpty, "\(found.joined(separator: "\n"))")
        #expect(seen >= 20, "the scan found the modifiers: \(seen)")
    }

    @Test("Control: each form without a value is caught, each form with one passes")
    func theScanCatchesAValuelessAnimation() {
        let caught = [
            "Text(\"a\").animation(.default)",
            "content.animation(reduceMotion ? nil : .easeOut(duration: 0.1))",
            "content\n    .animation(\n        DirectionMotion.Week.selection(reduceMotion: reduced)\n    )",
            // The scoped form has no value either; the rule is the brief's, so it is listed too.
            "Color.red.animation(.easeOut) { $0.opacity(0.5) }",
            // The value belongs to the inner call, not to the modifier.
            "content.animation(pick(first, value: second))",
        ]
        for code in caught {
            let scan = Self.animationModifiers(in: DirectionSources.bare(code))
            #expect(scan.count == 1 && scan.valueless.count == 1, "caught: \(code)")
        }
        #expect(Self.animationModifiers(in: "a\nb\n  .animation(.default)").valueless == [3])
        let fine = [
            ("Text(\"a\").animation(.default, value: x)", 1),
            ("content.animation(nil, value: x)", 1),
            ("content.animation(DirectionValueMotion.animation(reduceMotion: reduceMotion), value: value)", 1),
            ("content\n    .animation(reduceMotion ? nil : DirectionMotion.select,\n               value: selection)", 1),
            ("TimelineView(.animation(paused: reduceMotion)) { _ in Color.red }", 0),
            ("let none = DirectionValueMotion.animation(reduceMotion: true)", 0),
            ("// content.animation(.default)", 0),
            ("let text = \"content.animation(.default)\"", 0),
            ("withAnimation(reduceMotion ? nil : phase.animation) { shown = true }", 0),
        ]
        for (code, count) in fine {
            let scan = Self.animationModifiers(in: DirectionSources.bare(code))
            #expect(scan.count == count && scan.valueless.isEmpty, "passes: \(code)")
        }
    }
}
#endif
