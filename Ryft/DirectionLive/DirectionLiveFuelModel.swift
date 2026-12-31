import Foundation
import Observation

/// One presentation lifetime per account, flag combination and diary time zone. The diary and hydration store
/// remain the owners of the records. The screen only retains routing, drafts and the last local drink receipt.
@MainActor
@Observable
final class DirectionLiveFuelModel {
    struct Scope: Hashable {
        let changes: Int
        let account: String
        let zone: String
        let access: NutritionAccess
        let hydration: Bool

        @MainActor init?(env: AppEnvironment, zone: String) {
            guard env.showsNutritionTab, env.auth.isSignedIn, let account = env.auth.accountID,
                  !env.isDemo, !env.auth.isLeaving, !env.auth.isDeletingAccount else { return nil }
            self.account = account
            changes = env.auth.accountChanges
            self.zone = zone
            access = env.diaryAccess
            hydration = env.hydrationEnabled
        }
    }

    struct Editor: Identifiable {
        let id = UUID()
        let slot: FuelSlot
        let meal: NutritionMeal?
        let source: FuelEntryPoint
    }

    enum Page {
        case group(FuelSlot), score, quality, pending, goals
    }

    let scope: Scope
    let diary: NutritionDiaryModel?
    let overview: NutritionOverviewModel?
    let hydration: HydrationStore
    let env: AppEnvironment
    private let repository: Repository
    let calendar: Calendar
    private(set) var now: Date
    private(set) var refreshing = false
    private(set) var pageFailure = false
    private(set) var measured = false
    private var readID = UUID()
    private var followsToday = true
    private var revision = 0
    var balanceRequest: UUID?
    var entryRequest: UUID?
    var waterPresented = false
    var page: Page?
    var editor: Editor?
    var busy = false
    var failure: String?
    var goalReadID = UUID()
    var goals: NutritionGoals?
    var conflict = false
    var pendingRetry: ContinuousClock.Instant?
    var drink: Drink?
    var drinkFailure: UUID?
    var undoFailure = false
    var lastDrink: ContinuousClock.Instant?

    struct Drink {
        let id: UUID
        let amount: Int
        let day: String
    }

    init(scope: Scope, env: AppEnvironment, hydration: HydrationStore, coach: CoachBriefModel, repository: Repository) {
        self.scope = scope
        self.env = env
        self.hydration = hydration
        self.repository = repository
        calendar = NutritionDay.calendar(scope.zone)
        now = env.clock.now()
        let model = NutritionDiaryModel.forAccount(in: env, timezone: scope.zone, coach: coach, repository: repository)
        diary = model
        if let model, let api = model.api {
            overview = NutritionOverviewModel(model: model, api: api)
        } else {
            overview = nil
        }
    }

    var current: Bool { Scope(env: env, zone: scope.zone) == scope }
    var day: String { diary?.day ?? NutritionDay.key(now, timezone: scope.zone) }
    var date: Date { calendar.startOfDay(for: diary?.date ?? now) }
    var covered: Bool { page != nil || editor != nil || waterPresented }
    var pending: Bool { diary?.pending != nil || diary?.discardFailed == true }

    var dayReady: Bool {
        guard let diary else { return false }
        return measured && !pageFailure && !diary.diaryUnavailable
            && (diary.isOfflineSnapshot || (diary.online && !diary.dailyIsStale))
            && Self.matches(diary.daily, day: day, meals: diary.meals, offset: diary.nextOffset)
    }

    static func matches(_ daily: NutritionDaily?, day: String, meals: [NutritionMeal], offset: Int?) -> Bool {
        NutritionDiaryCache.matches(daily, day: day, meals: meals, offset: offset)
    }

    func move(_ date: Date) {
        guard current, !busy, !covered, let diary, calendar.startOfDay(for: date) <= calendar.startOfDay(for: env.clock.now()) else { return }
        let days = diary.daysTo(date)
        guard days != 0 else { return }
        diary.move(days)
        followsToday = calendar.isDate(date, inSameDayAs: env.clock.now())
        invalidateDay()
    }

    func tick() {
        guard current, !covered, !busy else { return }
        let today = env.clock.now()
        if !calendar.isDate(today, inSameDayAs: now), followsToday, let diary {
            let days = diary.daysTo(today)
            if days != 0 { diary.move(days) }
            invalidateDay()
        }
        now = today
    }

    private func invalidateDay() {
        readID = UUID()
        refreshing = false
        measured = false
        pageFailure = false
        failure = nil
        balanceRequest = nil
        entryRequest = nil
        if drinkFailure == nil { drink = nil }
    }

    func load(force: Bool = false, afterWrite: Bool = false, savedGoals: NutritionGoals? = nil) async {
        guard current, !Task.isCancelled, !refreshing || afterWrite || !env.connectivity.isOnline else { return }
        let id = UUID()
        let key = day
        readID = id
        refreshing = true
        defer { if readID == id { refreshing = false } }
        if diary?.writes != revision || afterWrite { overview?.dataChanged() }
        if afterWrite {
            await diary?.reload(savedGoals: savedGoals)
        } else {
            await diary?.load(force: force, allowOffline: true)
        }
        guard current, readID == id, key == day, !Task.isCancelled else { return }
        if let diary {
            revision = diary.writes
            var seen = Set<Int>()
            while let next = diary.nextOffset, diary.error == nil, !diary.loading, seen.insert(next).inserted {
                await diary.load(more: true, allowOffline: true)
                guard current, readID == id, key == day, !Task.isCancelled else { return }
            }
            pageFailure = !Self.matches(diary.daily, day: key, meals: diary.meals, offset: diary.nextOffset)
        }
        measured = true
        if env.connectivity.isOnline { await overview?.load(force: force) }
    }

