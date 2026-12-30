// The Direction prototype's colours (handover §1, figma/tokens.md): the nine variables of the Figma collection
// `RYFT Direction` plus the unbound inactive grey, and the shadow ink of every exported shadow. Light only; nothing
// here adapts to an appearance. This is the only place a Direction colour is spelled as a literal.
import SwiftUI

/// The ten colour tokens. The order is binding: the specimen strip and `scripts/direction-compare.py` read it.
enum DirectionColorToken: String, CaseIterable {
    case cloud, pure, carbon, volt, recovery, sleep, strain, muted, hairline, inactive

    /// The sRGB value, `0xRRGGBB`.
    var hex: UInt32 {
        switch self {
        case .cloud: 0xF2F2F4 // screen ground, tracks, icon tiles, skeleton blocks inside cards
        case .pure: 0xFFFFFF // cards, fields, sheet controls
        case .carbon: 0x151515 // text, icons, selected states, dark button
        case .volt: 0xD1FA38 // primary button, Quick Add; never text on light (D-L12: not the app's Signal)
        case .recovery: 0x24A567 // Recovery, "fresh", positive state dot
        case .sleep: 0x7862E9 // Sleep, "recovering"
        case .strain: 0xFF6334 // Strain, "loaded"
        case .muted: 0x6C6C73 // secondary text (4.66:1 on cloud, 5.21:1 on pure)
        case .hairline: 0xE4E4E8 // dividers, field outlines, skeleton blocks on the ground
        case .inactive: 0xC9C9CF // unbound in Figma: inactive bars, tracks, unselected marks, disabled arrows
        }
    }

    var color: Color { DirectionColor.color(hex: hex) }
}

enum DirectionColor {
    static let d3Ink = color(hex: 0x101114)
    static let ascentInk = color(hex: 0x101113)
    static let ascentRing = color(hex: 0x95B812)
    static let crewInk = color(hex: 0x0E0F13)
    static let crewLime = color(hex: 0xCAF922)
    static let crewShade = color(hex: 0xEBEFF7)
    static let crewSole = color(hex: 0xF3F5F8)
    static let lakeSky = [color(hex: 0xBADBFE), color(hex: 0xE4F1FF), color(hex: 0xFFF5CD)]
    static let lakeSun = color(hex: 0xFFFADC)
    static let lakeRidges = [
        [color(hex: 0xA6AFE2), color(hex: 0xDDDAEF)],
        [color(hex: 0x6F7DB7), color(hex: 0xA9B5D7)],
        [color(hex: 0x374D79), color(hex: 0x6F81A0)],
    ]
    static let lakeWater = [color(hex: 0xA8D1E4), color(hex: 0xBADDE8), color(hex: 0x74B1C6)]
    static let lakeShore = [color(hex: 0xF3EFE3), color(hex: 0xD1D9E7)]
    static let crewShadow = color(hex: 0x17171B)

    static let cloud = DirectionColorToken.cloud.color
    static let pure = DirectionColorToken.pure.color
    static let carbon = DirectionColorToken.carbon.color
    static let volt = DirectionColorToken.volt.color
    static let recovery = DirectionColorToken.recovery.color
    static let sleep = DirectionColorToken.sleep.color
    static let strain = DirectionColorToken.strain.color
    static let muted = DirectionColorToken.muted.color
    static let hairline = DirectionColorToken.hairline.color
    static let inactive = DirectionColorToken.inactive.color
    /// A chevron that leads somewhere (D13 A16): Muted, so it holds 3:1 on pure and cloud (5.21:1, 4.66:1). Inactive
    /// (1.6:1) stays for tracks, bars and arrows that are meant to read as disabled.
    static let chevronToken = DirectionColorToken.muted
    static let chevron = chevronToken.color

    // The disabled Journal action is Volt and Carbon at 40% over Cloud (248:3428, 248:3509).
    static let journalSaveDisabledFill = color(hex: 0xE5F5A8)
    static let journalSaveDisabledInk = color(hex: 0x99999A)
    // Scoped to the night panorama and paired gauges on Today.
    static let nightDuration = color(hex: 0xEDEAFF)
    static let nightFooter = color(hex: 0xEFEFFF)
    static let nightLit = color(hex: 0xC5B6FF)
    static let nightUnlit = color(hex: 0x69658E)
    static let trainingLavender = color(hex: 0xB39EFE)
    static let trainingGreen = color(hex: 0xC3FA48)
    static let scoreSurface = color(hex: 0x141819)
    static let scoreSecondary = color(hex: 0xD8DCDD)
    static let scoreTrack = color(hex: 0x454A4B)
    static let breathLight = color(hex: 0xEEFFDA)
    static let breathMint = color(hex: 0xA1E2D5)
    static let breathEdge = color(hex: 0x89C6D3)
    static let breathInner = color(hex: 0xBEE6DB)
    static let breathOuter = color(hex: 0xBBE8DE)
    static let scoreBadgeInk = color(hex: 0x182114)
    static let scoreGreen = color(hex: 0xACFA54)
    static let scoreYellow = color(hex: 0xFFDA45)
    static let scoreRed = color(hex: 0xFF6565)
    static let workoutHeartRateTraceFill = color(hex: 0xFFECE6)

    /// The ink of every shadow Figma exports (`#14141F` at 10–16 %, figma/effects.md). Not a variable in Figma.
    static let shadowInkHex: UInt32 = 0x14141F
    static let shadowInk = color(hex: shadowInkHex)

    /// An opaque sRGB colour from `0xRRGGBB`.
    static func color(hex: UInt32) -> Color {
        Color(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

// Nutrition instruments and orchard illustration.
extension DirectionColor {
    static let fuelGreen = color(hex: 0xBCF64C)
    static let fuelWater = color(hex: 0xB4A1FF)
    static let fuelFat = color(hex: 0xFFAD73)
    static let fuelSky = [color(hex: 0xFFF1CE), color(hex: 0xFFDCB6)]
    static let fuelSun = color(hex: 0xFFFBD3)
    static let fuelCloud = color(hex: 0xFFF9EF)
    static let fuelHills = color(hex: 0xEBAF84)
    static let fuelField = color(hex: 0xC6CE84)
    static let fuelGrass = color(hex: 0x859F63)
    static let fuelMeadow = color(hex: 0x435A39)
    static let fuelBranch = color(hex: 0x424739)
    static let fuelCrown = color(hex: 0x526F49)
    static let fuelFruit = color(hex: 0xFF9364)
    static let fuelBlanket = color(hex: 0xEFF3A2)
    static let fuelStripe = color(hex: 0xEF9A63)
    static let fuelBerry = color(hex: 0xF58879)
    static let fuelLeaf = color(hex: 0x95D967)
    static let fuelOats = color(hex: 0xFFDC98)
    static let fuelBreakfast = color(hex: 0xEDE8FF)
    static let fuelLunch = color(hex: 0xE8FBB5)
    static let fuelDinner = color(hex: 0xFFEBCF)
    static let fuelSnack = color(hex: 0xFFE1D8)
}

extension DirectionColor {
    static let pulsePanel = color(hex: 0x141518)
    static let pulseLabel = color(hex: 0xC6C7CB)
    static let pulseLime = color(hex: 0xD3FB35)
    static let pulseRest = color(hex: 0x515356)
    static let pulsePeak = color(hex: 0xF7FFD5)
    static let pulseWarning = color(hex: 0xFFD29B)
}
