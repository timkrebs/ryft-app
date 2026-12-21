import Foundation

enum PushVariantSlot: Int, CaseIterable, Sendable {
    case a, b, c, d, e, f, g

    var letter: String { ["A", "B", "C", "D", "E", "F", "G"][rawValue] }
}

/// IDs and local key stems from RYFT-Push-Varianten. The base keys follow the current notification call sites.
enum PushVariantID: String, CaseIterable, Sendable {
    case morningScoreTitle = "L2970"
    case morningScoreBodyBalanced = "L2965"
    case morningScoreBodyStrained = "L2969"
    case morningScoreBodyDepleted = "L2968"
    case morningScoreBodyCalibrating = "L2967"
    case morningScoreBodyBrief = "L2966"
    case morningNoNightTitle = "L2964"
    case morningNoNightBody = "L2963"
    case coachGuardrailTitle = "L2774"
    case coachGuardrailBody = "L2773"
    case activityScoredTitle = "L2704"
    case activityScoredBody = "L2703"
    case sessionScoredTitle = "L3147"
    case sessionScoredTitleUntitled = "L3148"
    case sessionScoredBody = "L3144"
    case sessionScoredBodyPR = "L3145"
    case sessionScoredBodyPRs = "L3146"
    case prTitle = "L3071"
    case prBodyE1RM = "L3067"
    case prBodyMaxReps = "L3068"
    case prBodyMaxVolume = "L3069"
    case prBodyMaxWeight = "L3070"
    case syncStaleTitle = "L3200"
    case syncStaleBody = "L3199"
    case journalReminderTitle = "L1183"
    case journalReminderBody = "L1182"
    case syncStaleLocal1Title = "L1723"
    case syncStaleLocal1Body = "L1722"
    case syncStaleLocal2Title = "L1725"
    case syncStaleLocal2Body = "L1724"
    case bedtimeWindDownTitle = "L2484"
    case bedtimeFullBody = "L1159"
    case bedtimeGoalBody = "L1158"
    case wakeNotificationTitle = "L2320"
    case wakeNotificationBody = "L2610"

    var stem: String { "RYFT_COPY_\(symbol)_" }

    // The four sleep literals were rekeyed with the copy update. The wind-down title has its own
    // symbolic key now, separate from the "Wind down" heading in settings.
    var baseKey: String {
        switch self {
        case .bedtimeFullBody: "Head to bed by %@ to give yourself time for %@ of sleep."
        case .bedtimeGoalBody: "Going to bed by %@ gives you time for %lld\u{00A0}%% of the sleep you need. That’s %@."
        case .wakeNotificationTitle: "Time to wake up"
        case .wakeNotificationBody: "This is the wake-up time you set in RYFT."
        default: symbol
        }
    }