    func refreshWater() async {
        guard current, scope.hydration, waterToday else { return }
        await hydration.refresh()
        guard current, !Task.isCancelled else { return }
        await hydration.refreshExternalWater()
    }

    static func nutrient(_ nutrient: NutritionNutrient, daily: NutritionDaily?, target: Double?) -> FuelAmount {
        let total = NutritionDayLayout.total(nutrient, in: daily)
        let valid = total?.completeForLoggedItems == true && total?.unit == nutrient.unit
        return FuelAmount(value: valid ? total?.knownSubtotal : nil, target: target)
    }

    static func groups(_ meals: [NutritionMeal]) -> [FuelSlot: FuelMealSummary] {
        var result: [FuelSlot: FuelMealSummary] = [:]
        for section in NutritionDayLayout.sections(meals: meals) {
            let slot = FuelSlot(rawValue: section.type.rawValue) ?? .other
            let energy = section.energy
            let correctUnits = section.meals.allSatisfy { meal in
                meal.items.allSatisfy { $0.nutrients[NutritionNutrient.energy.rawValue]?.unit == NutritionNutrient.energy.unit }
            }
            var seen = Set<String>()
            let names = section.meals.flatMap { $0.items.map(\.foodName) }.filter { !$0.isEmpty && seen.insert($0).inserted }
            result[slot] = FuelMealSummary(count: section.meals.count,
                                           kcal: correctUnits && energy?.complete == true ? energy?.kcal : nil,
                                           foods: Array(names.prefix(3)))
        }
        return result
    }

    func data(locale: Locale) -> FuelHomeData {
        let ready = dayReady
        let available = diary != nil && diary?.diaryUnavailable == false && !pageFailure
        let status: FuelHomeData.State = if ready || (!available && waterToday && hydration.canReadFromDiary) {
            .ready
        } else if !measured && (diary != nil || scope.hydration) {
            .loading
        } else {
            .failed
        }
        var result = FuelHomeData(day: date, today: now, calendar: calendar, state: status)
        result.diary = available
        result.readOnly = env.diaryWritesPaused
        result.waterReadOnly = env.waterWritesPaused
        result.mealConsent = available && env.canReviewFuelConsent(water: false)
        result.waterConsent = scope.hydration && waterToday && env.canReviewFuelConsent(water: true)
        if scope.hydration, waterToday, let draft = hydration.waterDrafts.first,
           let time = DateParsing.rfc3339(draft.loggedAt) {
            let format = Date.FormatStyle(date: .numeric, time: .shortened, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            let when = time.formatted(format)
            result.waterDraft = "\(Double(draft.volumeMl).formatted(.number.served(digits: 0).locale(locale))) ml · \(when)"
            result.canSaveWaterDraft = canLogWater && env.confirmedConsent() != nil
        }
        result.busy = busy
        result.pending = pending
        result.balanceRequest = balanceRequest
        result.entryRequest = entryRequest
        if ready, let diary, let daily = diary.daily {
            func amount(_ key: NutritionNutrient) -> FuelAmount {
                Self.nutrient(key, daily: daily, target: diary.isOfflineSnapshot ? nil : overview?.target(for: key))
            }
            result.energy = amount(.energy)
            result.carbs = amount(.carbs)
            result.protein = amount(.protein)
            result.fat = amount(.fat)
            result.meals = Self.groups(diary.meals)
            if !diary.isOfflineSnapshot, env.reads.ownsRecord, let score = repository.latestScore(day),
               score.day == day, let kcal = score.activeKcal, kcal >= 0 {
                result.activeEnergy = Double(kcal)
            }
            if daily.itemCount > 0, result.energy.actual == nil {
                result.notice = DirectionUnwiredNotice.localized("fuel_live_partial", locale: locale)
            }
        }
        if pageFailure { result.notice = DirectionUnwiredNotice.localized("fuel_home_failed", locale: locale) }
        if let error = diary?.error, diary?.isOfflineSnapshot != true { result.notice = error }
        if let message = waterNotice(locale: locale) {
            result.notice = [result.notice, message].compactMap { $0 }.joined(separator: "\n")
        }
        if ready, let date = diary?.savedAt {
            let notice = DirectionUnwiredNotice.localized("fuel_live_cached", locale: locale)
            let stamp = date.formatted(.dateTime.day().month().year().hour().minute().locale(locale))
            result.notice = [notice + " " + stamp, result.notice].compactMap { $0 }.joined(separator: " · ")
        }
        if waterToday, hydration.canReadFromDiary {
            let guide = HydrationDashboardPresentation(totalMl: hydration.diaryTotalMl, healthMl: hydration.todayHealthMl,
                                                        goal: hydration.goal(for: day))
            result.water = FuelAmount(value: Double(guide.totalMl), target: Double(guide.goal.goalMl))
            result.waterGuide = [guide.guideText(locale: locale), guide.trainingText(locale: locale), guide.healthText(locale: locale)]
                .compactMap { $0 }.joined(separator: " · ")
        }
        return result
    }
}
