import SwiftUI

/// The local clock controls both the terrain colours and the position of the lights.
/// Prepare once per clock update and share between the card and the animated canvas.
struct DirectionDayPalette {
    let minute: Double
    let dark: Bool
    let night: Double
    let sun: CGPoint
    let moon: CGPoint
    let sky: Gradient
    let far: Color
    let mid: Color
    let near: Color
    let ground: Color
    let paper: Gradient
    let samples: [UInt32]
    let textSurface: UInt32
    let textOpacity: Double

    var ink: Color { dark ? DirectionColor.pure : Self.navy }
    var button: Color { dark ? DirectionColor.color(hex: 0xE5E0FF) : Self.navy }
    var buttonInk: Color { dark ? DirectionColor.color(hex: 0x17162E) : DirectionColor.pure }

    static let sunlight = DirectionColor.color(hex: 0xFFFBD9)
    static let glow = Gradient(colors: [
        DirectionColor.color(hex: 0xFFF9BE).opacity(187.0 / 255),
        DirectionColor.color(hex: 0xFFB355).opacity(0)
    ])
    static let moonlight = DirectionColor.color(hex: 0xFFF9DC)
    static let halo = DirectionColor.color(hex: 0xD7DCFF).opacity(21.0 / 255)
    static let innerHalo = DirectionColor.color(hex: 0xE1EAFF).opacity(36.0 / 255)
    static let shadow = DirectionColor.color(hex: 0x000000).opacity(0.2)
    private static let navy = DirectionColor.color(hex: 0x1B1930)

    init(minute: Double) {
        let local = minute.isFinite ? minute.truncatingRemainder(dividingBy: 1440) : 0
        let m = local < 0 ? local + 1440 : local
        self.minute = m
        dark = m < 325 || m >= 1179
        let ramp = DirectionMotion.Reveal.step
        night = 1 - ramp(310, 380, m) + ramp(1130, 1240, m)
        let p = DirectionMotion.Reveal.unit((m - 340) / 820)
        sun = CGPoint(x: 192 + 55 * p, y: 85 - 64 * pow(sin(.pi * p), 0.67))
        moon = CGPoint(x: 220, y: m < 600 ? 24 + 55 * ramp(300, 371, m) : 72 - 48 * ramp(1140, 1280, m))

        samples = Self.interpolate(m)
        sky = Gradient(colors: [DirectionColor.color(hex: samples[0]), DirectionColor.color(hex: samples[1])])
        far = DirectionColor.color(hex: samples[3])
        mid = DirectionColor.color(hex: samples[4])
        near = DirectionColor.color(hex: samples[5])
        ground = DirectionColor.color(hex: samples[6])

        // Preserve the paper hue at twilight while bounding its brightest or darkest channel.
        // At the last text column even a white star or black terrain must leave readable type.
        let raw = samples[2]
        let channels = [raw >> 16, (raw >> 8) & 255, raw & 255]
        let limit = dark ? Double(channels.max() ?? 0) : Double(channels.min() ?? 255)
        let adjustment = dark ? max(0, limit - 104) : max(0, 144 - limit)
        textSurface = dark ? raw - UInt32(adjustment) * 0x010101 : raw + UInt32(adjustment) * 0x010101
        textOpacity = dark ? 143 / (255 - min(104, limit)) : 137 / max(144, limit)
        let surface = DirectionColor.color(hex: textSurface)
        paper = Gradient(stops: [
            .init(color: surface, location: 0),
            .init(color: surface.opacity(textOpacity), location: 0.78),
            .init(color: surface.opacity(0), location: 1)
        ])
    }

    private static func interpolate(_ minute: Double) -> [UInt32] {
        let time = minute < 300 ? minute + 1440 : minute
        let index = frames.lastIndex { $0.minute <= time } ?? 0
        let a = frames[index]
        let b = frames[(index + 1) % frames.count]
        let end = b.minute < a.minute ? b.minute + 1440 : b.minute
        let amount = DirectionMotion.Reveal.step(a.minute, end, time)
        return zip(a.colors, b.colors).map { start, finish in
            func channel(_ shift: Int) -> UInt32 {
                let x = Double((start >> shift) & 255)
                let y = Double((finish >> shift) & 255)
                return UInt32((x * (1 - amount) + y * amount).rounded()) << shift
            }
            return channel(16) | channel(8) | channel(0)
        }
    }

    // Zenith, haze, paper, far, middle, near, ground in sRGB.
    private static let frames: [(minute: Double, colors: [UInt32])] = [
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
}