    private var symbol: String {
        switch self {
        case .morningScoreTitle: "MORNING_SCORE_TITLE"
        case .morningScoreBodyBalanced: "MORNING_SCORE_BODY_BALANCED"
        case .morningScoreBodyStrained: "MORNING_SCORE_BODY_STRAINED"
        case .morningScoreBodyDepleted: "MORNING_SCORE_BODY_DEPLETED"
        case .morningScoreBodyCalibrating: "MORNING_SCORE_BODY_CALIBRATING"
        case .morningScoreBodyBrief: "MORNING_SCORE_BODY_BRIEF"
        case .morningNoNightTitle: "MORNING_NO_NIGHT_TITLE"
        case .morningNoNightBody: "MORNING_NO_NIGHT_BODY"
        case .coachGuardrailTitle: "COACH_GUARDRAIL_TITLE"
        case .coachGuardrailBody: "COACH_GUARDRAIL_BODY"
        case .activityScoredTitle: "ACTIVITY_SCORED_TITLE"
        case .activityScoredBody: "ACTIVITY_SCORED_BODY"
        case .sessionScoredTitle: "SESSION_SCORED_TITLE"
        case .sessionScoredTitleUntitled: "SESSION_SCORED_TITLE_UNTITLED"
        case .sessionScoredBody: "SESSION_SCORED_BODY"
        case .sessionScoredBodyPR: "SESSION_SCORED_BODY_PR"
        case .sessionScoredBodyPRs: "SESSION_SCORED_BODY_PRS"
        case .prTitle: "PR_TITLE"
        case .prBodyE1RM: "PR_BODY_E1RM"
        case .prBodyMaxReps: "PR_BODY_MAX_REPS"
        case .prBodyMaxVolume: "PR_BODY_MAX_VOLUME"
        case .prBodyMaxWeight: "PR_BODY_MAX_WEIGHT"
        case .syncStaleTitle: "SYNC_STALE_TITLE"
        case .syncStaleBody: "SYNC_STALE_BODY"
        case .journalReminderTitle: "JOURNAL_REMINDER_TITLE"
        case .journalReminderBody: "JOURNAL_REMINDER_BODY"
        case .syncStaleLocal1Title: "SYNC_STALE_LOCAL_1_TITLE"
        case .syncStaleLocal1Body: "SYNC_STALE_LOCAL_1_BODY"
        case .syncStaleLocal2Title: "SYNC_STALE_LOCAL_2_TITLE"
        case .syncStaleLocal2Body: "SYNC_STALE_LOCAL_2_BODY"
        case .bedtimeWindDownTitle: "BEDTIME_WIND_DOWN_TITLE"
        case .bedtimeFullBody: "BEDTIME_FULL_BODY"
        case .bedtimeGoalBody: "BEDTIME_GOAL_BODY"
        case .wakeNotificationTitle: "WAKE_NOTIFICATION_TITLE"
        case .wakeNotificationBody: "WAKE_NOTIFICATION_BODY"
        }
    }
}

/// Shared with the notification service. A missing template or unsafe format leaves the base path in charge.
enum PushVariants {
    static func template(stem: String, slot: PushVariantSlot, bundle: Bundle = .main) -> String? {
        let key = stem + slot.letter
        let missing = "__MISSING_PUSH_VARIANT__"
        let value = bundle.localizedString(forKey: key, value: missing, table: "RYFT-Push")
        guard value != missing, value != key, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }

    /// Return types in argument order, even when the translation mentions argument 2 first.
    /// Positional references may repeat, but must agree on type and cover every index from 1.
    static func formatSignature(_ template: String) -> [String]? {
        guard !template.utf8.contains(0) else { return nil }
        var rest = template[...]
        var types: [Int: String] = [:]
        var positional: Bool?
        while let percent = rest.unicodeScalars.firstIndex(of: "%") {
            rest = rest[percent...]
            if rest.hasPrefix("%%") {
                rest = rest.dropFirst(2)
                continue
            }
            guard let match = rest.prefixMatch(of: #/%(?:([1-9][0-9]*)\$)?(@|lld|d)/#) else { return nil }
            let (_, position, specifier) = match.output
            let hasPosition = position != nil
            if let positional, positional != hasPosition { return nil }
            positional = hasPosition
            let index: Int
            if let position {
                guard let number = Int(position) else { return nil }
                index = number
            } else {
                index = types.count + 1
            }
            if let previous = types[index], previous != specifier { return nil }
            types[index] = String(specifier)
            rest = rest[match.range.upperBound...]
        }
        guard types.keys.max() ?? 0 == types.count else { return nil }
        return types.keys.sorted().compactMap { types[$0] }
    }

    /// Only catalog templates reach Foundation. Match the exact vararg widths and keep preformatted values as strings.
    static func render(template: String, arguments: [Any], locale: Locale) -> String? {
        guard let types = formatSignature(template), types.count == arguments.count else { return nil }
        var values: [CVarArg] = []
        for (type, argument) in zip(types, arguments) {
            switch (type, argument) {
            case ("@", let text as String):
                values.append(text)
            case ("lld", let integer as any BinaryInteger):
                guard let value = Int64(exactly: integer) else { return nil }
                values.append(value)
            case ("d", let integer as any BinaryInteger):
                guard let value = Int32(exactly: integer) else { return nil }
                values.append(value)
            default:
                return nil
            }
        }
        return String(format: template, locale: locale, arguments: values)
    }
}
