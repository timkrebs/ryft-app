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
        #expect(NutritionDayLayout.kcal(first) == 103)
        #expect(NutritionDayLayout.kcal(unknown) == nil)
        #expect(NutritionDayLayout.kcal(zero) == 0)
        let sections = NutritionDayLayout.sections(meals: [first, second, unknown, zero])
        #expect(sections.map(\.kcal) == [153, nil, nil, 0])
        #expect(NutritionDayLayout.sections(meals: [unknown]).first?.kcal == nil)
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
        #expect(NutritionDayLayout.total(.energy, in: nil)?.knownSubtotal == 0)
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
        #expect(model.hasCurrentAccount)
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
        NutritionOverviewURLProtocol.reset(hold: hold)
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [NutritionOverviewURLProtocol.self]
        let api = APIClient(session: URLSession(configuration: config), tokens: FakeTokens(),
                            baseURL: URL(string: "https://nutrition-overview.test"))
        let clock = TestClock(now: Self.today)
        let env = AppEnvironment.test(clock: clock, auth: auth, flags: [.nutritionEnabled: true])
        let account = try #require(env.auth.accountID)
        let model = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        return (clock, model, NutritionOverviewModel(model: model, api: api))
    }
}

private final class NutritionOverviewURLProtocol: URLProtocol {
    private static let lock = NSLock()
    private static let defaultGoals = #"{"revision":1,"targets":{"energy_kcal":2200,"protein":120,"carbohydrates":250,"fat":70}}"#
    nonisolated(unsafe) private static var goals = defaultGoals
    nonisolated(unsafe) private static var seen: [URL] = []
    nonisolated(unsafe) private static var holding = false
    nonisolated(unsafe) private static var pending: [NutritionOverviewURLProtocol] = []

    static var requests: [URL] { lock.withLock { seen } }

    static func reset(hold: Bool) {
        lock.withLock {
            goals = defaultGoals
            seen = []
            holding = hold
        }
    }

    static func setGoals(_ body: String) { lock.withLock { goals = body } }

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
        default:
            (body, status) = ("{}", 404)
        }
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
