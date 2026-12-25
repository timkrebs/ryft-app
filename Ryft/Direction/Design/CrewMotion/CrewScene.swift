import Foundation

/// Local identifiers from the approved scene matrix. Never sent to a service.
struct CrewGesture: Equatable, Identifiable {
    let key: String
    let duration: Double
    var id: String { key }

    init(_ key: String, _ duration: Double) {
        self.key = key
        self.duration = duration
    }
}

struct CrewScene: Equatable {
    let kind: CompanionKind
    let level: Int
    let pose: CompanionPose

    var speed: Double { profile.0 }
    var gestures: [CrewGesture] {
        profile.1.filter { $0.key != "band" || level >= 10 }
    }

    private var profile: (Double, [CrewGesture]) {
        switch (kind, pose) {
        case (.zip, .morning): (1.07, [.init("g000", 2), .init("g001", 2.32)])
        case (.zip, .movement): (0.96, [.init("g010", 2), .init("g011", 2.32)])
        case (.zip, .water): (1.07, [.init("g020", 2), .init("g021", 2.32)])
        case (.zip, .training): (0.89, [.init("g030", 2), .init("g031", 2.32)])
        case (.zip, .review): (1.07, [.init("g040", 2)])
        case (.zip, .night): (1.32, [.init("g050", 2)])
        case (.pli, .morning): (0.85, [.init("look", 2.12), .init("stretch", 2.44)])
        case (.pli, .movement): (0.93, [])
        case (.pli, .water): (0.96, [.init("wink", 1.84), .init("look", 2.12)])
        case (.pli, .training): (1.04, [.init("band", 3.08), .init("air", 3.98), .init("look", 2.12)])
        case (.pli, .review): (0.81, [.init("think", 2.5), .init("look", 2.12)])
        case (.pli, .night): (1.08, [.init("nest", 2.9), .init("dream", 2.86)])
        case (.loop, .morning): (0.98, [.init("g200", 2), .init("g201", 2.32)])
        case (.loop, .movement): (1.11, [.init("g210", 2), .init("g211", 2.32)])
        case (.loop, .water): (0.98, [.init("g220", 2), .init("g221", 2.32)])
        case (.loop, .training): (0.86, [.init("g230", 2), .init("g231", 2.32)])
        case (.loop, .review): (0.98, [.init("g240", 2)])
        case (.loop, .night): (1.14, [.init("g250", 2)])
        case (.bloc, .morning): (0.89, [.init("g300", 2), .init("g301", 2.32)])
        case (.bloc, .movement): (1.04, [.init("g310", 2), .init("g311", 2.32)])
        case (.bloc, .water): (0.89, [.init("g320", 2), .init("g321", 2.32)])
        case (.bloc, .training): (0.89, [.init("g330", 2), .init("g331", 2.32)])
        case (.bloc, .review): (0.89, [.init("g340", 2)])
        case (.bloc, .night): (0.94, [.init("g350", 2)])
        case (.moa, .morning): (0.86, [.init("g400", 3.3), .init("g401", 3.3)])
        case (.moa, .movement): (0.92, [.init("g410", 3.3), .init("g411", 3.3)])
        case (.moa, .water): (0.86, [.init("g420", 3.3), .init("g421", 3.3)])
        case (.moa, .training): (0.93, [.init("g430", 3.3), .init("g431", 3.3)])
        case (.moa, .review): (0.86, [.init("g440", 3.3)])
        case (.moa, .night): (0.87, [.init("g450", 3.3)])
        case (.pip, .morning): (1.13, [.init("g500", 2), .init("g501", 2.32)])
        case (.pip, .movement): (0.95, [.init("g510", 2), .init("g511", 2.32)])
        case (.pip, .water): (1.13, [.init("g520", 2), .init("g521", 2.32)])
        case (.pip, .training): (0.8, [.init("g530", 2), .init("g531", 2.32)])
        case (.pip, .review): (1.13, [.init("g540", 2)])
        case (.pip, .night): (1.43, [.init("g550", 2)])
        case (_, .idle), (_, .celebrate): (1, [])
        }
    }
}
