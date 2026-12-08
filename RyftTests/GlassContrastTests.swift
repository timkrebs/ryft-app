import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Glass contrast")
struct GlassContrastTests {
    private typealias Tokens = NocturneTokenTests
    private let background = Tokens.resolve(Theme.background)
    private let primary = Tokens.resolve(Theme.textPrimary)
    private let secondary = Tokens.resolve(Theme.textSecondary)
    private let tertiary = Tokens.resolve(Theme.textTertiary)
    private let minimum = 4.5

    @Test func fillLeavesRoomForLight() {
        let passes = maximumOpacity { opacity in
            passesContrast(on: card(over: background, opacity: opacity))
        }
        #expect(GlassSpec.fillOpacity == min(passes, 0.03))
        #expect(passesContrast(on: card(over: background, opacity: GlassSpec.fillOpacity)))
    }

    @Test func lightEllipsesCannotOverlap() {
        #expect(BackgroundLight.spacing >= BackgroundLight.height)
    }

    @Test(arguments: BackgroundLight.Tone.allCases)
    func contrastAtPeak(_ tone: BackgroundLight.Tone) {
        let colour = Tokens.resolve(tone.color)
        let peak = tone.peakOpacity
        let light = Tokens.over(withOpacity(colour, peak), background)
        let litCard = card(over: light, opacity: GlassSpec.fillOpacity)
        #expect(ratio(secondary, on: light) >= minimum)
        #expect(ratio(tertiary, on: light) >= minimum)
        #expect(ratio(secondary, on: litCard) >= minimum)
        #expect(ratio(tertiary, on: litCard) >= minimum)

        let budget = maximumOpacity { opacity in
            let ground = Tokens.over(withOpacity(colour, opacity), background)
            return passesContrast(on: ground) && passesContrast(on: card(over: ground, opacity: GlassSpec.fillOpacity))
        }
        #expect(peak == budget)
    }

    @Test func glassFlagDefaultsToOff() {
        #expect(FeatureFlag(rawValue: "app.glass") == .appGlass)
        #expect(!FeatureFlag.appGlass.compiledDefault)
    }

    private func passesContrast(on ground: Tokens.RGBA) -> Bool {
        ratio(secondary, on: ground) >= minimum && ratio(tertiary, on: ground) >= minimum
    }

    /// The ratio as the screen shows it: every composite is stored in 8 bits per channel, so take the worst rounding,
    /// the ground a step lighter (`ceil`) and the ink a step darker (`floor`). Exact decimals would let a peak pass by
    /// less than one step.
    private func ratio(_ ink: Tokens.RGBA, on ground: Tokens.RGBA) -> Double {
        let ground = quantised(ground, .up)
        let text = quantised(Tokens.over(ink, ground), .down)
        let (a, b) = (Tokens.luminance(text), Tokens.luminance(ground))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    private func quantised(_ colour: Tokens.RGBA, _ rule: FloatingPointRoundingRule) -> Tokens.RGBA {
        // A hair of tolerance, so that a channel that is already a whole step does not move.
        func q(_ v: Double) -> Double {
            let steps = v * 255
            let nearest = steps.rounded()
            return (abs(steps - nearest) < 1e-9 ? nearest : steps.rounded(rule)) / 255
        }
        return Tokens.RGBA(r: q(colour.r), g: q(colour.g), b: q(colour.b), a: 1)
    }

    private func card(over ground: Tokens.RGBA, opacity: Double) -> Tokens.RGBA {
        Tokens.over(withOpacity(primary, opacity), ground)
    }

    private func withOpacity(_ colour: Tokens.RGBA, _ opacity: Double) -> Tokens.RGBA {
        var result = colour
        result.a *= opacity
        return result
    }

    /// One half-point step is 1/200 of the full opacity range.
    private func maximumOpacity(passes: (Double) -> Bool) -> Double {
        (0...200).map { Double($0) / 200 }.last(where: passes) ?? 0
    }
}
