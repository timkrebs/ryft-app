import SwiftUI

enum NutritionCoachingAccess {
    @MainActor static func waitsForPolicy(error: any Error, refusedUnder grant: Consent?, reconciled: Bool, in env: AppEnvironment) -> Bool {
        let confirmed = env.confirmedConsent()
        return reconciled && error.gate == .consentRequired && grant == confirmed && env.consent.consentIsCurrent(confirmed)
    }

    @MainActor static func reconcileConsent(in state: AppState) async -> Bool {
        let env = state.env
        let binding = AccountBinding(env)
        guard !binding.demo, binding.account != nil else { return false }
        let refusedAt = env.clock.now()
        return await ReadScheduler.$automaticRetries.withValue(false) {
            if !env.consent.isPolicyFresh(at: refusedAt) {
                _ = try? await env.consent.fetchConfig()
            }
            guard binding.isCurrent(in: env), !Task.isCancelled,
                  (try? await state.repository.refreshUser(since: refusedAt)) == true else { return false }
            return binding.isCurrent(in: env) && !Task.isCancelled
        }
    }

    static func policyMessage(locale: Locale) -> String {
        String(localized: "coach.consent.waitsForPolicy", defaultValue: "Coaching opens with the next privacy update.",
               bundle: .strings(for: locale), locale: locale,
               comment: "Nutrition coaching is waiting for a privacy policy that covers it. The user has already agreed to the current policy.")
    }
}

struct NutritionCoachingView: View {
    let model: NutritionDiaryModel
    let api: APIClient

    @Environment(\.locale) private var locale
    @Environment(AppState.self) private var appState
    @State private var refreshID = UUID()
    @State private var flight: BriefingFlight?
    @State private var briefing: NutritionBriefing?
    @State private var fallback: NutritionGuidance?
    @State private var selected: NutritionSuggestedMealRoute?
    @State private var failure: (error: any Error, grant: Consent?, reconciled: Bool)?
    @State private var loading = false

    private struct BriefingFlight {
        let id = UUID()
        let task: Task<Bool, Never>
    }

