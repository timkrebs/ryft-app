import Auth
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct NutritionDayLayoutTests {
    private static let today = Date(timeIntervalSince1970: 1_795_533_600)

    @Test func groupsMealsInDayOrderAndOnlyShowsOtherWhenUsed() {
        let empty = NutritionDayLayout.sections(meals: [])
        #expect(empty.map(\.type) == [.breakfast, .lunch, .dinner, .snack])
        #expect(empty.allSatisfy { $0.meals.isEmpty })

        let other = meal("other")
        let unknown = meal("brunch")
        let breakfast = meal("breakfast")
        let snack = meal("snack")
        let sections = NutritionDayLayout.sections(meals: [snack, other, breakfast, unknown])
        #expect(sections.map(\.type) == [.breakfast, .lunch, .dinner, .snack, .other])
        #expect(sections.first?.meals.map(\.id) == [breakfast.id])
        #expect(sections.last?.meals.map(\.id) == [other.id, unknown.id])
        #expect(NutritionDayLayout.sections(meals: [unknown]).last?.type == .other)
        #expect(NutritionDayLayout.sections(meals: [breakfast]).last?.type == .snack)
    }

    @Test func addsKnownEnergyForMealsAndSections() {
        let first = meal("breakfast", items: [item(kcal: 78), item(kcal: nil), item(kcal: 25)])
        let second = meal("breakfast", items: [item(kcal: 50)])
        let unknown = meal("breakfast", items: [item(kcal: nil)])
        let zero = meal("snack", items: [item(kcal: 0)])
        // Codex #156: an item without energy makes the subtotal partial, never an unqualified total.
        #expect(NutritionDayLayout.energy(first) == .init(kcal: 103, complete: false))
        #expect(NutritionDayLayout.energy(second) == .init(kcal: 50, complete: true))
        #expect(NutritionDayLayout.energy(unknown) == nil)
        #expect(NutritionDayLayout.energy(zero) == .init(kcal: 0, complete: true))
        let sections = NutritionDayLayout.sections(meals: [first, second, unknown, zero])
        #expect(sections.map(\.energy) == [.init(kcal: 153, complete: false), nil, nil, .init(kcal: 0, complete: true)])
        #expect(NutritionDayLayout.sections(meals: [unknown]).first?.energy == nil)
        #expect(NutritionDayLayout.sections(meals: [second]).first?.energy == .init(kcal: 50, complete: true))
    }

    /// Codex #156: with more meal pages, a section's total is partial and an empty section isn't "Nothing logged".
    @Test func moreMealPagesMakeSectionsPartialAndNotEmpty() {
        let breakfast = meal("breakfast", items: [item(kcal: 300)])
        let paged = NutritionDayLayout.sections(meals: [breakfast], allLoaded: false)
        #expect(paged.first?.energy == .init(kcal: 300, complete: false))
        #expect(paged.allSatisfy { !$0.isEmpty })
        let all = NutritionDayLayout.sections(meals: [breakfast])
        #expect(all.first?.energy == .init(kcal: 300, complete: true))
        #expect(all.dropFirst().allSatisfy { $0.isEmpty })
    }

    /// Codex #156: totals from before a write (reload pending or failed) don't override a fresh summary.
    @Test func staleDiaryTotalsDontOverrideTheSummary() throws {
        let summary = try decodeDay(NutritionDiaryFixtures.daily)
        let stale = try decodeDay(NutritionDiaryFixtures.daily.replacingOccurrences(of: "known_subtotal\":78", with: "known_subtotal\":540"))
        let day = summary.localDate
        let cell = NutritionDayLayout.weekDay(day, selectedDay: day, daily: stale, dailyIsStale: true, summary: [summary])
        #expect(NutritionDayLayout.total(.energy, in: cell)?.knownSubtotal == 78)
    }

    /// Codex #156: every write path ends in `reload()`, which marks the shown totals stale until its read lands.
    @Test func reloadSignalsAWriteAndMarksFailedTotalsStale() async throws {
        let (_, model, _) = try makeOverview()
        await model.load()
        #expect(model.daily != nil && !model.dailyIsStale && model.writes == 0)
        NutritionOverviewURLProtocol.failDiary(true)
        await model.reload()
        #expect(model.writes == 1)
        #expect(model.daily != nil && model.dailyIsStale, "the failed reload left the pre-write totals")
        NutritionOverviewURLProtocol.failDiary(false)
        await model.load(force: true)
        #expect(!model.dailyIsStale)
    }

    /// Codex #156 (last pass): after a failed post-write reload the old totals are marked stale; a week read that
    /// started after the write replaces them.
    @Test func staleTotalsAreMarkedUntilAFreshSummaryOrReloadLands() async throws {
        let (_, model, overview) = try makeOverview()
        await model.load()
        await overview.load()
        #expect(overview.freshDay(model.day) != nil)
        #expect(NutritionDayLayout.shownDay(daily: model.daily, dailyIsStale: model.dailyIsStale,
                                            fresh: overview.freshDay(model.day)).stale == false)
        NutritionOverviewURLProtocol.failDiary(true)
        await model.reload()
        #expect(overview.freshDay(model.day) == nil, "the week was read before the write")
        let stale = NutritionDayLayout.shownDay(daily: model.daily, dailyIsStale: model.dailyIsStale,
                                                fresh: overview.freshDay(model.day))
        #expect(stale.stale && stale.daily != nil)
        overview.dataChanged()
        await overview.load()
        let fresh = try #require(overview.freshDay(model.day))
        let shown = NutritionDayLayout.shownDay(daily: model.daily, dailyIsStale: model.dailyIsStale, fresh: fresh)
        #expect(!shown.stale && shown.daily?.localDate == model.day)
    }

    /// Codex #156 (last pass): the targets a goals write returned stay current when the read after it fails, and a
    /// read that started after the write wins over them.
    @Test func savedGoalsSurviveAFailedReadAfterTheWrite() async throws {
        let (_, model, overview) = try makeOverview()
        await overview.load()
        #expect(overview.target(for: .energy) == 2_200)
        NutritionOverviewURLProtocol.setGoals("not json")
        await model.reload(savedGoals: NutritionGoals(revision: 2, targets: ["energy_kcal": 1_800]))
        overview.dataChanged()
        await overview.load()
        #expect(overview.target(for: .energy) == 1_800, "not the 2,200 the save replaced")
        #expect(overview.target(for: .protein) == nil)
        NutritionOverviewURLProtocol.setGoals(#"{"revision":3,"targets":{"energy_kcal":2000}}"#)
        await overview.load()
        #expect(overview.target(for: .energy) == 2_000, "a later read is newer than the save")
    }

    /// Codex #156 (last pass): a partial week cell shows its labelled subtotal, not a bar alone.
    @Test func partialWeekCellsShowTheirLabelledSubtotal() {
        let partial = NutritionTotal(knownSubtotal: 600, unit: "kcal", knownItems: 1, completeForLoggedItems: false)
        let complete = NutritionTotal(knownSubtotal: 600, unit: "kcal", knownItems: 2, completeForLoggedItems: true)
        #expect(!NutritionDayLayout.weekCellShowsBar(partial, target: 2_200, accessibilitySize: false))
        #expect(NutritionDayLayout.weekCellShowsAmount(partial, target: 2_200, accessibilitySize: false))
        #expect(NutritionDayLayout.weekCellShowsBar(complete, target: 2_200, accessibilitySize: false))
        #expect(!NutritionDayLayout.weekCellShowsAmount(complete, target: 2_200, accessibilitySize: false))
        #expect(NutritionDayLayout.weekCellShowsAmount(partial, target: nil, accessibilitySize: false))
        #expect(NutritionDayLayout.weekCellShowsAmount(complete, target: 2_200, accessibilitySize: true))
    }

    /// Codex #156: a read in flight across local midnight isn't shown for the new block; the next load reads it.
    @Test func aReadAcrossMidnightGivesWayToTheNewBlock() async throws {
        let (clock, _, overview) = try makeOverview(hold: true)
        let first = Task { await overview.load() }
        #expect(await eventually(timeout: .seconds(5)) { Self.summaryReads == 1 })
        clock.advance(by: .seconds(10 * 3_600))  // 14:40 UTC → 00:40 the next day
        NutritionOverviewURLProtocol.release()
        await first.value
        #expect(overview.week == nil, "yesterday's block isn't today's")
        await overview.load()
        #expect(NutritionOverviewURLProtocol.requests.last?.query == "from=2026-11-19&to=2026-11-25&chrononutrition=true")
        #expect(overview.week != nil)
    }

    @Test func weekWindowEndsTodayOrOnTheOlderSelectedDay() throws {
        let timezone = "Europe/Berlin"
        let calendar = NutritionDay.calendar(timezone)
        let recent = try #require(calendar.date(byAdding: .day, value: -6, to: Self.today))
        let older = try #require(calendar.date(byAdding: .day, value: -7, to: Self.today))
        let recentWindow = NutritionDayLayout.weekWindow(selected: recent, today: Self.today, timezone: timezone)
        let olderWindow = NutritionDayLayout.weekWindow(selected: older, today: Self.today, timezone: timezone)
        #expect(recentWindow.start == "2026-11-18" && recentWindow.end == "2026-11-24")
        #expect(olderWindow.start == "2026-11-11" && olderWindow.end == "2026-11-17")
        #expect(recentWindow.dates.map { NutritionDay.key($0, timezone: timezone) } == (18...24).map { "2026-11-\($0)" })
        #expect(olderWindow.dates.count == 7)
        // Fixed blocks: every day of the previous week shares one window; the one before starts at −14.
        let blockEnd = try #require(calendar.date(byAdding: .day, value: -13, to: Self.today))
        let nextBlock = try #require(calendar.date(byAdding: .day, value: -14, to: Self.today))
        #expect(NutritionDayLayout.weekWindow(selected: blockEnd, today: Self.today, timezone: timezone).end == "2026-11-17")
        #expect(NutritionDayLayout.weekWindow(selected: nextBlock, today: Self.today, timezone: timezone).end == "2026-11-10")
    }

    /// Codex #156 [high]: a write while a week read is in flight must start a fresh read, not wait on the old one.
    @Test func aWriteDuringAWeekReadStartsAFreshRead() async throws {
        let (_, _, overview) = try makeOverview(hold: true)
        let first = Task { await overview.load() }
        #expect(await eventually(timeout: .seconds(5)) { NutritionOverviewURLProtocol.requests.count == 2 })
        overview.invalidateWeek()
        let second = Task { await overview.load() }
        let restarted = await eventually(timeout: .seconds(2)) { Self.summaryReads == 2 }
        NutritionOverviewURLProtocol.release()
        await first.value
        await second.value
        #expect(restarted)
        #expect(overview.week != nil, "the read started after the write is shown")
        #expect(!overview.loadingWeek)
    }

    /// Codex #156: a failed targets refresh keeps the old targets but stays eligible for the next load.
    @Test func aFailedTargetsRefreshIsRetriedOnTheNextLoad() async throws {
        let (_, _, overview) = try makeOverview()
        await overview.load()
        NutritionOverviewURLProtocol.setGoals("not json")
        await overview.refreshTargets()
        #expect(overview.target(for: .energy) == 2_200, "the last good targets stay")
        NutritionOverviewURLProtocol.setGoals(#"{"revision":2,"targets":{"energy_kcal":1800}}"#)
        await overview.load()
        #expect(overview.target(for: .energy) == 1_800)
    }

    private static var summaryReads: Int {
        NutritionOverviewURLProtocol.requests.filter { $0.path.hasSuffix("/summary") }.count
    }

    @Test func failedGoalsReadIsRetriedOnTheNextLoad() async throws {
        let (_, _, overview) = try makeOverview()
        NutritionOverviewURLProtocol.setGoals("not json")
        await overview.load()
        #expect(overview.targets == nil)
        NutritionOverviewURLProtocol.setGoals(#"{"revision":1,"targets":{"energy_kcal":2000}}"#)
        await overview.load()
        #expect(overview.target(for: .energy) == 2_000)
        #expect(NutritionOverviewURLProtocol.requests.filter { $0.path.hasSuffix("/goals") }.count == 2)
    }

    @Test func weekUsesLiveTotalsForTheSelectedDayWithAMatchingDate() throws {
        let cached = try decodeDay(NutritionDiaryFixtures.daily)
        let updated = try decodeDay(NutritionDiaryFixtures.daily.replacingOccurrences(of: "known_subtotal\":78", with: "known_subtotal\":540"))
        let yesterday = try decodeDay(NutritionDiaryFixtures.daily.replacingOccurrences(of: "\"local_date\":\"2026-11-24\"",
                                                                                         with: "\"local_date\":\"2026-11-23\""))
        let day = cached.localDate
        let matching = NutritionDayLayout.weekDay(day, selectedDay: day, daily: updated, summary: [cached, yesterday])
        let wrongDate = NutritionDayLayout.weekDay(day, selectedDay: day, daily: yesterday, summary: [cached, yesterday])
        let unselected = NutritionDayLayout.weekDay(day, selectedDay: yesterday.localDate, daily: updated, summary: [cached, yesterday])
        #expect(NutritionDayLayout.total(.energy, in: matching)?.knownSubtotal == 540)
        #expect(NutritionDayLayout.total(.energy, in: wrongDate)?.knownSubtotal == 78)
        #expect(NutritionDayLayout.total(.energy, in: unselected)?.knownSubtotal == 78)
        #expect(NutritionDayLayout.total(.energy, in: nil) == nil) // RFT-173 F-46
    }

    @Test func targetsUseCanonicalNutrientKeysAndSupportAnEmptyResponse() async throws {
        let (_, _, overview) = try makeOverview()
        await overview.load()
        #expect(overview.hasIntakeTargets)
        #expect(NutritionDayLayout.intakeNutrients.map { overview.target(for: $0) } == [2_200, 120, 250, 70])

        NutritionOverviewURLProtocol.setGoals(#"{"revision":0,"targets":{}}"#)
        await overview.load(force: true)
        #expect(overview.targets == [:])
        #expect(!overview.hasIntakeTargets)
        #expect(overview.target(for: .energy) == nil)
    }

    @Test func goalsAndWeeksUseTheirOwnCacheAndForceReloadsBoth() async throws {
        let (clock, model, overview) = try makeOverview()
        await overview.load()
        #expect(overview.week?.first?.localDate == "2026-11-24")
        await overview.load()
        model.move(-6)
        await overview.load()
        #expect(NutritionOverviewURLProtocol.requests.filter { $0.path.hasSuffix("/goals") }.count == 1)
        #expect(NutritionOverviewURLProtocol.requests.filter { $0.path.hasSuffix("/summary") }.map(\.query)
                == ["from=2026-11-18&to=2026-11-24&chrononutrition=true"])

        model.move(-1)
        await overview.load()
        #expect(NutritionOverviewURLProtocol.requests.last?.query == "from=2026-11-11&to=2026-11-17&chrononutrition=true")
        model.move(1)
        await overview.load()
        #expect(NutritionOverviewURLProtocol.requests.count == 3)

        overview.invalidateWeek()
        await overview.load()
        #expect(NutritionOverviewURLProtocol.requests.count == 4)
        clock.advance(by: .seconds(121))
        await overview.load()
        #expect(NutritionOverviewURLProtocol.requests.count == 5)
        await overview.load(force: true)
        #expect(NutritionOverviewURLProtocol.requests.count == 7)
        #expect(NutritionOverviewURLProtocol.requests.filter { $0.path.hasSuffix("/goals") }.count == 2)
    }

    @Test func accountSwitchDropsBothInFlightReads() async throws {
        let original = Session.preview()
        let authClient = MockAuthClient(session: original)
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: authClient, defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let (_, model, overview) = try makeOverview(hold: true, auth: auth)
        let load = Task { await overview.load() }
        let bothStarted = await eventually { NutritionOverviewURLProtocol.requests.count == 2 }
        #expect(bothStarted)
        guard bothStarted else {
            NutritionOverviewURLProtocol.release()
            await load.value
            return
        }
        #expect(overview.loadingTargets && overview.loadingWeek)
        await overview.load(force: true)
        #expect(NutritionOverviewURLProtocol.requests.count == 2)

        let other = Session.preview(id: UUID())
        authClient.emit(.signedIn, other)
        #expect(await eventually { auth.accountID == other.user.id.uuidString })
        #expect(!model.hasCurrentAccount)
        authClient.emit(.signedIn, original)
        #expect(await eventually { auth.accountID == original.user.id.uuidString })
        #expect(!model.hasCurrentAccount, "the old diary stays retired when the same account returns")
        NutritionOverviewURLProtocol.release()
        await load.value
        #expect(overview.targets == nil && overview.week == nil)
        #expect(!overview.loadingTargets && !overview.loadingWeek)
    }

    @Test func pushedDiaryDoesNotCreateAnOverview() throws {
        let (_, model, _) = try makeOverview()
        #expect(model.api != nil)
        #expect(NutritionView.makeOverview(model: model, tabMealEditor: nil) == nil)
        #expect(NutritionView.makeOverview(model: model, tabMealEditor: .constant(nil)) != nil)
        #expect(NutritionOverviewURLProtocol.requests.isEmpty)
    }

    @Test(.timeLimit(.minutes(1)))
    func dispatchedMealCannotBeDiscardedFromAReopenedDiary() async throws {
        let env = AppEnvironment.test(clock: TestClock(now: MockData.today), flags: [.nutritionEnabled: true])
        env.confirmedConsent = { Consent(policyVersion: MockData.policyVersion, grantedAt: MockData.today) }
        let account = try #require(env.auth.accountID)
        let api = diaryAPI(hold: true)
        let first = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        let fixture = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let meal = draft(id: fixture.clientRequestId)
        let save = Task { try await first.create(meal) }
        defer { NutritionOverviewURLProtocol.release() }
        try #require(await eventually { NutritionOverviewURLProtocol.requests.count == 1 })

        let reopened = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        #expect(reopened.pendingDispatched)
        reopened.discardPending()
        #expect(reopened.pending == meal)

        NutritionOverviewURLProtocol.release()
        #expect(try await save.value.clientRequestId == meal.clientRequestId)
        #expect(reopened.pending == nil)
    }

    @Test(arguments: [false, true])
    func aLateMealAcknowledgmentRemovesOnlyTheAcceptedRequest(replaced: Bool) async throws {
        let clock = TestClock(now: MockData.today)
        let env = AppEnvironment.test(clock: clock, flags: [.nutritionEnabled: true])
        let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: clock.now())
        env.confirmedConsent = { grant }
        let account = try #require(env.auth.accountID)
        let api = diaryAPI(hold: true)
        let fixture = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let accepted = draft(id: fixture.clientRequestId)
        let diary = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        let save = Task { try await diary.create(accepted) }
        defer { NutritionOverviewURLProtocol.release() }
        try #require(await eventually { NutritionOverviewURLProtocol.requests.count == 1 })
        env.consent.withdrawalUnresolved(since: clock.now())
        let next = draft(id: UUID())
        if replaced {
            // A replacement document from another writer while the original request is outstanding.
            env.persistence.saveDocument(next, key: "nutrition.pending.\(account)", at: clock.now())
        }
        NutritionOverviewURLProtocol.release()
        let answer = try await save.value
        #expect(answer.clientRequestId == accepted.clientRequestId)
        #expect(NutritionMealOutbox().pending(account, in: env) == (replaced ? next : nil))
        #expect(NutritionOverviewURLProtocol.requests.count == 1)
    }

    @Test func noGrantKeepsTheExactDraftUntilAnExplicitSave() async throws {
        let clock = TestClock(now: Self.today)
        let env = AppEnvironment.test(clock: clock, flags: [.nutritionDiaryEnabled: true])
        let account = try #require(env.auth.accountID)
        let api = diaryAPI()
        let diary = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        let fixture = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let meal = draft(id: fixture.clientRequestId)
        env.confirmedConsent = { nil }
        env.nutritionDiaryGate = { .gate(.consentRequired) }
        await #expect(throws: NutritionInputError.mealConsent) { try await diary.create(meal) }
        #expect(diary.pendingNeedsConsent && diary.pendingNeedsResubmission)
        #expect(NutritionMealOutbox().pending(account, in: env) == meal)
        #expect(NutritionOverviewURLProtocol.requests.isEmpty)

        let grant = Consent(policyVersion: "2026-12-08", grantedAt: clock.now())
        env.confirmedConsent = { grant }
        #expect(diary.pendingNeedsConsent)
        env.nutritionDiaryGate = { nil }
        await env.mealOutbox.resume(in: env, api: api)
        #expect(!diary.pendingNeedsConsent && diary.pendingNeedsResubmission)
        #expect(diary.pending == meal && NutritionOverviewURLProtocol.requests.isEmpty)
        let result = try await diary.create(meal)
        #expect(result.clientRequestId == meal.clientRequestId)
        #expect(diary.pending == nil)
        #expect(NutritionOverviewURLProtocol.requests.map(\.path) == ["/v1/nutrition/meals"])
    }

    @Test(arguments: [false, true])
    func aStaleMealPolicyRefreshesBeforeSending(locked: Bool) async throws {
        let clock = TestClock(now: Self.today)
        let platform = MockPlatformAPI()
        let env = AppEnvironment.test(api: platform, clock: clock, flags: [.nutritionEnabled: true])
        let grant = Consent(policyVersion: "2026-12-08", grantedAt: clock.now())
        env.confirmedConsent = { grant }
        let consent = env.consent
        consent.received(RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 60, privacyPolicyVersion: grant.policyVersion),
                         at: clock.now(), binding: AccountBinding(env))
        clock.advance(by: .seconds(61))
        let version = locked ? "2026-12-17" : grant.policyVersion
        platform.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 60, privacyPolicyVersion: version)
        env.nutritionDiaryGate = { consent.isPolicyFresh(at: clock.now()) ? nil : .policyUnknown }
        let account = try #require(env.auth.accountID)
        let api = diaryAPI()
        let diary = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        let fixture = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let meal = draft(id: fixture.clientRequestId)
        if locked {
            await #expect(throws: NutritionInputError.diaryReadOnly) { try await diary.create(meal) }
            await env.mealOutbox.resume(in: env, api: api)
            #expect(diary.isReadOnly && diary.pending == meal)
            #expect(NutritionOverviewURLProtocol.requests.isEmpty)
        } else {
            let result = try await diary.create(meal)
            #expect(result.clientRequestId == meal.clientRequestId && diary.pending == nil)
            #expect(NutritionOverviewURLProtocol.requests.map(\.path) == ["/v1/nutrition/meals"])
        }
        #expect(platform.count("config") == 1)
    }

    @Test func aMealSavedOfflineWithStalePolicyReplaysOnceAfterRevalidation() async throws {
        let clock = TestClock(now: MockData.today)
        let platform = MockPlatformAPI()
        let env = AppEnvironment.test(api: platform, clock: clock, flags: [.nutritionEnabled: true], online: false)
        let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: clock.now())
        env.confirmedConsent = { grant }
        let config = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 60, privacyPolicyVersion: grant.policyVersion)
        env.consent.received(config, at: clock.now(), binding: AccountBinding(env))
        clock.advance(by: .seconds(61))
        platform.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 60, privacyPolicyVersion: grant.policyVersion)
        let consent = env.consent
        env.nutritionDiaryGate = { consent.isPolicyFresh(at: clock.now()) ? nil : .policyUnknown }
        let account = try #require(env.auth.accountID)
        let api = diaryAPI()
        let diary = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        let fixture = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let meal = draft(id: fixture.clientRequestId)
        await #expect(throws: NutritionInputError.offline) { try await diary.create(meal) }
        #expect(!diary.pendingNeedsResubmission)
        env.connectivityMonitor.update(true)
        await env.mealOutbox.resume(in: env, api: api)
        #expect(diary.pending == meal && NutritionOverviewURLProtocol.requests.isEmpty)
        try await consent.revalidate()
        await env.mealOutbox.resume(in: env, api: api)
        await env.mealOutbox.resume(in: env, api: api)
        #expect(platform.count("config") == 1 && diary.pending == nil)
        #expect(NutritionOverviewURLProtocol.requests.map(\.path) == ["/v1/nutrition/meals"])
    }

    @Test func pendingMealReadsUseTheCacheUntilTheStoreIsWiped() throws {
        let env = AppEnvironment.test()
        let account = try #require(env.auth.accountID)
        let key = "nutrition.pending.\(account)"
        let meal = draft(id: UUID())
        env.persistence.saveDocument(meal, key: key, at: Self.today)
        #expect(env.mealOutbox.pending(account, in: env) == meal)
        env.persistence.removeDocument(key: key)
        #expect(env.mealOutbox.pending(account, in: env) == meal)
        env.persistence.wipe()
        #expect(env.mealOutbox.pending(account, in: env) == nil)
    }

    @Test func aPersistedMealWaitsAcrossRelaunchUntilDiaryReturns() async throws {
        let clock = TestClock(now: Self.today)
        let store = TrainStore(inMemory: true)
        let original = AppEnvironment.test(clock: clock, flags: [.nutritionDiaryEnabled: true], online: false, persistence: store)
        let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: clock.now())
        original.confirmedConsent = { grant }
        let account = try #require(original.auth.accountID)
        let api = diaryAPI()
        let fixture = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let meal = draft(id: fixture.clientRequestId)
        let editor = NutritionDiaryModel(env: original, api: api, account: account, timezone: "UTC")
        await #expect(throws: NutritionInputError.offline) { try await editor.create(meal) }
        let env = AppEnvironment.test(clock: clock, auth: original.auth, persistence: store)
        env.confirmedConsent = { grant }
        let outbox = env.mealOutbox
        let importer = TrainImportUploader(env: env)
        ScreenModels.observeRollouts(in: env, importUploader: importer, mealAPI: api, importClosed: {}, updated: {})
        await outbox.resume(in: env, api: api)
        #expect(NutritionOverviewURLProtocol.requests.isEmpty)
        #expect(outbox.pending(account, in: env) == meal)
        let flags = try #require(env.flags as? StaticFlags)
        flags.overrides[.nutritionDiaryEnabled] = true
        #expect(await eventually { outbox.pending(account, in: env) == nil })
        #expect(NutritionOverviewURLProtocol.requests.map(\.path) == ["/v1/nutrition/meals"])
        #expect(outbox.pending(account, in: env) == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func lateCreate_195_1_cannotApplyOrSendAgainAfterSameAccountReturns() async throws {
        let original = Session.preview()
        let authClient = MockAuthClient(session: original)
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: authClient, defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let env = AppEnvironment.test(clock: TestClock(now: Self.today), auth: auth, flags: [.nutritionEnabled: true])
        env.confirmedConsent = { Consent(policyVersion: MockData.policyVersion, grantedAt: Self.today) }
        let account = try #require(auth.accountID)
        let api = diaryAPI(hold: true)
        let first = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        let fixture = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let oldDraft = draft(id: fixture.clientRequestId)
        let save = Task { try await first.create(oldDraft) }
        defer { NutritionOverviewURLProtocol.release() }
        try #require(await eventually { NutritionOverviewURLProtocol.requests.count == 1 })

        let other = Session.preview(id: UUID())
        authClient.emit(.signedIn, other)
        try #require(await eventually { auth.accountID == other.user.id.uuidString })
        authClient.emit(.signedIn, original)
        try #require(await eventually { auth.accountID == account })

        NutritionOverviewURLProtocol.release()
        await #expect(throws: CancellationError.self) { try await save.value }
        let reopened = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        #expect(reopened.pending == oldDraft)
        await #expect(throws: CancellationError.self) { try await first.create(oldDraft) }
        #expect(NutritionOverviewURLProtocol.requests.count == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func reconciledEdit_195_2_refreshesTheDiaryAndSharedBriefAfterATimeout() async throws {
        let (clock, platform, diary, brief) = try makeCoachedDiary()
        let api = try #require(diary.api)
        let scoresUpdatedAt = clock.now()
        await brief.load(scoresUpdatedAt: scoresUpdatedAt)
        await diary.load()
        let current = try await api.nutritionMeal(NutritionDiaryFixtures.mealID)
        let unchanged = try await diary.reconcileMeal(current)
        #expect(unchanged.revision == current.revision)
        #expect(diary.writes == 0)
        #expect(platform.count("coachBrief") == 1)
        #expect(brief.brief?.stance == .build)

        clock.advance(by: .seconds(1))
        let patch = NutritionMealPatch(revision: current.revision, notes: "Updated")
        await #expect {
            try await api.updateNutritionMeal(current.id, patch)
        } throws: { RetryPolicy.isTimeout($0) }
        await #expect {
            try await api.updateNutritionMeal(current.id, patch)
        } throws: { ($0 as? APIError)?.status == 409 }
        platform.coachBriefScenario = .jonas

        let latest = try await diary.reconcileMeal(current)
        #expect(latest.revision == current.revision + 1)
        #expect(latest.notes == "Updated")
        #expect(diary.writes == 1)
        #expect(NutritionOverviewURLProtocol.requests.filter { $0.path == "/v1/nutrition/daily" }.count == 2)
        #expect(await eventually { brief.brief?.stance == .ease })
        await brief.load(scoresUpdatedAt: scoresUpdatedAt)
        #expect(platform.count("coachBrief") == 2, "the next tab reuses the reconciled brief")
    }

    @Test(.timeLimit(.minutes(1)))
    func aConfirmedNutritionWriteRefreshesTheBriefAfterAnOlderFlight() async throws {
        let (clock, platform, diary, brief) = try makeCoachedDiary()
        let scoresUpdatedAt = clock.now()
        await brief.load(scoresUpdatedAt: scoresUpdatedAt)
        #expect(platform.count("coachBrief") == 1)

        let holdOlderRead = RequestHold()
        let holdFreshRead = RequestHold()
        defer {
            holdOlderRead.release()
            holdFreshRead.release()
        }
        platform.beforeCoachBrief = { [platform] in
            let call = platform.count("coachBrief")
            if call == 2 {
                await holdOlderRead.wait()
                platform.coachBriefScenario = .guardrail
            } else {
                await holdFreshRead.wait()
                platform.coachBriefScenario = .jonas
            }
        }
        let older = Task { await brief.load(userInitiated: true, scoresUpdatedAt: scoresUpdatedAt) }
        try #require(await eventually { holdOlderRead.waiting == 1 })
        clock.advance(by: .seconds(1))
        diary.move(-1)
        await diary.reload()
        holdOlderRead.release()
        await older.value

        try #require(await eventually { holdFreshRead.waiting == 1 })
        #expect(brief.brief?.stance == .build, "the older flight did not replace the brief")
        holdFreshRead.release()
        #expect(await eventually { brief.brief?.stance == .ease })
        await brief.load(scoresUpdatedAt: scoresUpdatedAt)
        #expect(platform.count("coachBrief") == 3)
    }

    @Test func nutritionPullToRefreshReadsTheBriefWithUnchangedScores() async throws {
        let (clock, platform, diary, brief) = try makeCoachedDiary()
        let scoresUpdatedAt = clock.now()
        await brief.load(scoresUpdatedAt: scoresUpdatedAt)
        #expect(brief.brief?.stance == .build)
        platform.coachBriefScenario = .jonas

        await diary.refreshCoachBrief(scoresUpdatedAt: scoresUpdatedAt)

        #expect(platform.count("coachBrief") == 2)
        #expect(brief.brief?.stance == .ease)
    }

    @Test func editorRouteKeepsThePresetAndComparesByID() {
        let route = NutritionMealEditorRoute(mealType: .breakfast)
        var copy = route
        copy.mealType = .dinner
        #expect(route.mealType == .breakfast)
        #expect(NutritionMealEditorRoute().mealType == nil)
        #expect(route == copy)
        #expect(route != NutritionMealEditorRoute(mealType: .breakfast))
    }

    private func meal(_ type: String, items: [NutritionMealItem] = []) -> NutritionMeal {
        NutritionMeal(id: UUID(), clientRequestId: UUID(), consumedAt: Self.today, timezone: "UTC", localDate: "2026-11-24",
                      mealType: type, inputMethod: "manual_search", name: "", notes: "", revision: 1, items: items)
    }

    private func draft(id: UUID) -> NutritionMealWrite {
        NutritionMealWrite(clientRequestId: id, consumedAt: Self.today, timezone: "UTC", mealType: "dinner",
                           inputMethod: "manual_search", name: "", notes: "",
                           items: [.init(foodId: NutritionDiaryFixtures.foodID, quantity: 150, unit: "g")])
    }

    private func item(kcal: Double?) -> NutritionMealItem {
        let nutrients = kcal.map { ["energy_kcal": NutritionSnapshot(amount: $0, unit: "kcal", sourceId: UUID())] } ?? [:]
        return NutritionMealItem(id: UUID(), foodId: nil, foodName: "Apple", brand: "", quantity: 100, unit: "g",
                                 portionId: nil, weightG: 100, nutrients: nutrients, qualityProfile: nil)
    }

    private func decodeDay(_ json: String) throws -> NutritionDaily {
        try APIClient.jsonDecoder.decode(NutritionDaily.self, from: Data(json.utf8))
    }

    private func makeOverview(hold: Bool = false, auth: AuthService? = nil) throws
        -> (TestClock, NutritionDiaryModel, NutritionOverviewModel) {
        let api = diaryAPI(hold: hold)
        let clock = TestClock(now: Self.today)
        let env = AppEnvironment.test(clock: clock, auth: auth, flags: [.nutritionEnabled: true])
        let account = try #require(env.auth.accountID)
        let model = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        return (clock, model, NutritionOverviewModel(model: model, api: api))
    }

    private func makeCoachedDiary() throws -> (TestClock, MockPlatformAPI, NutritionDiaryModel, CoachBriefModel) {
        let clock = TestClock(now: Self.today)
        let platform = MockPlatformAPI(flags: ["today.recommendation": true])
        let env = AppEnvironment.test(api: platform, clock: clock, flags: [.nutritionEnabled: true, .todayRecommendation: true])
        let grant = Consent(policyVersion: "2026-12-01", grantedAt: clock.now())
        env.confirmedConsent = { grant }
        let brief = CoachBriefModel(env: env)
        let account = try #require(env.auth.accountID)
        let diary = NutritionDiaryModel(env: env, api: diaryAPI(), account: account, timezone: "UTC", coachBrief: brief)
        return (clock, platform, diary, brief)
    }

    private func diaryAPI(hold: Bool = false) -> APIClient {
        NutritionOverviewURLProtocol.reset(hold: hold)
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [NutritionOverviewURLProtocol.self]
        return APIClient(session: URLSession(configuration: config), tokens: FakeTokens(),
                         baseURL: URL(string: "https://nutrition-overview.test"))
    }
}

