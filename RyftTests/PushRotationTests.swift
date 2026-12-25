import Foundation
import Testing
import UserNotifications
@testable import Ryft

struct PushRotationTests {
    private static let mine = "0f3c9a52-6a1e-4d0b-9c61-6d3f0a1b2c01"
    private static let other = "0f3c9a52-6a1e-4d0b-9c61-6d3f0a1b2c02"
    private let key = "push.rotation"

    private struct Seeded: RandomNumberGenerator {
        var seed: UInt64 = 12345

        mutating func next() -> UInt64 {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return seed
        }
    }

    private final class RotationDefaults: UserDefaults {
        var beforeWrite: ((Any) -> Void)?

        override func set(_ value: Any?, forKey key: String) {
            if key == "push.rotation", let value { beforeWrite?(value) }
            super.set(value, forKey: key)
        }
    }

    private func isolated(_ test: (RotationDefaults) throws -> Void) throws {
        let suite = "PushRotationTests.\(UUID().uuidString)"
        let defaults = try #require(RotationDefaults(suiteName: suite))
        defer {
            defaults.beforeWrite = nil
            defaults.removePersistentDomain(forName: suite)
        }
        PushRecipient.store(Self.mine, in: defaults)
        PushRecipient.storeDemo(false, in: defaults)
        try test(defaults)
    }

    private func bundle(_ language: String) throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    private struct Alert {
        let category: String
        let title: String
        let body: String
        let titleArgs: [String]
        let bodyArgs: [String]

        init(_ category: String, _ title: String, _ body: String, _ titleArgs: [String] = [], _ bodyArgs: [String] = []) {
            self.category = category
            self.title = title
            self.body = body
            self.titleArgs = titleArgs
            self.bodyArgs = bodyArgs
        }

        func original(account: String? = PushRotationTests.mine, edit: (inout [String: Any]) -> Void = { _ in }) -> UNMutableNotificationContent {
            var alert: [String: Any] = ["title-loc-key": title, "loc-key": body, "title-loc-args": titleArgs, "loc-args": bodyArgs]
            edit(&alert)
            var ryft = ["category": category, "day": "2026-12-15", "url": "https://ryftlab.de/day/2026-12-15"]
            ryft["account"] = account
            let content = UNMutableNotificationContent()
            content.userInfo = ["aps": ["category": category, "alert": alert], "ryft": ryft]
            content.categoryIdentifier = category
            content.threadIdentifier = "original thread"
            content.sound = .default
            content.title = "original title"
            content.subtitle = "original subtitle"
            content.body = "original body"
            content.interruptionLevel = .timeSensitive
            content.relevanceScore = 0.75
            return content
        }

        func check(_ shown: UNNotificationContent, slot: PushVariantSlot, bundle: Bundle) throws {
            func expected(_ key: String, _ args: [String]) throws -> String {
                let template = try #require(PushVariants.template(stem: "RYFT_COPY_\(key)_", slot: slot, bundle: bundle))
                return String(format: template, locale: Locale(identifier: "en_US"), arguments: args)
            }
            #expect(shown.title == (try expected(title, titleArgs)))
            #expect(shown.body == (try expected(body, bodyArgs)))
            #expect(shown.categoryIdentifier == (title == "MORNING_NO_NIGHT_TITLE" ? PushRecipient.morningNoNight : category))
        }
    }

    private let activity = Alert("ACTIVITY_SCORED", "ACTIVITY_SCORED_TITLE", "ACTIVITY_SCORED_BODY", [], ["8,4"])
    private let session = Alert("SESSION_SCORED", "SESSION_SCORED_TITLE", "SESSION_SCORED_BODY_PRS", ["100% Push"], ["11,2", "39"])
    private let morning = Alert("MORNING_SCORE", "MORNING_SCORE_TITLE", "MORNING_SCORE_BODY_BALANCED", ["82\u{00A0}%"], ["78"])

