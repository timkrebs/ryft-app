import Foundation
import Observation

/// Short-lived reads for a single open diary. The signed-in account is checked before every use.
struct NutritionReadCache<Key: Hashable, Value> {
    private var entries: [Key: (value: Value, at: Date)] = [:]
    let lifetime: TimeInterval
    let capacity: Int

    /// Explicit: Swift 6.2 (Xcode 26) makes the memberwise init private because of `entries` (docs/CI.md → Free runner).
    init(lifetime: TimeInterval, capacity: Int) {
        self.lifetime = lifetime
        self.capacity = capacity
    }

    func value(for key: Key, at now: Date) -> Value? {
        guard let entry = entries[key], (0..<lifetime).contains(now.timeIntervalSince(entry.at)) else { return nil }
        return entry.value
    }

    mutating func insert(_ value: Value, for key: Key, at now: Date) {
        entries[key] = (value, now)
        if entries.count > capacity, let oldest = entries.min(by: { $0.value.at < $1.value.at })?.key {
            entries.removeValue(forKey: oldest)
        }
    }

    func freshValues(at now: Date, matching predicate: (Key) -> Bool) -> [Value] {
        entries.sorted { $0.value.at > $1.value.at }.compactMap { key, _ in
            predicate(key) ? value(for: key, at: now) : nil
        }
    }

    mutating func clear() { entries.removeAll(keepingCapacity: true) }
}

enum NutritionDay {
    static func calendar(_ timezone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timezone) ?? .current
        return calendar
    }

    static func key(_ date: Date, timezone: String) -> String {
        let parts = calendar(timezone).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

enum NutritionInputError: LocalizedError, Equatable {
    case diaryReadOnly, mealPolicyUnavailable, invalidBarcode
    case invalidNumber, invalidGlucoseFile, glucoseConsent, mealConsent, invalidMeal, pendingMeal, discardFailed, storage, offline

    var errorDescription: String? {
        switch self {
        case .invalidNumber: String(localized: "Enter valid numbers in the selected units.")
        case .invalidBarcode: String(localized: "Check the barcode digits.")
        case .invalidGlucoseFile: String(localized: "Use a CSV with 1–500 unique readings and the headers timestamp,glucose_mg_dl.")
        case .mealPolicyUnavailable: String(localized: "fuel_policy_unavailable", table: "Direction")
        case .diaryReadOnly: String(localized: "fuel_read_only_meals", table: "Direction")
        case .glucoseConsent, .mealConsent: String(localized: "RYFT needs your consent first.")
        case .invalidMeal: String(localized: "Add at least one food and review its quantity before saving.")
        case .pendingMeal: String(localized: "Finish or discard your pending meal before saving a new one.")
        case .discardFailed: String(localized: "Couldn't discard this draft. It won't be sent.")
        case .storage: String(localized: "RYFT couldn't save this meal draft on the device.")
        case .offline: String(localized: "You're offline. Connect to the internet to update Nutrition.")
        }
    }
}

enum NutritionNumbers {
    /// Empty inputs are unknown. A nonempty invalid value stays visible for correction on save.
    static func parse(_ text: String, in limits: ClosedRange<Double>, locale: Locale = .current) throws -> Double? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        let decimal = locale.decimalSeparator ?? "."
        let parts = value.components(separatedBy: decimal)
        guard parts.count <= 2, let n = Double(parts.joined(separator: ".")),
              value.replacingOccurrences(of: decimal, with: "").allSatisfy({ $0.isASCII && ($0.isNumber || $0 == "-") }),
              n.isFinite, limits.contains(n) else { throw NutritionInputError.invalidNumber }
        return n
    }
}

enum NutritionGlucoseCSV {
    static let maximumBytes = 96_000

