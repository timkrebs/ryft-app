import SwiftUI

struct TrailSnapshot: Equatable {
    enum Phase: CaseIterable {
        case waiting, reading, importing, analyzing, offline, failed, locked, complete, empty
    }
    enum Status { case filled, empty, open }
    struct Day: Identifiable, Equatable {
        let id: String
        let status: Status
    }
    var phase: Phase
    let days: [Day]
    let nights: Int?
    let workouts: Int?
    let readings: Int?
    var companion: CompanionKind?
    var level: Int?
    var step: Int
    var calibrating = false
    var example = false
    var filled: Int { days.filter { $0.status == .filled }.count }
    var empty: Int { days.filter { $0.status == .empty }.count }
    var pending: Int { days.count - filled - empty }
    var complete: Bool { phase == .complete || phase == .empty }
    var warning: Bool { phase == .offline || phase == .failed }
    var active: Bool { phase == .reading || phase == .importing || phase == .analyzing }
    var accent: Color { warning ? DirectionColor.trailWarning : DirectionColor.trailLime }
    var title: String {
        switch phase {
        case .waiting: "trail_waiting"
        case .reading: "trail_reading"
        case .importing: "trail_backfill"
        case .analyzing: "trail_scoring"
        case .offline: "trail_paused"
        case .failed: "trail_error"
        case .locked: "trail_lock"
        case .complete: "trail_complete"
        case .empty: "trail_empty"
        }
    }
    var badge: String {
        switch phase {
        case .reading, .waiting: "trail_start"
        case .importing: "trail_running"
        case .analyzing: "trail_analysis"
        case .offline: "trail_offline"
        case .failed, .locked: "trail_paused"
        case .complete, .empty: "trail_done"
        }
    }
    var headline: String {
        switch phase {
        case .reading, .waiting: "trail_welcome"
        case .importing: companion == nil ? "trail_neutral" : "trail_look"
        case .analyzing: "trail_almost"
        case .offline, .failed, .locked: "trail_rest"
        case .complete: "trail_ready"
        case .empty: "trail_empty"
        }
    }
    var message: String {
        switch phase {
        case .offline: "trail_connect"
        case .locked: "trail_locked"
        case .failed: "trail_failed"
        case .empty: "trail_check"
        case .analyzing: "trail_calculating"
        case .complete: "trail_day"
        default: "trail_first"
        }
    }

    func text(_ key: String, _ locale: Locale) -> String {
        DirectionUnwiredNotice.localized(key, locale: locale)
    }

    func summary(_ locale: Locale) -> String {
        if pending == 0 { return DirectionDetailFormat.text("trail_end", locale: locale, days.count, empty) }
        if empty == 0 { return DirectionDetailFormat.text("trail_unverified", locale: locale, filled, pending) }
        return DirectionDetailFormat.text("trail_summary", locale: locale, days.count - pending, empty, pending)
    }
}

extension DirectionColor {
    static let trailLime = color(hex: 0xD3FA36)
    static let trailWarning = color(hex: 0xFFCD94)
    static let trailPanel = color(hex: 0x151619)
    static let trailEmpty = color(hex: 0x909198)
    static let trailOpen = color(hex: 0x3A3B40)
    static let trailTrack = color(hex: 0x626466)
    static let trailLight = color(hex: 0xF2FFBD)
    static let trailSky = [color(hex: 0xBFB7FF), color(hex: 0xFFDEB4), color(hex: 0xFFF5C9)]
    static let trailSun = color(hex: 0xFFFCD6)
    static let trailHills = [0xADA1D2, 0x8379AC, 0x4A456A, 0x222235, 0x39374C].map { color(hex: $0) }
}
