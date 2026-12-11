import SwiftUI

@MainActor
struct NutritionTab: View {
    @Binding var mealEditor: NutritionMealEditorRoute?

    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(\.locale) private var locale
    /// The coach row's Why sheet, open at Fuel.
    @State private var whyOpening: CoachWhyOpening?
    /// "Set up your coach", from the no-plan row (one opening each).
    @State private var setupSheet: CoachSetupModel?

    var body: some View {
        NavigationStack {
            NutritionEntryView(tabMealEditor: $mealEditor, coachRow: coachRow, coachBrief: screens.coachBrief)
        }
        // The brief behind the coach row: Today's trigger, joining its flight (Nutrition first by a deep link reads it too).
        .coachBriefLoad(screens.coachBrief, state: state, active: state.structureV2)
        .coachWhySheet($whyOpening, model: screens.coachBrief) { .unavailable }
        .sheet(item: $setupSheet) { CoachSetupFlow(model: $0).presentedRoot() }
        // Another account or Demo data: the sheet goes (what it saved stays saved).
        .onChange(of: state.env.coachBriefEnabled) { _, on in if !on { setupSheet = nil } }
        .onChange(of: AccountBinding(state.env)) { _, _ in setupSheet = nil }
    }

    /// The brief's Fuel slice (`CoachBriefModel.row`); the diary shows it on today only. Its tap opens the Why sheet at
    /// Fuel, or without a plan what Today's "Set up" opens (`CoachBrief.setupEntry`): the setup sheet, or the consent
    /// screen when the brief lists consent as missing.
    private var coachRow: CoachRowSlot? {
        let model = screens.coachBrief
        return model.row(.fuel, locale: locale, structureV2: state.structureV2, displayedDay: model.accountToday)
            .map { content in
                CoachRowSlot(content: content) {
                    switch content.opens {
                    case .consent:
                        Task { await screens.coachConsentEntry.open { whyOpening = CoachWhyOpening(section: .fuel) } }
                    case .setup: setupSheet = CoachSetupModel.opening(screens: screens, state: state, locale: locale)
                    case .nothing: break
                    case .why: whyOpening = CoachWhyOpening(section: .fuel)
                    }
                }
            }
    }

    static var header: some View {
        ScreenHeader(title: Text(AppTab.nutrition.title)) { HeaderActions() }
    }
}

#Preview("Nutrition tab · Demo") {
    NutritionTab(mealEditor: .constant(nil))
        .previewEnvironment(.preview(flags: [.structureV2: true, .nutritionDiaryEnabled: true]))
}

#Preview("Nutrition tab · Demo, coach row") {
    NutritionTab(mealEditor: .constant(nil))
        .previewEnvironment(.preview(flags: [.structureV2: true, .nutritionDiaryEnabled: true, .todayRecommendation: true]))
}

#Preview("Nutrition tab · Demo, coach row · AX3") {
    NutritionTab(mealEditor: .constant(nil))
        .previewEnvironment(.preview(flags: [.structureV2: true, .nutritionDiaryEnabled: true, .todayRecommendation: true]))
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Nutrition tab · Demo, coach row · German") {
    NutritionTab(mealEditor: .constant(nil))
        .previewEnvironment(.preview(flags: [.structureV2: true, .nutritionDiaryEnabled: true, .todayRecommendation: true]))
        .environment(\.locale, Locale(identifier: "de_DE"))
}

#if DEBUG
#Preview("Nutrition tab · Diary") {
    NavigationStack {
        NutritionView(model: NutritionDiaryModel(preview: nil), tabMealEditor: .constant(nil))
    }
    .previewEnvironment(.preview(flags: [.structureV2: true, .nutritionDiaryEnabled: true]))
}
#endif
