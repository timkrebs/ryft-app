import SwiftUI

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
        case .garmin, .stale: caption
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

    func bar(_ index: Int, elapsed: Double, settling: Double) -> (Double, Color) {
        if warning { return (9, accent) }
        if finished { return (24 - 16 * min(1, max(0, settling / 0.7)), accent) }
        guard running else { return (9, DirectionColor.pulseRest) }
        let x = Double(index) / 44
        let delta = x - (0.68 * elapsed).truncatingRemainder(dividingBy: 1.48) + 0.24
        let peak = exp(-56 * delta * delta)
        let height = 10 + (0.5 + 0.5 * sin(1.76 * Double(index) + 5 * elapsed)) * (24 + 79 * peak)
        if x < (coverage ?? 0) { return (height, accent) }
        let flash = coverage == nil ? accent : DirectionColor.pulsePeak
        return (height, peak > 0.32 ? flash : DirectionColor.pulseRest)
    }
}