    var body: some View {
        SubpageScaffold(Text("Nutrition coaching")) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                if let briefing { briefingCards(briefing) }
                if let fallback {
                    if let score = fallback.score { NutritionRecoveryCard(score: score) }
                    if let biometric = fallback.morningBiometrics { NutritionBiometricCard(value: biometric) }
                }
                let cards = briefing?.cards ?? fallback?.cards ?? []
                ForEach(Array(cards.enumerated()), id: \.offset) { _, card in advice(card) }
                if let failure, NutritionCoachingAccess.waitsForPolicy(
                    error: failure.error, refusedUnder: failure.grant, reconciled: failure.reconciled, in: appState.env
                ) {
                    InlineMessage(message: NutritionCoachingAccess.policyMessage(locale: locale), systemImage: "clock")
                } else {
                    if let failure { InlineMessage(message: failure.error.localizedDescription, systemImage: "exclamationmark.circle") }
                    PillButton(Text("Refresh briefing"), style: .secondary, busy: loading) { await load() }
                        .disabled(!model.online)
                }
            }
        }
        .task { await load() }
        .onChange(of: appState.env.confirmedConsent()) {
            Task { _ = await reloadAfterChange() }
        }
        .onAppear {
            appState.activeNutritionBriefing = (refreshID, reloadAfterChange)
        }
        .onDisappear {
            if appState.activeNutritionBriefing?.id == refreshID { appState.activeNutritionBriefing = nil }
            flight?.task.cancel()
        }
        .navigationDestination(item: $selected) { route in
            NutritionMealEditor(model: model, api: api, meal: nil, suggested: route.food,
                                onBack: { NutritionRoutes.close(&selected, startedBy: route) }) {
                NutritionRoutes.close(&selected, startedBy: route)
                Task {
                    await model.reload()
                    await load()
                }
            }
        }
    }

    @ViewBuilder private func briefingCards(_ briefing: NutritionBriefing) -> some View {
        if let plan = briefing.plan {
            NutritionTrainingPlanCard(plan: plan, load: briefing.trainingLoad, readiness: briefing.displayedReadiness,
                                      reasons: briefing.readinessReasons)
        } else {
            GroupedCard(Text("Daily plan")) {
                NutritionRouteRow(Text("Set training goal"), icon: "target") {
                    NutritionSettingsView(model: model, api: api)
                }
            }
        }
        if let score = briefing.n2r { NutritionRecoveryCard(score: score) }
        if let score = briefing.yesterdayN2r {
            GroupedCard(Text("Yesterday")) {
                GroupedRow.value(Text("Nutrition-to-Recovery"), value: NutritionDisplay.score(score.n2rScore))
                NutritionRouteRow(Text("Score details"), icon: "list.bullet") {
                    SubpageScaffold(Text("Yesterday’s recovery nutrition")) {
                        NutritionRecoveryCard(score: score)
                    }
                }
            }
        }
        if let biometric = briefing.morningBiometrics { NutritionBiometricCard(value: biometric) }
    }

    private func advice(_ card: NutritionGuidanceCard) -> some View {
        GroupedCard(Text(verbatim: NutritionCoachingLabels.card(card.code))) {
            ForEach(Array(card.actions.enumerated()), id: \.offset) { _, action in
                Text(verbatim: action)
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .nutritionField()
            }
            if let targets = card.targets {
                ForEach(targets.keys.sorted(), id: \.self) { key in
                    GroupedRow.value(Text(verbatim: NutritionCoachingLabels.words(key)),
                                     value: Text(verbatim: NutritionDisplay.number(targets[key, default: 0])))
                }
            }
            ForEach(card.foods) { food in
                GroupedRow.push(Text(verbatim: food.name), detail: food.brand.isEmpty ? nil : Text(verbatim: food.brand),
                                icon: "fork.knife") {
                    selected = NutritionSuggestedMealRoute(food: food)
                }
                .disabled(model.pending != nil)
            }
        }
    }

    private func reloadAfterChange() async -> Bool {
        // A status or grant change needs a request started after the change.
        if let flight {
            _ = await finish(flight)
        }
        guard appState.activeNutritionBriefing?.id == refreshID else { return true }
        return await load()
    }

    @discardableResult
    private func load() async -> Bool {
        if let flight { return await finish(flight) }
        let next = BriefingFlight(task: Task { await fetchBriefing() })
        flight = next
        return await finish(next)
    }

    private func finish(_ old: BriefingFlight) async -> Bool {
        let loaded = await old.task.value
        if flight?.id == old.id { flight = nil }
        return loaded
    }

    private func fetchBriefing() async -> Bool {
        var grant = appState.env.confirmedConsent()
        loading = true
        defer { loading = false }
        do {
            try model.needsFullAccess()
            do {
                let response = try await api.nutritionBriefing()
                try model.needsFullAccess()
                briefing = response
                fallback = nil
            } catch let error as APIError where error.isNotFound {
                try model.needsFullAccess()
                grant = appState.env.confirmedConsent()
                let response = try await api.nutritionGuidance()
                try model.needsFullAccess()
                fallback = response
                briefing = nil
            }
            failure = nil
            return true
        } catch {
            guard !error.isCancellation, model.hasFullAccess, !Task.isCancelled else { return false }
            var reconciled = false
            if error.gate == .consentRequired {
                briefing = nil
                fallback = nil
                reconciled = await NutritionCoachingAccess.reconcileConsent(in: appState)
                guard model.hasFullAccess, !Task.isCancelled else { return false }
            }
            failure = (error, grant, reconciled)
            return false
        }
    }
}

struct NutritionRecoveryCard: View {
    let score: NutritionRecoveryScore

