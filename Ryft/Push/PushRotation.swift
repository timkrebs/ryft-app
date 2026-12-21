import Foundation
import UserNotifications

/// The extension can't tell whether iOS suppressed an alert or someone read it. Vary the wording per
/// processing, without sending anything extra. API.md has no event ID: category and day (the collapse
/// key) can be shared by several activities, so there is no event deduplication here.
struct PushRotation {
    enum Family: String, CaseIterable {
        case morning, noNight, coach, activity, strength, pr, sync
    }

    private struct Presentation {
        let category: String
        let title: PushVariantID
        let body: PushVariantID
        let family: Family

        init(_ category: String, _ title: PushVariantID, _ body: PushVariantID, _ family: Family) {
            self.category = category
            self.title = title
            self.body = body
            self.family = family
        }
    }

    // RYFT-Push-Varianten.json, channel Push. Match the wire category before the no-night remapping.
    private static let presentations: [Presentation] = [
        .init("MORNING_SCORE", .morningScoreTitle, .morningScoreBodyBalanced, .morning),
        .init("MORNING_SCORE", .morningScoreTitle, .morningScoreBodyStrained, .morning),
        .init("MORNING_SCORE", .morningScoreTitle, .morningScoreBodyDepleted, .morning),
        .init("MORNING_SCORE", .morningScoreTitle, .morningScoreBodyCalibrating, .morning),
        .init("MORNING_SCORE", .morningScoreTitle, .morningScoreBodyBrief, .morning),
        .init("MORNING_SCORE", .morningNoNightTitle, .morningNoNightBody, .noNight),
        .init("COACH_GUARDRAIL", .coachGuardrailTitle, .coachGuardrailBody, .coach),
        .init("ACTIVITY_SCORED", .activityScoredTitle, .activityScoredBody, .activity),
        .init("SESSION_SCORED", .sessionScoredTitleUntitled, .sessionScoredBody, .strength),
        .init("SESSION_SCORED", .sessionScoredTitleUntitled, .sessionScoredBodyPR, .strength),
        .init("SESSION_SCORED", .sessionScoredTitleUntitled, .sessionScoredBodyPRs, .strength),
        .init("SESSION_SCORED", .sessionScoredTitle, .sessionScoredBody, .strength),
        .init("SESSION_SCORED", .sessionScoredTitle, .sessionScoredBodyPR, .strength),
        .init("SESSION_SCORED", .sessionScoredTitle, .sessionScoredBodyPRs, .strength),
        .init("PR", .prTitle, .prBodyE1RM, .pr),
        .init("PR", .prTitle, .prBodyMaxReps, .pr),
        .init("PR", .prTitle, .prBodyMaxVolume, .pr),
        .init("PR", .prTitle, .prBodyMaxWeight, .pr),
        .init("SYNC_STALE", .syncStaleTitle, .syncStaleBody, .sync),
    ]

    private let store: PushRotationStore
    private let bundle: Bundle

    init(defaults: UserDefaults?, bundle: Bundle = .main) {
        store = PushRotationStore(defaults: defaults)
        self.bundle = bundle
    }

    typealias Staged = (draw: PushRotationStore.Draw, title: String, body: String)

    func stage(_ original: UNNotificationContent) -> Staged? {
        var random = SystemRandomNumberGenerator()
        return stage(original, using: &random)
    }

    func stage(_ original: UNNotificationContent, using random: inout some RandomNumberGenerator,
               render: (String, [Any], Locale) -> String? = PushVariants.render) -> Staged? {
        guard let account = PushRecipient.account(in: original.userInfo),
              let aps = original.userInfo["aps"] as? [String: Any],
              let alert = aps["alert"] as? [String: Any],
              let titleKey = alert["title-loc-key"] as? String, let bodyKey = alert["loc-key"] as? String,
              let match = Self.presentations.first(where: {
                  $0.category == original.categoryIdentifier && $0.title.baseKey == titleKey && $0.body.baseKey == bodyKey
              }),
              let titleArgs = arguments(alert["title-loc-args"], for: match.title),
              let bodyArgs = arguments(alert["loc-args"], for: match.body),
              let draw = store.stage(match.family, account: account, using: &random) else { return nil }

        let locale = Locale(identifier: bundle.preferredLocalizations.first ?? "en")
        guard let title = PushVariants.template(stem: match.title.stem, slot: draw.slot, bundle: bundle),
              let body = PushVariants.template(stem: match.body.stem, slot: draw.slot, bundle: bundle),
              let renderedTitle = render(title, titleArgs, locale),
              let renderedBody = render(body, bodyArgs, locale) else { return nil }
        return (draw, renderedTitle, renderedBody)
    }

