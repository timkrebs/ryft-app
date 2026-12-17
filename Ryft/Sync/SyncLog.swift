import os

/// One line per sync trigger and its end, for Console (subsystem `dev.timkrebs.ryft`, category `sync`): reason codes
/// only, `privacy: .public`; never a value, a day or an account. `notice`, so Console shows it without info messages.
enum SyncLog {
    private static let logger = Logger(subsystem: "dev.timkrebs.ryft", category: "sync")

    enum Trigger: String {
        case foreground, pull, manual, reconnect, backlog
        case foregroundCheck = "foreground_check"
        case healthKit = "healthkit_delivery"
        case backgroundRefresh = "bg_refresh"
        case backgroundProcessing = "bg_processing"
        case silentPush = "silent_push"
        case daysChanged = "days_changed"
    }

    enum Result: String {
        case uploaded, scored, offline, failed, skipped, deferred
        case nothingNew = "nothing_new"
        case scoringCutoff = "scoring_cutoff"
        case foregroundRecent = "foreground_recent"
        case foregroundPendingRerun = "foreground_pending_rerun"
        case foregroundDue = "foreground_due"
    }

    enum FollowUpStop: String {
        case current, exhausted, background, account
        case newRun = "new_run"
    }

    static func start(_ trigger: Trigger) {
        logger.notice("trigger=\(trigger.rawValue, privacy: .public) start")
    }

    static func end(_ trigger: Trigger, _ result: Result) {
        logger.notice("trigger=\(trigger.rawValue, privacy: .public) end reason=\(result.rawValue, privacy: .public)")
    }

    static func followUpRead(_ number: Int) {
        logger.notice("followup_read n=\(number, privacy: .public)")
    }

    static func followUpStop(_ reason: FollowUpStop) {
        logger.notice("followup_stop reason=\(reason.rawValue, privacy: .public)")
    }
}
