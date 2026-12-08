import Testing
@testable import Ryft

@Suite("Hydration guide value")
struct HydrationGuideTests {
    private struct Vector: Decodable {
        let bodyMassKg: Double?
        let sweatMl: Int
        let baseMl: Int
        let goalMl: Int
        let fallback: Bool
    }

    @Test(arguments: 0..<8)
    func goalVector(_ index: Int) throws {
        let vectors = try Fixture.decode([Vector].self, "hydration_goal_vectors")
        try #require(vectors.count == 8)
        let vector = vectors[index]
        let value = HydrationGuide.goal(bodyMassKg: vector.bodyMassKg, sweatMl: vector.sweatMl)
        #expect(value.baseMl == vector.baseMl)
        #expect(value.sweatMl == vector.sweatMl)
        #expect(value.goalMl == vector.goalMl)
        #expect(value.fallback == vector.fallback)
        #expect(HydrationGuide.formulaVersion == "1.0.0")
    }

    @Test(arguments: ["water", "electrolytes", "coffee", "tea", "future_drink"])
    func effectiveVolume(_ drinkType: String) {
        #expect(HydrationGuide.effectiveMl(volumeMl: 253, drinkType: drinkType) == 253)
    }
}
