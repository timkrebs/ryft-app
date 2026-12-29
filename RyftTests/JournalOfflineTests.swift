import Foundation
import Testing
@testable import Ryft

@MainActor
struct JournalOfflineTests {
    private let api = MockPlatformAPI()
    private let clock = TestClock()
    private var day: String { DayFormat.string(from: DayFormat.shift(clock.now(), days: -2)) }
    private let first = [JournalEntry(behaviorId: MockJournal.sauna, valueBool: true)]
    private let next = [JournalEntry(behaviorId: MockJournal.sauna, valueBool: false)]

    private func ready() async -> JournalStore {
        let store = JournalStore(env: .test(api: api, clock: clock))
        await store.load()
        await store.loadDay(day)
        return store
    }

    @Test func draftSurvivesRelaunchButNeverReplays() async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        let model = JournalSheetModel(store: store, day: day)
        model.set(MockJournal.sauna, on: true)
        let reopened = JournalStore(env: store.env)
        let restored = JournalSheetModel(store: reopened, day: day)
        #expect(restored.isDirty && restored.put == model.put)
        store.env.connectivityMonitor.update(true)
        await reopened.flush()
        #expect(api.count("putJournal") == 0)
        #expect(await restored.discard(.close))
        #expect(JournalStore(env: store.env).draft(day) == nil)
    }

    @Test(arguments: ["offline", "interrupted", "restored", "unchangedRows"])
    func reconnectBeforeSavingCachedDayKeepsBothVersions(_ path: String) async throws {
        let store = await ready()
        let network = store.env.connectivityMonitor
        if path != "interrupted" { network.update(false) }
        let editor = JournalSheetModel(store: store, day: day)
        if path != "unchangedRows" { editor.set(MockJournal.sauna, on: true) }
        network.update(false)
        let intended = editor.put
        let remote = JournalPut(entries: next)
        _ = try await api.putJournal(day: day, remote)
        network.update(true)
        // The chooser can refresh the cache without changing the displayed rows.
        if path == "unchangedRows" { await store.loadDay(day) }
        let active = path == "restored" ? JournalStore(env: store.env) : store
        let sheet = path == "restored" ? JournalSheetModel(store: active, day: day) : editor
        #expect(sheet.put == intended)
        #expect(await sheet.save())
        await active.flush()
        #expect(await eventually { active.pending(day)?.conflict == true })
        #expect(api.count("putJournal") == 1 && api.journalPuts[day] == remote)
        let reopened = JournalStore(env: store.env)
        #expect(reopened.reviews.first?.entries == intended.entries)
        #expect(reopened.pending(day)?.conflict == true)
    }

    @Test(arguments: [false, true])
    func cachedDayReconnectWritesOnceAndOnlyWhenNeeded(alreadySaved: Bool) async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        let editor = JournalSheetModel(store: store, day: day)
        editor.set(MockJournal.sauna, on: true)
        let intended = editor.put
        if alreadySaved { _ = try await api.putJournal(day: day, intended) }
        store.env.connectivityMonitor.update(true)
        #expect(await editor.save())
        await store.flush()
        #expect(await eventually { store.pending(day) == nil })
        #expect(api.count("putJournal") == 1 && api.journalPuts[day] == intended)
        #expect(store.cachedDay(day)?.entries == intended.entries)
    }

    @Test func reconnectComparisonFailureKeepsTheOriginalDayUntilRetry() async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        let editor = JournalSheetModel(store: store, day: day)
        editor.set(MockJournal.sauna, on: true)
        let intended = editor.put
        store.env.connectivityMonitor.update(true)
        api.failNext = APIError.transport(URLError(.timedOut))
        #expect(await editor.save())
        try #require(await eventually { clock.pendingSleeps > 0 })
        #expect(api.count("putJournal") == 0)
        let queued = try #require(JournalStore(env: store.env).pending(day))
        #expect(!queued.base.answered && queued.local.entries == intended.entries)
        _ = try await api.putJournal(day: day, JournalPut(entries: next))
        clock.advance(by: .seconds(6))
        #expect(await eventually { store.pending(day)?.conflict == true })
        #expect(api.count("putJournal") == 1 && api.journalPuts[day]?.entries == next)
    }

    @Test func offlineRelaunchAndLostResponse() async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        try await store.save(day: day, entries: first)
        let reopened = JournalStore(env: store.env)
        #expect(reopened.cachedDay(day)?.entries == first)
        #expect(api.count("putJournal") == 0)
        // The server accepted a prior attempt just before the process died without recording its reply.
        _ = try await api.putJournal(day: day, JournalPut(entries: first))
        store.env.connectivityMonitor.update(true)
        await reopened.flush()
        #expect(api.count("putJournal") == 1)
        #expect(JournalStore(env: store.env).pending(day) == nil)
    }

    @Test func onlineTimeoutRetriesWithoutPathChange() async throws {
        let store = await ready()
        api.failNext = APIError.transport(URLError(.timedOut))
        try await store.save(day: day, entries: first)
        #expect(JournalStore(env: store.env).pending(day)?.local.entries == first)
        #expect(await eventually { clock.pendingSleeps > 0 })
        clock.advance(by: .seconds(6))
        #expect(await eventually { store.pending(day) == nil })
        #expect(api.count("putJournal") == 2 && api.journalPuts[day]?.entries == first)
    }

    @Test func failedReadThenChangedRemoteNeverReplaced() async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        try await store.save(day: day, entries: first)
        store.env.connectivityMonitor.update(true)
        api.failNext = APIError.transport(URLError(.timedOut))
        await store.flush()
        #expect(store.pending(day) != nil && api.count("putJournal") == 0)
        _ = try await api.putJournal(day: day, JournalPut(entries: next))
        await store.flush()
        let reopened = JournalStore(env: store.env)
        await reopened.flush()
        #expect(reopened.pending(day)?.conflict == true && reopened.cachedDay(day)?.entries == first)
        #expect(api.count("putJournal") == 1 && api.journalPuts[day]?.entries == next)
    }

    @Test func newerConfirmationWinsDuringReplay() async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        try await store.save(day: day, entries: first)
        store.env.connectivityMonitor.update(true)
        let hold = RequestHold()
        api.beforeJournalAnswer = { if $0 == "putJournal" { await hold.wait() } }
        let task = Task { await store.flush() }
        #expect(await eventually { hold.waiting == 1 })
        try await store.save(day: day, entries: next)
        #expect(store.cachedDay(day)?.entries == next)
        hold.release()
        await task.value
        #expect(await eventually { store.pending(day) == nil })
        #expect(api.journalPuts[day]?.entries == next && store.cachedDay(day)?.entries == next)
    }

    @Test func writeAheadAndNewerDraftSurviveLateAcknowledgement() async throws {
        let store = await ready()
        let hold = RequestHold()
        api.beforeJournalAnswer = { if $0 == "putJournal" { await hold.wait() } }
        let task = Task { try await store.save(day: day, entries: first) }
        #expect(await eventually { hold.waiting == 1 })
        #expect(JournalStore(env: store.env).pending(day)?.local.entries == first)
        let editor = JournalSheetModel(store: store, day: day)
        editor.set(MockJournal.sauna, on: false)
        hold.release()
        try await task.value
        await store.flush()
        #expect(JournalStore(env: store.env).draft(day)?.entries == editor.put.entries)
        #expect(api.count("putJournal") == 1 && api.journalPuts[day]?.entries == first)
    }

    @Test func aReplacedGrantCannotAdoptAQueueLeftByAnInterruptedWithdrawal() async throws {
        let store = await ready()
        let env = store.env
        env.connectivityMonitor.update(false)
        try await store.save(day: day, entries: first)
        try await store.setEnabled(MockJournal.magnesium, true)
        #expect(store.pending(day) != nil && store.hasQueuedHabits)
        // No ScreenModels cleanup hook: simulate the process stopping after the durable revision changed.
        env.consent.withdrawalUnresolved(since: clock.now())
        env.consent.setWithdrawalHolds(upload: nil, analytics: nil)
        #expect(store.pending(day) == nil && !store.hasQueuedHabits)
        let reopened = JournalStore(env: env)
        env.connectivityMonitor.update(true)
        await reopened.flush()
        #expect(api.count("putJournal") == 0 && api.count("patchBehaviors") == 0)
        #expect(reopened.pending(day) == nil && !reopened.hasQueuedHabits)
        // The account can still read confirmed history and explicitly save a new answer.
        #expect(reopened.cachedDay(day) != nil)
        try await reopened.save(day: day, entries: next)
        #expect(api.count("putJournal") == 1 && api.journalPuts[day]?.entries == next)
    }

    @Test func aConflictCannotResendAHabitAfterWithdrawal() async throws {
        let store = await ready()
        let held = RequestHold()
        defer { held.release() }
        api.beforeBehaviorWrite = { _ in await held.wait() }
        let write = Task {
            try await store.create(name: "Walk", nameDe: nil, kind: .yesNo, category: .custom, id: MockJournal.alcohol)
        }
        try #require(await eventually { held.waiting == 1 })
        store.env.consent.withdrawalUnresolved(since: clock.now())
        store.consentClosed()
        store.env.consent.setWithdrawalHolds(upload: nil, analytics: nil)
        held.release()
        await #expect(throws: CancellationError.self) { _ = try await write.value }
        #expect(api.count("createBehavior") == 1)
    }

    @Test func withdrawalAndWipeInvalidateReplay() async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        try await store.save(day: day, entries: first)
        store.env.recoveryGate = { _ in .gate(.consentRequired) }
        store.env.connectivityMonitor.update(true)
        await store.flush()
        #expect(api.count("putJournal") == 0)
        store.consentClosed()
        store.env.recoveryGate = { _ in nil }
        #expect(JournalStore(env: store.env).pending(day) == nil)
        await store.load()
        await store.loadDay(day)
        store.env.connectivityMonitor.update(false)
        try await store.save(day: day, entries: next)
        #expect(store.env.persistence.wipe())
        store.env.connectivityMonitor.update(true)
        await store.flush()
        #expect(api.count("putJournal") == 0)
    }

    @Test func customHabitKeepsItsIDAcrossRelaunchAndPrecedesDay() async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        let id = UUID()
        let created = try await store.create(name: "Walk", nameDe: "Spaziergang", kind: .yesNo, category: .custom, id: id)
        try await store.setEnabled(MockJournal.alcohol, false)
        let entry = JournalEntry(behaviorId: id, valueBool: true)
        try await store.save(day: day, entries: [entry])
        let reopened = JournalStore(env: store.env)
        #expect(reopened.behavior(id) == created && reopened.behavior(MockJournal.alcohol)?.enabled == false)
        store.env.connectivityMonitor.update(true)
        await reopened.flush()
        await reopened.flush()
        #expect(api.count("createBehavior") == 1 && api.count("patchBehaviors") == 1)
        #expect(api.journalPuts[day]?.entries == [entry])
        store.env.connectivityMonitor.update(false)
        try await reopened.delete(id)
        #expect(reopened.behavior(id) == nil)
        store.env.connectivityMonitor.update(true)
        await reopened.flush()
        #expect(api.count("deleteBehavior") == 1 && reopened.behavior(id) == nil)
    }

    @Test func acceptedCustomHabitIsNotPostedAgain() async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        let id = UUID()
        try await store.create(name: "Walk", nameDe: nil, kind: .yesNo, category: .custom, id: id)
        _ = try await api.createBehavior(BehaviorInput(id: id, name: "Walk", kind: .yesNo))
        store.env.connectivityMonitor.update(true)
        await store.flush()
        #expect(api.count("createBehavior") == 1 && !store.hasHabitConflict)
    }

    @Test func launchAndReconnectReplayWithoutAnEditor() async throws {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        try await store.save(day: day, entries: first)
        store.env.connectivityMonitor.update(true)
        let state = AppState(env: store.env)
        let appStore = JournalStore(state: state)
        #expect(await eventually { api.journalPuts[day]?.entries == first && appStore.pending(day) == nil })
        store.env.connectivityMonitor.update(false)
        try await appStore.save(day: day, entries: next)
        await Task.yield()
        store.env.connectivityMonitor.update(true)
        #expect(await eventually { api.journalPuts[day]?.entries == next && appStore.pending(day) == nil })
    }

    @Test func rejectionRestoresOnlyTheDraft() async throws {
        let store = await ready()
        let editor = JournalSheetModel(store: store, day: day)
        editor.set(MockJournal.sauna, on: true)
        api.failNext = APIError.http(422, "")
        #expect(!(await editor.save()))
        let reopened = JournalStore(env: store.env)
        await reopened.flush()
        #expect(reopened.draft(day)?.entries == editor.put.entries && reopened.pending(day) == nil)
        #expect(api.count("putJournal") == 1)
    }

    private func conflictingDay() async throws -> JournalStore {
        let store = await ready()
        store.env.connectivityMonitor.update(false)
        try await store.save(day: day, entries: first)
        store.env.connectivityMonitor.update(true)
        _ = try await api.putJournal(day: day, JournalPut(entries: next))
        await store.flush()
        return store
    }

    @Test(arguments: [false, true])
    func resolutionRequiresAnExplicitChoice(useLocal: Bool) async throws {
        let store = try await conflictingDay()
        let review = try #require(store.reviews.first)
        let remote = try await store.compare(review)
        #expect(review.entries == first && remote.entries == next)
        await store.flush()
        #expect(api.count("putJournal") == 1 && store.pending(day)?.conflict == true)
        try await store.resolve(review, comparedWith: remote, useLocal: useLocal)
        #expect(store.reviews.isEmpty && store.pending(day) == nil)
        #expect(api.count("putJournal") == (useLocal ? 2 : 1))
        #expect(store.cachedDay(day)?.entries == (useLocal ? first : next))
        #expect(JournalStore(env: store.env).cachedDay(day)?.entries == (useLocal ? first : next))
    }

    @Test func changedOrUnavailableComparisonKeepsLocalAndRemote() async throws {
        let store = try await conflictingDay()
        let review = try #require(store.reviews.first)
        let remote = try await store.compare(review)
        api.failNext = APIError.transport(URLError(.timedOut))
        await #expect(throws: APIError.self) {
            try await store.resolve(review, comparedWith: remote, useLocal: false)
        }
        let other = [JournalEntry(behaviorId: MockJournal.alcohol, valueBool: true)]
        _ = try await api.putJournal(day: day, JournalPut(entries: other))
        await #expect(throws: CancellationError.self) {
            try await store.resolve(review, comparedWith: remote, useLocal: true)
        }
        #expect(api.count("putJournal") == 2 && api.journalPuts[day]?.entries == other)
        #expect(store.reviews.first?.entries == first && store.pending(day)?.conflict == true)
        store.accountChanged()
        await #expect(throws: CancellationError.self) { _ = try await store.compare(review) }
    }

    @Test func expiredSaveAndDraftRemainReadableOutsideTheStrip() async throws {
        let store = await ready()
        let date = day
        store.env.connectivityMonitor.update(false)
        try await store.save(day: date, entries: first)
        let editor = JournalSheetModel(store: store, day: date)
        editor.set(MockJournal.sauna, on: false)
        clock.advance(by: .seconds(20 * 86400))
        let reopened = JournalStore(env: store.env)
        let saved = try #require(reopened.reviews.first { !$0.isDraft })
        let draft = try #require(reopened.reviews.first { $0.isDraft })
        #expect(saved.expired && saved.entries == first && draft.entries == editor.put.entries)
        #expect(!JournalSheetModel.offers(date, yesterday: reopened.yesterday))
        store.env.connectivityMonitor.update(true)
        await reopened.flush()
        let remote = try await reopened.compare(saved)
        await #expect(throws: CancellationError.self) {
            try await reopened.resolve(saved, comparedWith: remote, useLocal: true)
        }
        #expect(api.count("putJournal") == 0 && reopened.reviews.count == 2)
        try reopened.discardExpiredDraft(draft)
        #expect(reopened.reviews.count == 1 && reopened.pending(date)?.local.entries == first)
        try await reopened.resolve(saved, comparedWith: remote, useLocal: false)
        #expect(reopened.reviews.isEmpty && api.count("putJournal") == 0)
    }

    private func catalogOnly() async -> JournalStore {
        let store = JournalStore(env: .test(api: api, clock: clock))
        await store.load()
        store.env.connectivityMonitor.update(false)
        return JournalStore(env: store.env)
    }

    @Test func localStartIsExplicitAndSurvivesRestartWithoutAnswering() async throws {
        let store = await catalogOnly()
        var reminders: [String] = []
        store.onAnswered = { reminders.append($0) }
        let editor = JournalSheetModel(store: store, day: day)
        #expect(editor.phase == .offline && editor.canStartLocalEntry && !editor.hasDay)
        #expect(!(await editor.save()))
        #expect(store.draft(day) == nil && store.cachedDay(day) == nil)
        editor.startLocalEntry()
        #expect(editor.phase == .ready && editor.isDirty && editor.startedLocally)
        #expect(store.draft(day)?.entries.isEmpty == true)
        editor.set(MockJournal.sauna, on: true)
        let reopened = JournalStore(env: store.env)
        reopened.onAnswered = { reminders.append($0) }
        let restored = JournalSheetModel(store: reopened, day: day)
        await restored.load()
        #expect(restored.startedLocally && restored.put == editor.put)
        #expect(reopened.days[day] == nil && reopened.cachedDay(day) == nil && reopened.pending(day) == nil)
        #expect(reminders.isEmpty && api.count("journal") == 0 && api.count("putJournal") == 0)
        #expect(await restored.save())
        let pending = try #require(reopened.pending(day))
        #expect(!pending.base.answered && pending.base.entries.isEmpty && pending.base.answeredAt == nil)
        #expect(reopened.draft(day) == nil && reminders == [day])
        let relaunched = JournalStore(env: store.env)
        store.env.connectivityMonitor.update(true)
        await relaunched.flush()
        #expect(api.count("journal") == 1 && api.count("putJournal") == 1)
        #expect(api.journalPuts[day] == editor.put && relaunched.pending(day) == nil)
    }

    @Test(arguments: [false, true])
    func reconnectBeforeLocalConfirmationChecksRemote(identical: Bool) async throws {
        let store = await catalogOnly()
        let editor = JournalSheetModel(store: store, day: day)
        editor.startLocalEntry()
        editor.set(MockJournal.sauna, on: true)
        let intended = editor.put
        let remote = identical ? intended : JournalPut(entries: next)
        _ = try await api.putJournal(day: day, remote)
        store.env.connectivityMonitor.update(true)
        let relaunched = JournalStore(env: store.env)
        let restored = JournalSheetModel(store: relaunched, day: day)
        await restored.load()
        await relaunched.flush()
        #expect(restored.put == intended && api.count("putJournal") == 1 && api.count("journal") == 0)
        // Another surface reads this day before the local draft is confirmed.
        await relaunched.loadDay(day)
        #expect(await restored.save())
        #expect(await eventually { identical ? relaunched.pending(day) == nil : relaunched.pending(day)?.conflict == true })
        #expect(api.count("journal") == 2 && api.count("putJournal") == 1 && api.journalPuts[day] == remote)
        if !identical { #expect(relaunched.reviews.first?.entries == intended.entries) }
    }

    @Test func localStartRequiresEligibleAccountCatalogAndDay() async {
        let empty = JournalStore(env: .test(api: api, clock: clock, online: false))
        let missing = JournalSheetModel(store: empty, day: day)
        missing.startLocalEntry()
        #expect(!missing.canStartLocalEntry && !missing.hasDay && empty.draft(day) == nil)
        let store = await catalogOnly()
        let expired = DayFormat.string(from: DayFormat.shift(clock.now(), days: -20))
        let future = DayFormat.string(from: DayFormat.shift(clock.now(), days: 1))
        for date in [expired, future] {
            let model = JournalSheetModel(store: store, day: date)
            model.startLocalEntry()
            #expect(!model.canStartLocalEntry && store.draft(date) == nil)
        }
        let editor = JournalSheetModel(store: store, day: day)
        store.env.recoveryGate = { _ in .gate(.consentRequired) }
        editor.startLocalEntry()
        #expect(!editor.canStartLocalEntry && !editor.hasDay)
        store.env.recoveryGate = { _ in nil }
        store.accountChanged()
        editor.startLocalEntry()
        #expect(!editor.isCurrent && store.draft(day) == nil)
    }

    @Test func localEntryDiscardDoesNotInventHistory() async {
        let store = await catalogOnly()
        let editor = JournalSheetModel(store: store, day: day)
        editor.startLocalEntry()
        #expect(!editor.requestClose())
        #expect(await editor.discard(.close))
        let reopened = JournalStore(env: store.env)
        #expect(reopened.cachedDay(day) == nil && reopened.draft(day) == nil && reopened.canStartLocalEntry(day))
        #expect(api.count("putJournal") == 0)
    }
}
