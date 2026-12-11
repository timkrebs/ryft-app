import Foundation

/// A place in the app, from a URL, a notification's `ryft.url` or an insight.
/// One parser for all of them. Universal links come as
/// `https://ryftlab.de/<path>`; until an AASA is hosted (Associated Domains
/// is empty), the same paths work as `ryft://<path>` and from notifications.
///
/// | Path | Opens |
/// | --- | --- |
/// | `/day/YYYY-MM-DD` | Today for today; an earlier day on Strain |
/// | `/sleep/YYYY-MM-DD` | Sleep → Day on that night |
/// | `/sleep/plan` | Sleep → Planner |
/// | `/journal/YYYY-MM-DD` | Today, the journal on that day (the journal reminder's tap) |
/// | `/insights/behaviors` | Insights → Behaviors |
/// | `/insights/<metric>` | Insights, scrolled to the metric's trend |
/// | `/train/session(s)/<uuid>` | the session summary (API.md's push table says `session`) |
/// | `/train/exercises/<uuid>` | the exercise's history |
/// | `/train/plan/<uuid>` | the plan |
/// | `/train/history` | past sessions (the `pr` insight) |
/// | `/auth/callback` | email confirmation and password reset (Supabase) |
/// | `/invite/<code>` | the invite step, with the code filled in |
/// | `/h/<uuid>` | a hydration sticker, on `ryftlab.de` or via `ryft://h/<uuid>` |
/// | malformed hydration sticker paths | ignored |
/// | anything else on our host | Today |
enum AppRoute: Equatable {
    case today, closedFeature
    case day(Date)
    case sleep(Date)
    case sleepPlan
    case insights(TrendMetric)
    case insightsBehaviors
    /// The journal sheet on that day, over Today.
    case journal(Date)
    case trainSession(UUID)
    case trainExercise(UUID)
    case trainPlan(UUID)
    case trainHistory
    case authCallback(URL)
    /// A beta invite: the code fills in the invite step.
    case invite(code: String)
    case hydrationTag(UUID)
    case ignored

    func available(hydration: Bool) -> Self {
        if case .hydrationTag = self, !hydration { return .closedFeature }
        return self
    }

    static let host = "ryftlab.de"
    static let scheme = "ryft"

    /// `nil` only for URLs that aren't ours (another host or scheme). Ours with a
    /// path the app doesn't know open Today.
    init?(url: URL) {
        let parts: [String]
        let scheme = url.scheme?.lowercased()
        let host = url.host?.lowercased()
        switch scheme {
        case "https":
            guard host == Self.host || host == "www." + Self.host else { return nil }
            parts = url.pathComponents.filter { $0 != "/" }
        case Self.scheme:
            // ryft://day/2026-10-19: the first segment is the URL's host.
            parts = [url.host].compactMap { $0 } + url.pathComponents.filter { $0 != "/" }
        default:
            return nil
        }
        if parts.first == "h", scheme == Self.scheme || host == Self.host {
            let prefix = scheme == Self.scheme ? "/" : "/h/"
            let path = URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedPath
            // Path components can hide repeated or trailing slashes.
            guard parts.count == 2, path == prefix + parts[1], parts[1].utf8.count == 36,
                  let id = UUID(uuidString: parts[1]), id.uuidString != "00000000-0000-0000-0000-000000000000" else {
                self = .ignored
                return
            }
            self = .hydrationTag(id)
            return
        }
        self = Self.route(parts, url: url) ?? .today
    }

    private static func route(_ parts: [String], url: URL) -> AppRoute? {
        switch parts.count {
        case 2:
            switch (parts[0], parts[1]) {
            case ("day", let d): return DayFormat.date(from: d).map(AppRoute.day)
            case ("sleep", "plan"): return .sleepPlan
            case ("sleep", let d): return DayFormat.date(from: d).map(AppRoute.sleep)
            case ("journal", let d): return DayFormat.date(from: d).map(AppRoute.journal)
            case ("insights", "behaviors"): return .insightsBehaviors
            case ("insights", let m): return TrendMetric(rawValue: m).map(AppRoute.insights)
            case ("auth", _): return .authCallback(url)
            case ("invite", let code) where !code.isEmpty: return .invite(code: code)
            case ("train", "history"): return .trainHistory
            default: return nil
            }
        case 3 where parts[0] == "train":
            guard let id = UUID(uuidString: parts[2]) else { return nil }
            switch parts[1] {
            case "session", "sessions": return .trainSession(id)
            case "exercise", "exercises": return .trainExercise(id)
            case "plan", "plans": return .trainPlan(id)
            default: return nil
            }
        default:
            return parts.first == "auth" ? .authCallback(url) : nil
        }
    }

    /// The universal link for this place.
    var url: URL? {
        let path: String
        switch self {
        case .today: path = ""
        case .day(let d): path = "day/\(DayFormat.string(from: d))"
        case .sleep(let d): path = "sleep/\(DayFormat.string(from: d))"
        case .sleepPlan: path = "sleep/plan"
        case .insights(let m): path = "insights/\(m.rawValue)"
        case .insightsBehaviors: path = "insights/behaviors"
        case .journal(let d): path = "journal/\(DayFormat.string(from: d))"
        case .trainSession(let id): path = "train/sessions/\(id.uuidString.lowercased())"
        case .trainExercise(let id): path = "train/exercises/\(id.uuidString.lowercased())"
        case .trainPlan(let id): path = "train/plan/\(id.uuidString.lowercased())"
        case .trainHistory: path = "train/history"
        case .invite(let code): path = "invite/\(code)"
        case .hydrationTag(let id): path = "h/\(id.uuidString.lowercased())"
        case .authCallback(let url): return url
        case .closedFeature, .ignored: return nil
        }
        return URL(string: "https://\(Self.host)/\(path)")
    }

    /// Needs a signed-in account to open.
    var needsSession: Bool {
        switch self {
        case .authCallback, .closedFeature, .ignored: return false
        default: return true
        }
    }

    /// Where an insight card leads: its trend; `behavior-impact` the Behaviors
    /// section; `pr` the session history. `nil` when there's nothing to show.
    static func forInsight(_ insight: Insight) -> AppRoute? {
        switch insight.kind {
        case .behaviorImpact: return .insightsBehaviors
        case .pr: return .trainHistory
        default: return insight.trendMetric.map(AppRoute.insights)
        }
    }
}