    private func presentations() -> [String: [Alert]] {
        var mornings = Array(repeating: morning, count: 3)
        for level in ["STRAINED", "BALANCED", "DEPLETED", "CALIBRATING", "BRIEF"] {
            mornings.append(Alert("MORNING_SCORE", "MORNING_SCORE_TITLE", "MORNING_SCORE_BODY_" + level,
                                  ["57 %"], level == "BRIEF" ? [] : ["55"]))
        }
        let strength = ["", "_UNTITLED"].flatMap { suffix in
            ["", "_PR", "_PRS"].map { body in
                Alert("SESSION_SCORED", "SESSION_SCORED_TITLE" + suffix, "SESSION_SCORED_BODY" + body,
                      suffix.isEmpty ? ["100% Push"] : [], body == "_PRS" ? ["11,2", "3"] : ["11,2"])
            }
        }
        let records = ["E1RM", "MAX_REPS", "MAX_VOLUME", "MAX_WEIGHT"].map {
            Alert("PR", "PR_TITLE", "PR_BODY_" + $0, ["Squat"], ["12"])
        }
        return [
            "morning": mornings, "noNight": [Alert("MORNING_SCORE", "MORNING_NO_NIGHT_TITLE", "MORNING_NO_NIGHT_BODY")],
            "coach": [Alert("COACH_GUARDRAIL", "COACH_GUARDRAIL_TITLE", "COACH_GUARDRAIL_BODY")],
            "activity": [activity], "strength": strength, "pr": records,
            "sync": [Alert("SYNC_STALE", "SYNC_STALE_TITLE", "SYNC_STALE_BODY", [], ["20"])],
        ]
    }

    private func rotate(_ original: UNNotificationContent, defaults: UserDefaults, bundle: Bundle,
                        using random: inout Seeded, ring: () -> UNNotificationAttachment? = { nil }) -> UNNotificationContent {
        let rotation = PushRotation(defaults: defaults, bundle: bundle)
        var result: UNNotificationContent?
        let delivery = PushRecipient.Delivery(original: original) { result = $0 }
        delivery.finish(for: original, shared: defaults, ring: ring, stage: { rotation.stage(original, using: &random) })
        #expect(result != nil)
        return result ?? original
    }

    private func committed(_ result: PushRotationStore.Commit?) -> Bool {
        if case .committed = result { return true }
        return false
    }

    private func state(in defaults: UserDefaults) throws -> Data {
        try JSONSerialization.data(withJSONObject: defaults.dictionary(forKey: key) ?? [:], options: .sortedKeys)
    }

    private func sequence(_ family: String, in defaults: UserDefaults) throws -> (order: [Int], position: Int) {
        let families = try #require(defaults.dictionary(forKey: key)?["families"] as? [String: [String: Any]])
        let order = try #require(families[family]?["permutation"] as? [Int])
        let position = try #require(families[family]?["position"] as? Int)
        try #require(order.count == 7 && (1...7).contains(position))
        return (order, position)
    }

