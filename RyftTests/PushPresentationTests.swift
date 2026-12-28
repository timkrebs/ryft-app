import Foundation
import Testing
import UserNotifications
@testable import Ryft

// N3 (design.md §7, ui.md §5.5): every category's placeholder, the foreground and the tap per row, and `/journal/<day>`.

struct PushCategoryPlaceholderTests {
    @Test("Every category has a placeholder saying what kind it is, with no number in it; no actions, no title shown")
    func placeholders() throws {
        #expect(Set(PushCategories.ids) == ["MORNING_SCORE", "SESSION_SCORED", "PR", "SYNC_STALE", "COACH_GUARDRAIL",
                                            "MORNING_NO_NIGHT", "RYFT_GENERIC", "ACTIVITY_SCORED", "BEDTIME", "JOURNAL_REMINDER", "WAKE"])
        for category in PushCategories.all {
            let text = category.hiddenPreviewsBodyPlaceholder
            #expect(!text.isEmpty, "\(category.identifier)")
            #expect(text.rangeOfCharacter(from: .decimalDigits) == nil, "\(category.identifier): \(text)")
            #expect(category.actions.isEmpty && !category.options.contains(.hiddenPreviewsShowTitle))
            #expect(!category.options.contains(.hiddenPreviewsShowSubtitle))
            let key = category.identifier == PushRecipient.generic ? "PUSH_OTHER_ACCOUNT_BODY" : "HIDDEN_PREVIEW_\(category.identifier)"
            let expected = try #require(PushStringsTests.hiddenPreviews[key] ?? PushStringsTests.redacted[key])
            #expect(text == (Bundle.main.preferredLocalizations.first == "de" ? expected.de : expected.en), "\(key)")
            #expect(PushCategories.placeholder(category.identifier) == text)
        }
        #expect(PushCategories.placeholder("UNKNOWN") == nil)
    }

    @Test("No local title or body names a value: no digit in the journal's or the fallback's words")
    func localWords() {
        for text in [ReminderCopy.journalTitle, ReminderCopy.journalBody, ReminderCopy.syncStaleTitle, ReminderCopy.syncStaleBody,
                     ReminderCopy.syncStaleLaterTitle, ReminderCopy.syncStaleLaterBody] {
            #expect(!text.isEmpty && text.rangeOfCharacter(from: .decimalDigits) == nil, "\(text)")
        }
    }
}

struct PushPresentationTests {
    @Test func installationAddressRequiredForRemotePush() {
        let address = "i1." + String(repeating: "a", count: 64)
        let legacy = UUID().uuidString
        #expect(PushRecipient.isRecipient(address, current: address, isLocal: false))
        #expect(!PushRecipient.isRecipient(legacy, current: legacy, isLocal: false))
        #expect(!PushRecipient.isRecipient("i1.", current: "i1.", isLocal: false))
        #expect(PushRecipient.isRecipient(legacy, current: legacy, isLocal: true))
        #expect(!PushPresentation.refreshAllowed(account: nil, currentAccount: address, isDemo: false))
    }

    @Test @MainActor func onlyDefaultTapsWithAKnownCategoryAreTracked() {
        let rig = AnalyticsRig()
        var tracked: [AnalyticsEvent] = []
        rig.analytics.onTrack = { tracked.append($0) }
        let unknown = "A personal category"
        func open(_ action: String, _ category: String) {
            AppDelegate.trackNotificationOpen(actionIdentifier: action, categoryIdentifier: category, account: "acct-a",
                                              currentAccount: "acct-a", isDemo: false, analytics: rig.analytics)
        }
        open(UNNotificationDefaultActionIdentifier, unknown)
        open(UNNotificationDismissActionIdentifier, PushCategories.bedtime)
        open("CUSTOM_ACTION", PushCategories.bedtime)
        #expect(tracked.isEmpty)
        #expect(AnalyticsNotificationGroup(categoryIdentifier: unknown) == nil)

        // As `AppDelegate` hands them over: the no-night category counts as the morning score's.
        for id in PushCategories.ids { open(UNNotificationDefaultActionIdentifier, PushRecipient.appCategory(id)) }
        let groups = ["score", "score", "score", "sync", "coach", "score", "score", "sleep", "journal", "sleep"]
        #expect(tracked.map(\.properties) == groups.map { ["category": $0] })
        for event in tracked {
            for (key, value) in event.properties {
                #expect(AnalyticsCatalog.events[event.name]?[key]?.contains(value) == true)
                #expect(!value.contains(unknown))
            }
        }
    }

