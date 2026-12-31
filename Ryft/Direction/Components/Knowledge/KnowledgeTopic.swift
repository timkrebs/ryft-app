import SwiftUI

/// Bundled articles. Neither the catalogue nor the worked examples have access to user data.
enum KnowledgeTopic: String, CaseIterable, Identifiable {
    case hrv, rmssd, sdnn, rhr, spo2, respiration, sleep
    case recovery, training, load, strength
    case meal, protein, carbs, fat, water, receipt, week

    var id: String { rawValue }
    func key(_ field: String) -> String { "learn_" + (self == .spo2 ? "oxygen" : rawValue) + "_" + field }

    static let groups: [(name: String, topics: [Self])] = [
        ("health", [.hrv, .rmssd, .sdnn, .rhr, .spo2, .respiration, .sleep]),
        ("training", [.recovery, .training, .load, .strength]),
        ("fuel", [.meal, .protein, .carbs, .fat, .water]),
        ("devices", [.receipt, .week])
    ]

    static func forMetric(_ metric: DirectionFocusMetric) -> [Self] {
        switch metric {
        case .hrv: [.hrv, .rmssd, .sdnn, .week, .receipt]
        case .rhr: [.rhr, .hrv]
        case .sleep: [.sleep, .recovery]
        case .spo2: [.spo2, .respiration]
        }
    }

    var related: [Self] {
        switch self {
        case .hrv: [.rmssd, .sdnn, .training]
        case .rmssd: [.sdnn, .hrv]
        case .sdnn: [.rmssd, .hrv]
        case .spo2: [.respiration, .sleep]
        case .respiration: [.spo2, .sleep]
        case .rhr: [.hrv, .recovery]
        case .sleep: [.training, .recovery]
        case .recovery: [.training, .hrv]
        case .training: [.load, .meal, .recovery]
        case .load: [.training, .water]
        case .strength: [.protein, .training]
        case .meal: [.protein, .carbs, .fat, .water]
        case .protein: [.strength, .meal]
        case .carbs: [.meal, .training]
        case .fat: [.meal, .carbs]
        case .receipt: [.week, .hrv, .rmssd]
        case .week: [.rmssd, .sdnn, .receipt]
        case .water: [.meal, .load]
        }
    }

    var references: [KnowledgeReference] {
        switch self {
        case .hrv: [.hrv]
        case .rmssd: [.hrv]
        case .sdnn: [.hrv]
        case .spo2: [.spo2, .fda]
        case .respiration: [.breath, .spo2]
        case .rhr: [.pulse]
        case .sleep: [.stages, .trackers]
        case .recovery: [.hrv, .pulse]
        case .training: [.rest, .sports, .muscle]
        case .load: [.rest, .pulse]
        case .strength: [.muscle, .sports]
        case .meal: [.sports, .protein, .fat]
        case .protein: [.protein, .sports]
        case .carbs: [.carbs, .sports]
        case .fat: [.fat]
        case .receipt: [.hrv]
        case .week: [.hrv]
        case .water: [.water, .sports]
        }
    }
}

enum KnowledgeReference: String, Identifiable {
    case hrv, pulse, spo2, fda, breath, stages, trackers, rest, sports, muscle, protein, carbs, fat, water

    var id: String { rawValue }
    var key: String { "learn_ref_" + (self == .spo2 ? "oxygen" : rawValue) }
}

struct KnowledgeReferenceAction {
    let didSelect: @MainActor (KnowledgeReference) -> Void
}

extension EnvironmentValues {
    @Entry var knowledgeReferenceAction: KnowledgeReferenceAction?
}

#Preview("Blood oxygen and related topics") {
    NavigationStack { KnowledgeArticle(topic: .spo2) {} }.directionPresented()
}
