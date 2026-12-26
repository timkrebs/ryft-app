import Foundation
import SwiftUI

enum DirectionSyncLine: Equatable {
    case updating(lastSynced: Date?)
    case synced(Date)
    case upToDate
    case garmin(GarminNotice, lastSynced: Date?)

    enum GarminNotice: String {
        case waiting = "garmin_sync_waiting"
        case processing = "garmin_sync_processing"
        case reconnect = "garmin_sync_reconnect"
        case problem = "garmin_sync_problem"
    }
    /// The upload was accepted, but scoring has exceeded its wait limit.
    case scoresPending(lastSynced: Date?)
    /// The data is old, today's reload is outstanding, or there has been no sync.
    case stale(lastSynced: Date?)
    case offline(lastSynced: Date?)
    case error(lastSynced: Date?)
    /// The first import (`DirectionLiveCatchUp`).
    case catchingUp(syncedTo: Date?, fraction: Double?)

    enum Kind: Equatable {
        case garmin, updating, synced, upToDate, scoresPending, stale, offline, error, catchingUp
    }

    var kind: Kind {
        switch self {
        case .garmin: .garmin
        case .updating: .updating
        case .synced: .synced
        case .upToDate: .upToDate
        case .scoresPending: .scoresPending
        case .stale: .stale
        case .offline: .offline
        case .error: .error
        case .catchingUp: .catchingUp
        }
    }

    /// The banner's state; idle and up to date show no banner (owner, 2026-12-15).
    var banner: DirectionSyncLine? {
        switch kind {
        case .synced, .upToDate: nil
        case .garmin, .updating, .scoresPending, .stale, .offline, .error, .catchingUp: self
        }
    }

    /// Freshness alone leaves the page's own error and retry visible.
    var ownsPageStatus: Bool {
        switch kind {
        case .updating, .offline, .error, .catchingUp: true
        case .garmin, .scoresPending, .stale, .synced, .upToDate: false
        }
    }

    /// The last available sync or imported record time.
    var syncedTo: Date? {
        switch self {
        case .updating(let date), .offline(let date), .error(let date), .catchingUp(let date, _): date
        case .garmin(_, let date), .scoresPending(let date), .stale(let date): date
        case .synced(let date): date
        case .upToDate: nil
        }
    }

    func text(locale: Locale, timeZone: TimeZone, now: Date? = nil) -> String {
        switch self {
        case .garmin(let notice, _): DirectionUnwiredNotice.localized(notice.rawValue, locale: locale)
        case .updating(let lastSynced): Self.text("updating_last_sync", at: lastSynced, fallback: "sync_updating", locale: locale, timeZone: timeZone)
        case .synced(let date): Self.text("sync_synced_at", at: date, fallback: "sync_up_to_date", locale: locale, timeZone: timeZone)
        case .upToDate: DirectionUnwiredNotice.localized("sync_up_to_date", locale: locale)
        case .scoresPending: DirectionUnwiredNotice.localized("sync_banner_scores_late", locale: locale)
        case .stale(let lastSynced):
            Self.text("sync_banner_last_synced", at: lastSynced, fallback: "sync_banner_not_synced", locale: locale, timeZone: timeZone, now: now)
        case .offline(let lastSynced):
            Self.text("offline_last_sync", at: lastSynced, fallback: "live_offline", locale: locale, timeZone: timeZone, now: now)
        case .error(let lastSynced):
            Self.text("update_failed_last_sync", at: lastSynced, fallback: "live_sync_error", locale: locale, timeZone: timeZone)
        case .catchingUp: DirectionUnwiredNotice.localized("data_catching_up", locale: locale)
        }
    }

    private static func text(_ key: String, at date: Date?, fallback: String, locale: Locale, timeZone: TimeZone, now: Date? = nil) -> String {
        guard let date else { return DirectionUnwiredNotice.localized(fallback, locale: locale) }
        let clock = Date.FormatStyle(locale: locale, timeZone: timeZone)
        let uses24Hours = locale.hourCycle == .zeroToTwentyThree || locale.hourCycle == .oneToTwentyFour
        var style = uses24Hours ? clock.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
            : clock.hour(.defaultDigits(amPM: .abbreviated)).minute(.twoDigits)
        if let now {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            if !calendar.isDate(date, inSameDayAs: now) {
                style = style.month(.abbreviated).day()
                if !calendar.isDate(date, equalTo: now, toGranularity: .year) { style = style.year() }
            }
        }
        return String(format: DirectionUnwiredNotice.localized(key, locale: locale), locale: locale, date.formatted(style))
    }
}