    static func parse(_ data: Data) throws -> NutritionGlucoseBatch {
        guard data.count <= maximumBytes, let text = String(data: data, encoding: .utf8) else {
            throw NutritionInputError.invalidGlucoseFile
        }
        let lines = text.split(whereSeparator: \.isNewline)
        guard let header = lines.first, header.trimmingCharacters(in: CharacterSet(charactersIn: "\u{FEFF}"))
            == "timestamp,glucose_mg_dl", (2...501).contains(lines.count) else { throw NutritionInputError.invalidGlucoseFile }
        let iso = ISO8601DateFormatter()
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var timestamps = Set<Int64>()
        let readings: [NutritionGlucoseReading] = try lines.dropFirst().map { line in
            let pair = line.split(separator: ",", omittingEmptySubsequences: false).map {
                $0.trimmingCharacters(in: .whitespaces)
            }
            guard pair.count == 2, let at = iso.date(from: pair[0]) ?? fractional.date(from: pair[0]),
                  let amount = Double(pair[1]), amount.isFinite, amount > 0, amount <= 10_000,
                  (1900...2200).contains(Calendar(identifier: .gregorian).component(.year, from: at)),
                  timestamps.insert(Int64(at.timeIntervalSince1970.rounded(.down))).inserted else {
                throw NutritionInputError.invalidGlucoseFile
            }
            return NutritionGlucoseReading(timestamp: at, glucoseMgDl: amount)
        }
        return NutritionGlucoseBatch(samples: readings)
    }

    static func read(_ url: URL) throws -> NutritionGlucoseBatch {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        return try parse(file.read(upToCount: maximumBytes + 1) ?? Data())
    }
}

struct NutritionCatalogLocale {
    let language: String
    let market: String?

    init(locale: Locale = .current, appLanguage: String? = Bundle.main.preferredLocalizations.first) {
        language = APIClient.languageCode(appLanguage ?? locale.identifier)
        let region = locale.region?.identifier
        if language == "de", region.map({ ["DE", "AT", "CH"].contains($0) }) != true {
            market = "DE"
        } else {
            market = region
        }
    }
}

struct NutritionDraftItem: Identifiable {
    var id = UUID()
    let name: String
    let inputMethod: String
    let portionLabel: String?
    let gramsPerUnit: Double?
    let millilitersPerUnit: Double?
    var selection: NutritionMealSelection
    /// Local, never sent (not part of `request`): how this item was added in this editor session, for
    /// `nutrition_food_logged`. nil for a row loaded from a saved meal.
    var logContext: NutritionLogContext?

    // Advisory only. The API calculates the saved meal. Missing values never contribute zero.
    private var energyPerUnit: Double?

    mutating func previewEnergy(_ kcal: Double?) {
        guard let kcal, kcal.isFinite, kcal >= 0, let quantity = selection.quantity, quantity > 0 else { return }
        energyPerUnit = kcal / quantity
    }

    var estimatedEnergy: Double? {
        guard let energyPerUnit, let quantity = selection.quantity else { return nil }
        let energy = energyPerUnit * quantity
        return energy.isFinite && energy >= 0 ? energy : nil
    }

    static func estimatedTotal(_ items: [NutritionDraftItem]) -> Double? {
        guard !items.isEmpty else { return nil }
        var total = 0.0
        for item in items {
            guard let value = item.estimatedEnergy else { return nil }
            total += value
        }
        return total.isFinite ? total : nil
    }

    init(name: String, inputMethod: String, selection: NutritionMealSelection,
         portionLabel: String? = nil, weightG: Double? = nil, volumeMl: Double? = nil) {
        self.name = name
        self.inputMethod = inputMethod
        self.selection = selection
        self.portionLabel = portionLabel
        if let quantity = selection.quantity, quantity > 0, selection.unit == "portion" || selection.unit == "serving" {
            gramsPerUnit = weightG.map { $0 / quantity }
            millilitersPerUnit = volumeMl.map { $0 / quantity }
        } else {
            gramsPerUnit = nil
            millilitersPerUnit = nil
        }
    }

    init(_ saved: NutritionMealItem) {
        self.init(name: saved.foodName, inputMethod: "manual_entry",
                  selection: NutritionMealSelection(itemId: saved.id, foodId: saved.foodId, quantity: saved.quantity,
                                                    unit: saved.unit, portionId: saved.portionId),
                  portionLabel: saved.portionLabel ?? saved.portionShortLabel, weightG: saved.weightG, volumeMl: saved.volumeMl)
        if let energy = saved.nutrients[NutritionNutrient.energy.rawValue], energy.unit == "kcal" { previewEnergy(energy.amount) }
    }

    var request: NutritionMealSelection {
        if let saved = selection.itemId { return NutritionMealSelection(itemId: saved) }
        return selection
    }

    var displayUnit: String {
        if let portionLabel { return portionLabel }
        switch selection.unit {
        case "portion", "serving": return String(localized: "Portion")
        case "ml": return "mL"
        default: return selection.unit ?? ""
        }
    }
}

