#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct NutritionDiaryCacheTests {
    private let now = Date(timeIntervalSince1970: 1_795_533_600)
    private let zone = "Europe/Berlin"

    private func environment(reopening original: AppEnvironment? = nil) -> AppEnvironment {
        let env = AppEnvironment.test(clock: TestClock(now: now), auth: original?.auth, flags: [.nutritionDiaryEnabled: true],
                                      online: original == nil, persistence: original?.persistence, defaults: original?.defaults)
        if original == nil {
            let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: now)
            env.persistence.saveDocument(Repository.ConfirmedConsent(consent: grant, askedAt: now),
                                         key: Repository.confirmedConsentKey, at: now)
        }
        env.confirmedConsent = { [weak env] in
            guard let env else { return nil }
            return Repository(env: env).confirmedConsent()
        }
        #expect(env.confirmedConsent() != nil)
        return env
    }

    private func model(_ env: AppEnvironment, zone: String? = nil, account: String? = nil) throws -> NutritionDiaryModel {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [DiaryCacheProtocol.self]
        let api = APIClient(session: URLSession(configuration: config), tokens: FakeTokens(),
                            baseURL: URL(string: "https://diary-cache.test"))
        let owner = try #require(account ?? env.auth.accountID)
        return NutritionDiaryModel(env: env, api: api, account: owner, timezone: zone ?? self.zone)
    }

    private func saved() async throws -> AppEnvironment {
        let env = environment()
        let live = try model(env)
        await live.load()
        try #require(live.daily?.glucoseScore == 92)
        try #require(live.meals.count == 1)
        return environment(reopening: env)
    }

    @Test func pilotCanReadRecentBarcodeOnlyUnderTheSameGrant() async throws {
        let env = environment()
        let grant = Consent(policyVersion: "2026-12-17", grantedAt: now)
        env.confirmedConsent = { grant }
        let diary = try model(env)
        let code = "012345678905"
        let market = NutritionCatalogLocale(locale: Locale(identifier: "de_DE"), appLanguage: "de")
        _ = try await diary.barcode(.init(barcode: code, market: market.market))
        try #require(env.connectivity as? ConnectivityMonitor).update(false)
        #expect(diary.isReadOnly)
        #expect(diary.offlineFoodScope == nil)
        #expect(diary.offlineBarcodeSummary(code: code, locale: market)?.name == "Example")
        env.confirmedConsent = { nil }
        #expect(diary.offlineBarcodeSummary(code: code, locale: market) == nil)
        #expect(diary.offlineBarcodeSummary(code: "0012345678905", locale: market) == nil)
        env.confirmedConsent = { Consent(policyVersion: grant.policyVersion, grantedAt: self.now.addingTimeInterval(1)) }
        #expect(diary.offlineBarcodeSummary(code: code, locale: market) == nil)
        #expect(diary.offlineBarcodeSummary(code: "00012345678905", locale: market) == nil)
    }

    @Test(arguments: ["012345678905", "0012345678905", "00012345678905"])
    func equivalentBarcodeDigitsShareOnlyAnAuthorizedOfflineLabel(_ scanned: String) async throws {
        let env = environment()
        let diary = try model(env)
        let market = NutritionCatalogLocale(locale: Locale(identifier: "de_DE"), appLanguage: "de")
        let other = NutritionCatalogLocale(locale: Locale(identifier: "de_AT"), appLanguage: "de")
        _ = try await diary.barcode(.init(barcode: scanned, market: market.market))
        try #require(env.connectivity as? ConnectivityMonitor).update(false)
        for typed in ["012345678905", "0012345678905", "00012345678905"] {
            #expect(diary.offlineBarcodeSummary(code: typed, locale: market)?.name == "Example")
            #expect(diary.offlineCatalogFoods(code: typed, locale: market).isEmpty)
            #expect(diary.offlineBarcodeSummary(code: typed, locale: other) == nil)
        }
        for otherCode in ["12345678905", "012345678906", "4006381333931"] {
            #expect(diary.offlineBarcodeSummary(code: otherCode, locale: market) == nil)
        }
        await env.auth.signOut()
        #expect(diary.offlineBarcodeSummary(code: scanned, locale: market) == nil)
        #expect(diary.offlineBarcodeSummary(code: "00012345678905", locale: market) == nil)
    }

    @Test func recentBarcodeWithoutPortionsIsOnlyALabelAndExpires() async throws {
        let env = environment()
        let diary = try model(env)
        let code = "012345678905"
        let market = NutritionCatalogLocale(locale: Locale(identifier: "de_DE"), appLanguage: "de")
        let other = NutritionCatalogLocale(locale: Locale(identifier: "de_AT"), appLanguage: "de")
        _ = try await diary.barcode(.init(barcode: code, market: market.market))
        try #require(env.connectivity as? ConnectivityMonitor).update(false)
        let match = try #require(diary.offlineBarcodeSummary(code: code, locale: market))
        #expect(match.name == "Example")
        #expect(diary.offlineCatalogFoods(code: code, locale: market).isEmpty)
        #expect(diary.offlineBarcodeSummary(code: code, locale: other) == nil)
        env.nutritionDiaryGate = { .policyUnknown }
        #expect(diary.offlineBarcodeSummary(code: code, locale: market) == nil)
        env.nutritionDiaryGate = { nil }
        let clock = try #require(env.clock as? TestClock)
        clock.advance(by: .seconds(119))
        #expect(diary.offlineBarcodeSummary(code: "0012345678905", locale: market) == match)
        clock.advance(by: .seconds(2))
        #expect(diary.offlineBarcodeSummary(code: code, locale: market) == nil)
        #expect(diary.offlineBarcodeSummary(code: "0012345678905", locale: market) == nil)
    }

    @Test func offlineReuseIsBoundToConsentAccountAndAge() async throws {
        let env = try await saved()
        let diary = try model(env)
        let food = try #require(diary.offlineDiaryFoods().first)
        #expect(food.name == "Apple")
        #expect(food.draft(barcode: false).request.itemId == nil)
        #expect(food.draft(barcode: false).request.quantity == 150)
        let other = try model(env, account: "other")
        #expect(other.offlineDiaryFoods().isEmpty)
        env.nutritionDiaryGate = { .policyUnknown }
        #expect(diary.offlineDiaryFoods().isEmpty)
        env.nutritionDiaryGate = { nil }
        #expect(diary.offlineDiaryFoods().count == 1)
        let clock = try #require(env.clock as? TestClock)
        clock.advance(by: .seconds(7 * 86400))
        #expect(diary.offlineDiaryFoods().isEmpty)
    }

    @Test func savedAmountOfflineCreatesOnlyOnePendingDraft() async throws {
        let env = try await saved()
        let diary = try model(env)
        let food = try #require(diary.offlineDiaryFoods().first)
        let second = NutritionMealItem(id: UUID(), foodId: UUID(), foodName: "Milk", brand: "", quantity: 250,
                                       unit: "ml", portionId: nil, weightG: nil, nutrients: [:], qualityProfile: nil)
        let drink = try #require(FuelOfflineFood(second))
        let write = NutritionMealEditor.mealWrite(consumedAt: now, timezone: zone, mealType: .lunch, name: "", notes: "",
                                                  items: [food.draft(barcode: false), drink.draft(barcode: false)])
        #expect(write.items.count == 2)
        do {
            _ = try await diary.create(write)
            Issue.record("Unexpected successful offline send")
        } catch {
            #expect(error as? NutritionInputError == .offline)
        }
        #expect(diary.pending == write)
        #expect(diary.offlineDiaryFoods().isEmpty)
        let newDiary = try model(environment(reopening: env))
        #expect(newDiary.pending == write)
        let account = try #require(env.auth.accountID)
        #expect(try NutritionMealOutbox.logOutCount(in: env.persistence, account: account) == 1)
    }

    @Test func todaySummaryRechecksScopeAfterReadingSavedDay() async throws {
        let env = try await saved()
        let read = try #require(env.todayDiarySummary(timezone: zone))
        #expect(read.0.nutrients["energy_kcal"]?.knownSubtotal == 78)
        #expect(read.1 == now)
        #expect(env.todayDiarySummary(timezone: "UTC") == nil)
        #expect(env.todayDiarySummary(timezone: zone) != nil)
        env.nutritionDiaryGate = { .gate(.inviteRequired) }
        #expect(env.todayDiarySummary(timezone: zone) == nil)
        env.nutritionDiaryGate = { nil }
        #expect(env.todayDiarySummary(timezone: zone) != nil)
        let account = try #require(env.auth.accountID)
        env.mealOutbox.diaryCache.invalidate(env, account: account)
        #expect(env.todayDiarySummary(timezone: zone) == nil)
    }

    @Test func midnightOfflineDropsTheTodaySummaryButKeepsYesterdaysDiary() async throws {
        let env = try await saved()
        let clock = try #require(env.clock as? TestClock)
        let calendar = NutritionDay.calendar(zone)
        let next = try #require(calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)))
        clock.advance(by: .seconds(next.timeIntervalSince(now) - 1))
        let yesterday = try #require(env.todayDiarySummary(timezone: zone)?.0.localDate)
        clock.advance(by: .seconds(1))
        #expect(env.todayDiarySummary(timezone: zone) == nil)

        let diary = try model(env)
        await diary.load(allowOffline: true)
        #expect(diary.day != yesterday && diary.daily == nil && diary.meals.isEmpty)
        diary.move(-1)
        await diary.load(allowOffline: true)
        #expect(diary.day == yesterday && diary.daily?.localDate == yesterday)
        #expect(diary.isOfflineSnapshot && diary.meals.count == 1)
        #expect(env.todayDiarySummary(timezone: zone) == nil)
    }

    @Test func savedDaySurvivesRelaunchWithoutScoresAndRevalidatesWhenOnline() async throws {
        let env = try await saved()
        let diary = try model(env)
        env.nutritionDiaryGate = { .policyUnknown }
        await diary.load(allowOffline: true)
        #expect(diary.isOfflineSnapshot && diary.dailyIsStale)
        #expect(diary.savedAt == now)
        #expect(diary.meals.first?.items.first?.foodName == "Apple")
        #expect(diary.meals.first?.items.first?.nutrients["energy_kcal"]?.amount == 78)
        let daily = try #require(diary.daily)
        #expect(daily.nutrients["energy_kcal"]?.knownSubtotal == 78)
        #expect(daily.glucoseScore == nil && daily.n2r == nil && daily.mealGlucoseScores.isEmpty)
        env.connectivityMonitor.update(true)
        #expect(diary.daily == nil && diary.meals.isEmpty)
        await diary.load(allowOffline: true)
        #expect(!diary.isOfflineSnapshot && !diary.dailyIsStale)
        #expect(diary.daily?.glucoseScore == 92)
        env.connectivityMonitor.update(false)
        await diary.load(allowOffline: true)
        #expect(diary.daily?.glucoseScore == nil && diary.isOfflineSnapshot)
    }

    @Test func missingDayWrongZoneWrongOwnerAndNoGrantFailClosed() async throws {
        let env = try await saved()
        for candidate in try [model(env, zone: "UTC"), model(env, zone: "Missing/Zone"), model(env, account: UUID().uuidString)] {
            await candidate.load(allowOffline: true)
            #expect(candidate.daily == nil && candidate.meals.isEmpty)
        }
        let diary = try model(env)
        await diary.load()
        #expect(diary.daily == nil)
        await diary.load(allowOffline: true)
        try #require(diary.isOfflineSnapshot)
        diary.move(-1)
        await diary.load(allowOffline: true)
        #expect(diary.daily == nil && diary.meals.isEmpty)
        diary.move(1)
        await diary.load(allowOffline: true)
        try #require(diary.isOfflineSnapshot)
        env.nutritionDiaryGate = { .gate(.inviteRequired) }
        #expect(!diary.isOfflineSnapshot)
        env.nutritionDiaryGate = { nil }
        env.confirmedConsent = { nil }
        #expect(diary.daily == nil && diary.meals.isEmpty)
        await diary.load(allowOffline: true)
        #expect(!diary.isOfflineSnapshot)
        env.confirmedConsent = { Consent(policyVersion: MockData.policyVersion, grantedAt: self.now.addingTimeInterval(1)) }
        await diary.load(allowOffline: true)
        #expect(diary.daily == nil)
    }

    @Test func withdrawalAndWipeHideAnAlreadyOpenSnapshot() async throws {
        for withdraw in [true, false] {
            let env = try await saved()
            let diary = try model(env)
            await diary.load(allowOffline: true)
            try #require(diary.isOfflineSnapshot)
            if withdraw {
                let previous = env.consent.withdrawalRevision
                env.consent.withdrawalUnresolved(since: now)
                let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: now.addingTimeInterval(1))
                env.persistence.saveDocument(Repository.ConfirmedConsent(consent: grant, askedAt: now),
                                             key: Repository.confirmedConsentKey, at: now)
                let config = RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 60, privacyPolicyVersion: grant.policyVersion)
                env.consent.received(config, at: now, binding: AccountBinding(env))
                var user = MockData.user
                user.consent = grant
                env.consent.heard(user, askedAt: now)
                let relaunched = environment(reopening: env)
                #expect(!relaunched.consentWithdrawn)
                #expect(relaunched.consent.withdrawalRevision == previous + 1)
                #expect(relaunched.confirmedConsent() == grant)
                let next = try model(relaunched)
                await next.load(allowOffline: true)
                #expect(next.daily == nil && next.meals.isEmpty)
                relaunched.connectivityMonitor.update(true)
                await next.load(allowOffline: true)
                let reopened = environment(reopening: relaunched)
                let fresh = try model(reopened)
                await fresh.load(allowOffline: true)
                #expect(fresh.isOfflineSnapshot)
            } else {
                #expect(env.persistence.wipe())
            }
            #expect(diary.daily == nil && diary.meals.isEmpty)
        }
    }

    @Test func partialAndMismatchedPagesNeverBecomeAnOfflineDay() async throws {
        let env = environment()
        let cache = env.mealOutbox.diaryCache
        let owner = try #require(env.auth.accountID)
        let scope = try #require(cache.scope(env, account: owner, timezone: zone))
        let meal = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let daily = try APIClient.jsonDecoder.decode(NutritionDaily.self, from: Data(DiaryCacheProtocol.daily.utf8))
        cache.save(daily, meals: [meal], day: daily.localDate, offset: 1, for: scope, in: env)
        cache.save(daily, meals: [], day: daily.localDate, offset: nil, for: scope, in: env)
        cache.save(daily, meals: [meal], day: "", offset: nil, for: scope, in: env)
        #expect(cache.read(daily.localDate, for: scope, in: env) == nil)
        cache.invalidate(env, account: owner)
        cache.save(daily, meals: [meal], day: daily.localDate, offset: nil, for: scope, in: env)
        let newScope = try #require(cache.scope(env, account: owner, timezone: zone))
        #expect(newScope != scope)
        #expect(cache.read(daily.localDate, for: newScope, in: env) == nil)
    }

    @Test func favoritesAndCustomFoodsFollowTheActiveGrant() async throws {
        let env = environment()
        let diary = try model(env)
        let decoder = APIClient.jsonDecoder
        let detail = try decoder.decode(NutritionFoodDetail.self, from: Data(NutritionCatalogFixtures.detail.utf8))
        diary.recordFavorite(true, for: detail)
        #expect(diary.sessionFoods.first?.favorited == true)
        diary.recordFavorite(false, for: detail)
        #expect(diary.sessionFoods.isEmpty)
        let custom = NutritionCatalogFixtures.detail.replacingOccurrences(of: #""type":"generic""#, with: #""type":"custom""#)
        let food = try decoder.decode(NutritionFoodDetail.self, from: Data(custom.utf8))
        diary.addedFood(food)
        #expect(diary.sessionFoods.first?.type == "custom")
        let other = try model(env, account: "other")
        #expect(other.sessionFoods.isEmpty)
        env.nutritionDiaryGate = { .policyUnknown }
        #expect(diary.sessionFoods.isEmpty)
        env.nutritionDiaryGate = { nil }
        env.consent.withdrawalUnresolved(since: now)
        #expect(diary.sessionFoods.isEmpty)
        await env.auth.signOut()
        #expect(diary.sessionFoods.isEmpty)
    }

    @Test func recentAmountsFollowLoadedDaysAndAccountAccess() async throws {
        let env = environment()
        let diary = try model(env)
        await diary.load()
        #expect(diary.recentFoods.first?.lastUsedPortion?.quantity == 150)
        let api = try #require(diary.api)
        let view = DirectionLiveFuelEditor(diary: diary, api: api, slot: .breakfast, meal: nil,
                                           scan: false, barcode: false, saved: {}, close: {}).environment(\.appEnvironment, env)
        try await DirectionFuelReviewTests().check(view, "loaded-foods", required: ["fuel.shelf.recent"])
        await env.auth.signOut()
        #expect(diary.recentFoods.isEmpty)
        #expect(diary.sessionFoods.isEmpty)
    }

    @Test func onlySevenDistinctDaysRemainAndLogoutHidesTheOpenDay() async throws {
        let env = environment()
        let cache = env.mealOutbox.diaryCache
        let owner = try #require(env.auth.accountID)
        let scope = try #require(cache.scope(env, account: owner, timezone: zone))
        for number in 17 ... 24 {
            let day = "2026-11-\(number)"
            let json = DiaryCacheProtocol.daily.replacingOccurrences(of: "2026-11-24", with: day)
            let mealJSON = NutritionDiaryFixtures.meal.replacingOccurrences(of: "2026-11-24", with: day)
            let daily = try APIClient.jsonDecoder.decode(NutritionDaily.self, from: Data(json.utf8))
            let meal = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(mealJSON.utf8))
            cache.save(daily, meals: [meal], day: day, offset: nil, for: scope, in: env)
        }
        #expect(cache.read("2026-11-17", for: scope, in: env) == nil)
        #expect(cache.read("2026-11-18", for: scope, in: env) != nil)
        env.connectivityMonitor.update(false)
        let diary = try model(env)
        await diary.load(allowOffline: true)
        try #require(diary.isOfflineSnapshot)
        await env.auth.signOut()
        #expect(diary.daily == nil && diary.meals.isEmpty)
    }

    @Test func successfulMealPostAndFailedRefreshAfterWriteBothInvalidate() async throws {
        for post in [true, false] {
            let env = try await saved()
            let diary = try model(env)
            await diary.load(allowOffline: true)
            try #require(diary.isOfflineSnapshot)
            if post {
                let id = try #require(diary.meals.first?.clientRequestId)
                env.connectivityMonitor.update(true)
                let write = NutritionMealWrite(clientRequestId: id, consumedAt: now, timezone: zone, mealType: "dinner",
                                               inputMethod: "manual_search", name: "", notes: "",
                                               items: [.init(foodId: NutritionDiaryFixtures.foodID, quantity: 150, unit: "g")])
                _ = try await diary.create(write)
                env.connectivityMonitor.update(false)
            } else {
                await diary.reload()
            }
            let next = try model(env)
            await next.load(allowOffline: true)
            #expect(next.meals.isEmpty && next.daily == nil)
        }
    }

    @Test func cachedMealsAreReadableWithoutEditButton() async throws {
        let env = try await saved()
        let diary = try model(env)
        await diary.load(allowOffline: true)
        try #require(diary.isOfflineSnapshot)
        let locale = Locale(identifier: "de_DE")
        let rows = diary.meals.map { DirectionLiveFuelModel.mealRow($0, locale: locale) }
        let view = DirectionFuelMeals(slot: .dinner, day: diary.day, rows: rows, savedAt: diary.savedAt,
                                      add: {}, edit: { _ in Issue.record("Unexpected edit") }, close: {})
            .directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 852, view) { host in
            try await host.wait("cached") { host.nodes().contains { $0.identifier == "direction.fuel.meal.cached" } }
            #expect(host.nodes().contains { $0.label.contains("Apple") })
            #expect(!host.nodes().contains { $0.identifier == "direction.fuel.meal.edit" })
            #expect(host.nodes().contains { $0.identifier == "direction.fuel.meal.add" })
            let folder = DirectionSources.repo.appendingPathComponent("build/Beta19Review")
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            try await host.waitForTransitions()
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            try #require(image.pngData()).write(to: folder.appendingPathComponent("diary-offline.png"))
        }
    }
}

private final class DiaryCacheProtocol: URLProtocol {
    static let daily = NutritionDiaryFixtures.daily.replacingOccurrences(of: "\"item_count\":2", with: "\"item_count\":1")
        .replacingOccurrences(of: "\"complete_for_logged_items\":false", with: "\"complete_for_logged_items\":true")

    override class func canInit(with request: URLRequest) -> Bool { request.url?.host == "diary-cache.test" }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        guard let url = request.url, let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil,
                                                                    headerFields: ["Content-Type": "application/json"]) else { return }
        let body = if url.lastPathComponent == "barcode" {
            NutritionCatalogFixtures.barcodeMiss.replacingOccurrences(of: "[]", with: """
            [{"id":"a7e40c6e-bfb4-47eb-ad64-aea61136db03","name":"Example","brand":"","type":"branded","quality":"source_reported"}]
            """)
        } else if request.httpMethod == "POST" {
            NutritionDiaryFixtures.meal
        } else if url.lastPathComponent == "daily" {
            Self.daily
        } else {
            "{\"meals\":[\(NutritionDiaryFixtures.meal)],\"next_offset\":null}"
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
#endif