    private func assertBlocks(_ draws: [PushVariantSlot]) {
        for start in stride(from: 0, to: draws.count - 6, by: 7) {
            #expect(Set(draws[start..<(start + 7)]) == Set(PushVariantSlot.allCases))
        }
        for (previous, next) in zip(draws, draws.dropFirst()) { #expect(previous != next) }
    }

    @Test("21 draws each for morning, no night, coach, same-day activities, strength, PR and sync, interleaved across restarts")
    func sevenIndependentFamiliesAcrossAll19Presentations() throws {
        try isolated { defaults in
            let cases = presentations()
            let english = try bundle("en")
            let german = try bundle("de")
            var random = Seeded()
            var draws: [String: [PushVariantSlot]] = [:]
            for index in 0..<21 {
                let language = index.isMultiple(of: 2) ? english : german
                for family in cases.keys.sorted() {
                    let alerts = try #require(cases[family])
                    let alert = alerts[index % alerts.count]
                    let shown = rotate(alert.original(), defaults: defaults, bundle: language, using: &random)
                    let (order, position) = try sequence(family, in: defaults)
                    #expect(position == index % 7 + 1)
                    let slot = try #require(PushVariantSlot(rawValue: order[position - 1]))
                    draws[family, default: []].append(slot)
                    try alert.check(shown, slot: slot, bundle: language)
                }
            }
            #expect(draws.count == 7)
            for slots in draws.values {
                #expect(slots.count == 21)
                assertBlocks(slots)
            }
        }
    }

    @Test func restartAndLanguageChangeContinueTheSameOrder() throws {
        try isolated { defaults in
            var random = Seeded()
            let english = try bundle("en")
            let german = try bundle("de")
            let original = activity.original()
            let first = rotate(original, defaults: defaults, bundle: english, using: &random)
            let order = try sequence("activity", in: defaults).order
            let second = rotate(original, defaults: defaults, bundle: german, using: &random)
            let continued = try sequence("activity", in: defaults)
            #expect(continued.order == order && continued.position == 2)
            try activity.check(first, slot: #require(PushVariantSlot(rawValue: order[0])), bundle: english)
            let next = try #require(PushVariantSlot(rawValue: order[1]))
            try activity.check(second, slot: next, bundle: german)
            let en = try #require(PushVariants.template(stem: PushVariantID.activityScoredTitle.stem, slot: next, bundle: english))
            #expect(second.title != en)
        }
    }

    @Test func matchingBoundaryForcesASwap() throws {
        try isolated { defaults in
            var preview = Seeded()
            let first = try #require(PushVariantSlot.allCases.shuffled(using: &preview).first)
            let previous = PushVariantSlot.allCases.filter { $0 != first } + [first]
            let fields: [String: Any] = ["permutation": previous.map(\.rawValue), "position": 7]
            defaults.set(["account": Self.mine, "families": ["activity": fields]], forKey: key)
            var random = Seeded()
            let store = PushRotationStore(defaults: defaults)
            let draw = try #require(store.stage(.activity, account: Self.mine, using: &random))
            #expect(draw.slot != first && committed(draw.commit()))
            let position = try sequence("activity", in: defaults).position
            #expect(position == 1)
        }
    }

    @Test func fiftyParallelDrawsAreSerializedAcrossStores() throws {
        try isolated { defaults in
            // Observe the actual writes under the store lock. Concurrent handlers can return in a different order.
            var slots: [PushVariantSlot] = []
            defaults.beforeWrite = { value in
                guard let state = value as? [String: Any], let families = state["families"] as? [String: [String: Any]],
                      let fields = families["activity"], let order = fields["permutation"] as? [Int],
                      let position = fields["position"] as? Int, order.indices.contains(position - 1),
                      let slot = PushVariantSlot(rawValue: order[position - 1]) else { return }
                slots.append(slot)
            }
            let english = try bundle("en")
            DispatchQueue.concurrentPerform(iterations: 50) { _ in
                var random = Seeded()
                let shown = rotate(activity.original(), defaults: defaults, bundle: english, using: &random)
                #expect(shown.body.contains("8,4"))
            }
            #expect(slots.count == 50)
            assertBlocks(slots)
            let position = try sequence("activity", in: defaults).position
            #expect(position == 1)
        }
    }

    @Test func accountChangesDiscardStateAndRejectLateDrawsInEitherOrder() throws {
        try isolated { defaults in
            var random = Seeded()
            let store = PushRotationStore(defaults: defaults)
            func draw(_ account: String) -> PushVariantSlot? {
                guard let draw = store.stage(.activity, account: account, using: &random), committed(draw.commit()) else { return nil }
                return draw.slot
            }
            for (from, to) in [(Self.mine, Self.other), (Self.other, Self.mine)] {
                #expect(draw(from) != nil)
                let old = try #require(defaults.dictionary(forKey: key))
                PushRecipient.store(from.uppercased(), in: defaults)
                #expect(NSDictionary(dictionary: old).isEqual(to: defaults.dictionary(forKey: key) ?? [:]))
                PushRecipient.store(to, in: defaults)
                #expect(defaults.object(forKey: key) == nil)
                #expect(draw(from) == nil)
                // A stale write from the other process must also be rejected on read.
                defaults.set(old, forKey: key)
                #expect(draw(to) != nil)
                #expect(draw(from) == nil)
                let state = try #require(defaults.dictionary(forKey: key))
                #expect(state["account"] as? String == to)
                let fresh = try sequence("activity", in: defaults)
                #expect(fresh.position == 1)
            }
            let old = try #require(defaults.dictionary(forKey: key))
            PushRecipient.store(nil, in: defaults)
            #expect(defaults.object(forKey: key) == nil)
            defaults.set(old, forKey: key)
            #expect(draw(Self.mine) == nil)
            #expect(defaults.object(forKey: key) == nil)
        }
    }

    @Test func recipientCleanupKeepsOnlyDrawsForThePublishedAccount() throws {
        try isolated { defaults in
            var random = Seeded()
            let store = PushRotationStore(defaults: defaults)
            func draw(_ account: String) throws -> [String: Any] {
                PushRecipient.store(account, in: defaults)
                let draw = try #require(store.stage(.activity, account: account, using: &random))
                try #require(committed(draw.commit()))
                return try #require(defaults.dictionary(forKey: key))
            }
            let new = try draw(Self.other)
            let old = try draw(Self.mine)
            // Replay extension writes on either side of the app's publication, outside its process lock.
            func change(to recipient: String?, before: [String: Any]? = nil, after: [String: Any]? = nil) {
                PushRecipient.store(Self.mine, in: defaults)
                defaults.set(old, forKey: key)
                PushRotationStore.changeRecipient(to: recipient, in: defaults) {
                    #expect(defaults.object(forKey: key) == nil)
                    if let before { defaults.set(before, forKey: key) }
                    defaults.set(recipient ?? "", forKey: "push.recipient")
                    if let after { defaults.set(after, forKey: key) }
                }
            }
            change(to: Self.other, after: new)
            #expect(NSDictionary(dictionary: new).isEqual(to: defaults.dictionary(forKey: key) ?? [:]))
            change(to: Self.other, before: old)
            #expect(defaults.object(forKey: key) == nil)
            change(to: Self.other, after: old)
            #expect(defaults.object(forKey: key) == nil)
            change(to: nil, after: old)
            #expect(defaults.object(forKey: key) == nil)
        }
    }

    @Test func recipientChangeDuringRenderingPreventsAStaleWrite() throws {
        try isolated { defaults in
            var random = Seeded()
            let store = PushRotationStore(defaults: defaults)
            for (from, to) in [(Self.mine, Self.other), (Self.other, Self.mine)] {
                let draw = try #require(store.stage(.activity, account: from, using: &random))
                defaults.set(to, forKey: "push.recipient")
                guard case .recipientChanged = draw.commit() else {
                    Issue.record("Expected a recipient change")
                    return
                }
                #expect(defaults.object(forKey: key) == nil)
            }
        }
    }

    @Test func accountChangeJustBeforeWriteCannotRestoreRotation() throws {
        try isolated { defaults in
            var random = Seeded()
            let english = try bundle("en")
            for recipient in ["", Self.other] {
                PushRecipient.store(Self.mine, in: defaults)
                defaults.beforeWrite = { _ in
                    // The app writes the recipient and clears the sequence outside the extension's process lock.
                    defaults.set(recipient, forKey: "push.recipient")
                    defaults.removeObject(forKey: self.key)
                }
                let shown = rotate(activity.original(), defaults: defaults, bundle: english, using: &random)
                #expect(defaults.string(forKey: "push.recipient") == recipient)
                #expect(defaults.object(forKey: key) == nil)
                #expect(shown.categoryIdentifier == PushRecipient.generic)
            }
        }
    }

    @Test func corruptFamilyResetsWithoutLosingItsNeighbours() throws {
        try isolated { defaults in
            var random = Seeded()
            let store = PushRotationStore(defaults: defaults)
            defaults.set("unreadable", forKey: key)
            let draw = try #require(store.stage(.sync, account: Self.mine, using: &random))
            #expect(defaults.string(forKey: key) == "unreadable")
            #expect(committed(draw.commit()))
            let sync = try sequence("sync", in: defaults)
            let invalid: [[String: Any]] = [
                ["permutation": [0, 0, 2, 3, 4, 5, 6], "position": 3],
                ["permutation": [0, 1, 2, 3, 4, 5, 20], "position": 4],
                ["permutation": [0, 1], "position": 1],
                ["permutation": sync.order, "position": -1],
                ["permutation": sync.order, "position": Int.max],
            ]
            for bad in invalid {
                let good: [String: Any] = ["permutation": sync.order, "position": 1]
                defaults.set(["account": Self.mine, "families": ["sync": good, "activity": bad]], forKey: key)
                #expect(committed(store.stage(.activity, account: Self.mine, using: &random)?.commit()))
                let reset = try sequence("activity", in: defaults)
                let retained = try sequence("sync", in: defaults)
                #expect(reset.position == 1)
                #expect(retained.order == sync.order && retained.position == 1)
            }
        }
    }

    @Test func onlyAccountPermutationsAndPositionsPersist() throws {
        try isolated { defaults in
            let english = try bundle("en")
            var random = Seeded()
            let before = Set(defaults.dictionaryRepresentation().keys)
            for alert in [session, morning] {
                _ = rotate(alert.original(), defaults: defaults, bundle: english, using: &random)
            }
            #expect(Set(defaults.dictionaryRepresentation().keys).subtracting(before) == [key])
            let state = try #require(defaults.dictionary(forKey: key))
            #expect(Set(state.keys) == ["account", "families"])
            #expect(state["account"] as? String == Self.mine)
            let families = try #require(state["families"] as? [String: [String: Any]])
            #expect(Set(families.keys) == ["strength", "morning"])
            for fields in families.values {
                #expect(Set(fields.keys) == ["permutation", "position"])
                #expect(fields["position"] as? Int == 1)
                let order = try #require(fields["permutation"] as? [Int])
                #expect(order.sorted() == Array(0...6))
            }
            let data = try JSONSerialization.data(withJSONObject: state)
            let encoded = try #require(String(data: data, encoding: .utf8))
            for arg in session.titleArgs + session.bodyArgs + morning.titleArgs + morning.bodyArgs {
                #expect(!encoded.contains(arg))
            }
        }
    }

    @Test func malformedUnknownPrivateAndSilentPayloadsNeverAdvance() throws {
        try isolated { defaults in
            let english = try bundle("en")
            var random = Seeded()
            let wrongCategory = activity.original()
            wrongCategory.categoryIdentifier = "PR"
            let remapped = Alert("MORNING_NO_NIGHT", "MORNING_NO_NIGHT_TITLE", "MORNING_NO_NIGHT_BODY").original()
            let silent = activity.original()
            silent.userInfo = ["aps": ["content-available": 1], "ryft": ["kind": "refresh", "account": Self.mine]]
            let invalid = [
                wrongCategory, remapped, silent,
                activity.original { $0["loc-key"] = "SYNC_STALE_BODY" },
                activity.original { $0["title-loc-key"] = "SESSION_SCORED_TITLE_UNTITLED" },
                activity.original { $0["loc-key"] = "HIDDEN_PREVIEW_ACTIVITY_SCORED" },
                activity.original { $0["title-loc-key"] = "PUSH_OTHER_ACCOUNT_TITLE" },
                activity.original { $0["loc-key"] = nil },
                activity.original { $0["title-loc-key"] = nil },
                activity.original { $0["loc-args"] = [42] },
                activity.original { $0["title-loc-args"] = NSNull() },
                activity.original { $0["title-loc-args"] = ["extra"] },
                activity.original { $0["loc-args"] = "8.4" },
                session.original { $0["loc-args"] = ["11.2", 3] },
                session.original { $0["loc-args"] = ["11.2"] },
                session.original { $0["title-loc-args"] = [42] },
                morning.original { $0["loc-args"] = nil },
            ]
            for original in invalid {
                let result = rotate(original, defaults: defaults, bundle: english, using: &random)
                #expect(result.title == original.title && result.body == original.body)
                #expect(defaults.object(forKey: key) == nil)
            }
        }
    }

    @Test func missingCatalogOrOneUnsafeFieldLeavesBothFieldsAndPositionAlone() throws {
        try isolated { defaults in
            var random = Seeded()
            let original = activity.original()
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: root) }
            // Keep the main table present even when the variant table (or just its body) is missing.
            for (base, variant) in [("%@", nil), ("%@", ""), ("%@", "%d"), ("%@", "%@ %@"), ("%d", "%@")] {
                let url = root.appendingPathComponent(UUID().uuidString + ".bundle")
                try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
                func write(_ table: [String: String], _ name: String) throws {
                    let data = try PropertyListSerialization.data(fromPropertyList: table, format: .binary, options: 0)
                    try data.write(to: url.appendingPathComponent(name + ".strings"))
                }
                try write([activity.title: "Base title", activity.body: base], "Localizable")
                if let variant {
                    var table: [String: String] = [:]
                    for slot in PushVariantSlot.allCases {
                        table[PushVariantID.activityScoredTitle.stem + slot.letter] = "Replacement title"
                        if !variant.isEmpty { table[PushVariantID.activityScoredBody.stem + slot.letter] = variant }
                    }
                    try write(table, "RYFT-Push")
                }
                let bundle = try #require(Bundle(url: url))
                #expect(bundle.localizedString(forKey: activity.body, value: nil, table: nil) == base)
                let shown = rotate(original, defaults: defaults, bundle: bundle, using: &random)
                #expect(shown.title == original.title && shown.body == original.body)
                #expect(defaults.object(forKey: key) == nil)
            }
        }
    }

