#if DEBUG
import SwiftUI

enum RitualPart: String, CaseIterable, Codable {
    case morning, water, reflection, stars, discovery, run, breath

    static func at(hour: Int) -> Self {
        switch hour {
        case 5..<11: .morning
        case 11..<17: .water
        case 17..<22: .reflection
        default: .stars
        }
    }

    var scene: FiligreeScene {
        switch self {
        case .water: .nutrition
        case .run: .training
        case .breath: .health
        default: .today
        }
    }

    var icon: DirectionIcon {
        switch self {
        case .morning: .sun
        case .water: .drop
        case .reflection: .write
        case .stars: .moon
        case .discovery: .sparkle
        case .run: .run
        case .breath: .wind
        }
    }

    var pose: CompanionPose {
        switch self {
        case .morning: .morning
        case .water: .water
        case .reflection: .review
        case .stars: .night
        case .run: .movement
        default: .idle
        }
    }
}

struct RitualMemory: Codable, Equatable, Identifiable {
    let id: UUID
    let kind: CompanionKind
    let date: Date
    let part: RitualPart
    let second: Bool
    let level: Int
    var favorite = false

    var title: String {
        if part == .discovery { return "rit_\(kind.id)_\(second ? "b" : "a")" }
        return "rit_\(part.rawValue)_\(second ? "second" : "first")"
    }

    var caption: String {
        if part == .reflection || part == .morning, second { return "rit_\(kind.id)_\(part.rawValue)_alt" }
        return "rit_\(kind.id)_\(part.rawValue)_end"
    }
}

enum RitualPage: Hashable, Identifiable {
    case menu, album, play(RitualPart), moonlight
    var id: Self { self }
}

enum RitualAction {
    case choose(CompanionKind), complete(RitualPart, second: Bool)
    case read, favorite(UUID), delete(UUID), undoWater(UUID), forget, toggleMotion
}

struct RitualInput {
    let kind: CompanionKind
    let level: Int
    let xp: Int
    let period: RitualPart
    let album: [RitualMemory]
    let today: [RitualPart: RitualMemory]
    let preferences: [RitualPart: Bool]
    let discovery: Bool?
    let constellation: Bool
    let confirmed: Bool
    let weekCount: Int
    let goal: Int
    let unread: Bool
    let paused: Bool
    let covered: Bool
    let present: (RitualPage) -> Void
    let send: @MainActor (RitualAction) async -> Bool

    static var example: Self {
        .init(kind: .pli, level: 12, xp: 790, period: .morning, album: [
            .init(id: UUID(), kind: .pli, date: .now, part: .discovery, second: true, level: 12)
        ], today: [:], preferences: [:], discovery: true, constellation: false, confirmed: false,
        weekCount: 2, goal: 3, unread: true, paused: false, covered: false, present: { _ in }, send: { _ in true })
    }
}

extension EnvironmentValues {
    @Entry var ritualInput: RitualInput?
    @Entry var ritualSwitch: Binding<Bool>?
}

#Preview {
    RitualJourney(input: .example, start: .play(.reflection)) {}.directionPresented()
}
#endif
