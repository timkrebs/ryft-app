import Foundation

enum RecoveryRing: Equatable, Sendable {
    case wearable(Int)
    case estimated(Int, RecoveryConfidence)
    case none

    /// `shownDay` is the day Today's row is for (the phone's calendar); `accountDay` the check-in's wake day (the
    /// account's). A wearable score on the row always wins; an estimate only fills a row for the same day, never a
    /// neighbour's after travel.
    static func resolve(todayScore: DailyScore?, status: RecoveryStatus?, accountDay: String, shownDay: String,
                        flag: Bool) -> Self {
        if let recovery = todayScore?.recovery { return .wearable(recovery) }
        guard flag, shownDay == accountDay, let status, status.date == accountDay, status.source == .checkin,
              status.checkin?.superseded != true, let score = status.recoveryScore,
              let confidence = status.confidence else { return .none }
        return .estimated(score, confidence)
    }

    static var estimatedCaption: String {
        String(localized: "Estimated", comment: "Marker beside a recovery score estimated from a morning check-in.")
    }

    static func source(_ confidence: RecoveryConfidence) -> String {
        if confidence == .medium {
            return String(localized: "From your check-in and daytime heart rate",
                          comment: "Source of a medium-confidence recovery estimate.")
        }
        return String(localized: "From your check-in", comment: "Source of a low-confidence recovery estimate.")
    }

    static func spokenEstimate(_ score: Int, confidence: RecoveryConfidence) -> String {
        if confidence == .medium {
            return String(localized: "Recovery \(score) percent, estimated from your check-in and daytime heart rate",
                          comment: "VoiceOver value of a medium-confidence recovery estimate.")
        }
        return String(localized: "Recovery \(score) percent, estimated from your check-in",
                      comment: "VoiceOver value of a low-confidence recovery estimate.")
    }
}