    @Test func rotationPreservesPayloadSoundAndPresentation() throws {
        try isolated { defaults in
            let original = morning.original()
            var random = Seeded()
            #if canImport(UIKit)
            let ring = try #require(NotificationRing.attachment(for: original.userInfo))
            defer { try? FileManager.default.removeItem(at: ring.url) }
            #else
            let ring: UNNotificationAttachment? = nil
            #endif
            let shown = rotate(original, defaults: defaults, bundle: try bundle("de"), using: &random, ring: { ring })
            #expect(shown.title.contains("82\u{00A0}%") && shown.body.contains("78"))
            #expect(NSDictionary(dictionary: shown.userInfo).isEqual(to: original.userInfo))
            #expect(shown.subtitle == original.subtitle)
            #expect(shown.categoryIdentifier == original.categoryIdentifier)
            #expect(shown.threadIdentifier == original.threadIdentifier)
            #expect(shown.sound == original.sound)
            #expect(shown.interruptionLevel == original.interruptionLevel)
            #expect(shown.relevanceScore == original.relevanceScore)
            #expect(shown.attachments == [ring].compactMap { $0 })
        }
    }

    @Test func genericAndKindOnlySkipRingAndRotation() throws {
        try isolated { defaults in
            let cases: [(String?, String?, Bool, PushRecipient.LockScreen)] = [
                (Self.mine, Self.mine, true, .kindOnly), (Self.other, Self.mine, false, .generic),
                (nil, Self.mine, false, .generic), (Self.mine, nil, false, .generic), (Self.mine, "", false, .generic),
            ]
            for (wire, account, demo, expected) in cases {
                defaults.set(account, forKey: "push.recipient")
                PushRecipient.storeDemo(demo, in: defaults)
                let original = activity.original(account: wire)
                var count = 0
                let delivery = PushRecipient.Delivery(original: original) { shown in
                    count += 1
                    let category = expected == .kindOnly ? original.categoryIdentifier : PushRecipient.generic
                    #expect(shown.title == "RYFT" && shown.body == PushRecipient.placeholder(category))
                    #expect(shown.categoryIdentifier == category && shown.subtitle.isEmpty && shown.attachments.isEmpty)
                    #expect(NSDictionary(dictionary: shown.userInfo).isEqual(to: original.userInfo))
                }
                delivery.finish(for: original, shared: defaults, ring: {
                    Issue.record("Drew a ring for a protected alert")
                    return nil
                }, stage: {
                    Issue.record("Rotated a protected alert")
                    return nil
                })
                #expect(count == 1 && defaults.object(forKey: key) == nil)
            }
        }
    }

