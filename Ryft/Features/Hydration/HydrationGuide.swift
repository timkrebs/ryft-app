struct HydrationGuideValue: Equatable, Sendable {
    let baseMl: Int
    let sweatMl: Int
    let goalMl: Int
    let fallback: Bool
}

enum HydrationGuide {
    static let formulaVersion = "1.0.0"

    static func goal(bodyMassKg: Double?, sweatMl: Int) -> HydrationGuideValue {
        let base = bodyMassKg.map { $0 * 33 } ?? 2500
        return HydrationGuideValue(baseMl: Int(base.rounded(Rounding.rule)),
                                   sweatMl: sweatMl,
                                   goalMl: Int((base + Double(sweatMl)).rounded(Rounding.rule)),
                                   fallback: bodyMassKg == nil)
    }

    static func effectiveMl(volumeMl: Int, drinkType _: String) -> Int {
        // D392 assigns 1.0 to every drink type. The integer volume is already rounded.
        volumeMl
    }
}
