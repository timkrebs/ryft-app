import Foundation
import Observation

/// The Nutrition tab's reads beside the diary: the targets (`GET /v1/nutrition/goals`) and the week strip
/// (`GET /v1/nutrition/summary`, one read per 7-day block). Every read carries the generation it started in; a write
/// (`dataChanged()`) starts a new generation, so a read from before it is neither shown nor cached and never blocks
/// the read that replaces it.
@MainActor
@Observable
final class NutritionOverviewModel {
    private struct WeekRead {
        let end: String
        let days: [NutritionDaily]?
    }

    private struct WeekKey: Hashable {
        let end: String
        let generation: Int
    }

    private let model: NutritionDiaryModel
    private let api: APIClient?
    private let accountChanges: Int?
    /// The last targets read successfully; kept while a refresh fails.
    private(set) var targets: [String: Double]?
    private var loadedTargets = false
    private var targetsInFlight: Int?
    private var visibleWeek: WeekRead?
    private var weeksInFlight: Set<WeekKey> = []
    @ObservationIgnored private var weeks = NutritionReadCache<String, WeekRead>(lifetime: 120, capacity: 7)
    @ObservationIgnored private var generation = 0

    init(model: NutritionDiaryModel, api: APIClient) {
        self.model = model
        self.api = api
        accountChanges = model.accountChanges
    }

    #if DEBUG
    init(preview model: NutritionDiaryModel, targets: [String: Double], week: [NutritionDaily]) {
        self.model = model
        api = nil
        accountChanges = nil
        self.targets = targets
        visibleWeek = WeekRead(end: window.end, days: week)
    }
    #endif

    var window: NutritionDayLayout.WeekWindow {
        NutritionDayLayout.weekWindow(selected: model.date, today: model.currentDate, timezone: model.timezone)
    }

    var week: [NutritionDaily]? {
        guard let visibleWeek, visibleWeek.end == window.end else { return nil }
        return visibleWeek.days
    }

    var loadingTargets: Bool { targetsInFlight != nil }
    var loadingWeek: Bool { weeksInFlight.contains { $0.end == window.end } }

    var hasIntakeTargets: Bool {
        NutritionDayLayout.intakeNutrients.contains { target(for: $0) != nil }
    }

    func target(for nutrient: NutritionNutrient) -> Double? {
        guard let target = targets?[nutrient.rawValue], target.isFinite, target > 0 else { return nil }
        return target
    }

    func load(force: Bool = false) async {
        guard let api, isCurrentAccount else { return }
        let goals = fetchTargets(api, force: force)
        let summary = fetchWeek(window, api: api, force: force)
        await goals?.value
        await summary?.value
    }

    /// Goals only, e.g. when the tab reappears.
    func refreshTargets() async {
        guard let api, isCurrentAccount else { return }
        await fetchTargets(api, force: true)?.value
    }

    /// Nutrition data changed on the server (a meal, the targets, a setting: every `NutritionDiaryModel.reload()`).
    /// The next `load()` reads both again, even while an older read is still in flight.
    func dataChanged() {
        generation += 1
        weeks.clear()
        loadedTargets = false
    }

    /// The week only (kept for the editor path and tests); `dataChanged()` covers it.
    func invalidateWeek() {
        generation += 1
        weeks.clear()
    }

    private var isCurrentAccount: Bool {
        do {
            try model.needsCurrentAccount()
            return model.accountChanges == accountChanges
        } catch {
            return false
        }
    }

    private func fetchTargets(_ api: APIClient, force: Bool) -> Task<Void, Never>? {
        let started = generation
        guard targetsInFlight != started, force || !loadedTargets else { return nil }
        targetsInFlight = started
        // These reads belong to the overview. Changing the selected day can cancel the view's task while the same
        // goals and week are still needed by the next task.
        return Task {
            defer { if targetsInFlight == started { targetsInFlight = nil } }
            let goals = try? await api.nutritionGoals()
            guard isCurrentAccount, started == generation else { return }
            // A failed read keeps the last good targets but isn't "loaded": the next load (back online, back in the
            // app, another day) tries again.
            guard let goals else {
                loadedTargets = false
                return
            }
            loadedTargets = true
            targets = goals.targets
        }
    }

    private func fetchWeek(_ window: NutritionDayLayout.WeekWindow, api: APIClient, force: Bool) -> Task<Void, Never>? {
        let end = window.end
        let key = WeekKey(end: end, generation: generation)
        guard !weeksInFlight.contains(key) else { return nil }
        if !force, let cached = weeks.value(for: end, at: model.currentDate) {
            visibleWeek = cached
            return nil
        }
        weeksInFlight.insert(key)
        return Task {
            defer { weeksInFlight.remove(key) }
            let summary = try? await api.nutritionSummary(from: window.start, to: end)
            // A read that started before a write is stale: neither cached nor shown (its replacement is in flight).
            guard isCurrentAccount, key.generation == generation else { return }
            let read = WeekRead(end: end, days: summary)
            // A failed read hides the strip but isn't cached, so the next load tries again.
            if summary != nil { weeks.insert(read, for: end, at: model.currentDate) }
            if self.window.end == end { visibleWeek = read }
        }
    }
}