    @Test func secondCheckRedactsAnAlreadyRotatedAlertOnAccountOrDemoChange() throws {
        try isolated { defaults in
            let english = try bundle("en")
            for demo in [false, true] {
                PushRecipient.store(Self.mine, in: defaults)
                let original = session.original()
                var delivered: [UNNotificationContent] = []
                let delivery = PushRecipient.Delivery(original: original) { delivered.append($0) }
                var rotated = false
                var random = Seeded()
                delivery.finish(for: original, shared: defaults, ring: { nil }, stage: {
                    let staged = PushRotation(defaults: defaults, bundle: english).stage(original, using: &random)
                    rotated = staged?.title.contains("100% Push") == true && staged?.body.contains("11,2") == true
                    if demo { PushRecipient.storeDemo(true, in: defaults) } else { PushRecipient.store(Self.other, in: defaults) }
                    return staged
                })
                delivery.finish(original)
                #expect(rotated && delivered.count == 1)
                let shown = try #require(delivered.first)
                #expect(shown.categoryIdentifier == PushRecipient.generic && shown.body == PushRecipient.placeholder(PushRecipient.generic))
                #expect(shown.title == "RYFT" && shown.subtitle.isEmpty && shown.attachments.isEmpty)
            }
        }
    }

    @Test func demoDuringRingOrRenderingLeavesSequenceUntouched() throws {
        try isolated { defaults in
            var random = Seeded()
            let english = try bundle("en")
            let original = activity.original()
            _ = rotate(original, defaults: defaults, bundle: english, using: &random)
            let before = try state(in: defaults)
            for duringRing in [true, false] {
                PushRecipient.storeDemo(false, in: defaults)
                var delivered: [UNNotificationContent] = []
                let delivery = PushRecipient.Delivery(original: original) { delivered.append($0) }
                delivery.finish(for: original, shared: defaults, ring: {
                    if duringRing { PushRecipient.storeDemo(true, in: defaults) }
                    return nil
                }, stage: {
                    PushRotation(defaults: defaults, bundle: english).stage(original, using: &random) {
                        if !duringRing { PushRecipient.storeDemo(true, in: defaults) }
                        return PushVariants.render(template: $0, arguments: $1, locale: $2)
                    }
                })
                #expect(delivered.count == 1)
                let shown = try #require(delivered.first)
                #expect(PushRecipient.readDemo(from: defaults))
                #expect(shown.categoryIdentifier == PushRecipient.generic && shown.body == PushRecipient.placeholder(PushRecipient.generic))
                #expect(shown.title == "RYFT" && shown.subtitle.isEmpty && shown.attachments.isEmpty)
                #expect(try state(in: defaults) == before)
            }
        }
    }

