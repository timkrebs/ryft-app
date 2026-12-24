#if DEBUG
import CoreGraphics
import Testing
@testable import Ryft

@MainActor
struct DirectionDayLandscapeTests {
    private typealias Palette = DirectionDayPalette
    private typealias Landscape = DirectionDayLandscape

    @Test func elevenLocalLightKeysMatchThePanorama() {
        let expected: [(Double, [UInt32])] = [
            (300, [0x191A38, 0x57538F, 0x272546, 0x635B93, 0x423C78, 0x262342, 0x18172E]),
            (355, [0x795988, 0xFFB881, 0xFFF0E2, 0xC08091, 0x9E6279, 0x694465, 0x493459]),
            (425, [0xFFC398, 0xFFEFBC, 0xFFF5E7, 0xEFA582, 0xC87973, 0x945F76, 0x624368]),
            (555, [0x95C6FA, 0xFFF3D4, 0xEEF6FF, 0xAEA4DB, 0x887DC9, 0x615F9D, 0x46487D]),
            (800, [0x82BCFC, 0xE1EBFF, 0xEDF4FF, 0xA6B0EC, 0x818CCF, 0x5666AA, 0x39457C]),
            (925, [0xADAEF4, 0xFFEDDB, 0xF1EFFF, 0xAAA2DD, 0x827AC6, 0x615897, 0x514988]),
            (1060, [0xEF938D, 0xFFDB92, 0xFFF1DD, 0xE78772, 0xAE6176, 0x794766, 0x513152]),
            (1140, [0xAC5B85, 0xFFA66D, 0xFFEAEE, 0xC06578, 0x8D4665, 0x572D56, 0x391D43]),
            (1200, [0x3D366D, 0xC98DB3, 0x2C294D, 0x836398, 0x5E467F, 0x433467, 0x282341]),
            (1290, [0x111533, 0x494888, 0x1C203C, 0x514B8C, 0x393474, 0x272651, 0x171830]),
            (1380, [0x101330, 0x373873, 0x1A1B37, 0x444580, 0x303068, 0x222349, 0x13142C])
        ]
        for (minute, colors) in expected {
            #expect(Palette(minute: minute).samples == colors)
        }
    }

    @Test func smoothstepInSRGBAndOvernightWrap() {
        #expect(Palette(minute: 313.75).samples == [0x282445, 0x71638D, 0x49455E, 0x726193, 0x504278, 0x302847, 0x201C35])
        #expect(Palette(minute: 1170).samples == [0x754979, 0xE49A90, 0x968A9E, 0xA26488, 0x764672, 0x4D315F, 0x312042])
        let midnight = Palette(minute: 0)
        #expect(midnight.samples == [0x111431, 0x393A75, 0x1B1C38, 0x464781, 0x313169, 0x222348, 0x13142C])
        #expect(midnight.samples == Palette(minute: 1440).samples)
        #expect(midnight.samples == Palette(minute: 1439.999).samples)
        #expect(Palette(minute: -60).samples == Palette(minute: 1380).samples)
        #expect(Palette(minute: 120).samples == [0x151734, 0x474681, 0x21203F, 0x54508A, 0x393670, 0x242346, 0x16162D])
    }

    @Test func daylightAndMoonPositions() {
        #expect(Palette(minute: 0).moon == CGPoint(x: 220, y: 24))
        #expect(Palette(minute: 300).moon == Palette(minute: 1280).moon)
        #expect(Palette(minute: 371).moon == CGPoint(x: 220, y: 79))
        #expect(Palette(minute: 1140).moon == CGPoint(x: 220, y: 72))
        #expect(Palette(minute: 340).sun == CGPoint(x: 192, y: 85))
        #expect(Palette(minute: 750).sun == CGPoint(x: 219.5, y: 21))
        #expect(Palette(minute: 1160).sun.x == 247)
        #expect(Palette(minute: 310).night == 1)
        #expect(Palette(minute: 345).night == 0.5)
        #expect(Palette(minute: 380).night == 0)
        #expect(Palette(minute: 1130).night == 0)
        #expect(Palette(minute: 1185).night == 0.5)
        #expect(Palette(minute: 1240).night == 1)
    }

    @Test func stableStarsGroundAndCloudSpeeds() {
        #expect(Landscape.anchor == CGPoint(x: 289, y: 98))
        #expect(Landscape.stars.count == 52)
        #expect(Landscape.stars[0].position == CGPoint(x: 135, y: 4))
        #expect(Landscape.stars[1].position == CGPoint(x: 208, y: 52))
        #expect(Landscape.cloudHeights == [32, 18, 42, 12])
        for (index, speed) in [2.0, 2.4, 2.8, 3.2].enumerated() {
            let start = Landscape.cloudX(index, minute: 645, seconds: 0)
            let next = Landscape.cloudX(index, minute: 645, seconds: 1)
            let loop = Landscape.cloudX(index, minute: 645, seconds: 321 / speed)
            #expect(abs(next - start - speed) < 1e-8)
            #expect(abs(loop - start) < 1e-8)
        }
    }

    @Test func contrastAtTextEdgeAcrossTheDay() {
        #expect(Palette(minute: 324.99).dark)
        #expect(!Palette(minute: 325).dark)
        #expect(!Palette(minute: 1178.99).dark)
        #expect(Palette(minute: 1179).dark)
        #expect(DirectionTokenTests.contrast(0xFFFFFF, 0x1B1930) >= 4.5)
        #expect(DirectionTokenTests.contrast(0xE5E0FF, 0x17162E) >= 4.5)
        var minimum = Double.infinity
        for minute in 0..<1440 {
            let palette = Palette(minute: Double(minute))
            // Worst-case backing pixel at the final text column, including stars and clouds.
            let background = palette.dark ? 255.0 : 0
            let alpha = palette.textOpacity
            func channel(_ shift: Int) -> UInt32 {
                let value = Double((palette.textSurface >> shift) & 255)
                return UInt32((value * alpha + background * (1 - alpha)).rounded()) << shift
            }
            let edge = channel(16) | channel(8) | channel(0)
            minimum = min(minimum, DirectionTokenTests.contrast(palette.dark ? 0xFFFFFF : 0x1B1930, edge))
        }
        #expect(minimum >= 4.5)
    }
}
#endif
