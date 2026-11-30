import CoreGraphics
import Testing
@testable import Ryft

// RFT-142 (docs/work/rft-142/ui.md §7.2): the signed years bar. Younger is left of the centre and older right, a value
// that reads "0.0" draws no bar, one scale serves a block of rows, and the brief's sample people sum to their ages.

@MainActor
struct SignedYearsBarTests {
    // MARK: direction

    @Test func youngerRunsLeftOfTheCentreAndOlderRight() throws {
        let younger = try #require(SignedYearsBarSpec.barRect(years: -1.5, scale: 3, width: 300))
        #expect(younger.maxX == 150 && younger.minX == 75)
        let older = try #require(SignedYearsBarSpec.barRect(years: 1.5, scale: 3, width: 300))
        #expect(older.minX == 150 && older.maxX == 225)
        // Vertically centred: a 6 pt capsule in the 14 pt view.
        #expect(younger.minY == 4 && younger.height == 6)
    }

    // MARK: size

    @Test func theShareIsTheValueOverTheScaleAndStopsAtTheHalfWidth() throws {
        #expect(abs(SignedYearsBarSpec.fraction(years: -0.6, scale: 3) - 0.2) < 1e-9)
        #expect(SignedYearsBarSpec.fraction(years: 7.5, scale: 3) == 1)
        let past = try #require(SignedYearsBarSpec.barRect(years: 7.5, scale: 3, width: 300))
        #expect(past.minX == 150 && past.maxX == 300)
    }

    @Test func aValueThatReadsZeroDrawsNoBarAndTheSmallestOneIsStillSeen() throws {
        for years in [nil, 0, 0.04, -0.04, Double.nan, Double.infinity] as [Double?] {
            #expect(SignedYearsBarSpec.isZero(years))
            #expect(SignedYearsBarSpec.barRect(years: years, scale: 3, width: 300) == nil)
        }
        // 0.1 years of 3 would be 5 pt of 150; 0.05 would be 2.5 and takes the 4 pt minimum.
        let small = try #require(SignedYearsBarSpec.barRect(years: -0.05, scale: 3, width: 300))
        #expect(small.width == SignedYearsBarSpec.minBar && small.maxX == 150)
        // The capsule's radius never exceeds half the shorter side (a 4 × 6 bar, and its 2.5 × 4.5 outline).
        #expect(SignedYearsBarSpec.radius(small) == 2)
        #expect(SignedYearsBarSpec.radius(small.insetBy(dx: 0.75, dy: 0.75)) == 1.25)
    }

    @Test func nothingIsDrawnWithoutRoomOrAScale() {
        #expect(SignedYearsBarSpec.barRect(years: 1, scale: 3, width: 0) == nil)
        #expect(SignedYearsBarSpec.barRect(years: 1, scale: 0, width: 300) == nil)
        #expect(SignedYearsBarSpec.barRect(years: 1, scale: .nan, width: 300) == nil)
        // A view narrower than two minimum bars: the bar never leaves its half.
        let narrow = SignedYearsBarSpec.barRect(years: 0.1, scale: 3, width: 6)
        #expect(narrow?.width == 3)
    }

    // MARK: one scale per block

    @Test func aBlockOfRowsSharesAScaleOfWholeYearsAtLeastThree() {
        #expect(SignedYearsBarSpec.scale(for: []) == 3)
        #expect(SignedYearsBarSpec.scale(for: [nil, 0.2, -0.5]) == 3)
        #expect(SignedYearsBarSpec.scale(for: [0.2, -3.4, nil]) == 4)
        #expect(SignedYearsBarSpec.scale(for: [7.47, .nan]) == 8)
    }

    // MARK: the track

    @Test func theTrackStopsAtTheBarSoAnOutlinedBarStaysHollow() throws {
        #expect(SignedYearsBarSpec.trackSegments(width: 300, bar: nil) == [0...300])
        let younger = try #require(SignedYearsBarSpec.barRect(years: -1.5, scale: 3, width: 300))
        #expect(SignedYearsBarSpec.trackSegments(width: 300, bar: younger) == [0...75, 150...300])
        let full = try #require(SignedYearsBarSpec.barRect(years: 9, scale: 3, width: 300))
        #expect(SignedYearsBarSpec.trackSegments(width: 300, bar: full) == [0...150])
        #expect(SignedYearsBarSpec.trackSegments(width: 0, bar: nil).isEmpty)
    }

    // MARK: the brief's sample people

    @Test func theRowsOfEachSamplePersonSumToTheDifferenceAtTheTop() {
        for sample in [MockData.ageMara, MockData.ageJonas, MockData.ageJonasNoWatch] {
            #expect(abs(Double(sample.calendarAge) + sample.delta - sample.age) < 0.05, "\(sample.person)")
        }
        #expect(abs(MockData.ageMara.delta - -4.6) < 1e-9)
        #expect(abs(MockData.ageJonas.delta - 1.3) < 1e-9)
        #expect(MockData.ageJonas.rows.map(\.yearsText) ==
            ["0.2 years older", "0.5 years older", "0.0 years", "0.5 years younger", "1.1 years older"])
        #expect(MockData.ageJonasNoWatch.rows.first?.yearsText == "Not counted")
    }
}
