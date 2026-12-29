#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveFuelTests {
    private typealias Model = DirectionLiveFuelModel

    private func sample(_ type: String = "dinner", kcal: Double? = 78) throws -> NutritionMeal {
        let input = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let items: [NutritionMealItem] = [78.0, kcal].map { energy in
            let nutrients = energy.map { ["energy_kcal": NutritionSnapshot(amount: $0, unit: "kcal", sourceId: UUID())] } ?? [:]
            return NutritionMealItem(id: UUID(), foodId: nil, foodName: "Apple", brand: "", quantity: 150, unit: "g",
                                     portionId: nil, weightG: 150, nutrients: nutrients, qualityProfile: nil)
        }
        return NutritionMeal(id: UUID(), clientRequestId: UUID(), consumedAt: input.consumedAt, timezone: input.timezone,
                             localDate: input.localDate, mealType: type, inputMethod: "manual", name: "", notes: "",
                             revision: 1, items: items)
    }

    private func waterModel(_ rig: HydrationRig) throws -> Model {
        let scope = try #require(Model.Scope(env: rig.env, zone: TimeZone.current.identifier))
        return Model(scope: scope, env: rig.env, hydration: rig.store, coach: CoachBriefModel(env: rig.env), repository: rig.repository)
    }

    @Test func pilotPreservesWaterReadsAndUndoAndRejectsStaleActions() throws {
        let rig = HydrationRig(online: false)
        let model = try waterModel(rig)
        let stale = try #require(model.actions().glass)
        let at = rig.clock.now()
        let config = RemoteConfig(flags: [:], evaluatedAt: at, ttlSec: 60, privacyPolicyVersion: "2026-12-17")
        rig.env.consent.received(config, at: at, binding: AccountBinding(rig.env))
        #expect(rig.store.canReadFromDiary && rig.store.canUndoFromDiary)
        #expect(!rig.store.canLogFromDiary && !rig.store.scanAvailable)
        #expect(model.actions().glass == nil && model.actions().water != nil)
        #expect(model.data(locale: Locale(identifier: "de")).readOnly)
        stale()
        #expect(!rig.store.logDrink(tag: nil, volumeMl: 250, drinkType: "water", caffeineMg: nil, source: .manual).durable)
        #expect(rig.store.setUpTag(UUID(), input: rig.tagInput) == nil)
        #expect(rig.store.todayLogs.isEmpty && !rig.store.hasOfflineWrites)
        model.actions().water?()
        #expect(model.waterPresented)
    }

    @Test func pilotGrantAloneCanVetoButNeverAuthorize() {
        let rig = HydrationRig()
        let grant = Consent(policyVersion: "2026-12-17", grantedAt: rig.clock.now())
        rig.env.confirmedConsent = { grant }
        #expect(!rig.store.canLogFromDiary)
        rig.env.confirmedConsent = { nil }
        rig.env.hydrationGate = { _ in .policyUnknown }
        #expect(!rig.store.canLogFromDiary)
    }

    @Test func fuelRefreshFollowsOnlyTheVisiblePage() async throws {
        let rig = HydrationRig(online: false)
        let model = try waterModel(rig)
        let backdrop = try waterModel(rig)
        let refresh = DirectionLiveFuelRefresh()
        #expect(refresh.action() == nil)
        refresh.set(model, active: true)
        refresh.set(backdrop, active: false)
        let stale = try #require(refresh.action())
        refresh.set(model, active: false)
        await stale()
        #expect(!model.measured)
        refresh.set(model, active: true)
        model.waterPresented = true
        #expect(refresh.action() == nil)
        model.waterPresented = false
        model.busy = true
        #expect(refresh.action() == nil)
        model.busy = false
        let admitted = try #require(refresh.action())
        await admitted()
        #expect(model.measured && !backdrop.measured)
    }

    @Test func noDemoOrUnavailableScope() {
        let demo = AppEnvironment.test(flags: [.nutritionDiaryEnabled: true, .hydrationEnabled: true], demo: true)
        let off = AppEnvironment.test(flags: [.nutritionEnabled: false, .nutritionDiaryEnabled: false, .hydrationEnabled: false])
        #expect(Model.Scope(env: demo, zone: "UTC") == nil)
        #expect(Model.Scope(env: off, zone: "UTC") == nil)
    }

    @Test func neverPublishAnOldDayOrOnlyOnePage() throws {
        let day = try APIClient.jsonDecoder.decode(NutritionDaily.self, from: Data(NutritionDiaryFixtures.daily.utf8))
        let meal = try sample()
        #expect(!Model.matches(day, day: day.localDate, meals: [meal], offset: 1))
        #expect(!Model.matches(day, day: "2026-11-25", meals: [meal], offset: nil))
        #expect(!Model.matches(day, day: day.localDate, meals: [], offset: nil))
        #expect(Model.matches(day, day: day.localDate, meals: [meal], offset: nil))
    }

    @Test func groupsCountMealsKeepOtherAndNeverTreatUnknownAsZero() throws {
        let meals = try [sample("breakfast"), sample("breakfast"), sample("other"), sample("lunch", kcal: nil)]
        let grouped = Model.groups(meals)
        #expect(grouped[.breakfast]?.count == 2)
        #expect(grouped[.breakfast]?.foods == ["Apple"])
        #expect(grouped[.breakfast]?.kcal == 312)
        #expect(grouped[.other]?.count == 1)
        #expect(grouped[.lunch]?.count == 1 && grouped[.lunch]?.kcal == nil)
        let snackCount = try #require(grouped[.snack]?.count)
        #expect(snackCount == 0)
        let row = Model.mealRow(meals[0], locale: Locale(identifier: "de_DE"))
        #expect(row.items.count == 2 && row.items[0].contains("150 g") && row.energy.contains("156"))
    }

    @Test func incompleteTotalsAreNotCompleteAndZeroIntakeIsARealNumber() throws {
        let day = try APIClient.jsonDecoder.decode(NutritionDaily.self, from: Data(NutritionDiaryFixtures.daily.utf8))
        #expect(Model.nutrient(.energy, daily: day, target: 2200).actual == nil)
        #expect(Model.nutrient(.protein, daily: day, target: 120).actual == nil)
        let empty = NutritionDaily(localDate: day.localDate, mealCount: 0, itemCount: 0, nutrients: [:], scoreVersion: day.scoreVersion,
                                   nutritionScore: nil, qualityScore: nil, glucoseScore: nil, breakdown: day.breakdown,
                                   mealGlucoseScores: [], chrononutritionPenalty: 0, n2r: nil)
        #expect(Model.nutrient(.energy, daily: empty, target: 0).actual == 0)
        #expect(Model.nutrient(.energy, daily: empty, target: 0).remaining == nil)
    }

    @Test func goalsKeepRevisionAndUntouchedTargetsAndParseDecimalComma() throws {
        let original = NutritionGoals(revision: 7, targets: ["protein": 80, "sodium": 2000, "energy_kcal": 2200])
        let locale = Locale(identifier: "de_DE")
        let updated = try Model.targets(["protein": "82,5", "energy_kcal": ""], original: original, locale: locale)
        #expect(updated.revision == 7)
        #expect(updated.targets == ["sodium": 2000, "protein": 82.5])
        #expect(throws: NutritionInputError.invalidNumber) {
            _ = try Model.targets(["protein": "-1"], original: original, locale: locale)
        }
    }

    @Test func mealSuggestionUsesTheLocalClockAcrossTheDstBoundary() throws {
        let calendar = NutritionDay.calendar("Europe/Berlin")
        let breakfast = try #require(ISO8601DateFormatter().date(from: "2026-03-29T04:30:00Z"))
        let lunch = breakfast.addingTimeInterval(6 * 3600)
        #expect(Model.suggestedSlot(at: breakfast, calendar: calendar) == .breakfast)
        #expect(Model.suggestedSlot(at: lunch, calendar: calendar) == .lunch)
        #expect(Model.suggestedSlot(at: lunch.addingTimeInterval(3 * 3600), calendar: calendar) == .snack)
    }

    @Test func doubleTapAndUndoReferToOneNewDrinkOnly() async throws {
        let rig = HydrationRig()
        let existing = rig.log(volume: 1250)
        await rig.seed(logs: [existing])
        rig.env.connectivityMonitor.update(false)
        let model = try waterModel(rig)
        let now = ContinuousClock.now
        model.log(250, on: rig.today, at: now)
        model.log(250, on: rig.today, at: now.advanced(by: .milliseconds(150)))
        let id = try #require(model.drink?.id)
        #expect(rig.store.todayTotalMl == 1500 && rig.store.todayLogs.count == 2)
        let notice = try #require(model.waterNotice(locale: Locale(identifier: "de_DE")))
        #expect(notice.contains("250") && notice.contains("online"))
        #expect(model.actions().undo != nil && model.actions().retryWater == nil)
        model.undoDrink(existing.clientLogId)
        #expect(rig.store.todayTotalMl == 1500)
        model.undoDrink(id)
        #expect(rig.store.todayTotalMl == 1250 && rig.store.todayLogs.first?.clientLogId == existing.clientLogId)
    }

    @Test func staleDayAndWithdrawnConsentPreventDrinksButNotReads() throws {
        let rig = HydrationRig(online: false)
        let model = try waterModel(rig)
        model.log(250, on: "2001-01-01")
        #expect(rig.store.todayLogs.isEmpty)
        rig.env.hydrationGate = { write in write == .data ? .gate(.consentRequired) : nil }
        #expect(rig.store.canReadFromDiary && !rig.store.canLogFromDiary && rig.store.canUndoFromDiary)
        model.log(250, on: rig.today)
        #expect(rig.store.todayLogs.isEmpty)
    }

    @Test func localSaveRetryUsesTheOriginalDrinkID() async throws {
        let disk = HydrationDocumentStore()
        let rig = HydrationRig(online: false, persistence: disk)
        let model = try waterModel(rig)
        disk.refusesWrites = true
        model.log(250, on: rig.today)
        let id = try #require(model.drinkFailure)
        #expect(rig.store.diaryTotalMl == 0)
        disk.refusesWrites = false
        await model.retryWater()
        #expect(model.drinkFailure == nil)
        #expect(rig.store.diaryTotalMl == 250)
        #expect(rig.disk?.queue.map(\.write.logID) == [id])
        #expect(rig.store.todayTotalMl == 250)
    }
}
#endif