    var body: some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.rowSpacing) {
            GroupedCard(Text("Nutrition-to-Recovery"), footer: Text("This score estimates how your logged nutrition supports recovery. Compare these factors with your overnight readings across several days.")) {
                GroupedRow.value(Text("Recovery nutrition score"), value: NutritionDisplay.score(score.n2rScore))
                if score.n2rScore == nil {
                    GroupedRow.value(Text("Score availability"), value: Text("More data needed"),
                                     detail: Text("Log at least 30% of your energy target and foods with enough nutrient information."))
                }
                ForEach(NutritionRecoveryFactor.ranked(in: score)) { factor in
                    GroupedRow.value(factor.kind.title, value: Text("−\(NutritionDisplay.number(factor.points)) pts"),
                                     detail: factor.kind.explanation)
                }
                if score.fuelMultiplier < 1 {
                    GroupedRow.value(Text("Fuel adequacy"), value: NutritionDisplay.amount(score.fuelMultiplier * 100, unit: "%"),
                                     detail: Text("Your log shows low energy or carbohydrate intake for a demanding day. Check for missing meals and compare your intake with the coaching targets."))
                }
                if let covered = score.coveredAddedSugarG, covered > 0 {
                    GroupedRow.value(Text("Workout fueling"), value: NutritionDisplay.amount(covered, unit: "g"),
                                     detail: Text("This amount of added sugar was covered by the training allowance. The model accounts for carbohydrates used to refuel around qualifying sessions."))
                }
            }
            DisclosureGroup {
                calculation
            } label: {
                Text("Calculation details").font(.ryft(.callout))
            }
        }
    }

    private var calculation: some View {
        GroupedCard {
            GroupedRow.value(Text("Dynamic food quality"), value: NutritionDisplay.score(score.qualityScore))
            GroupedRow.value(Text("Contextual glucose impact"), value: NutritionDisplay.score(score.glucoseScore))
            GroupedRow.value(Text("Training strain"), value: Text(verbatim: NutritionCoachingLabels.words(score.budget.strain)))
            GroupedRow.value(Text("Energy target"), value: NutritionDisplay.amount(score.budget.energyTargetKcal, unit: "kcal"))
            GroupedRow.value(Text("Carbohydrate target"), value: NutritionDisplay.amount(score.budget.carbTargetG, unit: "g"))
            GroupedRow.value(Text("Fuel adequacy"), value: NutritionDisplay.amount(score.fuelMultiplier * 100, unit: "%"))
            if let allowance = score.budget.postWorkoutCarbBudgetG {
                GroupedRow.value(Text("Workout carbohydrate allowance"), value: NutritionDisplay.amount(allowance, unit: "g"))
            }
            if let covered = score.coveredAddedSugarG {
                GroupedRow.value(Text("Added sugar covered by training"), value: NutritionDisplay.amount(covered, unit: "g"))
            }
            if let covered = score.coveredCarbG {
                GroupedRow.value(Text("Carbohydrates covered by training"), value: NutritionDisplay.amount(covered, unit: "g"))
            }
            if let netSugar = score.netAddedSugarG {
                GroupedRow.value(Text("Added sugar after allowance"), value: NutritionDisplay.amount(netSugar, unit: "g"))
            }
            if let sodium = score.budget.sodiumExemptionMg {
                GroupedRow.value(Text("Sweat-sodium allowance"), value: NutritionDisplay.amount(sodium, unit: "mg"))
            }
            if let omega = score.omega3DepotMg {
                GroupedRow.value(Text("14-day omega-3 intake"), value: NutritionDisplay.amount(omega, unit: "mg/day"))
            }
            if let caffeine = score.caffeineBedMg {
                GroupedRow.value(Text("Estimated caffeine at bedtime"), value: NutritionDisplay.amount(caffeine, unit: "mg"))
            }
            if let halfLife = score.effectiveCaffeineHalfLifeH {
                GroupedRow.value(Text("Effective caffeine half-life"), value: NutritionDisplay.amount(halfLife, unit: "h"))
            }
            if let components = score.components {
                NutritionRouteRow(Text("Dynamic food quality breakdown"), icon: "list.bullet") {
                    SubpageScaffold(Text("Dynamic food quality")) { NutritionComponentsCard(components: components) }
                }
            }
        }
    }
}

struct NutritionRecoveryFactor: Identifiable {
    enum Kind: Int {
        case alcohol, caffeine, lateMeal

