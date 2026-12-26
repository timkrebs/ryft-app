#if DEBUG
import Foundation

/// Demo grammar accepts complete requests only. Never infer a partial edit from arbitrary prose.
struct RaceTalkReply {
    let message: String
    var change: RaceDraft?

    static func interpret(_ text: String, draft: RaceDraft, step: Int) -> Self {
        let request = text.lowercased().replacingOccurrences(of: "’", with: "'")
            .trimmingCharacters(in: CharacterSet(charactersIn: ".?! "))
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if ["schmerz", "verletz", "beschwerd", "pain", "hurt", "injur"].contains(where: request.contains) {
            return Self(message: summit("race_talk_pause"))
        }
        if ["nur am ", "nur samstag", "only on ", "only saturday"].contains(where: request.contains),
           ["drei", "three", "3 "].contains(where: request.contains) {
            return Self(message: summit("race_talk_conflict"))
        }
        if [" aber ", " but ", " und ", " and "].contains(where: request.contains) {
            return Self(message: summit("race_talk_multiple"))
        }
        if ["diesen ", "diese woche", "nächsten ", "this ", "next ", "einmal", "just this"].contains(where: request.contains) {
            return Self(message: summit("race_talk_once"))
        }
        var copy = draft
        switch request {
        case "warum dieser plan", "warum so", "warum", "why this plan", "why":
            let why = summit("race_talk_reason", draft.title, draft.weeks, draft.talkDays, draft.limit, RaceDraft.talkDay(draft.long))
            return Self(message: why + " " + draft.startExplanation)
        case "ich starte neu", "i'm starting out", "i am starting out", "i'm starting again", "i'm new to running":
            copy.experience = 0
            copy.target = 0
            return Self(message: summit("race_talk_start"), change: copy)
        case "ruhiger trainieren", "train easier", "easier training", "take it easier":
            copy.light = true
            return Self(message: summit("race_talk_slower"), change: copy)
        case "nur 30 minuten", "nur 30 min", "30 min", "30 minuten", "only 30 minutes", "30 minutes", "only 30 min":
            copy.limit = 30
            return Self(message: summit("race_talk_shorten"), change: copy)
        default:
            if let day = weekly(request, draft, step: step) { return day }
            return course(request, draft)
        }
    }

    private static func weekly(_ request: String, _ draft: RaceDraft, step: Int) -> Self? {
        let german = ["montag", "dienstag", "mittwoch", "donnerstag", "freitag", "samstag", "sonntag"]
        let english = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]
        for day in german.indices {
            let de = german[day]
            let en = english[day]
            if ["langer lauf am \(de)", "long run on \(en)", "long run \(en)"].contains(request) {
                var copy = draft
                if !draft.days.contains(day) {
                    copy.days = (draft.days.filter { $0 != draft.long } + [day]).sorted()
                }
                copy.long = day
                return Self(message: summit("race_talk_move", RaceDraft.talkDay(day)), change: copy)
            }
            let recurring = ["\(de)s kann ich nie", "\(de)s geht nicht", "\(en)s don't work", "no \(en)s"]
            let general = ["\(de) geht nicht", "am \(de) kann ich nicht", "\(en) doesn't work", "\(en) won't work", "i can't do \(en)"]
            if recurring.contains(request) || general.contains(request) {
                guard step >= 2 || recurring.contains(request) else { return Self(message: summit("race_talk_once")) }
                guard let next = draft.replacing(day), let new = next.days.first(where: { !draft.days.contains($0) }) else {
                    return Self(message: summit("race_talk_free", RaceDraft.talkDay(day)))
                }
                return Self(message: summit("race_talk_swap", RaceDraft.talkDay(day), RaceDraft.talkDay(new), next.days.count), change: next)
            }
            if request.contains(de) || request.contains(en) { return Self(message: summit("race_talk_once")) }
        }
        return nil
    }

    private static func course(_ input: String, _ draft: RaceDraft) -> Self {
        var request = input
        for prefix in ["ich möchte ", "ich will ", "i want to run ", "i want "] where request.hasPrefix(prefix) {
            request.removeFirst(prefix.count)
        }
        request = request.replacingOccurrences(of: "5km", with: "5 km")
            .replacingOccurrences(of: "10km", with: "10 km")
            .replacingOccurrences(of: "minutes", with: "min").replacingOccurrences(of: "minuten", with: "min")
        let distances = [["5 km", "5k"], ["10 km", "10k"], ["halbmarathon", "half marathon", "21,1 km", "21.1 km"]]
        let times = [["25", "30"], ["50", "60"], ["2", "2:15"]]
        for (index, labels) in distances.enumerated() {
            for label in labels where request == label || request.hasPrefix(label + " ") {
                let remainder = String(request.dropFirst(label.count)).trimmingCharacters(in: .whitespaces)
                var copy = draft
                copy.distance = index
                if ["ankommen", "finish", "just finish"].contains(remainder) {
                    copy.target = 0
                } else if let choice = times[index].firstIndex(where: { time in
                    let units = index == 2 ? ["h", "hours", "std", "stunden"] : ["min"]
                    return ["unter", "under"].contains { prefix in
                        units.contains { unit in remainder == "\(prefix) \(time) \(unit)" }
                    }
                }) {
                    copy.target = choice + 1
                } else {
                    return Self(message: summit("race_talk_target", copy.distanceTitle, copy.targetLabel(1), copy.targetLabel(2)))
                }
                return Self(message: summit("race_talk_goal", copy.title), change: copy)
            }
        }
        if request.contains("km") || request.contains("marathon") {
            return Self(message: summit("race_talk_distances"))
        }
        return Self(message: summit("race_talk_clarify"))
    }
}
#endif
