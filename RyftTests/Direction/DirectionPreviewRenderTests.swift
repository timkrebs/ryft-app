#if DEBUG
import Observation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// The preview before sign-in as drawn: `DirectionPreviewView` in a real window at 393 x 852, read through the accessibility tree
/// (the UI tests' identifiers), with every action counted. The state lives in a host the test owns, so what a tap changed is read
/// from the choice itself. Final-state rendering (`directionQuietMotion`) unless a test is about motion.
@MainActor
@Suite("Direction preview rendered", .serialized)
struct DirectionPreviewRenderTests {
    // MARK: the host

    @MainActor @Observable
    final class Session {
        var choice: DirectionPreviewChoice
        var finishes = 0
        var skips = 0
        var exits = 0

        init(_ choice: DirectionPreviewChoice) {
            self.choice = choice
        }
    }

    struct Harness: View {
        let session: Session

        var body: some View {
            DirectionPreviewView(
                choice: Binding(get: { session.choice }, set: { session.choice = $0 }),
                actions: DirectionPreviewActions(finish: { session.finishes += 1 }, skipGoal: { session.skips += 1 },
                                                 exit: { session.exits += 1 }))
                .directionPresented()
        }
    }

    private static let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)

    private func run(_ choice: DirectionPreviewChoice = DirectionPreviewChoice(), language: String = "en_US", quiet: Bool = true,
                     body: (HostedWindow, Session) async throws -> Void) async throws {
        let session = Session(choice)
        let root = Harness(session: session).environment(\.locale, Locale(identifier: language))
            .environment(\.directionQuietMotion, quiet)
        try await HostedWindow.run(width: 393, height: 852, deviceInsets: Self.insets, usesPreviewEnvironment: false, root) { window in
            window.window.overrideUserInterfaceStyle = .light
            try await body(window, session)
        }
    }

    /// Every identifier on screen: the elements' and the containers' (`direction.preview.stage.N` has no label of its own).
    private static func identifiers(in window: HostedWindow) -> Set<String> {
        var found = Set(window.nodes().compactMap(\.identifier))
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
        walk(window.host.view, depth: 0)
        return found
    }

    private static func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == id }
    }

    nonisolated static func stageID(_ stage: DirectionPreviewStage) -> String { "direction.preview.stage." + String(stage.step) }

    nonisolated static let goalIDs = DirectionPreviewFlow.goals.map { "direction.preview.goal." + $0.rawValue }
    nonisolated static let rhythmIDs = DirectionPreviewRhythm.allCases.map { "direction.preview.rhythm." + $0.rawValue }
    nonisolated static let dayIDs = DirectionPreviewRhythm.week.map { "direction.preview.day." + $0.rawValue }

    private static func waitForStage(_ stage: DirectionPreviewStage, in window: HostedWindow) async throws {
        try await window.wait("stage \(stage.step)") {
            let ids = identifiers(in: window)
            return ids.contains(stageID(stage)) && ids.contains("direction.preview.continue")
        }
    }

    // MARK: identifiers per stage

    struct StageRow: Sendable, CustomTestStringConvertible {
        let stage: DirectionPreviewStage
        let present: [String]
        let absent: [String]
        var testDescription: String { "stage \(stage.step)" }
    }

    nonisolated static let stageRows: [StageRow] = {
        let base = ["direction.preview.back", "direction.preview.continue"]
        let allStages = DirectionPreviewStage.allCases.map { stageID($0) }
        func other(_ stage: DirectionPreviewStage) -> [String] { allStages.filter { $0 != stageID(stage) } }
        return [
            StageRow(stage: .goal, present: [stageID(.goal), "direction.preview.later"] + base + goalIDs,
                     absent: other(.goal) + rhythmIDs + dayIDs + ["direction.preview.fictional", "direction.preview.changeGoal",
                                                                  "direction.preview.backToExample", "direction.preview.changeRhythm"]),
            StageRow(stage: .goalExample, present: [stageID(.goalExample), "direction.preview.changeGoal", "direction.preview.fictional"] + base,
                     absent: other(.goalExample) + goalIDs + rhythmIDs + dayIDs + ["direction.preview.later", "direction.preview.backToExample",
                                                                                  "direction.preview.changeRhythm"]),
            StageRow(stage: .rhythm, present: [stageID(.rhythm), "direction.preview.backToExample"] + base + rhythmIDs,
                     absent: other(.rhythm) + goalIDs + dayIDs + ["direction.preview.fictional", "direction.preview.later",
                                                                  "direction.preview.changeGoal", "direction.preview.changeRhythm"]),
            StageRow(stage: .week, present: [stageID(.week), "direction.preview.changeRhythm", "direction.preview.firstStep"] + base + dayIDs,
                     absent: other(.week) + goalIDs + rhythmIDs + ["direction.preview.fictional", "direction.preview.later",
                                                                   "direction.preview.changeGoal", "direction.preview.backToExample"]),
        ]
    }()

    @Test(arguments: stageRows)
    func eachStageExposesItsIdentifiersAndNoOthers(_ row: StageRow) async throws {
        let choice = DirectionPreviewChoice(stage: row.stage, goal: .strength, rhythm: .thrice)
        try await run(choice) { window, _ in
            try await Self.waitForStage(row.stage, in: window)
            try await window.settle()
            let ids = Self.identifiers(in: window)
            #expect(Set(row.present).subtracting(ids).sorted().isEmpty, "missing on stage \(row.stage.step): \(Set(row.present).subtracting(ids).sorted())")
            #expect(ids.intersection(row.absent).sorted().isEmpty, "belongs to another stage: \(ids.intersection(row.absent).sorted())")
        }
    }

    @Test func theGoalCardsAreTheFiveGoalsOfTheTable() {
        #expect(Self.goalIDs == ["direction.preview.goal.get_fitter", "direction.preview.goal.build_strength",
                                 "direction.preview.goal.prepare_for_an_event", "direction.preview.goal.sleep_and_recover_better",
                                 "direction.preview.goal.stay_healthy"])
        #expect(Self.rhythmIDs == ["direction.preview.rhythm.twice", "direction.preview.rhythm.thrice", "direction.preview.rhythm.daily"])
        #expect(Self.dayIDs.count == 7 && Set(Self.dayIDs).count == 7)
    }

    // MARK: nothing selected, the primary disabled, a tap never advances

    @Test func nothingIsSelectedOnTheGoalQuestionAndThePrimaryWaits()async throws {
        try await run { window, session in
            try await Self.waitForStage(.goal, in: window)
            try await window.settle()
            let cards = Self.goalIDs.compactMap { Self.node($0, in: window) }
            #expect(cards.count == 5)
            #expect(cards.allSatisfy { !$0.isSelected && $0.isEnabled }, "no card is selected on first appearance")
            let primary = try #require(Self.node("direction.preview.continue", in: window))
            #expect(!primary.isEnabled, "Continue waits for an answer")
            _ = primary.activate()
            #expect(session.choice == DirectionPreviewChoice() && session.finishes == 0 && session.skips == 0)
        }
    }

    @Test func aTapSelectsOneCardEnablesContinueAndStaysOnTheQuestion() async throws {
        try await run { window, session in
            try await Self.waitForStage(.goal, in: window)
            for id in ["direction.preview.goal.build_strength", "direction.preview.goal.stay_healthy"] {
                try #require(Self.node(id, in: window)?.activate() == true)
                try await window.wait("\(id) selected") { Self.node(id, in: window)?.isSelected == true }
                let selected = Self.goalIDs.filter { Self.node($0, in: window)?.isSelected == true }
                #expect(selected == [id], "exactly the tapped card is selected")
                #expect(Self.node("direction.preview.continue", in: window)?.isEnabled == true)
                #expect(Self.identifiers(in: window).contains(Self.stageID(.goal)), "a tap never advances")
                #expect(session.choice.stage == .goal && session.choice.rhythm == nil)
            }
            #expect(session.choice.goal == .healthy)
        }
    }

    @Test func nothingIsSelectedOnTheRhythmQuestionEvenWithAGoal() async throws {
        try await run(DirectionPreviewChoice(stage: .rhythm, goal: .sleep)) { window, session in
            try await Self.waitForStage(.rhythm, in: window)
            try await window.settle()
            let cards = Self.rhythmIDs.compactMap { Self.node($0, in: window) }
            #expect(cards.count == 3 && cards.allSatisfy { !$0.isSelected })
            #expect(Self.node("direction.preview.continue", in: window)?.isEnabled == false)

            let thrice = "direction.preview.rhythm.thrice"
            try #require(Self.node(thrice, in: window)?.activate() == true)
            try await window.wait("selected") { Self.node(thrice, in: window)?.isSelected == true }
            #expect(Self.rhythmIDs.filter { Self.node($0, in: window)?.isSelected == true } == [thrice])
            #expect(Self.node("direction.preview.continue", in: window)?.isEnabled == true)
            #expect(session.choice.stage == .rhythm && session.choice.rhythm == .thrice)
        }
    }

    @Test(arguments: [DirectionPreviewStage.goalExample, .week])
    func theTwoResultsHaveTheirPrimaryEnabled(_ stage: DirectionPreviewStage) async throws {
        try await run(DirectionPreviewChoice(stage: stage, goal: .event, rhythm: .daily)) { window, _ in
            try await Self.waitForStage(stage, in: window)
            #expect(Self.node("direction.preview.continue", in: window)?.isEnabled == true)
        }
    }

    // MARK: the example and the result

    struct GoalInLanguage: Sendable, CustomTestStringConvertible {
        let goal: DirectionProfileGoal
        let language: String
        var testDescription: String { "\(goal.rawValue) \(language)" }
    }

    nonisolated static let examples: [GoalInLanguage] = ["en_US", "de_DE"].flatMap { language in
        DirectionPreviewFlow.goals.map { GoalInLanguage(goal: $0, language: language) }
    }

    @Test(arguments: examples)
    func theExampleAlwaysSaysItsDataIsFictional(_ example: GoalInLanguage) async throws {
        try await run(DirectionPreviewChoice(stage: .goalExample, goal: example.goal), language: example.language) { window, _ in
            try await Self.waitForStage(.goalExample, in: window)
            try await window.settle()
            let label = try #require(Self.node("direction.preview.fictional", in: window), "the fictional-data label")
            let words = example.language == "de_DE" ? "Beispiel mit fiktiven Daten" : "Example with fictional data"
            #expect(label.label == words)
            #expect(label.frame.height > 0 && window.window.bounds.intersects(label.frame), "on screen: \(label.frame)")
        }
    }

    @Test(arguments: DirectionPreviewFlow.goals)
    func theExampleIsSpokenAsFictionalToo(_ goal: DirectionProfileGoal) async throws {
        try await run(DirectionPreviewChoice(stage: .goalExample, goal: goal)) { window, _ in
            try await Self.waitForStage(.goalExample, in: window)
            try await window.settle()
            let topic = try #require(DirectionPreviewTopic(goal))
            let spoken = DirectionPreviewExample.spoken(topic, locale: Locale(identifier: "en_US"))
            #expect(spoken.hasPrefix("Example with fictional data"), "\(spoken)")
            let picture = try #require(Self.node("direction.preview.example." + topic.rawValue, in: window), "the example's picture")
            #expect(picture.label == spoken, "VoiceOver reads the example's description")
        }
    }

    struct Combination: Sendable, CustomTestStringConvertible {
        let goal: DirectionProfileGoal
        let rhythm: DirectionPreviewRhythm
        var testDescription: String { "\(goal.rawValue) / \(rhythm.rawValue)" }
    }

    nonisolated static let combinations: [Combination] = DirectionPreviewFlow.goals.flatMap { goal in
        DirectionPreviewRhythm.allCases.map { Combination(goal: goal, rhythm: $0) }
    }

    @Test(arguments: combinations)
    func theResultMarksExactlyTheRhythmsDays(_ combination: Combination) async throws {
        let choice = DirectionPreviewChoice(stage: .week, goal: combination.goal, rhythm: combination.rhythm)
        try await run(choice) { window, _ in
            try await Self.waitForStage(.week, in: window)
            try await window.settle()
            let days = window.nodes().filter { $0.identifier?.hasPrefix("direction.preview.day.") == true }
            #expect(days.compactMap(\.identifier) == Self.dayIDs, "seven days, Monday first")
            var marked: [String] = []
            for day in days where day.isSelected {
                if let identifier = day.identifier { marked.append(identifier) }
            }
            let expected = combination.rhythm.weekdays.map { "direction.preview.day." + $0.rawValue }
            #expect(Set(marked) == Set(expected), "marked \(marked), expected \(expected)")
            #expect(marked.count == expected.count)
            #expect(Self.identifiers(in: window).contains("direction.preview.firstStep"), "the first step is on the result")
        }
    }

    // MARK: actions

    @Test func continueOnTheResultFinishesOnce() async throws {
        try await run(DirectionPreviewChoice(stage: .week, goal: .strength, rhythm: .twice)) { window, session in
            try await Self.waitForStage(.week, in: window)
            try #require(Self.node("direction.preview.continue", in: window)?.activate() == true)
            try await window.wait("finish") { session.finishes > 0 }
            try await window.settle()
            #expect(session.finishes == 1 && session.skips == 0 && session.exits == 0)
            #expect(session.choice == DirectionPreviewChoice(stage: .week, goal: .strength, rhythm: .twice), "the answers stay")
        }
    }

    @Test func chooseLaterSkipsOnceAndClearsTheGoal() async throws {
        try await run(DirectionPreviewChoice(goal: .strength, rhythm: .daily)) { window, session in
            try await Self.waitForStage(.goal, in: window)
            try #require(Self.node("direction.preview.later", in: window)?.activate() == true)
            try await window.wait("skip") { session.skips > 0 }
            try await window.settle()
            #expect(session.skips == 1 && session.finishes == 0 && session.exits == 0)
            #expect(session.choice.goal == nil && session.choice.skippedGoal && session.choice.stage == .goal)
        }
    }

    @Test func backOnTheFirstStageExitsOnceAndKeepsTheChoice() async throws {
        let choice = DirectionPreviewChoice(goal: .sleep, rhythm: .thrice)
        try await run(choice) { window, session in
            try await Self.waitForStage(.goal, in: window)
            try #require(Self.node("direction.preview.back", in: window)?.activate() == true)
            try await window.wait("exit") { session.exits > 0 }
            try await window.settle()
            #expect(session.exits == 1 && session.finishes == 0 && session.skips == 0)
            #expect(session.choice == choice)
        }
    }

    @Test func movesInsideThePreviewCallNoAction() async throws {
        try await run(DirectionPreviewChoice(goal: .event, rhythm: .daily)) { window, session in
            @MainActor func press(_ id: String, reaching stage: DirectionPreviewStage) async throws {
                try await window.wait("\(id) enabled") { Self.node(id, in: window)?.isEnabled == true }
                try #require(Self.node(id, in: window)?.activate() == true)
                try await window.wait("stage \(stage.step)") { session.choice.stage == stage && Self.identifiers(in: window).contains(Self.stageID(stage)) }
            }
            try await Self.waitForStage(.goal, in: window)
            try await press("direction.preview.continue", reaching: .goalExample)
            try await press("direction.preview.continue", reaching: .rhythm)
            try await press("direction.preview.continue", reaching: .week)
            try await press("direction.preview.changeRhythm", reaching: .rhythm)
            try await press("direction.preview.backToExample", reaching: .goalExample)
            try await press("direction.preview.changeGoal", reaching: .goal)
            try await press("direction.preview.continue", reaching: .goalExample)
            try await press("direction.preview.back", reaching: .goal)
            #expect(session.finishes == 0 && session.skips == 0 && session.exits == 0)
            #expect(session.choice == DirectionPreviewChoice(stage: .goal, goal: .event, rhythm: .daily), "both answers survive every move")
        }
    }

    // MARK: the reduced form

    struct Page: Sendable, CustomTestStringConvertible {
        let name: String
        let choice: DirectionPreviewChoice
        var testDescription: String { name }
    }

    nonisolated static let pages: [Page] = [
        Page(name: "goal", choice: DirectionPreviewChoice()),
        Page(name: "example fitter", choice: DirectionPreviewChoice(stage: .goalExample, goal: .fitter)),
        Page(name: "example strength", choice: DirectionPreviewChoice(stage: .goalExample, goal: .strength)),
        Page(name: "rhythm", choice: DirectionPreviewChoice(stage: .rhythm, goal: .sleep)),
        Page(name: "week", choice: DirectionPreviewChoice(stage: .week, goal: .healthy, rhythm: .thrice)),
    ]

    private func picture(of window: HostedWindow) throws -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(bounds: window.window.bounds, format: format).image { _ in
            window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
        }
        return try #require(image.pngData())
    }

    /// The first frame and the frame after everything has run, with the build-up's whole length between them.
    private func firstAndLast(_ choice: DirectionPreviewChoice, quiet: Bool) async throws -> (first: Data, last: Data) {
        var first = Data(), last = Data()
        try await run(choice, quiet: quiet) { window, _ in
            first = try picture(of: window)
            try await Self.waitForStage(choice.stage, in: window)
            try await window.settle()
            try await Task.sleep(for: .milliseconds(1600))
            last = try picture(of: window)
        }
        return (first, last)
    }

    /// The quiet-motion flag, which the app shell sets from Reduce Motion, VoiceOver and Low Power. The first frame is the final one.
    @Test(arguments: pages)
    func theQuietMotionFlagShowsTheFinalStateOnTheFirstRender(_ page: Page) async throws {
        let frames = try await firstAndLast(page.choice, quiet: true)
        #expect(!frames.first.isEmpty && frames.first == frames.last, "\(page.name): the first frame is not the final one (a build-up is pending)")
    }

    /// Control: with motion on, the same pages are still being built when the first frame is drawn. Without it the test above
    /// could not fail.
    @Test(arguments: [pages[0], pages[1], pages[4]])
    func withMotionOnTheFirstFrameIsBeforeTheBuildUp(_ page: Page) async throws {
        let frames = try await firstAndLast(page.choice, quiet: false)
        #expect(frames.first != frames.last, "\(page.name): motion on draws its final state at once, so the reduced form proves nothing")
    }

    /// Reduce Motion, VoiceOver and Low Power are system settings: an environment value of a test cannot set them (they are read
    /// only), so what the preview does with them is checked at its two seams, the rule and the animations it hands out.
    @Test func anyOneConditionReducesTheMotion() {
        for mask in 0..<16 {
            let quiet = mask & 1 != 0, reduced = mask & 2 != 0, voiceOver = mask & 4 != 0, lowPower = mask & 8 != 0
            let result = DirectionInteractionMotion.shouldReduce(quiet: quiet, reduced: reduced, voiceOver: voiceOver, lowPower: lowPower)
            #expect(result == (mask != 0), "quiet \(quiet) reduce \(reduced) voiceOver \(voiceOver) lowPower \(lowPower)")
        }
    }

    @Test func theReducedFormHandsOutNoAnimationAndTheFullFormEveryOne() {
        typealias Week = DirectionMotion.Week
        for reduced in [true, false] {
            let all: [Animation?] = [
                Week.titleCrossfade(reduceMotion: reduced), Week.selection(reduceMotion: reduced),
                Week.rise(index: 0, count: 5, reduceMotion: reduced), Week.rise(index: 4, count: 5, reduceMotion: reduced),
                Week.chartMark(index: 3, count: 7, reduceMotion: reduced), Week.chartReveal(reduceMotion: reduced),
                Week.explanation(reduceMotion: reduced), Week.explanation(after: Week.chartMarkDuration, reduceMotion: reduced),
                Week.highlight(reduceMotion: reduced), Week.firstStep(reduceMotion: reduced),
            ]
            #expect(all.allSatisfy { ($0 == nil) == reduced }, "reduced \(reduced): \(all)")
        }
    }
}
#endif