        var title: Text {
            switch self {
            case .alcohol: Text("Evening alcohol")
            case .caffeine: Text("Caffeine near bedtime")
            case .lateMeal: Text("Late meal timing")
            }
        }

        var explanation: Text {
            switch self {
            case .alcohol: Text("Alcohol can raise overnight heart rate and lower HRV. Look for patterns on evenings with and without alcohol.")
            case .caffeine: Text("The model estimates caffeine remaining at bedtime from when and how much you logged. An earlier last dose leaves more time for it to clear.")
            case .lateMeal: Text("Meal size, timing and composition contributed to this adjustment. See whether moving a large meal earlier changes how the next night feels.")
            }
        }
    }

    let kind: Kind
    let points: Double
    var id: Kind { kind }

    static func ranked(in score: NutritionRecoveryScore) -> [Self] {
        let adjustments: [(Kind, Double?)] = [(.alcohol, score.alcoholPenalty), (.caffeine, score.caffeinePenalty),
                                               (.lateMeal, score.lateMealPenalty)]
        return adjustments.compactMap { kind, points -> Self? in
            guard let points, points.isFinite, points > 0 else { return nil }
            return Self(kind: kind, points: points)
        }.sorted { $0.points == $1.points ? $0.kind.rawValue < $1.kind.rawValue : $0.points > $1.points }
    }
}

struct NutritionBiometricCard: View {
    let value: NutritionMorningBiometrics

    var body: some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.rowSpacing) {
            GroupedCard(Text("Morning recovery"), footer: Text("These changes are measured against your own recent baseline. Compare them with sleep, training and nutrition over time.")) {
                if let delta = value.relativeHRVPercent {
                    datum(Text("HRV vs usual"), delta, "%")
                }
                if let delta = value.rhrDelta {
                    datum(Text("Resting heart rate vs usual"), delta, "bpm")
                }
                if value.relativeHRVPercent == nil && value.rhrDelta == nil {
                    GroupedRow.value(Text("Recent baseline"), value: Text("More data needed"))
                }
            }
            if value.lnRmssd7dMean != nil {
                DisclosureGroup {
                    GroupedCard {
                        GroupedRow.value(Text("Change"), value: Text(verbatim: NutritionCoachingLabels.words(value.change)))
                        statistic(Text("Log RMSSD change"), value.lnRmssdDelta)
                        statistic(Text("7-day log RMSSD mean"), value.lnRmssd7dMean)
                        statistic(Text("7-day standard deviation"), value.lnRmssd7dSd)
                        statistic(Text("7-day coefficient of variation"), value.lnRmssd7dCv, unit: "%")
                        statistic(Text("Smallest worthwhile change"), value.swc)
                    }
                } label: {
                    Text("Calculation details").font(.ryft(.callout))
                }
            }
        }
    }

    private func datum(_ title: Text, _ value: Double, _ unit: String) -> some View {
        let sign = value > 0 ? "+" : ""
        return GroupedRow.value(title, value: Text(verbatim: "\(sign)\(NutritionDisplay.number(value)) \(unit)"))
    }

    @ViewBuilder private func statistic(_ title: Text, _ amount: Double?, unit: String? = nil) -> some View {
        if let amount {
            let number = NutritionDisplay.number(amount, digits: 3)
            GroupedRow.value(title, value: Text(verbatim: unit.map { "\(number) \($0)" } ?? number))
        }
    }
}

struct NutritionTrainingPlanCard: View {
    let plan: NutritionCoachingPlan
    let load: NutritionTrainingLoad
    let readiness: String
    let reasons: [String]

