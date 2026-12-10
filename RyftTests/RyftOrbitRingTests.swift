import Testing
@testable import Ryft

struct RyftOrbitRingTests {
    @Test func centrelineDiametersFromOutsideIn() {
        #expect(RyftOrbitRing.strain.diameter == 216)
        #expect(RyftOrbitRing.recovery.diameter == 168)
        #expect(RyftOrbitRing.sleep.diameter == 120)
    }

    @Test func arcsUseEachMetricsScale() {
        let zero = OrbitGaugeValues(readiness: nil, recoveryScore: 0, sleepPerformance: 0, strain: 0)
        let full = OrbitGaugeValues(readiness: nil, recoveryScore: 100, sleepPerformance: 100, strain: 21)
        for ring in RyftOrbitRing.allCases {
            #expect(ring.fraction(in: .scored(zero)) == 0)
            #expect(ring.fraction(in: .scored(full)) == 1)
            #expect(ring.fraction(in: .scored(.empty)) == nil)
        }
        let mixed = OrbitGaugeValues(readiness: 91, recoveryScore: 25, sleepPerformance: 75, strain: 10.5)
        #expect(RyftOrbitRing.strain.fraction(in: .scored(mixed)) == 0.5)
        #expect(RyftOrbitRing.recovery.fraction(in: .scored(mixed)) == 0.25)
        #expect(RyftOrbitRing.sleep.fraction(in: .scored(mixed)) == 0.75)
    }

    @Test(arguments: [0, 3, 10])
    func calibrationUsesOnlyTheOuterRing(_ nights: Int) {
        let mode = OrbitGaugeMode.calibrating(OrbitGaugeCalibration(nights: nights, required: 10))
        #expect(RyftOrbitRing.strain.fraction(in: mode) == Double(nights) / 10)
        #expect(RyftOrbitRing.recovery.fraction(in: mode) == nil)
        #expect(RyftOrbitRing.sleep.fraction(in: mode) == nil)
    }
}