    private func arguments(_ value: Any?, for id: PushVariantID) -> [String]? {
        let base = bundle.localizedString(forKey: id.baseKey, value: nil, table: nil)
        guard base != id.baseKey, !base.isEmpty, let args = (value ?? []) as? [String],
              PushVariants.formatSignature(base) == Array(repeating: "@", count: args.count) else { return nil }
        return args
    }
}

struct PushRotationStore {
    private static let key = "push.rotation"
    private static let lock = NSLock()
    let defaults: UserDefaults?

    /// Change the recipient under the same process lock as a draw. Re-storing the same UUID keeps its sequence.
    static func changeRecipient(to account: String?, in defaults: UserDefaults, update: () -> Void) {
        lock.withLock {
            // Clear A before publishing B. Sweep late A writes on either side of publication,
            // keeping any B draw. If A writes after the sweep, the extension's reread catches it.
            switch PushRecipient.read(from: defaults) {
            case .account(let current) where PushRecipient.isRecipient(account, current: current, isLocal: false): break
            default: defaults.removeObject(forKey: key)
            }
            update()
            guard let stored = defaults.object(forKey: key) else { return }
            let owner = (stored as? [String: Any])?["account"] as? String
            if !PushRecipient.isRecipient(owner, current: account, isLocal: false) {
                defaults.removeObject(forKey: key)
            }
        }
    }

    enum Commit { case committed(rollback: () -> Void), retry, recipientChanged }

    struct Draw {
        let slot: PushVariantSlot
        let commit: () -> Commit
    }

    /// Rendering runs outside both locks. A parallel delivery can advance this family before hand-off.
    func stage(_ family: PushRotation.Family, account: String, using random: inout some RandomNumberGenerator) -> Draw? {
        guard let defaults else { return nil }
        return Self.lock.withLock {
            guard case .account(let current) = PushRecipient.read(from: defaults), UUID(uuidString: current) != nil else {
                defaults.removeObject(forKey: Self.key)
                return nil
            }
            guard PushRecipient.isRecipient(account, current: current, isLocal: false) else { return nil }
            let previous = Self.families(in: defaults.dictionary(forKey: Self.key), account: current)[family.rawValue]
            var sequence = previous ?? Sequence()
            let slot = sequence.next(using: &random)
            return Draw(slot: slot) {
                Self.lock.withLock {
                    guard PushRecipient.read(from: defaults) == .account(current) else { return .recipientChanged }
                    let before = defaults.dictionary(forKey: Self.key)
                    var families = Self.families(in: before, account: current)
                    guard families[family.rawValue] == previous else { return .retry }
                    families[family.rawValue] = sequence
                    let written: [String: Any] = ["account": current, "families": families.mapValues(\.fields)]
                    defaults.set(written, forKey: Self.key)
                    // The app can switch accounts and clear the key in another process just before our write.
                    guard PushRecipient.read(from: defaults) == .account(current) else {
                        Self.restore(nil, replacing: written, in: defaults)
                        return .recipientChanged
                    }
                    return .committed {
                        Self.lock.withLock { Self.restore(before, replacing: written, in: defaults) }
                    }
                }
            }
        }
    }

    private static func restore(_ before: [String: Any]?, replacing written: [String: Any], in defaults: UserDefaults) {
        guard let stored = defaults.dictionary(forKey: key), NSDictionary(dictionary: written).isEqual(to: stored) else { return }
        defaults.set(before, forKey: key)
    }

    private static func families(in state: [String: Any]?, account: String) -> [String: Sequence] {
        // Ignore invalid or foreign state until a successful commit replaces it.
        guard let state,
              PushRecipient.isRecipient(state["account"] as? String, current: account, isLocal: false),
              let saved = state["families"] as? [String: Any] else { return [:] }
        var families: [String: Sequence] = [:]
        for family in PushRotation.Family.allCases {
            families[family.rawValue] = Sequence(saved[family.rawValue])
        }
        return families
    }

    private struct Sequence: Equatable {
        var permutation: [PushVariantSlot] = []
        var position = 0

        init() {}

        init?(_ value: Any?) {
            guard let fields = value as? [String: Any], let order = fields["permutation"] as? [Int],
                  order.count == PushVariantSlot.allCases.count, Set(order) == Set(PushVariantSlot.allCases.map(\.rawValue)),
                  let position = fields["position"] as? Int, (1...order.count).contains(position) else { return nil }
            permutation = order.compactMap(PushVariantSlot.init(rawValue:))
            self.position = position
        }

        var fields: [String: Any] { ["permutation": permutation.map(\.rawValue), "position": position] }

        mutating func next(using random: inout some RandomNumberGenerator) -> PushVariantSlot {
            if position == permutation.count {
                let last = permutation.last
                permutation = PushVariantSlot.allCases.shuffled(using: &random)
                if permutation.first == last {
                    permutation.swapAt(0, Int.random(in: 1..<permutation.count, using: &random))
                }
                position = 0
            }
            defer { position += 1 }
            return permutation[position]
        }
    }
}