    var body: some View {
        VStack(spacing: GroupedListSpec.groupSpacing) {
            GroupedCard(Text("Daily training plan")) {
                GroupedRowLabel(Text(verbatim: NutritionCoachingLabels.readinessTitle(readiness, reasons: reasons)),
                                detail: NutritionCoachingLabels.readinessDetail(readiness, reasons: reasons).map { Text(verbatim: $0) },
                                icon: "heart.text.clipboard")
                    .groupedRowHairline()
                ForEach(reasons, id: \.self) { reason in
                    GroupedRow.value(Text("Readiness context"), value: Text(verbatim: NutritionCoachingLabels.reason(reason)))
                }
                GroupedRow.value(Text("Session"), value: Text(verbatim: NutritionCoachingLabels.words(plan.sessionClass)))
                row(Text("Energy target"), plan.energyTargetKcal, "kcal")
                row(Text("Protein target"), plan.proteinTargetG, "g")
                row(Text("Carbohydrate target"), plan.carbTargetG, "g")
                row(Text("Fat target"), plan.fatTargetG, "g")
                row(Text("Estimated net exercise energy"), plan.netExerciseKcal, "kcal")
                if plan.deficitSuspended { GroupedRow.value(Text("Calorie deficit"), value: Text("Suspended")) }
                if plan.trainLow { GroupedRow.value(Text("Train low"), value: Text("Planned")) }
            }
            GroupedCard(Text("Energy availability"), footer: Text("This estimates how much logged energy remains after exercise. The coaching plan uses the trend when assessing a calorie deficit.")) {
                GroupedRow.value(Text("Guardrail status"), value: Text(verbatim: NutritionCoachingLabels.availability(plan.availability.state)))
                if let energy = plan.availability.energyKcalPerKgFfm { row(Text("7-day energy availability"), energy, "kcal/kg FFM") }
                if let carbs = plan.availability.carbsGPerKg { row(Text("7-day carbohydrates"), carbs, "g/kg") }
                ForEach(plan.availability.markers ?? [], id: \.self) { marker in
                    GroupedRow.value(Text("Reason"), value: Text(verbatim: NutritionCoachingLabels.words(marker)))
                }
            }
            GroupedCard(Text("Training load")) {
                row(Text("7-day load"), load.acute7d, "")
                row(Text("28-day weekly load"), load.chronic28dWeekly, "")
                if let ratio = load.acwr { row(Text("Acute-to-chronic ratio"), ratio, "") }
                row(Text("Training stress balance"), load.tsb, "")
            }
            if let fuel = plan.fueling { fueling(fuel) }
        }
    }

    private func fueling(_ fuel: NutritionFuelingPlan) -> some View {
        GroupedCard(Text("Session fueling")) {
            if fuel.carbMaxGPerH > 0 {
                let range = "\(NutritionDisplay.number(fuel.carbMinGPerH))–\(NutritionDisplay.number(fuel.carbMaxGPerH))"
                GroupedRow.value(Text("Carbohydrates during exercise"), value: Text(verbatim: "\(range) g/h"))
            }
            if let ratio = fuel.glucoseFructoseRatio {
                GroupedRow.value(Text("Glucose to fructose"), value: Text(verbatim: ratio))
            }
            if let low = fuel.preRaceMinG, let high = fuel.preRaceMaxG {
                GroupedRow.value(Text("Pre-race carbohydrates"),
                                 value: Text(verbatim: "\(NutritionDisplay.number(low))–\(NutritionDisplay.number(high)) g"))
            }
            if let fluids = fuel.postWorkoutFluidsL { row(Text("Post-workout fluids"), fluids, "L") }
            if let sodium = fuel.sweatSodiumMg { row(Text("Sweat sodium"), sodium, "mg") }
        }
    }

    private func row(_ title: Text, _ value: Double, _ unit: String) -> some View {
        GroupedRow.value(title, value: NutritionDisplay.amount(value, unit: unit))
    }
}

enum NutritionCoachingLabels {
    static func words(_ key: String) -> String { key.replacingOccurrences(of: "_", with: " ").lowercased().capitalized }

    private static let belowUsual = "checkin_below_usual"
    private static let lowRatings = "checkin_low_quality_and_freshness"

    static func readinessTitle(_ key: String, reasons: [String] = []) -> String {
        switch key {
        case "ACUTE_LIFESTYLE_SUPPRESSION" where reasons.contains(belowUsual) || reasons.contains(lowRatings),
             "LOW_RECOVERY_UNEXPLAINED":
            String(localized: "Lower recovery", comment: "Coaching readiness title for a lower recovery reading or lower check-in ratings.")
        case "ACUTE_LIFESTYLE_SUPPRESSION": String(localized: "Evening factors may play a role")
        case "AUTONOMIC_FATIGUE": String(localized: "Signs of fatigue")
        case "LEA_GUARDRAIL_ACTIVE": String(localized: "Fueling guardrail active")
        case "OPTIMAL": String(localized: "Within your usual range")
        default: String(localized: "More data needed")
        }
    }