    @Test func demoDuringCommitDeliversGenericOnceAndRestoresSequence() throws {
        try isolated { defaults in
            let english = try bundle("en")
            let original = activity.original()
            var random = Seeded()
            _ = rotate(original, defaults: defaults, bundle: english, using: &random)
            let before = try state(in: defaults)
            defaults.beforeWrite = { _ in PushRecipient.storeDemo(true, in: defaults) }
            var delivered: [UNNotificationContent] = []
            let delivery = PushRecipient.Delivery(original: original) { delivered.append($0) }
            delivery.finish(for: original, shared: defaults, ring: { nil }, stage: {
                PushRotation(defaults: defaults, bundle: english).stage(original, using: &random)
            })
            delivery.finish(original)
            #expect(PushRecipient.readDemo(from: defaults) && delivered.count == 1)
            let shown = try #require(delivered.first)
            #expect(shown.categoryIdentifier == PushRecipient.generic && shown.body == PushRecipient.placeholder(PushRecipient.generic))
            #expect(shown.title == "RYFT" && shown.subtitle.isEmpty && shown.attachments.isEmpty)
            #expect(try state(in: defaults) == before)
        }
    }

    @Test func rollbackPreservesANewerDrawInAnotherFamily() throws {
        try isolated { defaults in
            var random = Seeded()
            let store = PushRotationStore(defaults: defaults)
            let draw = try #require(store.stage(.activity, account: Self.mine, using: &random))
            guard case .committed(let rollback) = draw.commit() else {
                Issue.record("Expected a committed draw")
                return
            }
            try #require(committed(store.stage(.morning, account: Self.mine, using: &random)?.commit()))
            let newer = try state(in: defaults)
            rollback()
            #expect(try state(in: defaults) == newer)
        }
    }