/// A candidate must settle before replacing the current line. Copy changes within one state keep its timing.
struct DirectionSyncLinePresenter {
    struct Presentation: Equatable {
        let line: DirectionSyncLine?
        let nextChange: Date?
    }

    private static let delay: TimeInterval = 0.4
    private static let minimumVisible: TimeInterval = 0.6
    private var candidate: DirectionSyncLine?
    private var candidateSince: Date?
    private var shown: DirectionSyncLine?
    private var shownSince: Date?

    mutating func update(_ line: DirectionSyncLine?, at now: Date) -> Presentation {
        if candidateSince == nil || candidate?.kind != line?.kind {
            if candidateSince == nil, line?.kind != .updating {
                // A view first appearing in a settled state can display it immediately.
                shown = line
                if line?.banner != nil { shownSince = now }
            }
            candidateSince = now
        }
        candidate = line
        guard shown?.kind != candidate?.kind else {
            shown = candidate
            return Presentation(line: shown, nextChange: nil)
        }
        // A confirmed completion only owes the visible progress its minimum dwell.
        let completed = (shown?.kind == .updating || shown?.kind == .catchingUp)
            && (line?.kind == .synced || line?.kind == .upToDate)
        let settled = (candidateSince ?? now).addingTimeInterval(completed ? 0 : Self.delay)
        let deadline = max(settled, shownSince?.addingTimeInterval(Self.minimumVisible) ?? settled)
        guard now >= deadline else { return Presentation(line: shown, nextChange: deadline) }
        shown = candidate
        shownSince = now
        return Presentation(line: shown, nextChange: nil)
    }
}

/// The live shell's settled sync state. Pages draw it only as their one banner (`DirectionSyncBannerSlot`).
struct DirectionSyncHeader {
    let line: DirectionSyncLine?
    var retry: () -> Void = {}
    /// A banner that takes over the page's status is waiting to settle.
    var hasPendingBanner = false
    var now: () -> Date = { .now }
    /// The page whose system pull spinner shows: its banner leaves out the routine "Updating" (one indicator).
    var hidesUpdatingOn: DirectionRefreshTarget?

    var phase: SyncSignal.Phase?
    var claimPulse: () -> Bool = { true }
    var canRetry = true
    var completedRevision: Date?

    var todayLine: DirectionSyncLine? {
        guard line?.kind != .updating || hidesUpdatingOn != .today else { return nil }
        return line
    }

    var banner: DirectionSyncLine? { line?.banner }
    /// Suppress duplicate offline or sync error controls while their banner settles or is shown.
    var ownsStatus: Bool { banner?.ownsPageStatus == true || hasPendingBanner }

    /// Only routine "Updating" yields to the page's own pull spinner.
    func banner(on page: DirectionRefreshTarget?) -> DirectionSyncLine? {
        guard let banner, banner.kind == .updating, let hidesUpdatingOn, hidesUpdatingOn == page else { return banner }
        return nil
    }
}

extension EnvironmentValues {
    @Entry var directionSyncHeader: DirectionSyncHeader?
}

/// The offline line on a page outside the shell's header (first run's Reading your data), drawn by the same banner, so
/// every sync indicator is still built here.
struct DirectionOfflineLine: View {
    let label: String

    var body: some View {
        DirectionCatchUpBanner(line: .offline(lastSynced: nil), label: label)
    }
}

/// The banner's place below a page title. Outside the live shell a Today fixture's catch-up still draws.
struct DirectionSyncBannerSlot: View {
    @Environment(\.directionSyncHeader) private var syncHeader
    @Environment(\.directionPullTarget) private var page
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var fallback: DirectionCatchUpData?
    var edge: Edge.Set = .bottom

    /// The banner slides in and out (§0.5 `banner`) only inside the live shell's animated changes
    /// (`DirectionLiveShell.updateSyncLine` and the pull's hide), so the cards below move with it; under Reduce Motion
    /// nothing animates. Any other removal (an account switch, a dismissed cover) is immediate.
    var body: some View {
        let banner = syncHeader != nil ? syncHeader?.banner(on: page)
            : fallback.map { DirectionSyncLine.catchingUp(syncedTo: $0.syncedTo, fraction: $0.fraction) }
        // No view-level `.animation(value:)` here: it also animated the switch to another account inside the replaced
        // shell, which left that shell's pushed page frozen on screen (account A's Apple Health rows under account B).
        if let banner {
            DirectionCatchUpBanner(line: banner, retry: syncHeader?.retry ?? {}, now: syncHeader?.now ?? { .now })
                .padding(edge, DirectionSurfaceMetrics.iconGap)
                .transition(DirectionMotion.bannerTransition(reduceMotion: reduceMotion))
        }
    }
}
