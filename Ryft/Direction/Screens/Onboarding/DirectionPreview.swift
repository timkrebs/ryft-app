// The preview before sign-in ("Your first week"): what was chosen and where the preview is, as a value.
// In memory only. Deliberately not Codable, so it cannot be persisted by accident
// (docs/work/2026-12-23-direction-week/design.md §A). Nothing here reads the environment, the network or a store.
import Foundation

/// The four stages, in order. One question or one result at a time.
enum DirectionPreviewStage: Int, Hashable, CaseIterable, Sendable {
    case goal, goalExample, rhythm, week

    /// The segment the indicator fills, 1 to 4.
    var step: Int { rawValue + 1 }
}

/// How often the person wants to look in. Illustrative only: nothing is saved or scheduled from it.
enum DirectionPreviewRhythm: String, Hashable, CaseIterable, Sendable {
    case twice, thrice, daily

    /// The week as the preview draws it, Monday first in both languages.
    static let week: [Locale.Weekday] = [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]

    var weekdays: [Locale.Weekday] {
        switch self {
        case .twice: [.tuesday, .friday]
        case .thrice: [.monday, .wednesday, .saturday]
        case .daily: Self.week
        }
    }
}

struct DirectionPreviewChoice: Equatable, Sendable {
    var stage: DirectionPreviewStage = .goal
    /// One of `DirectionPreviewFlow.goals`, or nil until a card is tapped.
    var goal: DirectionProfileGoal?
    /// "Choose later" on the goal question. A goal tapped afterwards clears it.
    var skippedGoal = false
    var rhythm: DirectionPreviewRhythm?

    init(stage: DirectionPreviewStage = .goal, goal: DirectionProfileGoal? = nil, skippedGoal: Bool = false,
         rhythm: DirectionPreviewRhythm? = nil) {
        self.stage = stage
        self.goal = goal
        self.skippedGoal = skippedGoal
        self.rhythm = rhythm
    }
}

/// The preview's moves. Every one keeps the answers already given, so Back and "change" never lose a choice.
enum DirectionPreviewFlow {
    static let goals = DirectionProfileGoal.prototypeChoices

    /// Whether the stage's primary action is available: an answer on the two questions, always on the two results.
    static func canContinue(_ choice: DirectionPreviewChoice) -> Bool {
        switch choice.stage {
        case .goal: choice.goal != nil
        case .goalExample: choice.goal != nil
        case .rhythm: choice.goal != nil && choice.rhythm != nil
        case .week: choice.goal != nil && choice.rhythm != nil
        }
    }

    /// The furthest stage the answers allow. A stage past it is not shown.
    static func furthestStage(_ choice: DirectionPreviewChoice) -> DirectionPreviewStage {
        guard choice.goal != nil else { return .goal }
        return choice.rhythm == nil ? .rhythm : .week
    }

    /// The choice with its stage pulled back to one its answers allow.
    static func normalized(_ choice: DirectionPreviewChoice) -> DirectionPreviewChoice {
        var choice = choice
        if choice.stage.rawValue > furthestStage(choice).rawValue { choice.stage = furthestStage(choice) }
        if let goal = choice.goal, !goals.contains(goal) {
            choice.goal = nil
            choice.stage = .goal
        }
        return choice
    }

    static func select(_ goal: DirectionProfileGoal, in choice: inout DirectionPreviewChoice) {
        guard choice.stage == .goal, goals.contains(goal) else { return }
        choice.goal = goal
        choice.skippedGoal = false
    }

    static func select(_ rhythm: DirectionPreviewRhythm, in choice: inout DirectionPreviewChoice) {
        guard choice.stage == .rhythm else { return }
        choice.rhythm = rhythm
    }

    /// The primary action. False when the answer is missing, and on the last stage, where the caller opens the account page.
    @discardableResult
    static func advance(_ choice: inout DirectionPreviewChoice) -> Bool {
        guard canContinue(choice), let next = DirectionPreviewStage(rawValue: choice.stage.rawValue + 1) else { return false }
        choice.stage = next
        return true
    }

    /// One stage back. False on the first stage, where the caller leaves the preview.
    @discardableResult
    static func back(_ choice: inout DirectionPreviewChoice) -> Bool {
        guard let previous = DirectionPreviewStage(rawValue: choice.stage.rawValue - 1) else { return false }
        choice.stage = previous
        return true
    }

    /// "Choose later": no goal is carried over. The caller opens the account page.
    static func skipGoal(_ choice: inout DirectionPreviewChoice) {
        guard choice.stage == .goal else { return }
        choice.goal = nil
        choice.skippedGoal = true
    }

    /// "Choose another goal" on the example. The goal stays selected until another card is tapped.
    static func changeGoal(_ choice: inout DirectionPreviewChoice) {
        guard choice.stage == .goalExample else { return }
        choice.stage = .goal
    }

    /// "Change rhythm" on the result. The rhythm stays selected until another card is tapped.
    static func changeRhythm(_ choice: inout DirectionPreviewChoice) {
        guard choice.stage == .week else { return }
        choice.stage = .rhythm
    }
}