    static func readinessDetail(_ key: String, reasons: [String] = []) -> String? {
        switch key {
        case "ACUTE_LIFESTYLE_SUPPRESSION", "LOW_RECOVERY_UNEXPLAINED":
            if reasons.contains(belowUsual) { return reason(belowUsual) }
            if reasons.contains(lowRatings) { return reason(lowRatings) }
            if key == "LOW_RECOVERY_UNEXPLAINED" {
                return String(localized: "Your recovery was below your usual range.",
                              comment: "Coaching detail for a lower recovery reading without a check-in drop reason.")
            }
            return String(localized:
                "HRV fell and became more variable. Yesterday’s log contains evening factors that may help explain the pattern.")
        case "AUTONOMIC_FATIGUE":
            return String(localized:
                "HRV fell and became more variable. Coaching takes this pattern into account when setting today’s fueling targets.")
        case "LEA_GUARDRAIL_ACTIVE":
            return String(localized: "The intake and training trend triggered the fueling guardrail. Check the energy availability section for the reason.")
        default: return nil
        }
    }

    static func reason(_ key: String) -> String {
        switch key {
        case belowUsual:
            String(localized: "You rated your sleep and freshness lower than usual.",
                   comment: "Coaching context for a check-in below the user's usual ratings.")
        case lowRatings:
            String(localized: "You rated both your sleep and freshness low.",
                   comment: "Coaching context for a check-in with low ratings for sleep and freshness.")
        case "soreness_reported":
            String(localized: "You reported sore muscles.", comment: "Coaching context from the morning check-in.")
        case "journal_alcohol":
            String(localized: "You logged alcohol yesterday.", comment: "Coaching context from yesterday's journal.")
        case "journal_late_caffeine":
            String(localized: "You logged caffeine late in the day.", comment: "Coaching context from yesterday's journal.")
        case "journal_late_meal":
            String(localized: "You logged a late meal.", comment: "Coaching context from yesterday's journal.")
        case "journal_sick":
            String(localized: "You noted feeling sick.", comment: "Coaching context from yesterday's journal.")
        case "journal_travel":
            String(localized: "You noted travelling.", comment: "Coaching context from yesterday's journal.")
        case "journal_work_stress":
            String(localized: "You noted stress at work.", comment: "Coaching context from yesterday's journal.")
        case "alcohol_above_035gkg": String(localized: "Alcohol in yesterday’s log")
        case "caffeine_bed_high": String(localized: "Estimated caffeine at bedtime")
        case "late_satfat_meal": String(localized: "Late meal high in saturated fat")
        case "lnrmssd_below_swc": String(localized: "HRV below your recent baseline")
        case "lnrmssd_cv_rising": String(localized: "HRV has varied more recently")
        default: words(key)
        }
    }

    static func availability(_ key: String) -> String {
        switch key {
        case "GREEN": String(localized: "Within target")
        case "YELLOW": String(localized: "Low availability")
        case "RED": String(localized: "Guardrail active")
        default: String(localized: "Insufficient data")
        }
    }

    static func card(_ code: String) -> String {
        switch code {
        case "POST_WORKOUT_ENDURANCE_REFEED": String(localized: "Endurance refueling")
        case "POST_WORKOUT_STRENGTH_PRESLEEP": String(localized: "Pre-sleep protein")
        case "CAFFEINE_CUTOFF_WARNING": String(localized: "Caffeine cutoff")
        case "LATE_MEAL_COMPOSITION_GUARD": String(localized: "Evening meal")
        case "ALCOHOL_MITIGATION": String(localized: "Alcohol and recovery")
        case "RED_RECOVERY_PROTOCOL": String(localized: "Recovery guidance")
        default: words(code)
        }
    }
}