enum NutritionNutrient: String, CaseIterable, Identifiable {
    case energy = "energy_kcal"
    case protein
    case carbs = "carbohydrates"
    case fat, fiber, water
    case sodium
    case sugars = "total_sugar"
    case addedSugar = "added_sugar"
    case satFat = "saturated_fat"
    case transFat = "trans_fat"
    case monoFat = "monounsaturated_fat"
    case polyFat = "polyunsaturated_fat"
    case caffeine, alcohol, epa, dha

    var id: Self { self }

    static let main: [Self] = [.energy, .protein, .carbs, .fat, .fiber, .water]
    var unit: String {
        switch self {
        case .energy: "kcal"
        case .sodium, .caffeine: "mg"
        default: "g"
        }
    }

    var title: String {
        switch self {
        case .energy: String(localized: "Energy")
        case .protein: String(localized: "Protein")
        case .carbs: String(localized: "Carbohydrates")
        case .fat: String(localized: "Fat")
        case .fiber: String(localized: "Fiber")
        case .water: String(localized: "Water")
        case .sodium: String(localized: "Sodium")
        case .sugars: String(localized: "Total sugars")
        case .addedSugar: String(localized: "Added sugar")
        case .satFat: String(localized: "Saturated fat")
        case .transFat: String(localized: "Trans fat")
        case .monoFat: String(localized: "Monounsaturated fat")
        case .polyFat: String(localized: "Polyunsaturated fat")
        case .caffeine: String(localized: "Caffeine")
        case .alcohol: String(localized: "Alcohol")
        case .epa: "EPA"
        case .dha: "DHA"
        }
    }

    /// USDA's importer stores carbohydrates as `carbohydrates_total`; other sources use `carbohydrates`.
    static let carbohydratesTotal = "carbohydrates_total"

    /// A catalog nutrient's code, with the USDA carbohydrate alias.
    init?(catalogCode code: String) {
        if code == Self.carbohydratesTotal { self = .carbs } else { self.init(rawValue: code) }
    }

    func total(in totals: [String: NutritionTotal]) -> NutritionTotal? {
        totals[rawValue] ?? (self == .carbs ? totals[Self.carbohydratesTotal] : nil)
    }
}

@MainActor
@Observable
final class NutritionDiaryModel {
    private struct DayRead {
        let daily: NutritionDaily
        let firstPage: NutritionMealPage
        let scope: NutritionDiaryCache.Scope?
    }

    let api: APIClient?
    let timezone: String
    let account: String?
    @ObservationIgnored private let env: AppEnvironment?
    private let binding: AccountBinding?
    private let coachBrief: CoachBriefModel?
    private let repository: Repository?
    private(set) var date: Date
    private let storeEpoch: Int?
    private var snapshotDate: Date?
    var isReadOnly: Bool { env?.diaryWritesPaused == true }

    func requireMealWrite() throws {
        try needsCurrentAccount()
        guard !isReadOnly else { throw NutritionInputError.diaryReadOnly }
    }

    var savedAt: Date? { isOfflineSnapshot ? snapshotDate : nil }
    private var selectedDaily: NutritionDaily?
    private var selectedMeals: [NutritionMeal] = []
    private var snapshot: NutritionDiaryCache.Scope?
    private var firstPageScope: NutritionDiaryCache.Scope?
    private var cacheScope: NutritionDiaryCache.Scope? {
        guard let env, hasCurrentAccount, let account, storeEpoch == env.persistence.epoch.current else { return nil }
        return env.mealOutbox.diaryCache.scope(env, account: account, timezone: timezone)
    }

    var offlineFoodScope: NutritionDiaryCache.Scope? {
        guard !isReadOnly, !online, !diaryUnavailable, pending == nil, let env, env.nutritionDiaryGate() == nil else { return nil }
        return cacheScope
    }

    func offlineDiaryFoods() -> [FuelOfflineFood] {
        guard let scope = offlineFoodScope, let env else { return [] }
        return env.mealOutbox.diaryCache.reusableFoods(for: scope, in: env)
    }

    /// The API's barcode summaries can lack quantities. A recent, scoped name may
    /// be read without inventing a portion or granting permission to write.
    func offlineBarcodeSummary(code: String, locale: NutritionCatalogLocale) -> NutritionFoodMatch? {
        guard !online, !diaryUnavailable, pending == nil, let env, env.nutritionDiaryGate() == nil,
              let scope = cacheScope, scope == catalogReadScope,
              let key = BarcodeKey(code, market: locale.market) else { return nil }
        guard let result = barcodes.value(for: key, at: now), result.matches.count == 1,
              !result.truncated, !result.conflicted else { return nil }
        return result.matches.first
    }

