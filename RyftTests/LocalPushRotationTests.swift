import Foundation
import Testing
import UserNotifications
@testable import Ryft

@MainActor
struct LocalPushRotationTests {
    private let calendar = Berlin.calendar
    private let account = "acct-a"
    private let locale = Locale(identifier: "de_DE")
    private let order: [PushVariantSlot] = [.a, .d, .g, .c, .f, .b, .e]

    private func bundle(_ language: String) throws -> Bundle {
        let url = try #require(Bundle.main.url(forResource: language, withExtension: "lproj"))
        return try #require(Bundle(url: url))
    }

    private func template(_ id: PushVariantID, _ slot: PushVariantSlot, _ bundle: Bundle) throws -> String {
        try #require(PushVariants.template(stem: id.stem, slot: slot, bundle: bundle))
    }

    private func journal(_ now: Date, bundle: Bundle, minute: Int = 540, quiet: QuietHours? = nil) -> [LocalReminder] {
        let wish = JournalReminderPlan.wish(JournalReminderSettings(on: true, minute: minute), habits: true,
                                            answered: { _ in nil }, allowed: true, quiet: quiet, account: account,
                                            now: now, calendar: calendar, bundle: bundle)
        guard case .these(let requests) = wish else { return [] }
        return requests
    }

    private func bedtime(_ goal: SleepSchedule.Goal, bundle: Bundle) -> [UNNotificationRequest] {
        var schedule = SleepSchedule.default
        schedule.reminderOn = true
        schedule.goal = goal
        schedule.wake = Array(repeating: "06:30", count: 7)
        let plan = SleepPlan(wake: Berlin.at(2026, 3, 23, 6, 30), needMin: 480, inBedMin: 480, efficiency: 100,
                             bedtime100: Berlin.at(2026, 3, 22, 22, 30), bedtime85: Berlin.at(2026, 3, 22, 23, 42),
                             bedtime70: Berlin.at(2026, 3, 23, 0, 54),
                             basis: SleepPlanBasis(base: 480, strainTopup: 0, debtTopup: 0, napCredit: 0, efficiency: 100))
        return BedtimePlanner.reminders(schedule: schedule, plan: plan, now: Berlin.at(2026, 3, 22, 12), account: account,
                                        calendar: calendar, bundle: bundle, locale: locale, timeZone: calendar.timeZone)
    }

    @Test func sevenDaysOfRequests() throws {
        let de = try bundle("de")
        let nights = bedtime(.peak, bundle: de)
        try #require(nights.count == 7)
        var journalSlots = Set<PushVariantSlot>(), bedSlots = Set<PushVariantSlot>(), wakeSlots = Set<PushVariantSlot>()
        for index in 0..<7 {
            let day = Berlin.at(2026, 3, 23 + index, 12)
            let dayID = "2026-03-\(23 + index)"
            let asked = try #require(journal(day, bundle: de).first)
            let journalSlot = PushVariants.localSlot(kind: .journal, day: day, account: account, calendar: calendar)
            journalSlots.insert(journalSlot)
            #expect(asked.id == "journal." + dayID)
            #expect(try asked.title == template(.journalReminderTitle, journalSlot, de))
            #expect(try asked.body == template(.journalReminderBody, journalSlot, de))

            let night = nights[index]
            let bedSlot = PushVariants.localSlot(kind: .bedtime, day: day, account: account, calendar: calendar)
            bedSlots.insert(bedSlot)
            #expect(night.identifier == "bedtime." + dayID)
            #expect(try night.content.title == template(.bedtimeWindDownTitle, bedSlot, de))
            let full = try template(.bedtimeFullBody, bedSlot, de)
            let time = index == 6 ? "21:30" : "22:30"  // Sunday wakes after the spring gap.
            #expect(night.content.body == String(format: full, locale: locale, time, "8h 00m"))

            let wake = try #require(SystemWakeAlarms.request(index: index, at: "06:30", account: account, bundle: de))
            let wakeSlot = PushVariants.localSlot(kind: .wake, day: day, account: account, calendar: calendar)
            wakeSlots.insert(wakeSlot)
            #expect(wake.identifier == "wake.\(index)")
            let trigger = try #require(wake.trigger as? UNCalendarNotificationTrigger)
            #expect(trigger.repeats && trigger.dateComponents == DateComponents(hour: 6, minute: 30, weekday: (index + 1) % 7 + 1))
            #expect(try wake.content.title == template(.wakeNotificationTitle, wakeSlot, de))
            #expect(try wake.content.body == template(.wakeNotificationBody, wakeSlot, de))
        }
        #expect(journalSlots == Set(order) && bedSlots == Set(order) && wakeSlots == Set(order))
    }

