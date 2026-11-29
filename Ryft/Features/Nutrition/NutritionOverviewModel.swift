import Foundation
import Observation

@MainActor
@Observable
final class NutritionOverviewModel {
    private struct WeekRead {
        let end: String
        let days: [NutritionDaily]?
    }

    private let model: NutritionDiaryModel
    private let api: APIClient?
    private let accountChanges: Int?
    private(set) var targets: [String: Double]?
    private(set) var loadingTargets = false
    private var loadedTargets = false
    private var visibleWeek: WeekRead?
    private var loadingWeeks: Set<String> = []
    @ObservationIgnored private var weeks = NutritionReadCache<String, WeekRead>(lifetime: 120, capacity: 7)
    @ObservationIgnored private var weekGeneration = 0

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

    var loadingWeek: Bool { loadingWeeks.contains(window.end) }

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

    /// Goals only, e.g. when the tab reappears after the targets editor or Settings saved new ones.
    func refreshTargets() async {
        guard let api, isCurrentAccount else { return }
        await fetchTargets(api, force: true)?.value
    }

    func invalidateWeek() {
        weeks.clear()
        weekGeneration += 1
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
        guard !loadingTargets, force || !loadedTargets else { return nil }
        loadingTargets = true
        // These reads belong to the overview. Changing the selected day can cancel the view's task while the same
        // goals and week are still needed by the next task.
        return Task {
            defer { loadingTargets = false }
            guard isCurrentAccount else { return }
            // A failed read isn't "loaded": the next load (back online, back in the app) tries again.
            guard let goals = try? await api.nutritionGoals(), isCurrentAccount else { return }
            loadedTargets = true
            targets = goals.targets
        }
    }

    private func fetchWeek(_ window: NutritionDayLayout.WeekWindow, api: APIClient, force: Bool) -> Task<Void, Never>? {
        let end = window.end
        guard !loadingWeeks.contains(end) else { return nil }
        if !force, let cached = weeks.value(for: end, at: model.currentDate) {
            visibleWeek = cached
            return nil
        }
        loadingWeeks.insert(end)
        let generation = weekGeneration
        return Task {
            defer { loadingWeeks.remove(end) }
            guard isCurrentAccount else { return }
            let summary = try? await api.nutritionSummary(from: window.start, to: end)
            // A read that started before a meal write is stale: neither cached nor shown.
            guard isCurrentAccount, generation == weekGeneration else { return }
            let read = WeekRead(end: end, days: summary)
            // A failed read hides the strip but isn't cached, so the next load tries again.
            if summary != nil { weeks.insert(read, for: end, at: model.currentDate) }
            if self.window.end == end { visibleWeek = read }
        }
    }
}
