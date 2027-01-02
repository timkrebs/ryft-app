import SwiftUI

struct SyncScoreCheck {
    enum State {
        case ready, checking, pending, failed

        var message: String {
            switch self {
            case .ready: "pulse_check_hint"
            case .checking: "pulse_check_busy"
            case .pending: "pulse_check_pending"
            case .failed: "pulse_check_failed"
            }
        }
    }

    let state: State
    let perform: () -> Void
}

struct SyncSignal {
    enum Phase { case read, upload, score, refresh }
    let line: DirectionSyncLine
    var phase: Phase?
    var interrupted = false

    var running: Bool { line.kind == .updating || line.kind == .catchingUp }
    var finished: Bool { line.banner == nil }
    var warning: Bool {
        if case .garmin(let notice, _) = line { return notice == .problem || notice == .reconnect }
        return line.kind == .error || line.kind == .offline
    }
    var offersRetry: Bool { line.kind == .error || line.kind == .offline || line.kind == .stale }
    var accent: Color { warning ? DirectionColor.pulseWarning : DirectionColor.pulseLime }

    var coverage: Double? {
        guard case .catchingUp(_, let part?) = line, (0...1).contains(part),
              abs(part * 90 - (part * 90).rounded()) < 0.000001 else { return nil }
        return part
    }

    var caption: String {
        switch line {
        case .garmin(let notice, _): notice.rawValue
        case .updating: "pulse_running"
        case .catchingUp: "pulse_history"
        case .scoresPending: "pulse_pending"
        case .synced: "pulse_last"
        case .upToDate: "pulse_done"
        case .stale: line.syncedTo == nil ? "pulse_none" : "pulse_last"
        case .offline: interrupted ? "pulse_paused" : "sync_banner_offline"
        case .error: "pulse_failed"
        }
    }

    var title: String {
        switch line.kind {
        case .updating:
            switch phase {
            case .read: "pulse_read"
            case .upload: "pulse_upload"
            case .score: "pulse_score"
            case .refresh: "pulse_refresh"
            case nil: caption
            }
        case .catchingUp: "pulse_importing"
        case .scoresPending: "sync_banner_scores_late"
        case .synced, .upToDate: "pulse_success"
        case .offline: interrupted ? "pulse_lost" : "pulse_offline"
        case .error: "pulse_failed"
        case .stale: line.syncedTo == nil ? caption : "pulse_unconfirmed"
        case .garmin: caption
        }
    }

    func stamp(_ locale: Locale, _ zone: TimeZone, _ now: Date) -> String? {
        guard let date = line.syncedTo else { return nil }
        var calendar = Calendar.autoupdatingCurrent
        calendar.timeZone = zone
        var style = DirectionDetailFormat.syncTime(locale: locale, timeZone: zone)
        if !calendar.isDate(date, inSameDayAs: now) { style = style.day().month(.abbreviated) }
        if !calendar.isDate(date, equalTo: now, toGranularity: .year) { style = style.year() }
        return date.formatted(style)
    }

    /// Resolve status, confirmed coverage and the wave position once for the 45 bars in this frame.
    func wave(elapsed: Double, settling: Double) -> Wave {
        if warning { return .still(9, accent) }
        if finished { return .still(24 - 16 * min(1, max(0, settling / 0.7)), accent) }
        guard running else { return .still(9, DirectionColor.pulseRest) }
        let position = (0.68 * elapsed).truncatingRemainder(dividingBy: 1.48) - 0.24
        return .active(position, 5 * elapsed, coverage, accent)
    }

    enum Wave {
        case still(Double, Color)
        case active(Double, Double, Double?, Color)

        func bar(_ index: Int) -> (Double, Color) {
            switch self {
            case .still(let height, let color): return (height, color)
            case .active(let position, let phase, let coverage, let accent):
                let x = Double(index) / 44
                let delta = x - position
                let peak = exp(-56 * delta * delta)
                let height = 10 + (0.5 + 0.5 * sin(1.76 * Double(index) + phase)) * (24 + 79 * peak)
                if x < (coverage ?? 0) { return (height, accent) }
                let flash = coverage == nil ? accent : DirectionColor.pulsePeak
                return (height, peak > 0.32 ? flash : DirectionColor.pulseRest)
            }
        }
    }
}