    @Test @MainActor func tappingAnotherAccountsNotificationDoesNotTrackAnOpen() {
        let rig = AnalyticsRig()
        var tracked: [AnalyticsEvent] = []
        rig.analytics.onTrack = { tracked.append($0) }
        AppDelegate.trackNotificationOpen(actionIdentifier: UNNotificationDefaultActionIdentifier,
                                          categoryIdentifier: PushCategories.bedtime, account: "acct-a",
                                          currentAccount: "acct-b", isDemo: false, analytics: rig.analytics)
        #expect(tracked.isEmpty)
    }

    @Test @MainActor func notificationAnalyticsRequireOwnershipEvenWhenRemoteRoutingAllowsAnUnboundAlert() {
        let rig = AnalyticsRig()
        rig.policy.standing = .init(consented: "2026-12-17", inForce: "2026-12-17")
        rig.optIn()
        let current = "i1." + String(repeating: "a", count: 64)
        func open(_ category: String, local: Bool, account: String?, routes: Bool) {
            let info: [AnyHashable: Any] = ["ryft": account.map { ["account": $0] } ?? [:]]
            let binding = PushPresentation.account(in: info)
            #expect(PushPresentation.accountMatches(category: category, isLocal: local, account: binding,
                                                    currentAccount: current, isDemo: false) == routes)
            AppDelegate.trackNotificationOpen(actionIdentifier: UNNotificationDefaultActionIdentifier,
                                              categoryIdentifier: category, account: binding, currentAccount: current,
                                              isDemo: false, analytics: rig.analytics)
        }

        open("PR", local: false, account: nil, routes: false)
        open("PR", local: false, account: "acct-a", routes: false)
        #expect(rig.sink.captures.isEmpty)
        open("PR", local: false, account: current.lowercased(), routes: true)
        open("WAKE", local: true, account: current, routes: true)
        #expect(rig.sink.captures == [
            .init(name: "notification_opened", properties: ["category": "score"]),
            .init(name: "notification_opened", properties: ["category": "sleep"]),
        ])
    }

    private let all: UNNotificationPresentationOptions = [.banner, .list, .sound]
    private let quiet: UNNotificationPresentationOptions = [.banner, .list]

    @Test("The foreground per row of §7.1")
    func foreground() {
        func options(_ category: String, local: Bool) -> UNNotificationPresentationOptions {
            PushPresentation.options(category: category, isLocal: local, accountMatches: true)
        }
        #expect(options("MORNING_SCORE", local: false) == all)
        #expect(options("SESSION_SCORED", local: false) == quiet && options("PR", local: false) == quiet)
        #expect(options("ACTIVITY_SCORED", local: false) == quiet)
        #expect(options("SYNC_STALE", local: false) == quiet, "the server's: the gap is data")
        #expect(options("SYNC_STALE", local: true) == [], "this iPhone's: the open app syncs, so it moved instead")
        #expect(options("BEDTIME", local: true) == all && options("WAKE", local: true) == all)
        #expect(options("JOURNAL_REMINDER", local: true) == quiet)
        #expect(PushPresentation.options(category: "BEDTIME", isLocal: true, accountMatches: false) == [])
    }

    @Test("Whose: a local one needs the signed-in account and no Demo data (the wake one, Demo or not); a server alert without one isn't anyone's")
    func accounts() {
        func matches(_ category: String = "JOURNAL_REMINDER", local: Bool = true, account: String?, current: String?,
                     demo: Bool = false) -> Bool {
            PushPresentation.accountMatches(category: category, isLocal: local, account: account, currentAccount: current,
                                            isDemo: demo)
        }
        #expect(matches(account: "a", current: "a"))
        #expect(!matches(account: "a", current: "b"))
        #expect(!matches(account: "a", current: "a", demo: true))
        #expect(!matches("BEDTIME", account: "a", current: "a", demo: true), "bedtime's names a sleep need")
        #expect(matches("WAKE", account: "a", current: "a", demo: true), "the wake one carries nothing: its account decides (N-2)")
        #expect(!matches("WAKE", account: "a", current: "b", demo: true) && !matches("WAKE", account: "a", current: "b"))
        #expect(!matches(account: nil, current: "a"), "an earlier build's, without one")
        #expect(!matches(account: "a", current: nil))
        #expect(!matches("MORNING_SCORE", local: false, account: nil, current: "a"),
                "a server alert without an account could be anyone's")
        #expect(!matches("MORNING_SCORE", local: false, account: nil, current: "a", demo: true))
        #expect(!matches("MORNING_SCORE", local: false, account: "a", current: "b"), "D429 server alert for another account")
        #expect(!matches("MORNING_SCORE", local: false, account: nil, current: nil),
                "nobody signed in: an alert that came after the wipe isn't shown")
    }

    @Test func serverAlertsCompareAddressesAndRejectMalformedRecipients() throws {
        let wire = "i1." + String(repeating: "a", count: 64)
        let current = wire
        #expect(PushPresentation.accountMatches(category: "PR", isLocal: false, account: wire, currentAccount: current, isDemo: false))
        #expect(!PushPresentation.accountMatches(category: "PR", isLocal: false, account: "acct-b", currentAccount: "acct-b", isDemo: false))
    }

    @Test func refreshAllowedRequiresAMatchingLiveAccountWhenAddressed() throws {
        let mine = "i1." + String(repeating: "a", count: 64)
        let current = mine
        #expect(PushPresentation.refreshAllowed(account: mine, currentAccount: current, isDemo: false))
        #expect(!PushPresentation.refreshAllowed(account: "acct-b", currentAccount: mine, isDemo: false))
        #expect(!PushPresentation.refreshAllowed(account: mine, currentAccount: nil, isDemo: false))
        #expect(!PushPresentation.refreshAllowed(account: mine, currentAccount: mine, isDemo: true))
    }

    @Test func refreshRejectsUnaddressedPushes() {
        #expect(!PushPresentation.refreshAllowed(account: nil, currentAccount: "acct-a", isDemo: false))
        #expect(!PushPresentation.refreshAllowed(account: nil, currentAccount: nil, isDemo: false))
        #expect(!PushPresentation.refreshAllowed(account: nil, currentAccount: "acct-a", isDemo: true))
    }

    @Test func lockScreenShowsOnlyTheVerifiedAccountsAlertAsSent() throws {
        let wire = "i1." + String(repeating: "a", count: 64)
        let mine = wire
        let info = ["ryft": ["account": wire]]
        func treatment(_ userInfo: [AnyHashable: Any], _ shared: PushRecipient.SharedRecipient,
                       demo: Bool = false) -> PushRecipient.LockScreen {
            PushRecipient.lockScreen(userInfo: userInfo, sharedAccount: shared, isDemo: demo)
        }
        #expect(treatment(info, .account(mine)) == .asSent)
        #expect(treatment(info, .account(UUID().uuidString)) == .generic)
        #expect(treatment(["ryft": ["account": "acct-b"]], .account("acct-b")) == .generic)
        #expect(treatment(["ryft": ["account": 42]], .account(mine)) == .generic)
        #expect(treatment(info, .signedOut) == .generic)
        #expect(treatment(info, .unknown) == .generic)
        // Without `ryft.account` it could be anyone's.
        #expect(treatment([:], .unknown) == .generic)
        #expect(treatment([:], .account(mine)) == .generic)
        #expect(treatment(["ryft": ["day": "2026-12-15"]], .account(mine), demo: true) == .generic)
        // Demo data: the account's own shows only what kind it is.
        #expect(treatment(info, .account(mine), demo: true) == .kindOnly)
        #expect(treatment(info, .account(UUID().uuidString), demo: true) == .generic)
    }

    /// A server alert carrying the real account's Strain, as the platform sends it.
    private func strainAlert(category: String = "ACTIVITY_SCORED", account: String?,
                             locKey: String = "ACTIVITY_SCORED_BODY") -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        var ryft: [String: Any] = ["category": category, "day": "2026-12-15", "url": "https://ryftlab.de/day/2026-12-15"]
        ryft["account"] = account
        content.userInfo = ["aps": ["category": category, "alert": ["loc-key": locKey, "loc-args": ["14.2"]]], "ryft": ryft]
        content.title = "Your activity summary"
        content.body = "Your strain was 14.2. See the details in RYFT."
        content.subtitle = "Run"
        content.categoryIdentifier = category
        content.threadIdentifier = "2026-12-15"
        return content
    }

    private func scoreAttachment() throws -> UNNotificationAttachment {
        let info: [String: Any] = ["aps": ["category": "MORNING_SCORE", "alert": ["title-loc-args": ["82%"]]]]
        return try #require(NotificationRing.attachment(for: info))
    }

    private func showsNoValue(_ content: UNNotificationContent, sourceLocation: SourceLocation = #_sourceLocation) {
        let text = content.title + content.subtitle + content.body
        #expect(text.rangeOfCharacter(from: .decimalDigits) == nil, "\(text)", sourceLocation: sourceLocation)
        #expect(!text.lowercased().contains("strain") && !text.lowercased().contains("belastung"), "\(text)", sourceLocation: sourceLocation)
        #expect(content.title == "RYFT" && content.subtitle.isEmpty, sourceLocation: sourceLocation)
        #expect(content.attachments.isEmpty, sourceLocation: sourceLocation)
    }

    private func isGeneric(_ content: UNNotificationContent) -> Bool {
        let body = PushStringsTests.redacted["PUSH_OTHER_ACCOUNT_BODY"]
        // Its category's hidden-preview text is the generic one too.
        return content.title == "RYFT" && [body?.en, body?.de].contains(content.body)
            && content.categoryIdentifier == PushRecipient.generic
            && PushRecipient.placeholder(content.categoryIdentifier) == content.body
    }

    // Check both installed translations. The source catalog is on the build Mac.
    private func previewStrings(_ key: String) throws -> (en: String, de: String) {
        func installed(_ language: String) throws -> String {
            let locale = Locale(identifier: language)
            let value = Bundle.main.localizedString(forKey: key, value: nil, table: nil, localizations: [locale.language])
            try #require(value != key, "Missing hidden preview in \(language)")
            return value
        }
        let pair = try (en: installed("en"), de: installed("de"))
        #if targetEnvironment(simulator)
        let source = try #require(try PushStringsTests.catalogEntries()[key])
        #expect(pair.en == source.en && pair.de == source.de)
        #endif
        return pair
    }

    @Test("Demo data on: the account's own health push shows its hidden-preview text, never its value (EN, DE)")
    func demoShowsTheHiddenPreviewText() throws {
        let mine = "i1." + String(repeating: "a", count: 64)
        let ring = try scoreAttachment()
        defer { try? FileManager.default.removeItem(at: ring.url) }
        for (category, locKey) in [("ACTIVITY_SCORED", "ACTIVITY_SCORED_BODY"), ("SESSION_SCORED", "SESSION_SCORED_BODY"),
                                   ("MORNING_SCORE", "MORNING_SCORE_BODY_BALANCED"), ("PR", "PR_BODY_MAX_WEIGHT")] {
            let original = strainAlert(category: category, account: mine, locKey: locKey)
            original.attachments = [ring]
            if category == "PR" { original.title = "New personal record · Squat" }
            let (treatment, shown) = PushRecipient.content(for: original, sharedAccount: .account(mine), isDemo: true)
            #expect(treatment == .kindOnly)
            showsNoValue(shown)
            let placeholder = try #require(PushRecipient.placeholder(category))
            #expect(shown.body == placeholder && shown.title == "RYFT")
            #expect(NSDictionary(dictionary: shown.userInfo).isEqual(to: original.userInfo))
        }
        for key in ["HIDDEN_PREVIEW_ACTIVITY_SCORED", "HIDDEN_PREVIEW_SESSION_SCORED", "HIDDEN_PREVIEW_MORNING_SCORE"] {
            let entry = try previewStrings(key)
            #expect(!entry.en.isEmpty && !entry.de.isEmpty && entry.en != entry.de, "\(key)")
            #expect((entry.en + entry.de).rangeOfCharacter(from: .decimalDigits) == nil, "\(key)")
        }
        // Demo data off: the account's own shows as sent.
        let (treatment, shown) = PushRecipient.content(for: strainAlert(account: mine), sharedAccount: .account(mine),
                                                       isDemo: false)
        #expect(treatment == .asSent && shown.body == "Your strain was 14.2. See the details in RYFT.")
        #expect(shown.title == "Your activity summary")
    }

    @Test("Settings keeps the extension's Demo flag in the App Group, from launch and on every switch")
    func demoFlagReachesTheExtension() throws {
        let suite = "push.demo.\(UUID().uuidString)"
        let app = try #require(UserDefaults(suiteName: suite + ".app"))
        let shared = try #require(UserDefaults(suiteName: suite + ".group"))
        defer {
            app.removePersistentDomain(forName: suite + ".app")
            shared.removePersistentDomain(forName: suite + ".group")
        }
        // Not written yet (an update not launched since): unknown, so only the kind shows.
        #expect(PushRecipient.readDemo(from: shared))
        #expect(PushRecipient.lockScreen(userInfo: ["ryft": ["account": "i1." + String(repeating: "a", count: 64)]],
                                         sharedAccount: .account("i1." + String(repeating: "a", count: 64)),
                                         isDemo: PushRecipient.readDemo(from: shared)) == .kindOnly)
        app.set(true, forKey: "demoMode")
        let settings = Settings(defaults: app, pushShared: shared)
        #expect(PushRecipient.readDemo(from: shared))
        settings.demoMode = false
        #expect(!PushRecipient.readDemo(from: shared))
        settings.demoMode = true
        #expect(PushRecipient.readDemo(from: shared))
    }

    @Test("The extension's timeout: the fallback is the generic text, never another account's Strain (EN, DE)")
    func extensionTimeoutShowsTheGenericText() throws {
        let other = strainAlert(account: UUID().uuidString)
        let ring = try scoreAttachment()
        defer { try? FileManager.default.removeItem(at: ring.url) }
        other.attachments = [ring]
        var delivered: [UNNotificationContent] = []
        let delivery = PushRecipient.Delivery(original: other) { delivered.append($0) }
        // Time runs out before the extension decided.
        delivery.finish(nil)
        // A late answer is dropped: only the first call delivers.
        delivery.finish(other)
        let shown = try #require(delivered.first)
        #expect(delivered.count == 1)
        #expect(isGeneric(shown))
        showsNoValue(shown)
        #expect(NSDictionary(dictionary: shown.userInfo).isEqual(to: other.userInfo))

        // Decided in time: another account's payload is the generic text too, whatever the Demo flag.
        for demo in [false, true] {
            let (treatment, decided) = PushRecipient.content(for: other, sharedAccount: .account(UUID().uuidString),
                                                             isDemo: demo)
            #expect(treatment == .generic && isGeneric(decided))
            showsNoValue(decided)
        }
    }

    @Test("An alert without ryft.account: the generic text, and a tap opens Today without the day's URL")
    func alertWithoutAccountIsGenericAndOpensToday() throws {
        let mine = "i1." + String(repeating: "a", count: 64)
        let unaddressed = strainAlert(account: nil)
        let (treatment, shown) = PushRecipient.content(for: unaddressed, sharedAccount: .account(mine), isDemo: false)
        #expect(treatment == .generic && isGeneric(shown))
        showsNoValue(shown)

        let account = PushPresentation.account(in: unaddressed.userInfo)
        #expect(account == nil)
        let matches = PushPresentation.accountMatches(category: "ACTIVITY_SCORED", isLocal: false, account: account,
                                                      currentAccount: mine, isDemo: false)
        #expect(!matches)
        #expect(PushPresentation.options(category: "ACTIVITY_SCORED", isLocal: false, accountMatches: matches) == [])
        let message = PushMessage(userInfo: unaddressed.userInfo)
        #expect(PushPresentation.route(message: message, category: "ACTIVITY_SCORED", accountMatches: matches) == .today)
    }

    @Test("The no-night morning push: its own category, whose hidden-preview text promises no score (EN, DE)")
    func noNightHiddenPreview() throws {
        let mine = "i1." + String(repeating: "a", count: 64)
        for key in ["MORNING_NO_NIGHT_TITLE", "MORNING_NO_NIGHT_BODY"] {
            let field = key.hasSuffix("TITLE") ? "title-loc-key" : "loc-key"
            let info: [AnyHashable: Any] = ["aps": ["category": "MORNING_SCORE", "alert": [field: key]],
                                            "ryft": ["account": mine]]
            #expect(PushRecipient.lockScreenCategory("MORNING_SCORE", userInfo: info) == PushRecipient.morningNoNight, "\(key)")
            let content = UNMutableNotificationContent()
            content.userInfo = info
            content.categoryIdentifier = "MORNING_SCORE"
            content.body = "We need last night’s sleep data before we can show your recovery score."
            for demo in [false, true] {
                let (_, shown) = PushRecipient.content(for: content, sharedAccount: .account(mine), isDemo: demo)
                #expect(shown.categoryIdentifier == PushRecipient.morningNoNight)
                #expect(PushRecipient.appCategory(shown.categoryIdentifier) == "MORNING_SCORE")
            }
            let (_, demoShown) = PushRecipient.content(for: content, sharedAccount: .account(mine), isDemo: true)
            #expect(["Your daily overview", "Dein Tagesüberblick"].contains(demoShown.body))
            showsNoValue(demoShown)
        }
        let scored: [AnyHashable: Any] = ["aps": ["alert": ["title-loc-key": "MORNING_SCORE_TITLE"]]]
        #expect(PushRecipient.lockScreenCategory("MORNING_SCORE", userInfo: scored) == "MORNING_SCORE")

        let registered = try #require(PushCategories.all.first { $0.identifier == PushRecipient.morningNoNight })
        #expect(["Your daily overview", "Dein Tagesüberblick"].contains(registered.hiddenPreviewsBodyPlaceholder))
        let entry = try previewStrings("HIDDEN_PREVIEW_MORNING_NO_NIGHT")
        #expect(entry.en == "Your daily overview" && entry.de == "Dein Tagesüberblick")
        // No hidden-preview text promises a score where the no-night push is the one shown.
        #expect(!(entry.en + entry.de).localizedCaseInsensitiveContains("score"))
    }

    @Test func redactionClearsScoreSubtitleAndAttachmentAndPreservesRouting() throws {
        let content = UNMutableNotificationContent()
        let info: [String: Any] = ["aps": ["category": "MORNING_SCORE", "alert": ["title-loc-args": ["82%"]]],
                                   "ryft": ["account": "acct-b", "day": "2026-11-21"]]
        let ring = try #require(NotificationRing.attachment(for: info))
        defer { try? FileManager.default.removeItem(at: ring.url) }
        content.attachments = [ring]
        content.title = "Your recovery is 82%"
        content.subtitle = "Day 21"
        content.body = "Score 78"
        content.userInfo = info
        content.categoryIdentifier = "MORNING_SCORE"
        content.threadIdentifier = "thread"
        PushRecipient.redact(content)
        #expect(content.title == "RYFT")
        let expected = try #require(PushStringsTests.redacted["PUSH_OTHER_ACCOUNT_BODY"])
        #expect([expected.en, expected.de].contains(content.body))
        #expect((content.title + content.body).rangeOfCharacter(from: .decimalDigits) == nil)
        #expect(content.attachments.isEmpty && content.subtitle.isEmpty)
        #expect(NSDictionary(dictionary: content.userInfo).isEqual(to: info))
        #expect(content.categoryIdentifier == "MORNING_SCORE" && content.threadIdentifier == "thread")
    }

    @Test func anotherAccountsServerAlertIsHiddenAndItsTapOpensToday() throws {
        let category = "MORNING_SCORE"
        let userInfo = ["ryft": ["category": category, "day": "2026-11-21",
                                 "url": "https://ryftlab.de/day/2026-11-21", "account": "acct-b"]]
        let account = PushPresentation.account(in: userInfo)
        #expect(account == "acct-b")
        let matches = PushPresentation.accountMatches(category: category, isLocal: false, account: account,
                                                       currentAccount: "acct-a", isDemo: false)
        #expect(!matches)
        #expect(PushPresentation.options(category: category, isLocal: false, accountMatches: matches) == [])
        let message = try #require(PushMessage(userInfo: userInfo))
        #expect(PushPresentation.route(message: message, category: category, accountMatches: matches) == .today)
    }

    /// N5 (RFT-116): API.md's example payload. `ACTIVITY_SCORED` is registered, isn't a preference category (the
    /// `SESSION_SCORED` toggle covers it), and its tap opens the workout's day, only on the signed-in account's iPhone.
    @Test func activityScoredOpensItsDayOnlyForTheSignedInAccount() throws {
        let category = "ACTIVITY_SCORED"
        #expect(PushCategories.all.contains { $0.identifier == category })
        #expect(NotificationCategory(rawValue: category) == nil, "categories keep their four keys (API.md 2026-12-15)")
        let current = "i1." + String(repeating: "a", count: 64)
        func payload(account: String) -> [AnyHashable: Any] {
            ["aps": ["alert": ["title-loc-key": "ACTIVITY_SCORED_TITLE", "title-loc-args": [String](),
                               "loc-key": "ACTIVITY_SCORED_BODY", "loc-args": ["9.5"]],
                     "sound": "default", "category": category, "thread-id": category, "mutable-content": 1],
             "ryft": ["category": category, "day": "2026-12-15", "url": "https://ryftlab.de/day/2026-12-15",
                      "account": account]]
        }
        let day = try #require(URL(string: "https://ryftlab.de/day/2026-12-15"))
        #expect(AppRoute(url: day) == DayFormat.date(from: "2026-12-15").map(AppRoute.day))

        func tap(_ userInfo: [AnyHashable: Any]) throws -> (PushPresentation.Route, UNNotificationPresentationOptions) {
            // The category iOS hands the delegate is the payload's `aps.category`.
            let category = try #require((userInfo["aps"] as? [String: Any])?["category"] as? String)
            #expect(PushCategories.ids.contains(category))
            let matches = PushPresentation.accountMatches(category: category, isLocal: false,
                                                           account: PushPresentation.account(in: userInfo),
                                                           currentAccount: current, isDemo: false)
            let message = try #require(PushMessage(userInfo: userInfo))
            return (PushPresentation.route(message: message, category: category, accountMatches: matches),
                    PushPresentation.options(category: category, isLocal: false, accountMatches: matches))
        }
        let own = try tap(payload(account: current))
        #expect(own.0 == .open(day))
        #expect(own.1 == [.banner, .list], "like SESSION_SCORED")
        let other = try tap(payload(account: "7d1e2f30-4a5b-4c6d-8e9f-0a1b2c3d4e5f"))
        #expect(other.0 == .today, "another account's tap never opens the day")
        #expect(other.1 == [])
    }

    @Test("The tap: ryft.url, Today then a sync for SYNC_STALE, Today for bedtime and for another account's")
    func taps() throws {
        let journal = try #require(URL(string: "https://ryftlab.de/journal/2026-11-21"))
        let message = PushMessage.alert(category: nil, url: journal)
        #expect(PushPresentation.route(message: message, category: "JOURNAL_REMINDER", accountMatches: true) == .open(journal))
        #expect(PushPresentation.route(message: message, category: "JOURNAL_REMINDER", accountMatches: false) == .today)
        #expect(PushPresentation.route(message: .alert(category: .syncStale, url: nil), category: "SYNC_STALE",
                                       accountMatches: true) == .todayThenSync)
        #expect(PushPresentation.route(message: .alert(category: nil, url: nil), category: "BEDTIME",
                                       accountMatches: true) == .today)
        #expect(PushPresentation.route(message: nil, category: "BEDTIME", accountMatches: true) == .today)
        for link in ["https://ryftlab.de/auth/callback?code=abc", "https://ryftlab.de/invite/RYFT-7K3M-QX9P"] {
            let url = try #require(URL(string: link))
            #expect(PushPresentation.route(message: .alert(category: .morningScore, url: url), category: "MORNING_SCORE",
                                           accountMatches: true) == .today, "never from a notification: \(link)")
        }
    }

    @Test("The account read from a local request's userInfo")
    func accountInUserInfo() {
        let reminder = LocalReminder(id: "journal.2026-11-21", kind: .journal, fire: DateComponents(), title: "t", body: "b",
                                     category: "JOURNAL_REMINDER", route: nil, day: "2026-11-21", account: "acct-a")
        #expect(PushPresentation.account(in: reminder.request.content.userInfo) == "acct-a")
        #expect(PushPresentation.account(in: [:]) == nil)
    }
}

