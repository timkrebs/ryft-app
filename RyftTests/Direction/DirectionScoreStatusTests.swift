import Testing
@testable import Ryft

@MainActor
struct DirectionScoreStatusTests {
    private typealias Status = DirectionScoreStatus
    private let target = 9.7...13.7

    @Test func strainUsesInclusiveUnroundedBounds() {
        #expect(Status.strain(9.6, target: target) == .below)
        #expect(Status.strain(target.lowerBound.nextDown, target: target) == .below)
        #expect(Status.strain(9.7, target: target) == .inRange)
        #expect(Status.strain(11.7, target: target) == .inRange)
        #expect(Status.strain(13.7, target: target) == .inRange)
        #expect(Status.strain(target.upperBound.nextUp, target: target) == .above)
        #expect(Status.strain(13.8, target: target) == .above)
    }

    @Test func changingOnlyTheTargetChangesTheRating() {
        #expect(Status.strain(11.7, target: 12...16) == .below)
        #expect(Status.strain(11.7, target: 7...11) == .above)
        #expect(Status.strain(11.7, target: nil) == nil)
        #expect(Status.validStrain(11.7) == 11.7)
    }

    @Test func scaleEndpointsAreRealMeasurements() {
        #expect(Status.strain(0, target: target) == .below)
        #expect(Status.strain(21, target: target) == .above)
        #expect(Status.strain(0, target: 0...21) == .inRange)
        #expect(Status.strain(21, target: 0...21) == .inRange)
    }

    @Test func missingOrInvalidStrainLeavesTheTargetAvailable() {
        #expect(Status.validTarget(target) == target)
        let invalid: [Double?] = [nil, -0.1, 21.1, Double.nan, -Double.infinity, Double.infinity]
        for value in invalid {
            #expect(Status.validStrain(value) == nil)
            #expect(Status.strain(value, target: target) == nil)
        }
    }

    @Test func missingOrInvalidTargetsSuppressTheRating() {
        let invalid: [ClosedRange<Double>?] = [nil, -1...3, 18...22, 10...10, -Double.infinity...5, 5...Double.infinity]
        for range in invalid {
            #expect(Status.validTarget(range) == nil)
            #expect(Status.strain(11.7, target: range) == nil)
        }
    }

    @Test func recoveryUsesTheScoreWhenTheBandIsVisible() {
        let band = DirectionRecoveryBand.high.rawValue
        #expect(Status.recovery(0, band: band) == .low)
        #expect(Status.recovery(33, band: band) == .low)
        #expect(Status.recovery(34, band: band) == .moderate)
        #expect(Status.recovery(66, band: band) == .moderate)
        #expect(Status.recovery(67, band: band) == .high)
        #expect(Status.recovery(100, band: band) == .high)
        #expect(Status.recovery(67, band: nil) == nil)
        #expect(Status.recovery(nil, band: band) == nil)
        #expect(Status.recovery(-1, band: band) == nil)
        #expect(Status.recovery(101, band: band) == nil)
    }

    @Test func arcRoundsToTheNearestOfFortyOneSegments() {
        #expect(DirectionScoreArc.activeCount(0) == 0)
        #expect(DirectionScoreArc.activeCount(0.01) == 0)
        #expect(DirectionScoreArc.activeCount(0.02) == 1)
        #expect(DirectionScoreArc.activeCount(0.5) == 21)
        #expect(DirectionScoreArc.activeCount(11.7 / 21) == 23)
        #expect(DirectionScoreArc.activeCount(1) == 41)
    }

    @Test func arcBoundsItsSegmentCountAndRejectsNonfiniteFractions() {
        #expect(DirectionScoreArc.activeCount(-0.1) == 0)
        #expect(DirectionScoreArc.activeCount(1.1) == 41)
        #expect(DirectionScoreArc.activeCount(.nan) == 0)
        #expect(DirectionScoreArc.activeCount(.infinity) == 0)
    }
}
