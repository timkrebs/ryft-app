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