@MainActor
struct JournalRouteTests {
    @Test("/journal/<day> parses, from the web and ryft://, and writes itself back; a day that isn't one opens Today")
    func parses() throws {
        let day = try #require(DayFormat.date(from: "2026-11-21"))
        let url = try #require(URL(string: "https://ryftlab.de/journal/2026-11-21"))
        #expect(AppRoute(url: url) == .journal(day))
        #expect(AppRoute(url: try #require(URL(string: "ryft://journal/2026-11-21"))) == .journal(day))
        #expect(AppRoute.journal(day).url == url)
        #expect(AppRoute(url: try #require(URL(string: "https://ryftlab.de/journal/yesterday"))) == .today)
        #expect(AppRoute(url: try #require(URL(string: JournalReminderPlan.route("2026-11-21")))) == .journal(day))
    }

    @Test("The router selects Today and asks it for the journal on that day, once")
    func routes() async throws {
        let state = AppState(env: .test(auth: .preview(signedIn: true)))
        let router = DeepLinkRouter(state: state, sleep: SleepViewModel(state: state),
                                    strain: StrainViewModel(state: state, store: TrainStore(inMemory: true)),
                                    insights: InsightsViewModel(state: state))
        state.selectedTab = .profile
        await router.open(try #require(URL(string: "https://ryftlab.de/journal/2026-11-21")))
        #expect(state.selectedTab == .today && router.requestedJournalDay == "2026-11-21")
        router.journalOpened()
        #expect(router.requestedJournalDay == nil)

        await router.open(try #require(URL(string: "https://ryftlab.de/journal/2026-11-20")))
        state.reset()
        #expect(router.requestedJournalDay == nil, "the account's change forgets it")
    }

    @Test("The sheet offers yesterday and the 13 days before it")
    func offers() {
        #expect(JournalSheetModel.offers("2026-11-21", yesterday: "2026-11-21"))
        #expect(JournalSheetModel.offers("2026-11-08", yesterday: "2026-11-21"))
        #expect(!JournalSheetModel.offers("2026-11-07", yesterday: "2026-11-21"))
        #expect(!JournalSheetModel.offers("2026-11-22", yesterday: "2026-11-21"))
    }
}

/// Review S-3: below iOS 26 the wake notification is a local request like the others, so it presents while RYFT is open.
@MainActor
struct WakeNotificationTests {
    @Test("Monday's wake notification: its id, weekday and time, its category and thread, and whose it is")
    func shape() throws {
        let request = try #require(SystemWakeAlarms.request(index: 0, at: "06:45", account: "acct-a"))
        #expect(request.identifier == "wake.0" && request.content.interruptionLevel == .timeSensitive)
        #expect(request.content.categoryIdentifier == "WAKE" && request.content.threadIdentifier == "WAKE")
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats && trigger.dateComponents == DateComponents(hour: 6, minute: 45, weekday: 2))
        #expect(PushPresentation.account(in: request.content.userInfo) == "acct-a")
        #expect(SystemWakeAlarms.request(index: 6, at: "07:30", account: "acct-a")?.identifier == "wake.6")
        #expect(SystemWakeAlarms.request(index: 1, at: "7", account: "acct-a") == nil)
    }

    @Test("Open on its account, with Demo data on too: shown with its sound; another account's not shown, and its tap opens Today")
    func presents() throws {
        let request = try #require(SystemWakeAlarms.request(index: 2, at: "06:00", account: "acct-a"))
        let account = PushPresentation.account(in: request.content.userInfo)
        for demo in [false, true] {
            let mine = PushPresentation.accountMatches(category: "WAKE", isLocal: true, account: account,
                                                       currentAccount: "acct-a", isDemo: demo)
            #expect(mine && PushPresentation.options(category: "WAKE", isLocal: true, accountMatches: mine)
                == [.banner, .list, .sound], "demo \(demo)")
            let theirs = PushPresentation.accountMatches(category: "WAKE", isLocal: true, account: account,
                                                         currentAccount: "acct-b", isDemo: demo)
            #expect(!theirs && PushPresentation.options(category: "WAKE", isLocal: true, accountMatches: theirs) == [])
        }
        let mine = PushPresentation.accountMatches(category: "WAKE", isLocal: true, account: account, currentAccount: "acct-a",
                                                   isDemo: false)
        let message = PushMessage(userInfo: request.content.userInfo)
        #expect(PushPresentation.route(message: message, category: "WAKE", accountMatches: mine) == .today)
    }
}