    func offlineCatalogFoods(code: String?, locale: NutritionCatalogLocale) -> [FuelOfflineFood] {
        guard let scope = offlineFoodScope, scope == catalogReadScope else { return [] }
        if let code {
            guard let match = offlineBarcodeSummary(code: code, locale: locale), let food = FuelOfflineFood(match) else { return [] }
            return [food]
        }
        let pages = searches.freshValues(at: now) { $0.language == locale.language && $0.market == locale.market }
        return pages.flatMap { $0.foods }.filter { $0.favorited == true }.compactMap(FuelOfflineFood.init)
    }

    var canRestoreSnapshot: Bool { !online && cacheScope != nil }
    var isOfflineSnapshot: Bool { snapshot != nil && snapshot == cacheScope && !online }
    private(set) var daily: NutritionDaily? {
        get { snapshot == nil || isOfflineSnapshot ? selectedDaily : nil }
        set { selectedDaily = newValue }
    }
    private(set) var meals: [NutritionMeal] {
        get { snapshot == nil || isOfflineSnapshot ? selectedMeals : [] }
        set { selectedMeals = newValue }
    }
    private(set) var nextOffset: Int?
    var pending: NutritionMealWrite? {
        guard let env, let account, hasCurrentAccount else { return nil }
        return env.mealOutbox.pending(account, in: env)
    }
    /// Presentation only. An explicit resubmission still goes through every outbox and server check.
    var pendingNeedsConsent: Bool {
        guard let env, pending != nil, !isReadOnly else { return false }
        return env.consentWithdrawn || env.nutritionDiaryGate() == .gate(.consentRequired) || env.confirmedConsent() == nil
    }

    var pendingNeedsResubmission: Bool {
        guard hasCurrentAccount, let env, let account else { return false }
        return env.mealOutbox.needsResubmission(account, in: env)
    }
    var discardFailed: Bool {
        guard hasCurrentAccount, let env, let account else { return false }
        return env.mealOutbox.discardFailed(account, in: env)
    }
    func retryDiscard() {
        guard hasCurrentAccount, let env, let account else { return }
        env.mealOutbox.retryDiscard(account, in: env)
    }
    var sendingPending: Bool {
        guard let env, let binding, let pending else { return false }
        return env.mealOutbox.isSending(pending, owner: binding)
    }
    var pendingDispatched: Bool {
        guard let env, let binding, let pending else { return false }
        return env.mealOutbox.isDispatched(pending, owner: binding)
    }
    private(set) var loading = false
    private(set) var saving = false
    private(set) var error: String?
    private(set) var diaryUnavailable = false
    private var foodShelf = FuelFoodShelf()
    private var shelfEpoch: Int?

    var sessionFoods: [NutritionFoodMatch] {
        guard let env, hasCurrentAccount, storeEpoch == env.persistence.epoch.current,
              !env.consentWithdrawn, env.nutritionDiaryGate() == nil,
              shelfEpoch == env.consent.withdrawalRevision else { return [] }
        return foodShelf.known
    }

    private func updateShelf(_ record: (inout FuelFoodShelf) -> Void) {
        guard let env, hasCurrentAccount, storeEpoch == env.persistence.epoch.current,
              !env.consentWithdrawn, env.nutritionDiaryGate() == nil else { return }
        if shelfEpoch != env.consent.withdrawalRevision {
            shelfEpoch = env.consent.withdrawalRevision
            foodShelf = FuelFoodShelf()
        }
        record(&foodShelf)
    }

    var recentFoods: [NutritionFoodMatch] {
        guard hasCurrentAccount, !dailyIsStale, let scope = cacheScope, firstPageScope == scope else { return [] }
        var entries = meals
        let calendar = NutritionDay.calendar(timezone)
        for offset in 1...6 {
            guard let prior = calendar.date(byAdding: .day, value: -offset, to: date),
                  let read = days.value(for: NutritionDay.key(prior, timezone: timezone), at: now),
                  read.scope == scope else { continue }
            entries += read.firstPage.meals
        }
        return FuelFoodShelf.recent(entries)
    }

    static var unavailableMessage: String {
        String(localized: "Nutrition isn't available for this account yet.",
               comment: "Empty state of the Nutrition tab when the account cannot use Nutrition.")
    }