private final class NutritionOverviewURLProtocol: URLProtocol {
    private static let lock = NSLock()
    private static let defaultGoals = #"{"revision":1,"targets":{"energy_kcal":2200,"protein":120,"carbohydrates":250,"fat":70}}"#
    nonisolated(unsafe) private static var goals = defaultGoals
    nonisolated(unsafe) private static var seen: [URL] = []
    nonisolated(unsafe) private static var holding = false
    nonisolated(unsafe) private static var diaryFails = false
    nonisolated(unsafe) private static var mealEdited = false
    nonisolated(unsafe) private static var pending: [NutritionOverviewURLProtocol] = []

    static var requests: [URL] { lock.withLock { seen } }

    static func reset(hold: Bool) {
        lock.withLock {
            goals = defaultGoals
            seen = []
            holding = hold
            diaryFails = false
            mealEdited = false
        }
    }

    static func setGoals(_ body: String) { lock.withLock { goals = body } }
    static func failDiary(_ fails: Bool) { lock.withLock { diaryFails = fails } }

    static func release() {
        let requests = lock.withLock {
            holding = false
            let requests = pending
            pending.removeAll()
            return requests
        }
        for request in requests { request.respond() }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else { return }
        let queued = Self.lock.withLock {
            Self.seen.append(url)
            if Self.holding { Self.pending.append(self) }
            return Self.holding
        }
        if !queued { respond() }
    }

