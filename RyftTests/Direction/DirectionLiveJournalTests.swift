#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveJournalTests {
    @Test func chooserUsesSevenFrozenDaysAndDistinguishesUnansweredFromUnknown() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        let yesterday = adapter.store.yesterday
        let end = try #require(DayFormat.date(from: yesterday))
        let expected = (0..<7).map { DayFormat.string(from: DayFormat.shift(end, days: -$0)) }
        adapter.store.seedForPreview(behaviors: MockJournal.behaviors, days: [
            .init(day: expected[0], answered: false, answeredAt: nil, editable: true, entries: []),
            .init(day: expected[1], answered: true, answeredAt: rig.clock.now(), editable: true, entries: []),
        ])
        let locale = Locale(identifier: "en_US")
        let model = adapter.makeModel(day: expected[1])
        let rows = adapter.chooserDays(model, locale: locale)
        #expect(rows.map(\.id) == expected)
        #expect(rows.map(\.subtitle) == ["Yesterday · Not answered yet", "Answered", nil, nil, nil, nil, nil])
        #expect(rows.filter(\.selected).map(\.id) == [expected[1]])
        #expect(adapter.chooserDays(adapter.makeModel(), locale: Locale(identifier: "de_DE")).first?.subtitle == "Gestern · Noch nicht beantwortet")
        #expect(adapter.titleKey(for: yesterday) == "journal_yesterday")
        #expect(adapter.titleKey(for: expected[1]) == "journal_how_was_day")
        let earlier = DayFormat.shift(end, days: -1)
        let german = Locale(identifier: "de_DE")
        #expect(adapter.title(for: expected[1], locale: locale) == "How was \(earlier.formatted(.dateTime.weekday(.wide).locale(locale)))?")
        #expect(adapter.title(for: expected[1], locale: german) == "Wie war dein \(earlier.formatted(.dateTime.weekday(.wide).locale(german)))?")
    }

    @Test func selectingInChooserAsksBeforeDiscardAndChooserClearsOnAccountSwitch() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        let owner = AccountBinding(rig.env)
        let model = adapter.makeModel()
        await model.load()
        let yesterday = model.day
        let previous = model.stripDays[1]
        let row = try #require(model.groups.flatMap(\.rows).first)
        model.set(row.id, on: !row.on)
        let draft = model.put
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, page(adapter, model: model, rig: rig)) { window in
            let chip = try #require(node("day", in: window))
            #expect(chip.frame.height >= 44 && chip.traits.contains(.button))
            try #require(chip.activate())
            try await window.wait("all seven days loaded") {
                rig.api.count("journal") == 8 && node("day.\(previous)", in: window)?.value == "Not answered yet"
            }
            let selected = try #require(node("day.\(yesterday)", in: window))
            #expect(selected.isSelected && selected.traits.contains(.button) && selected.frame.height >= 44)
            #expect(selected.value == "Yesterday · Answered")
            try #require(node("day.\(previous)", in: window)?.activate() == true)
            try await window.wait("ask before switching days") { model.pendingDiscard == .day(previous) }
            #expect(model.day == yesterday && model.put == draft)
        }
        model.cancelDiscard()
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, page(adapter, model: model, rig: rig)) { window in
            try #require(node("day", in: window)?.activate() == true)
            try await window.wait("chooser is open") { node("day.\(yesterday)", in: window) != nil }
            try await rig.switchToB()
            try await window.wait("previous account’s dates disappear") { node("day.\(yesterday)", in: window) == nil }
            #expect(adapter.chooserDays(model, locale: rig.locale).isEmpty && !adapter.isCurrent(owner))
        }
        #expect(rig.api.count("putJournal") == 0)
    }

    @Test func aLateChooserReadDoesNotReplaceTheSelectedDay() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        let model = adapter.makeModel()
        await model.load()
        let yesterday = model.day
        let previous = model.stripDays[1]
        let hold = RequestHold()
        rig.api.beforeJournalAnswer = { _ in await hold.wait() }
        let older = Task { await model.load() }
        let started = await eventually { hold.waiting == 1 }
        if !started { hold.release() }
        try #require(started)
        rig.api.beforeJournalAnswer = nil
        await model.requestSelect(previous)
        let selected = model.put
        hold.release()
        await older.value
        #expect(model.day == previous && model.day != yesterday && model.put == selected)
        #expect(adapter.chooserDays(model, locale: rig.locale).filter(\.selected).map(\.id) == [previous])
    }

    @Test func controlsKeepTheSameEntriesAsTheFlagOffModel() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        rig.env.recoveryGate = { _ in nil }
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        await adapter.store.load()
        let live = adapter.makeModel()
        await live.load()
        let day = live.day
        let regular = JournalSheetModel(store: adapter.store, day: day)
        await regular.load()
        let rows = live.groups.flatMap(\.rows)
        let toggle = try #require(rows.first { $0.control == .toggle })
        let count = try #require(rows.first { $0.control == .stepper })
        let time = try #require(rows.first { $0.control == .time })
        for model in [live, regular] {
            model.set(toggle.id, on: true)
            model.set(count.id, on: true)
            model.set(count.id, count: 4)
            model.set(time.id, on: true)
            model.set(time.id, time: "14:30")
        }
        let input = live.groups.flatMap(\.rows).map(DirectionLiveJournal.row)
        #expect(live.put == regular.put)
        if case .count(4)? = input.first(where: { $0.id == count.id })?.control {} else { Issue.record("Missing count of four") }
        if case .time(let value)? = input.first(where: { $0.id == time.id })?.control {
            #expect(DirectionLiveJournal.timeValue(value) == "14:30")
        } else {
            Issue.record("Missing time control")
        }
        #expect(await live.save())
        #expect(rig.api.journalPuts[day] == regular.put)
    }

    @Test func offlineJournalKeepsTheDraftAndDoesNotSendOnReconnectOrAccountSwitch() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        rig.env.recoveryGate = { _ in nil }
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        let a = AccountBinding(rig.env)
        let model = adapter.makeModel()
        await model.load()
        let count = try #require(model.groups.flatMap(\.rows).first { $0.id == MockJournal.drinks })
        let increase = String(localized: "journal_more", table: "Direction", locale: rig.locale)
        let offline = "Offline. Saved answers will sync when you’re back online."
        let original = (count.on ? count.count : 0).formatted()
        let edited = (count.on ? count.count + 1 : 1).formatted()
        let page = rig.hosting(DirectionLiveJournalPage(adapter: adapter, isCurrentAccount: { adapter.isCurrent(a) }).directionPresented())

        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, page) { window in
            @MainActor func showsCount(_ value: String) -> Bool {
                window.nodes().contains { $0.label == count.behavior.name && $0.value == value }
            }
            try await window.wait("the journal count is loaded") { showsCount(original) }
            rig.env.connectivityMonitor.update(false)
            try await window.wait("the journal explains offline saving") { window.node(offline, exactly: true) != nil }
            try #require(window.node(increase, exactly: true)?.activate() == true)
            try await window.wait("the edited count is shown") { showsCount(edited) }
            if let scroll = window.pageScrollView() {
                let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
                scroll.setContentOffset(CGPoint(x: 0, y: max(0, bottom)), animated: false)
            }
            try await window.wait("Save is available") {
                node("save", in: window)?.isEnabled == true
            }
            #expect(rig.api.count("putJournal") == 0)

            let reads = rig.api.count("journal")
            rig.env.connectivityMonitor.update(true)
            window.pageScrollView()?.setContentOffset(.zero, animated: false)
            try await window.wait("the same edit is visible online without resending") {
                window.node(offline, exactly: true) == nil && showsCount(edited)
            }
            #expect(rig.api.count("journal") == reads && rig.api.count("putJournal") == 0)

            try await rig.switchToB()
            try await window.wait("the previous account's entry is gone") {
                window.node(count.behavior.name, exactly: true) == nil
                    && !window.nodes().contains { $0.identifier == "direction.journal.save" }
            }
        }
        #expect(!adapter.isCurrent(a) && !model.isCurrent)
        #expect(!(await model.save()))
        #expect(adapter.store.days.isEmpty)
        #expect(rig.store.document(JournalDay.self, key: JournalStore.dayKey(model.day)) == nil)
        let incoming = adapter.makeModel()
        await incoming.load()
        #expect(incoming.isCurrent && incoming.phase == .ready)
        #expect(incoming.groups.flatMap(\.rows).first { $0.id == count.id }?.count == count.count)
        #expect(rig.api.count("putJournal") == 0)
    }

    @Test func anUnloadedOfflineDayShowsRetryWithoutHabitsOrSave() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        rig.env.recoveryGate = { _ in nil }
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        adapter.store.seedForPreview(behaviors: MockJournal.behaviors)
        rig.env.connectivityMonitor.update(false)
        let model = adapter.makeModel()
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, page(adapter, model: model, rig: rig)) { window in
            try await window.wait("offline day") { node("retry", in: window)?.isEnabled == true }
            #expect(window.node("This day’s journal entries aren’t on this iPhone yet.", exactly: true) != nil)
            #expect(node("save", in: window)?.isEnabled == false && node("choose", in: window) == nil)
            #expect(!window.nodes().contains { $0.label == MockJournal.behaviors.first?.name })
            let start = try #require(node("startLocal", in: window))
            #expect(start.label == "Start local entry")
            try #require(start.activate())
            try await window.wait("local editor") { model.startedLocally && node("save", in: window)?.isEnabled == true }
            #expect(adapter.store.cachedDay(model.day) == nil && rig.api.count("putJournal") == 0)
        }
    }

    @Test(arguments: [false, true])
    func saveErrorWhileOnlineShowsRetryAndResendsTheSameDraft(transportOffline: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        rig.env.recoveryGate = { _ in nil }
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        let model = adapter.makeModel()
        await model.load()
        let row = try #require(model.groups.flatMap(\.rows).first)
        model.set(row.id, on: !row.on)
        let draft = model.put
        let day = model.day
        rig.api.faults["putJournal"] = .init(transportOffline ? .offline : .status(422, retryAfter: nil), times: 1)
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, page(adapter, model: model, rig: rig)) { window in
            try #require(node("save", in: window)?.activate() == true)
            if transportOffline {
                try await window.wait("saved locally") { model.saved && adapter.store.pending(day) != nil }
                #expect(rig.api.count("putJournal") == 1)
                await adapter.store.flush()
                #expect(rig.api.journalPuts[day] == draft)
                return
            }
            let notice = DirectionUnwiredNotice.localized("journal_save_failed", locale: rig.locale)
            try await window.wait("save failed") { model.error != nil }
            #expect(model.isOnline && !model.errorIsOffline)
            try await window.wait("save failure notice") {
                if let scroll = window.pageScrollView() {
                    scroll.setContentOffset(CGPoint(x: 0, y: max(0, scroll.contentSize.height - scroll.bounds.height)), animated: false)
                }
                return window.node(notice, exactly: true) != nil
            }
            #expect(model.isDirty && model.put == draft && rig.api.count("putJournal") == 1)
            #expect(node("save", in: window)?.isEnabled == true)
            try #require(node("retry", in: window)?.activate() == true)
            try await window.wait("retry saves the same draft") { rig.api.journalPuts[day] == draft }
            #expect(rig.api.count("putJournal") == 2)
        }
    }

    @Test func refusedJournalSaveKeepsTheAnswersForAnExplicitRetry() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        rig.env.recoveryGate = { _ in nil }
        let adapter = DirectionLiveJournal(store: rig.screens.journal, notifications: rig.screens.profileNotifications)
        let model = adapter.makeModel()
        await model.load()
        let row = try #require(model.groups.flatMap(\.rows).first)
        model.set(row.id, on: !row.on)
        let draft = model.put
        rig.api.faults["putJournal"] = .init(.status(422, retryAfter: nil), times: 1)
        #expect(!(await model.save()))
        #expect(model.error == JournalSheetModel.message(for: APIError.http(422, "")))
        #expect(model.isDirty && model.put == draft)
        #expect(rig.api.journalPuts[model.day] == nil)
        #expect(await model.save())
        #expect(rig.api.count("putJournal") == 2 && rig.api.journalPuts[model.day] == draft)
    }

    @Test func flagOffJournalAlsoStagesConfirmedDays() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: false])
        rig.env.recoveryGate = { _ in nil }
        let store = rig.screens.journal
        let model = JournalSheetModel(store: store)
        await model.load()
        let row = try #require(model.groups.flatMap(\.rows).first)
        model.set(row.id, on: !row.on)
        rig.env.connectivityMonitor.update(false)
        #expect(await model.save())
        #expect(model.keepsOfflineAnswers && !model.isDirty && store.pending(model.day) != nil)
        #expect(rig.api.count("putJournal") == 0)
    }

    private func page(_ adapter: DirectionLiveJournal, model: JournalSheetModel, rig: DirectionProfileTestRig) -> some View {
        let page = DirectionLiveJournalPage(adapter: adapter, model: model) { model.isCurrent }
        return rig.hosting(page.directionPresented(), locale: Locale(identifier: "en_US"))
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == "direction.journal.\(id)" }
    }
}
#endif