    var canLogMeal: Bool { api != nil && pending == nil && !diaryUnavailable }
    /// Bumped by every `reload()`, the one path every Nutrition write takes afterwards (a meal saved, deleted or
    /// retried, Coaching's suggested meal, targets and settings). Reads derived from the same data watch it.
    private(set) var writes = 0
    /// `daily` predates the last write: its reload hasn't landed (or failed). Fresher totals win over it.
    private(set) var dailyIsStale = false
    struct SavedGoals {
        /// `writes` after the save's `reload(savedGoals:)`: goals reads that started before it are older.
        let writes: Int
        let targets: [String: Double]
    }

    /// The targets the last goals write returned (`PUT /v1/nutrition/goals`).
    private(set) var savedGoals: SavedGoals?
    @ObservationIgnored private var readID = UUID()
    @ObservationIgnored private var days = NutritionReadCache<String, DayRead>(lifetime: 120, capacity: 7)
    @ObservationIgnored private var barcodes = NutritionReadCache<BarcodeKey, NutritionBarcodeResult>(lifetime: 120, capacity: 24)
    @ObservationIgnored private var searches = NutritionReadCache<NutritionFoodSearch, NutritionFoodSearchPage>(lifetime: 120, capacity: 24)
    /// The catalog returns a left-padded GTIN-14. Keep the digits as entered for the actual request.
    private struct BarcodeKey: Hashable {
        let gtin: String
        let market: String?

        init?(_ code: String, market: String?) {
            guard FuelBarcodeCheck.valid(code) else { return nil }
            gtin = String(repeating: "0", count: 14 - code.utf8.count) + code
            self.market = market
        }
    }

    private struct FoodDetailKey: Hashable {
        let id: UUID
        let language: String
    }

    @ObservationIgnored private var foods = NutritionReadCache<FoodDetailKey, NutritionFoodDetail>(lifetime: 300, capacity: 20)
    @ObservationIgnored private var catalogGeneration = 0

    init(env: AppEnvironment, api: APIClient, account: String, timezone: String, coachBrief: CoachBriefModel? = nil,
         repository: Repository? = nil) {
        self.env = env
        self.api = api
        self.account = account
        self.timezone = timezone
        self.coachBrief = coachBrief
        self.repository = repository
        binding = AccountBinding(env)
        storeEpoch = env.persistence.epoch.current
        date = env.clock.now()
    }

    #if DEBUG
    init(preview: NutritionDaily?, meals: [NutritionMeal] = []) {
        env = nil
        api = nil
        account = nil
        binding = nil
        storeEpoch = nil
        coachBrief = nil
        repository = nil
        timezone = TimeZone.current.identifier
        date = .now
        daily = preview
        self.meals = meals
    }
    #endif

    var day: String { NutritionDay.key(date, timezone: timezone) }
    var canAdvance: Bool {
        day < NutritionDay.key(env?.clock.now() ?? .now, timezone: timezone)
    }

    var online: Bool { env?.connectivity.isOnline ?? true }
    private var now: Date { env?.clock.now() ?? .now }
    var currentDate: Date { now }
    var accountChanges: Int? { env?.auth.accountChanges }