    override func stopLoading() {}

    private func respond() {
        guard let url = request.url else { return }
        let body: String
        let status: Int
        switch url.path {
        case "/v1/nutrition/goals":
            (body, status) = (Self.lock.withLock { Self.goals }, 200)
        case "/v1/nutrition/summary":
            (body, status) = ("[" + NutritionDiaryFixtures.daily + "]", 200)
        case "/v1/nutrition/daily", "/v1/nutrition/meals":
            if request.httpMethod == "POST" {
                (body, status) = (NutritionDiaryFixtures.meal, 200)
            } else if Self.lock.withLock({ Self.diaryFails }) {
                (body, status) = (#"{"error":"bad request"}"#, 400)
            } else {
                (body, status) = (url.path.hasSuffix("daily") ? NutritionDiaryFixtures.daily : #"{"meals":[],"next_offset":null}"#, 200)
            }
        case "/v1/nutrition/meals/\(NutritionDiaryFixtures.mealID.uuidString.lowercased())":
            let edited = Self.lock.withLock {
                let edited = Self.mealEdited
                if request.httpMethod == "PATCH" { Self.mealEdited = true }
                return edited
            }
            if request.httpMethod == "PATCH" {
                if !edited {
                    client?.urlProtocol(self, didFailWithError: URLError(.timedOut))
                    return
                }
                (body, status) = (#"{"error":"stale revision"}"#, 409)
            } else {
                let meal = NutritionDiaryFixtures.meal
                let version = edited ? meal.replacingOccurrences(of: #""notes":"""#, with: #""notes":"Updated""#)
                    : meal.replacingOccurrences(of: #""revision":2"#, with: #""revision":1"#)
                (body, status) = (version, 200)
            }
        default:
            (body, status) = ("{}", 404)
        }
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
