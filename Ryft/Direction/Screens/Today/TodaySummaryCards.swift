import SwiftUI

struct TodaySummary {
    struct Food {
        var energy: Double?
        var protein: Double?
        var carbs: Double?
        var fat: Double?
        var saved: Date?
        var water: Int?
        var goal: Int?
    }

    let steps: Int?
    let reference: Int
    let health: DirectionHealthData?
    var food: Food?

    var progress: Double? {
        guard let steps, steps >= 0, reference > 0 else { return nil }
        return min(1, Double(steps) / Double(reference))
    }

    var hasVitals: Bool {
        guard let health else { return false }
        return health.respiratoryRate != nil || health.hrv != nil || health.oxygenPercent != nil || (!health.pulseCarried && health.restingHeartRate != nil)
    }
}

extension EnvironmentValues {
    @Entry var todaySummary: TodaySummary?
}

struct TodaySummaryCards: View {
    @Environment(\.todaySummary) private var summary
    @Environment(\.todayActions) private var actions
    @Environment(\.timeZone) private var zone
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    private func title(_ key: String) -> String { DirectionDetailFormat.text("today_" + key, locale: locale) }

    var body: some View {
        if let summary {
            if let steps = summary.steps, steps >= 0 {
                card("activity", .train) {
                    Text(String(DirectionDetailFormat.integer(steps, locale: locale))).directionText(.titleSection)
                    if let progress = summary.progress {
                        ProgressView(value: progress).tint(DirectionColor.carbon).accessibilityHidden(true)
                        Text(String(DirectionDetailFormat.text("today_ref", locale: locale,
                                                              DirectionDetailFormat.integer(summary.reference, locale: locale))))
                            .directionText(.captionMedium)
                    }
                }
            }
            if let food = summary.food {
                card("food", .fuel) {
                    if let energy = food.energy {
                        Text(String(amount(energy, "kcal"))).directionText(.titleSection)
                    }
                    if food.protein != nil || food.carbs != nil || food.fat != nil {
                        layout {
                            nutrient("protein", food.protein)
                            nutrient("carbs", food.carbs)
                            nutrient("fat", food.fat)
                        }
                    }
                    if let saved = food.saved {
                        Text(String(DirectionDetailFormat.text("today_saved", locale: locale,
                                                              saved.formatted(DirectionDetailFormat.syncTime(locale: locale, timeZone: zone)))))
                            .directionText(.captionMedium)
                    } else {
                        Text(String(title("open"))).directionText(.labelStrong)
                    }
                    if let water = food.water {
                        let goal = food.goal.map { " / " + amount(Double($0), "ml") } ?? ""
                        value("water", amount(Double(water), "ml") + goal)
                    }
                }
            }
            if let health = summary.health, summary.hasVitals {
                let vitals = readings(health)
                let spoken = [title("body")] + vitals.map { $0.label + ", " + $0.value }
                card("body", .health) {
                    let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: size >= .xxLarge ? 1 : 2)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                        ForEach(vitals, id: \.label) { item in
                            metric(item.label, item.value)
                        }
                    }
                }
                .accessibilityLabel(Text(String(spoken.joined(separator: ", "))))
            }
        }
    }

    private var layout: AnyLayout {
        size >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
    }

    private func amount(_ number: Double, _ unit: String) -> String {
        number.formatted(.number.servedPrecision(.fractionLength(0...1)).locale(DirectionDetailFormat.readingLocale(locale))) + " " + unit
    }

    @ViewBuilder private func nutrient(_ key: String, _ number: Double?) -> some View {
        if let number { value(key, amount(number, "g")) }
    }

    private func readings(_ health: DirectionHealthData) -> [(label: String, value: String)] {
        var items: [(String, String)] = []
        func add(_ key: String, _ metric: DirectionFocusMetric) {
            let item = health.reading(for: metric, locale: locale)
            guard let number = item.value else { return }
            let method = metric == .hrv ? health.hrvMetric : nil
            items.append((title(key), [number, item.unit, method].compactMap { $0 }.joined(separator: " ")))
        }
        if !health.pulseCarried { add("pulse", .rhr) }
        add("hrv", .hrv)
        if let rate = health.respiratoryRate {
            items.append((DirectionDetailFormat.text("intro_respiratory", locale: locale),
                          DirectionDetailFormat.breathingRate(rate, locale: locale)))
        }
        add("oxygen", .spo2)
        return items
    }

    private func value(_ key: String, _ number: String) -> some View {
        metric(title(key), number)
    }

    private func metric(_ label: String, _ number: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(String(label)).directionText(.captionMedium)
            Text(String(number)).directionText(.labelStrong)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func card(_ key: String, _ tab: DirectionTab, @ViewBuilder content: () -> some View) -> some View {
        Button { actions?.select?(tab) } label: {
            DirectionCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(String(title(key))).directionText(.cardTitle)
                        Spacer()
                        DirectionIconView(.right, size: 18)
                    }
                    content()
                }.foregroundStyle(DirectionColor.carbon).padding(16).contentShape(Rectangle())
            }
        }.buttonStyle(.plain).accessibilityElement(children: .combine).accessibilityIdentifier("direction.today." + key)
    }
}

#if DEBUG
#Preview("Today totals") {
    ScrollView {
        TodaySummaryCards()
            .environment(\.todaySummary, TodaySummary(steps: 4260, reference: 10000, health: HealthWeekPreview.data,
                food: .init(energy: 810, protein: 42, carbs: 108, fat: 24, saved: .now, water: 830)))
    }.background(DirectionColor.cloud).directionPresented()
}
#endif
