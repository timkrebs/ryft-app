#if DEBUG
import Foundation

enum JourneyTask: String, Codable, CaseIterable {
    case move, strength, run, walk, ride, rest
}

/// Plain, ordered slots. A partial first week keeps the first reachable slots.
struct JourneyPlan: Equatable, Codable {
    let slots: [JourneyTask]
    var flexible: Bool { slots.allSatisfy { $0 == .move } }

    init?(_ tasks: [JourneyTask]) {
        guard (1...7).contains(tasks.count), tasks.filter({ $0 == .rest }).count <= 1 else { return nil }
        slots = tasks
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let tasks = try values.decode([JourneyTask].self, forKey: .slots)
        guard let plan = Self(tasks) else {
            throw DecodingError.dataCorruptedError(forKey: .slots, in: values, debugDescription: "Invalid weekly slots")
        }
        self = plan
    }
}

enum LakeChoice: String, Codable { case stone, waves }
#endif
