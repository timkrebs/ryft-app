import SwiftUI

struct FuelFormat {
    let locale: Locale

    func number(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        return value.formatted(.number.servedPrecision(.fractionLength(0)).locale(locale))
    }

    func litres(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        return (value / 1000).formatted(.number.servedPrecision(.fractionLength(2...3)).locale(locale))
    }

    func energy(_ amount: FuelAmount) -> String {
        if let remaining = amount.remaining {
            let difference = abs(remaining)
            if difference > 0 && difference < 1 {
                return difference.formatted(.number.servedPrecision(.significantDigits(1...2)).locale(locale))
            }
            return number(difference)
        }
        return number(amount.actual)
    }

    func status(_ amount: FuelAmount) -> String {
        guard let remaining = amount.remaining else {
            return DirectionDetailFormat.text("fuel_home_eaten", locale: locale)
        }
        let key = remaining == 0 ? "fuel_home_met" : (remaining < 0 ? "fuel_home_over" : "fuel_home_left")
        return DirectionDetailFormat.text(key, locale: locale, number(amount.goal))
    }

    func water(_ amount: FuelAmount) -> String {
        guard let goal = amount.goal else { return DirectionDetailFormat.text("fuel_home_drank", locale: locale) }
        return DirectionDetailFormat.text("fuel_home_water_goal", locale: locale, litres(goal))
    }

    func grams(_ amount: FuelAmount) -> String {
        DirectionDetailFormat.text("fuel_home_grams", locale: locale, number(amount.actual), number(amount.goal))
    }

    func count(_ meal: FuelMealSummary) -> String {
        let key = meal.count == 1 ? "fuel_home_single" : "fuel_home_many"
        return DirectionDetailFormat.text(key, locale: locale, number(meal.kcal), meal.count)
    }
}

private struct FuelTrack: View {
    let amount: FuelAmount
    let index: Int
    let tint: Color
    let visible: Bool
    var detail = false
    var motion = DirectionLoadingMotion()

    var body: some View {
        let reduceMotion = motion.paused
        Capsule().fill(DirectionColor.scoreTrack)
            .overlay {
                Capsule().fill(tint)
                    .scaleEffect(x: visible || reduceMotion ? amount.fraction ?? 0 : 0, y: 1, anchor: .leading)
                    .animation(reduceMotion ? nil : DirectionMotion.Nutrition.update, value: amount.fraction)
                    .animation(reduceMotion ? nil : (detail ? DirectionMotion.Nutrition.detail : DirectionMotion.Nutrition.fill(index)), value: visible)
            }
            .frame(height: 7)
            .opacity(amount.fraction == nil ? 0 : 1)
            .accessibilityHidden(true)
    }
}

struct FuelMetric: View {
    let amount: FuelAmount
    let water: Bool
    var readOnly = false
    let visible: Bool
    let action: (() -> Void)?
    @Environment(\.locale) private var locale
    var motion = DirectionLoadingMotion()

    private var tint: Color { water ? DirectionColor.fuelWater : DirectionColor.fuelGreen }

    var body: some View {
        let format = FuelFormat(locale: locale)
        let value = water ? format.litres(amount.actual) : format.energy(amount)
        FuelTile(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(water ? "fuel_home_water" : "fuel_home_energy", tableName: "Direction").directionText(.bodyMStrong)
                    Spacer(minLength: 0)
                    if action != nil {
                        let addsWater = water && !readOnly
                        DirectionIconView(addsWater ? .plus : .right, size: addsWater ? 17 : 12).accessibilityHidden(true)
                    }
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(String(value)).directionText(.scoreS).monospacedDigit()
                        .fuelNumber(value, reduceMotion: motion.paused)
                    Text(water ? "fuel_home_litre" : "fuel_home_kcal", tableName: "Direction").directionText(.labelStrong)
                }
                .foregroundStyle(tint)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
                Text(String(water ? format.water(amount) : format.status(amount)))
                    .directionText(.captionStrong).foregroundStyle(DirectionColor.scoreSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                FuelTrack(amount: amount, index: water ? 1 : 0, tint: tint, visible: visible).padding(.top, 3)
            }
            .fuelDarkCard()
        }
        .fuelConfirmation(water ? amount.actual : nil, color: tint, reduceMotion: motion.paused)
        .accessibilityIdentifier(water ? "fuel.water" : "fuel.energy")
    }
}

/// Three end-aligned tracks, with extra room for the carbohydrate label.
private struct FuelColumns: Layout {
    private let gap: CGFloat = 9

    private func track(_ width: CGFloat, _ index: Int) -> ProposedViewSize {
        let unit = max(0, width - gap * 2) / 3.4
        return ProposedViewSize(width: unit * (index == 1 ? 1.4 : 1), height: nil)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 322
        var height: CGFloat = 0
        for index in subviews.indices {
            height = max(height, subviews[index].sizeThatFits(track(width, index)).height)
        }
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var x = bounds.minX
        for index in subviews.indices {
            let item = track(bounds.width, index)
            subviews[index].place(at: CGPoint(x: x, y: bounds.maxY), anchor: .bottomLeading, proposal: item)
            x += (item.width ?? 0) + gap
        }
    }
}

struct FuelMacros: View {
    let data: FuelHomeData
    let visible: Bool
    let action: (() -> Void)?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    var motion = DirectionLoadingMotion()

    var body: some View {
        let layout = size >= .xLarge || action == nil ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(FuelColumns())
        FuelTile(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("fuel_home_macros", tableName: "Direction").directionText(.cardTitle)
                    Spacer()
                    if action != nil { DirectionIconView(.right, size: 12).accessibilityHidden(true) }
                }
                layout {
                    nutrient("fuel_home_protein", data.protein, DirectionColor.fuelGreen, 2)
                    nutrient("fuel_home_carbs", data.carbs, DirectionColor.fuelWater, 3)
                    nutrient("fuel_home_fat", data.fat, DirectionColor.fuelFat, 4)
                }
            }.fuelDarkCard()
        }
        .accessibilityIdentifier("fuel.macros")
    }

    private func nutrient(_ title: LocalizedStringKey, _ amount: FuelAmount, _ tint: Color, _ index: Int) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title, tableName: "Direction").directionText(.labelStrong)
            Text(String(FuelFormat(locale: locale).grams(amount)))
                .directionText(.captionStrong).foregroundStyle(DirectionColor.scoreSecondary)
                .fuelNumber(amount.actual, reduceMotion: motion.paused)
            FuelTrack(amount: amount, index: index, tint: tint, visible: visible, detail: action == nil).padding(.top, 4)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    func fuelDarkCard() -> some View {
        foregroundStyle(DirectionColor.pure)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
    }
}

/// Read-only summaries stay readable without suggesting a disabled write action.
struct FuelTile<Content: View>: View {
    let action: (() -> Void)?
    @ViewBuilder let content: () -> Content

    var body: some View {
        if let action {
            Button(action: action) { content().contentShape(Rectangle()) }
                .buttonStyle(.plain)
                .multilineTextAlignment(.leading)
        } else {
            content().accessibilityElement(children: .combine)
        }
    }
}

#if DEBUG
#Preview {
    VStack {
        FuelMetric(amount: FuelAmount(value: 1420, target: 2200), water: false, visible: true, action: {})
        FuelMacros(data: .orchardPreview, visible: true, action: {})
    }.directionPresented()
}
#endif
