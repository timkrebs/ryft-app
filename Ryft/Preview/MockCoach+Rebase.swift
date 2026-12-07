// The contract's examples moved to the day the demo platform answers for (RFT-171, PR 2). The examples are dated
// 2027-01-18 (fixture 8 2027-01-17): served as they are, Demo would show a brief from a future day, undated.
import Foundation

extension MockCoach {
    /// `-RyftCoachBrief <scenario>` (DEBUG): `mara`, `jonas`, `calibrating`, `paused`, `guardrail`, `noFoodLog`,
    /// `notSetUp`, `stale`, `nullRecovery`. Missing or unknown: Mara, fixture 1.
    static func scenario(launchArgument: String?) -> Scenario {
        launchArgument.flatMap(Scenario.init(rawValue:)) ?? .mara
    }

    /// What `GET /v1/coach/brief` without `day` answers at `now`: the scenario's example for the account's today, or,
    /// for `.stale` (fixture 8), for its yesterday with `stale: true`.
    static func brief(_ scenario: Scenario, on now: Date, clock: AccountClock) -> CoachBrief {
        let stale = scenario.brief.stale
        return brief(scenario, day: clock.day(at: now, shifting: stale ? -1 : 0), stale: stale, now: now)
    }

    /// The scenario's example moved to `day`: `day` and `stale` replaced, `as_of` moved by as many days as `day` (and never
    /// after `now`). Everything else is the example's. Built from the example's JSON, so it follows whatever the app's
    /// decoder does with it.
    static func brief(_ scenario: Scenario, day: String, stale: Bool, now: Date) -> CoachBrief {
        let example = scenario.brief
        guard let shift = daysBetween(example.day, day),
              var object = (try? JSONSerialization.jsonObject(with: Data(scenario.json.utf8))) as? [String: Any]
        else { return example }
        object["day"] = day
        object["stale"] = stale
        // `as_of` is optional on the wire (PR 1): an example without one stays without one.
        if let exampleAsOf = example.asOf {
            let asOf = min(exampleAsOf.addingTimeInterval(TimeInterval(shift) * 86_400), now)
            object["as_of"] = ISO8601DateFormatter().string(from: asOf)
        }
        guard let data = try? JSONSerialization.data(withJSONObject: object),
              let moved = try? APIClient.jsonDecoder.decode(CoachBrief.self, from: data)
        else { return example }
        return moved
    }

    /// Whole days from one `YYYY-MM-DD` to another, on a calendar without time-zone changes.
    private static func daysBetween(_ from: String, _ to: String) -> Int? {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        guard let a = DayFormat.date(from: from, calendar: utc), let b = DayFormat.date(from: to, calendar: utc) else {
            return nil
        }
        return utc.dateComponents([.day], from: a, to: b).day
    }
}