    @Test func calendarBoundaries() throws {
        let steps = [
            (Berlin.at(2026, 1, 31, 12), Berlin.at(2026, 2, 1, 12)),
            (Berlin.at(2026, 2, 28, 12), Berlin.at(2026, 3, 1, 12)),
            (Berlin.at(2028, 2, 28, 12), Berlin.at(2028, 2, 29, 12)),
            (Berlin.at(2028, 2, 29, 12), Berlin.at(2028, 3, 1, 12)),
            (Berlin.at(2026, 12, 31, 12), Berlin.at(2027, 1, 1, 12)),
            (Berlin.at(2026, 3, 28, 12), Berlin.at(2026, 3, 29, 12)),
            (Berlin.at(2026, 3, 29, 12), Berlin.at(2026, 3, 30, 12)),
            (Berlin.at(2026, 10, 24, 12), Berlin.at(2026, 10, 25, 12)),
            (Berlin.at(2026, 10, 25, 12), Berlin.at(2026, 10, 26, 12)),
        ]
        for (start, end) in steps {
            let first = PushVariants.localSlot(kind: .journal, day: start, account: account, calendar: calendar)
            let index = try #require(order.firstIndex(of: first))
            let next = PushVariants.localSlot(kind: .journal, day: end, account: account, calendar: calendar)
            #expect(next == order[(index + 1) % 7], "\(start) → \(end)")
        }
    }

    @Test func nonGregorianCalendarsMatchTheLeapWeek() throws {
        let start = Berlin.at(2024, 2, 26, 0, 15)
        let days = try (0..<7).map { offset in
            try #require(calendar.date(byAdding: .day, value: offset, to: start))
        }
        func slots(_ calendar: Calendar) -> [PushVariantSlot] {
            days.map { PushVariants.localSlot(kind: .journal, day: $0, account: account, calendar: calendar) }
        }
        let expected = slots(calendar)
        for identifier in [Calendar.Identifier.buddhist, .japanese] {
            var device = Calendar(identifier: identifier)
            device.timeZone = calendar.timeZone
            let actual = slots(device)
            #expect(actual == expected)
            #expect(Set(actual) == Set(order))
        }
    }