    func daysTo(_ destination: Date) -> Int {
        let calendar = NutritionDay.calendar(timezone)
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: date),
                                       to: calendar.startOfDay(for: destination)).day ?? 0
    }

    var hasSignedInAccount: Bool {
        guard let env, let account else { return false }
        return env.auth.accountID == account && !env.isDemo && binding?.isCurrent(in: env) == true
    }
    var hasCurrentAccount: Bool {
        guard let env else { return false }
        return hasSignedInAccount && env.diaryAccess != .unavailable
    }
    var hasFullAccess: Bool { hasSignedInAccount && env?.flags.nutritionAccess == .full }

    func move(_ days: Int) {
        guard days < 0 || canAdvance else { return }
        guard let next = NutritionDay.calendar(timezone).date(byAdding: .day, value: days, to: date) else { return }
        readID = UUID()
        date = next
        snapshot = nil
        firstPageScope = nil
        daily = nil
        dailyIsStale = false
        meals = []
        nextOffset = nil
        error = nil
        loading = false
    }

    /// After every Nutrition write; a goals write passes what the server returned, so the targets shown are the new
    /// ones even if the next goals read fails.
    func reload(savedGoals goals: NutritionGoals? = nil) async {
        if let env, let account, hasSignedInAccount { env.mealOutbox.diaryCache.invalidate(env, account: account) }
        refreshCoachAfterWrite()
        writes += 1
        if let goals { savedGoals = SavedGoals(writes: writes, targets: goals.targets) }
        if daily != nil { dailyIsStale = true }
        days.clear()
        readID = UUID()
        loading = false
        await load()
    }

    func refreshCoachAfterWrite() {
        guard let env, binding?.isCurrent(in: env) == true else { return }
        coachBrief?.refreshAfterNutritionWrite(at: now)
    }

    func refreshCoachBrief(scoresUpdatedAt: Date?) async {
        guard let env, binding?.isCurrent(in: env) == true else { return }
        await coachBrief?.load(userInitiated: true, scoresUpdatedAt: scoresUpdatedAt)
    }

    /// Only screens that explicitly label snapshots and disable editing may opt into offline reads.
    func load(more: Bool = false, force: Bool = false, allowOffline: Bool = false) async {
        guard let api, hasCurrentAccount, let env else { return }
        let scope = cacheScope
        if !online, allowOffline {
            restoreSnapshot(scope, in: env)
            return
        }
        guard !loading else { return }
        if snapshot != nil {
            daily = nil
            meals = []
            snapshot = nil
        }
        if online, !more, !force, let cached = days.value(for: day, at: now), scope == cached.scope {
            if daily == nil { show(cached) }
            error = diaryUnavailable ? Self.unavailableMessage : nil
            return
        }
        let offset = more ? nextOffset : 0
        guard let offset else { return }
        let id = UUID()
        readID = id
        loading = true
        error = nil
        defer { if readID == id { loading = false } }
        do {
            guard online else { throw NutritionInputError.offline }
            if more {
                let page = try await api.nutritionMeals(day: day, offset: offset)
                try needsCurrentAccount()
                guard readID == id else { return }
                guard scope == firstPageScope, scope == cacheScope else {
                    dailyIsStale = true
                    nextOffset = nil
                    return
                }
                let seen = Set(meals.map(\.id))
                meals += page.meals.filter { !seen.contains($0.id) }
                nextOffset = page.nextOffset
                persist(scope, in: env)
                return
            }
            let selectedDay = day
            async let totals = api.nutritionDay(selectedDay)
            async let list = api.nutritionMeals(day: selectedDay)
            let (newTotals, page) = try await (totals, list)
            try needsCurrentAccount()
            guard readID == id else { return }
            guard scope == cacheScope else {
                dailyIsStale = true
                return
            }
            let read = DayRead(daily: newTotals, firstPage: page, scope: scope)
            days.insert(read, for: selectedDay, at: now)
            show(read)
            diaryUnavailable = false
            persist(scope, in: env)
        } catch {
            guard readID == id, hasCurrentAccount, !error.isCancellation else { return }
            if let status = (error as? APIError)?.status, [401, 403, 404].contains(status), let account {
                env.mealOutbox.diaryCache.invalidate(env, account: account)
                days.clear()
                dailyIsStale = true
            }
            if error.isEndpointMissing, (error as? APIError)?.code == nil {
                diaryUnavailable = true
                dailyIsStale = daily != nil
                self.error = Self.unavailableMessage
            } else {
                self.error = error.localizedDescription
            }
        }
    }

    private func restoreSnapshot(_ scope: NutritionDiaryCache.Scope?, in env: AppEnvironment) {
        readID = UUID()
        loading = false
        days.clear()
        firstPageScope = nil
        nextOffset = nil
        snapshot = nil
        daily = nil
        meals = []
        dailyIsStale = true
        error = NutritionInputError.offline.localizedDescription
        guard !diaryUnavailable, let scope, let saved = env.mealOutbox.diaryCache.read(day, for: scope, in: env) else { return }
        daily = saved.0
        meals = saved.1
        snapshotDate = saved.2
        snapshot = scope
    }

    private func persist(_ scope: NutritionDiaryCache.Scope?, in env: AppEnvironment) {
        guard let scope, scope == cacheScope, let daily, nextOffset == nil, !dailyIsStale else { return }
        env.mealOutbox.diaryCache.save(daily, meals: meals, day: day, offset: nextOffset, for: scope, in: env)
    }

    private func show(_ read: DayRead) {
        firstPageScope = read.scope
        daily = read.daily
        dailyIsStale = false
        meals = read.firstPage.meals
        nextOffset = read.firstPage.nextOffset
    }

    /// Short-lived, in this diary only. An unknown or ambiguous code always gets a fresh lookup.
    @ObservationIgnored private var catalogReadScope: NutritionDiaryCache.Scope?

    private func prepareCatalogRead() {
        let scope = cacheScope
        if catalogReadScope != scope {
            catalogUsageChanged()
            catalogReadScope = scope
        }
    }

    func barcode(_ query: NutritionBarcodeQuery) async throws -> NutritionBarcodeResult {
        try needsCurrentAccount()
        guard online, let api else { throw NutritionInputError.offline }
        guard let key = BarcodeKey(query.barcode, market: query.market) else { throw NutritionInputError.invalidBarcode }
        prepareCatalogRead()
        if let cached = barcodes.value(for: key, at: now) { return cached }
        let generation = catalogGeneration
        let result = try await api.lookupNutritionBarcode(query)
        try needsCurrentAccount()
        guard generation == catalogGeneration, catalogReadScope == cacheScope else { throw CancellationError() }
        guard result.gtin == key.gtin else { throw URLError(.cannotParseResponse) }
        if result.matches.count == 1, !result.conflicted, !result.truncated {
            barcodes.insert(result, for: key, at: now)
        }
        return result
    }

    func searchFoods(_ query: NutritionFoodSearch) async throws -> NutritionFoodSearchPage {
        try needsCurrentAccount()
        guard online, let api else { throw NutritionInputError.offline }
        prepareCatalogRead()
        if let cached = searches.value(for: query, at: now) { return cached }
        let generation = catalogGeneration
        let page = try await api.searchNutritionFoods(query)
        try needsCurrentAccount()
        guard generation == catalogGeneration, catalogReadScope == cacheScope else { throw CancellationError() }
        searches.insert(page, for: query, at: now)
        updateShelf { shelf in for hit in page.foods.reversed() { shelf.record(hit) } }
        return page
    }

    func foodDetail(_ id: UUID, language: String = APIClient.acceptLanguage) async throws -> NutritionFoodDetail {
        try needsCurrentAccount()
        prepareCatalogRead()
        let key = FoodDetailKey(id: id, language: language)
        if let cached = foods.value(for: key, at: now) { return cached }
        guard online, let api else { throw NutritionInputError.offline }
        let generation = catalogGeneration
        let detail = try await api.nutritionFood(id: id, language: language)
        try needsCurrentAccount()
        guard generation == catalogGeneration, catalogReadScope == cacheScope else { throw CancellationError() }
        foods.insert(detail, for: key, at: now)
        updateShelf { $0.record(detail) }
        return detail
    }

    func addedFood(_ food: NutritionFoodDetail) {
        guard hasCurrentAccount else { return }
        catalogUsageChanged()
        catalogReadScope = cacheScope
        updateShelf { $0.record(food) }
        foods.insert(food, for: FoodDetailKey(id: food.id, language: APIClient.acceptLanguage), at: now)
    }

    func catalogUsageChanged() {
        guard hasCurrentAccount else { return }
        catalogGeneration += 1
        barcodes.clear()
        searches.clear()
        foods.clear()
    }

    func setFavorite(_ enabled: Bool, foodID: UUID) async throws {
        if enabled { try requireMealWrite() } else { try needsCurrentAccount() }
        guard online, let env, let api else { throw NutritionInputError.offline }
        let owner = AccountBinding(env)
        let epoch = env.consent.withdrawalRevision
        try await env.auth.withBoundAccount(owner) {
            try await api.setNutritionFoodFavorite(id: foodID, favorite: enabled)
        }
        try needsCurrentAccount()
        catalogUsageChanged()
        guard epoch == env.consent.withdrawalRevision else { throw CancellationError() }
    }

    func recordFavorite(_ enabled: Bool, for food: NutritionFoodDetail) {
        guard hasCurrentAccount else { return }
        updateShelf { $0.record(food, favorite: enabled) }
    }

    func showError(_ failure: Error) {
        if !failure.isCancellation { error = failure.localizedDescription }
    }

    func needsCurrentAccount() throws {
        try Task.checkCancellation()
        guard hasCurrentAccount else { throw CancellationError() }
    }

    func needsFullAccess() throws {
        try Task.checkCancellation()
        guard hasFullAccess else { throw CancellationError() }
    }

    func uploadGlucoseBatch(_ batch: NutritionGlucoseBatch) async throws {
        try needsFullAccess()
        guard let api, let env, let binding, let repository else { throw CancellationError() }
        guard online else { throw NutritionInputError.offline }
        try await env.auth.withBoundAccount(binding) {
            guard let config = try await env.consent.fetchConfig(),
                  config.flags[FeatureFlag.nutritionEnabled.rawValue] == true else { throw CancellationError() }
            try needsFullAccess()
            let began = env.clock.now()
            guard let policy = config.privacyPolicyVersion, try await repository.readUserBack(since: began) else {
                throw NutritionInputError.glucoseConsent
            }
            // A profile write can supersede an account response without refreshing its confirmed consent.
            if repository.confirmedConsentRecord().map({ $0.askedAt >= began }) != true {
                guard try await repository.readUserBack(since: began) else { throw NutritionInputError.glucoseConsent }
            }
            guard let grant = currentGlucoseGrant(in: env, since: began), grant.policyVersion == policy else {
                throw NutritionInputError.glucoseConsent
            }
            try await api.uploadNutritionGlucose(batch) { @MainActor in
                try self.needsFullAccess()
                guard self.currentGlucoseGrant(in: env, since: began) == grant else { throw NutritionInputError.glucoseConsent }
            }
        }
    }

    private func currentGlucoseGrant(in env: AppEnvironment, since began: Date) -> Consent? {
        let consent = env.consent
        guard consent.isPolicyFresh(at: env.clock.now()), let latest = consent.latestPolicyVersion,
              !consent.withdrawalInFlight, consent.withdrawnAt == nil, consent.withdrawalUnresolvedSince == nil,
              !consent.refusals.contains(.consentRequired),
              let record = repository?.confirmedConsentRecord(), record.askedAt >= began,
              let grant = record.consent, grant.policyVersion == latest else { return nil }
        return grant
    }

    func needsSignedInAccount() throws {
        try Task.checkCancellation()
        guard hasSignedInAccount else { throw CancellationError() }
    }

    func create(_ meal: NutritionMealWrite) async throws -> NutritionMeal {
        try requireMealWrite()
        guard !saving, let api, let env, let binding, let account else { throw CancellationError() }
        saving = true
        defer { saving = false }
        let saved = try await env.mealOutbox.save(meal, account: account, api: api, env: env, owner: binding)
        try needsCurrentAccount()
        catalogUsageChanged()
        return saved
    }

    /// A PATCH whose response was lost can still advance the revision. A fresh read that finds an advanced
    /// revision invalidates the same diary and coach data as an acknowledged save.
    func reconcileMeal(_ current: NutritionMeal) async throws -> NutritionMeal {
        try needsCurrentAccount()
        guard let env, let binding, let api else { throw CancellationError() }
        let latest = try await env.auth.withBoundAccount(binding) { try await api.nutritionMeal(current.id) }
        try needsCurrentAccount()
        if latest.revision > current.revision {
            catalogUsageChanged()
            await reload()
            try needsCurrentAccount()
        }
        return latest
    }

    func discardRejected(_ request: NutritionMealWrite) {
        if !pendingNeedsResubmission { discardPending(request) }
    }

    func discardPending() {
        if let pending { discardPending(pending) }
    }

    func discardPending(_ request: NutritionMealWrite) {
        guard hasCurrentAccount, let env, let account else { return }
        env.mealOutbox.discard(request, account: account, in: env)
    }

}
extension NutritionDiaryModel {
    /// Shares the signed-in diary, consent checks and outbox with the existing nutrition entry points.
    static func forAccount(in env: AppEnvironment, timezone: String, coach: CoachBriefModel, repository: Repository) -> NutritionDiaryModel? {
        guard env.showsNutritionEntry, !env.auth.isLeaving, !env.auth.isDeletingAccount,
              let account = env.auth.accountID, let api = env.api as? APIClient else { return nil }
        return NutritionDiaryModel(env: env, api: api, account: account, timezone: timezone, coachBrief: coach, repository: repository)
    }

    func readTargets() async throws -> NutritionGoals {
        try needsCurrentAccount()
        guard online, let env, let binding, let api else { throw NutritionInputError.offline }
        let goals = try await env.auth.withBoundAccount(binding) { try await api.nutritionGoals() }
        try needsCurrentAccount()
        return goals
    }

    func changeTargets(_ goals: NutritionGoals) async throws -> NutritionGoals {
        try requireMealWrite()
        guard online, let env, let binding, let api else { throw NutritionInputError.offline }
        guard !env.auth.isLeaving, !env.auth.isDeletingAccount, env.nutritionDiaryGate() == nil else {
            throw NutritionInputError.mealConsent
        }
        let result = try await env.auth.withBoundAccount(binding) { try await api.saveNutritionGoals(goals) }
        try needsCurrentAccount()
        return result
    }
}
