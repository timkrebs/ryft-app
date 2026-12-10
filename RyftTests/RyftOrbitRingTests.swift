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
            #expect(ring.fraction(in: zero) == 0)
            #expect(ring.fraction(in: full) == 1)
            #expect(ring.fraction(in: .empty) == nil)
        }
        let mixed = OrbitGaugeValues(readiness: 91, recoveryScore: 25, sleepPerformance: 75, strain: 10.5)
        #expect(RyftOrbitRing.strain.fraction(in: mixed) == 0.5)
        #expect(RyftOrbitRing.recovery.fraction(in: mixed) == 0.25)
        #expect(RyftOrbitRing.sleep.fraction(in: mixed) == 0.75)
    }
}