    @Test func calendarOwnsTheDayAt2330() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let date = try #require(utc.date(from: Berlin.wall(2026, 3, 29, 23, 30)))
        let berlinLate = Berlin.at(2026, 3, 29, 23, 30)
        let sunday = PushVariants.localSlot(kind: .journal, day: date, account: account, calendar: utc)
        #expect(sunday == PushVariants.localSlot(kind: .journal, day: berlinLate, account: account, calendar: calendar))
        let monday = PushVariants.localSlot(kind: .journal, day: date, account: account, calendar: calendar)
        #expect(monday != sunday)
        #expect(monday == PushVariants.localSlot(kind: .journal, day: Berlin.at(2026, 3, 30, 12), account: account, calendar: calendar))
    }

    @Test func quietHoursKeepTheAskedDay() throws {
        let now = Berlin.at(2026, 1, 31, 12)
        let en = try bundle("en")
        let normal = try #require(journal(now, bundle: en).first)
        let moved = try #require(journal(now, bundle: en, minute: 23 * 60 + 30, quiet: QuietHours(from: "22:00", to: "07:00")).first)
        let later = try #require(journal(now, bundle: en, minute: 23 * 60 + 30, quiet: QuietHours(from: "21:00", to: "10:00")).first)
        #expect(moved.fire == Berlin.wall(2026, 2, 1, 7) && later.fire == Berlin.wall(2026, 2, 1, 10))
        for request in [normal, moved, later] {
            #expect(request.id == "journal.2026-01-31")
            #expect(try request.title == template(.journalReminderTitle, .e, en))
            #expect(try request.body == template(.journalReminderBody, .e, en))
        }
    }

    @Test func journalReplansInEitherLanguage() throws {
        let now = Berlin.at(2026, 3, 23, 12)
        let en = try bundle("en"), de = try bundle("de")
        let english = journal(now, bundle: en), german = journal(now, bundle: de)
        #expect(english.count == 3 && german.count == 3)
        #expect(english == journal(now, bundle: en))
        #expect(german == journal(now, bundle: de))
        for (index, pair) in zip(english, german).enumerated() {
            let (original, translated) = pair
            let slot = order[index + 1]
            #expect(original.id == translated.id && original.fire == translated.fire)
            #expect(original.title != translated.title && original.body != translated.body)
            #expect(try original.title == template(.journalReminderTitle, slot, en))
            #expect(try original.body == template(.journalReminderBody, slot, en))
            #expect(try translated.title == template(.journalReminderTitle, slot, de))
            #expect(try translated.body == template(.journalReminderBody, slot, de))
        }
    }

    @Test func accountsInEitherOrder() {
        func sequence(_ account: String) -> [PushVariantSlot] {
            (0..<7).map { PushVariants.localSlot(kind: .journal, day: Berlin.at(2026, 3, 23 + $0, 12), account: account, calendar: calendar) }
        }
        // FNV-1a modulo seven gives acct-a 1 and acct-b 3. Interleaving must never advance either one.
        for accounts in [["acct-a", "acct-b"], ["acct-b", "acct-a"]] {
            for id in accounts {
                let offset = id == "acct-a" ? 1 : 3
                #expect(sequence(id) == (0..<7).map { order[($0 + offset) % 7] })
            }
        }
    }

    @Test func syncKeepsBothStagesAcrossMidnightAndLanguageChanges() throws {
        let before = Berlin.at(2026, 1, 31, 23, 50), after = Berlin.at(2026, 2, 1, 0, 10)
        func plan(_ anchor: Date, _ bundle: Bundle, keeping: [LocalReminder] = [], owner: String = "acct-a") -> [LocalReminder] {
            let wish = SyncStalePlan.wish(lastSync: anchor, route: .thisIPhone, allowed: true, quiet: nil, scheduled: keeping,
                                          account: owner, now: anchor, calendar: calendar, bundle: bundle)
            guard case .these(let requests) = wish else { return [] }
            return requests
        }
        let en = try bundle("en"), de = try bundle("de")
        let initial = plan(before, en)
        #expect(initial.map(\.id) == ["sync.stale.1", "sync.stale.2"])
        #expect(try initial.map(\.title) == [template(.syncStaleLocal1Title, .g, en), template(.syncStaleLocal2Title, .e, en)])
        #expect(try initial.map(\.body) == [template(.syncStaleLocal1Body, .g, en), template(.syncStaleLocal2Body, .e, en)])
        #expect(plan(after, en, keeping: initial) == initial)
        let translated = plan(after, de, keeping: initial)
        #expect(translated == plan(before, de))
        #expect(try translated.map(\.title) == [template(.syncStaleLocal1Title, .g, de), template(.syncStaleLocal2Title, .e, de)])
        #expect(try translated.map(\.body) == [template(.syncStaleLocal1Body, .g, de), template(.syncStaleLocal2Body, .e, de)])
        #expect(translated.map(\.title) != initial.map(\.title) && translated.map(\.body) != initial.map(\.body))
        #expect(plan(after, en, keeping: translated) == initial)
        let olderCopy = initial.map {
            LocalReminder(id: $0.id, kind: $0.kind, fire: $0.fire, title: "Old title", body: "Old body",
                          category: $0.category, route: $0.route, day: $0.day, account: $0.account)
        }
        #expect(plan(after, de, keeping: olderCopy) == translated)
        #expect(plan(after, de, keeping: initial, owner: "acct-b") == plan(after, de, owner: "acct-b"))
    }

    @Test func secondSyncSurvivesColdRestartAfterFirstFired() throws {
        let before = Berlin.at(2026, 1, 31, 23, 50), after = Berlin.at(2026, 2, 1, 0, 10)
        let en = try bundle("en")
        func plan(_ lastSync: Date, now: Date, scheduled: [LocalReminder]) -> [LocalReminder] {
            let wish = SyncStalePlan.wish(lastSync: lastSync, route: .thisIPhone, allowed: true, quiet: nil, scheduled: scheduled,
                                          account: account, now: now, calendar: calendar, bundle: en)
            guard case .these(let requests) = wish else { return [] }
            return requests
        }
        let initial = plan(before, now: before, scheduled: [])
        let kept = plan(after, now: after, scheduled: initial)
        #expect(kept == initial)
        let second = try #require(kept.first { $0.id == "sync.stale.2" })
        #expect(second.fire == Berlin.wall(2026, 2, 4, 9))
        let pending = try #require(LocalReminder(second.request))
        let restarted = plan(after, now: Berlin.at(2026, 2, 1, 21), scheduled: [pending])
        #expect(restarted == [second])
    }

    @Test func bedtimeGoalKeepsAllArguments() throws {
        let de = try bundle("de")
        let requests = bedtime(.perform, bundle: de)
        try #require(requests.count == 7)
        for (index, request) in requests.enumerated() {
            let slot = order[(index + 2) % 7]
            let goal = try template(.bedtimeGoalBody, slot, de)
            let time = index == 6 ? "22:42" : "23:42"
            #expect(try request.content.title == template(.bedtimeWindDownTitle, slot, de))
            #expect(request.content.body == String(format: goal, locale: locale, time, Int64(85), "6h 48m"))
            #expect(request.content.body.contains("85\u{00A0}%"))
        }
    }

    @Test func wakeWeekdaysRepeatWithIdenticalRequests() throws {
        let times = SleepSchedule.default.wake
        for language in ["en", "de"] {
            let words = try bundle(language)
            func requests() -> [UNNotificationRequest] {
                times.enumerated().compactMap { SystemWakeAlarms.request(index: $0, at: $1, account: account, bundle: words) }
            }
            let initial = requests()
            #expect(initial.map(\.identifier) == BedtimePlanner.wakeIDs)
            #expect(initial == requests())
            for (index, request) in initial.enumerated() {
                let slot = order[(index + 5) % 7]
                #expect(try request.content.title == template(.wakeNotificationTitle, slot, words))
                #expect(try request.content.body == template(.wakeNotificationBody, slot, words))
            }
        }
    }

    @Test func wakeSchedulingCancelsThenAddsWithoutReadingPending() async throws {
        let times = SleepSchedule.default.wake
        for owner in [account, nil] {
            let notifier = MockNotifier()
            let alarms = SystemWakeAlarms(notifier: notifier, account: { owner })
            notifier.beforeAdd = { [unowned notifier] _ in
                if notifier.adds.isMultiple(of: 7) {
                    #expect(notifier.removals == notifier.adds / 7 + 1)
                    #expect(notifier.requests.isEmpty)
                }
            }
            try await alarms.scheduleNotifications(times)
            let initial = notifier.requests
            #expect(notifier.adds == 7 && notifier.removals == 1)
            #expect(initial.map(\.identifier) == (0..<7).map { "wake.\($0)" })
            #expect(Set(initial.map(\.content.title)).count == 7)
            #expect(Set(initial.map(\.content.body)).count == 7)
            try await alarms.scheduleNotifications(times)
            #expect(notifier.pendingReads == 0 && notifier.removals == 2 && notifier.adds == 14)
            #expect(notifier.requests == initial)
            for (index, request) in initial.enumerated() {
                let slot = PushVariants.wakeSlot(index: index, account: owner ?? "")
                #expect(try request.content.title == template(.wakeNotificationTitle, slot, .main))
                #expect(try request.content.body == template(.wakeNotificationBody, slot, .main))
                let info = try #require(request.content.userInfo["ryft"] as? [String: String])
                #expect(info["account"] == (owner ?? "") && request.trigger?.repeats == true)
            }
        }
    }

    @Test func missingOrInvalidBodyFallsBackAsAPair() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        for body in [nil, "", "%@", "%d"] {
            let url = root.appendingPathComponent(UUID().uuidString + ".bundle")
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            if let body {
                var table: [String: String] = [:]
                for slot in order {
                    table[PushVariantID.wakeNotificationTitle.stem + slot.letter] = "Replacement title"
                    if !body.isEmpty { table[PushVariantID.wakeNotificationBody.stem + slot.letter] = body }
                }
                let data = try PropertyListSerialization.data(fromPropertyList: table, format: .binary, options: 0)
                try data.write(to: url.appendingPathComponent("RYFT-Push.strings"))
            }
            let bundle = try #require(Bundle(url: url))
            let request = try #require(SystemWakeAlarms.request(index: 0, at: "07:00", account: account, bundle: bundle))
            #expect(request.content.title == "Time to wake up")
            #expect(request.content.body == "This is the wake-up time you set in RYFT.")
            let night = try #require(bedtime(.perform, bundle: bundle).first)
            #expect(night.content.title == "Time to wind down")
            #expect(night.content.body == "Going to bed by 23:42 gives you time for 85\u{00A0}% of the sleep you need. That’s 6h 48m.")
        }
    }

    @Test func noLocalRotationStorageOrLogging() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Ryft")
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(name), encoding: .utf8)
        }
        let sleep = try source("Features/Sleep/SleepPlannerViewModel.swift")
        let bedtime = try #require(sleep.range(of: "private func scheduleReminders("))
        let end = try #require(sleep.range(of: "private func syncAlarms("))
        let wake = try #require(sleep.range(of: "final class SystemWakeAlarms"))
        let mock = try #require(sleep.range(of: "final class MockWakeAlarms"))
        let paths = try [source("Push/LocalPushRotation.swift"), source("Push/ReminderPlans.swift"),
                         String(sleep[bedtime.lowerBound..<end.lowerBound]), String(sleep[wake.lowerBound..<mock.lowerBound])]
        for path in paths {
            for token in ["Logger(", "log.", "print(", "os_log(", "Analytics.", "UserDefaults", ".random(", ".shuffled("] {
                #expect(!path.contains(token), "\(token)")
            }
        }
    }
}