    @Test func timeoutDuringRingDuringRenderAndAfterDeliveryFinishesOnce() throws {
        try isolated { defaults in
            let original = activity.original()
            let english = try bundle("en")
            var random = Seeded()
            enum Expiry { case ring, render, late }
            for expiry in [Expiry.ring, .render, .late] {
                var delivered: [UNNotificationContent] = []
                let delivery = PushRecipient.Delivery(original: original) { delivered.append($0) }
                delivery.finish(for: original, shared: defaults, ring: {
                    if expiry == .ring { delivery.finish(nil) }
                    return nil
                }, stage: {
                    PushRotation(defaults: defaults, bundle: english).stage(original, using: &random) {
                        if expiry == .render { delivery.finish(nil) }
                        return PushVariants.render(template: $0, arguments: $1, locale: $2)
                    }
                })
                delivery.finish(nil)
                #expect(delivered.count == 1)
                let shown = try #require(delivered.first)
                if expiry != .late {
                    #expect(shown.title == "RYFT" && shown.body == PushRecipient.placeholder(PushRecipient.generic))
                    #expect(shown.categoryIdentifier == PushRecipient.generic && shown.subtitle.isEmpty && shown.attachments.isEmpty)
                    #expect(defaults.object(forKey: key) == nil)
                } else {
                    #expect(shown.body.contains("8,4") && shown.categoryIdentifier == original.categoryIdentifier)
                    #expect(try sequence("activity", in: defaults).position == 1)
                }
            }
        }
    }

    @Test func expiryAfterStagingDeliversGenericOnceWithoutCommitting() throws {
        try isolated { defaults in
            let original = activity.original()
            let english = try bundle("en")
            var random = Seeded()
            _ = rotate(original, defaults: defaults, bundle: english, using: &random)
            let before = try state(in: defaults)
            var delivered: [UNNotificationContent] = []
            let delivery = PushRecipient.Delivery(original: original) { delivered.append($0) }
            delivery.finish(for: original, shared: defaults, ring: { nil }, stage: {
                let staged = PushRotation(defaults: defaults, bundle: english).stage(original, using: &random)
                #expect(staged != nil)
                delivery.finish(nil)
                #expect(delivered.count == 1)
                return staged
            })
            delivery.finish(original)
            #expect(delivered.count == 1)
            let shown = try #require(delivered.first)
            #expect(shown.categoryIdentifier == PushRecipient.generic && shown.body == PushRecipient.placeholder(PushRecipient.generic))
            #expect(shown.title == "RYFT" && shown.subtitle.isEmpty && shown.attachments.isEmpty)
            #expect(try state(in: defaults) == before)
        }
    }
}
