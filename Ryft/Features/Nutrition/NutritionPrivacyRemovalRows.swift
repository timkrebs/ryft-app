import SwiftUI

@MainActor
@Observable
final class NutritionPrivacyRemovals {
    private let env: AppEnvironment
    private let api: APIClient
    private let owner: AccountBinding
    private var listedMeals: [NutritionMeal] = []
    var meals: [NutritionMeal] { isCurrent ? listedMeals : [] }
    private(set) var nextAfter: UUID?
    private(set) var loaded = false
    private(set) var busy = false
    private(set) var profileDeleted = false
    private(set) var failure: String?

    init(env: AppEnvironment, api: APIClient) {
        self.env = env
        self.api = api
        owner = AccountBinding(env)
    }

    #if DEBUG
    fileprivate static func preview() -> NutritionPrivacyRemovals {
        let env = AppEnvironment.preview(online: false, demo: false)
        let model = NutritionPrivacyRemovals(env: env, api: APIClient())
        model.listedMeals = [NutritionMeal(id: UUID(), clientRequestId: UUID(), consumedAt: MockData.today, timezone: "UTC",
                                           localDate: NutritionDay.key(MockData.today, timezone: "UTC"), mealType: "breakfast",
                                           inputMethod: "manual_search", name: "Oats and blueberries", notes: "", revision: 1, items: [])]
        model.loaded = true
        return model
    }
    #endif

    private var isCurrent: Bool {
        !owner.demo && owner.account != nil && owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
    }

    var online: Bool { env.connectivity.isOnline }
    var available: Bool { isCurrent && online && !busy }

    private func checkOwner() throws {
        try Task.checkCancellation()
        guard isCurrent else { throw CancellationError() }
    }

    private var beforeAttempt: @Sendable () async throws -> Void {
        { @MainActor in try self.checkOwner() }
    }

    func loadMeals(refresh: Bool = false) async {
        guard refresh || !loaded || nextAfter != nil else { return }
        await perform {
            let page = try await api.nutritionMealExport(after: refresh ? nil : nextAfter, beforeAttempt: beforeAttempt)
            try checkOwner()
            if refresh { listedMeals = [] }
            let listed = Set(meals.map(\.id))
            listedMeals += page.meals.filter { !listed.contains($0.id) }
            nextAfter = page.nextAfter
            loaded = true
        }
    }

    func deleteMeal(_ id: UUID) async {
        guard meals.contains(where: { $0.id == id }) else { return }
        await perform {
            try await api.deleteNutritionMeal(id, beforeAttempt: beforeAttempt)
            try checkOwner()
            listedMeals.removeAll { $0.id == id }
        }
    }

    func deleteRecoveryProfile() async {
        await perform {
            try await api.deleteNutritionRecoveryProfile(beforeAttempt: beforeAttempt)
            try checkOwner()
            profileDeleted = true
        }
    }

    private func perform(_ operation: () async throws -> Void) async {
        guard available else { return }
        busy = true
        failure = nil
        defer { busy = false }
        do {
            try await env.auth.withBoundAccount(owner, operation: operation)
        } catch {
            if isCurrent, !error.isCancellation { failure = error.localizedDescription }
        }
    }
}

struct NutritionPrivacyRemovalRows: View {
    @State private var model: NutritionPrivacyRemovals
    @State private var confirmsProfile = false

    init(env: AppEnvironment, api: APIClient) {
        _model = State(initialValue: NutritionPrivacyRemovals(env: env, api: api))
    }

    #if DEBUG
    fileprivate init(preview model: NutritionPrivacyRemovals) {
        _model = State(initialValue: model)
    }
    #endif

    var body: some View {
        NutritionRouteRow(Text("Meals"), icon: "fork.knife") { NutritionPrivacyMeals(model: model) }
        GroupedRow.action(Text("Delete recovery profile"), systemImage: "trash") { confirmsProfile = true }
            .disabled(!model.available)
            .confirmationDialog("Turn off recovery scoring?", isPresented: $confirmsProfile, titleVisibility: .visible) {
                Button("Delete recovery profile", role: .destructive) { Task { await model.deleteRecoveryProfile() } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This deletes your recovery profile and its derived night records.")
            }
        if !model.online { GroupFooter(Text("You're offline. Connect to delete your recovery profile.")) }
        if model.profileDeleted { GroupFooter(Text("Recovery profile deleted.")) }
        if let message = model.failure { InlineMessage(message: message, systemImage: "exclamationmark.circle") }
    }
}

struct NutritionPrivacyMeals: View {
    let model: NutritionPrivacyRemovals
    @State private var selected: NutritionMeal?

    var body: some View {
        SubpageScaffold(Text("Meals")) {
            GroupedCard {
                ForEach(model.meals) { meal in
                    GroupedRow.action(NutritionDisplay.mealTitle(meal), detail: Text("\(meal.localDate) · \(NutritionDisplay.mealTime(meal))"),
                                      systemImage: "trash", hint: Text("Delete meal")) { selected = meal }
                        .disabled(!model.available)
                }
                if model.online && model.loaded && model.meals.isEmpty && model.nextAfter == nil {
                    GroupedRow.value(Text("Meal log"), value: Text("No meals yet"))
                }
                if !model.loaded || model.nextAfter != nil {
                    GroupedRow.action(model.loaded ? Text("Load more meals") : Text("Try again"), systemImage: "arrow.down", busy: model.busy) {
                        Task { await model.loadMeals() }
                    }
                    .disabled(!model.available)
                }
            }
            if !model.online { GroupFooter(Text("You're offline. Connect to load or delete your meals.")) }
            if let message = model.failure { InlineMessage(message: message, systemImage: "exclamationmark.circle") }
        }
        .task(id: model.online) { if model.online { await model.loadMeals(refresh: true) } }
        .confirmationDialog("Delete this meal?", isPresented: Binding(get: { selected != nil }, set: { if !$0 { selected = nil } }),
                            titleVisibility: .visible, presenting: selected) { meal in
            Button("Delete meal", role: .destructive) { Task { await model.deleteMeal(meal.id) } }
            Button("Cancel", role: .cancel) {}
        } message: { meal in
            NutritionDisplay.mealTitle(meal)
        }
    }
}

#if DEBUG
#Preview("Nutrition privacy · removal") {
    NavigationStack {
        SubpageScaffold(Text("Nutrition privacy")) {
            GroupedCard { NutritionPrivacyRemovalRows(preview: .preview()) }
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("Nutrition privacy · saved meals") {
    NavigationStack { NutritionPrivacyMeals(model: .preview()) }
        .preferredColorScheme(.dark)
}
#endif
