import SwiftUI

struct FuelSheet<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title, tableName: "Direction").directionText(.titleSheet).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { dismiss() } label: {
                    DirectionIconView(.x).frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
                }.buttonStyle(.plain)
                    .accessibilityLabel(Text("fuel_home_close", tableName: "Direction"))
            }.padding(16)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) { content() }
                    .padding(.horizontal, 14).padding(.bottom, 24)
            }
        }
        .background(DirectionColor.cloud)
        .foregroundStyle(DirectionColor.carbon)
    }
}

struct FuelCalendar: View {
    let data: FuelHomeData
    let choose: (Date) -> Void
    @State private var date: Date

    init(data: FuelHomeData, choose: @escaping (Date) -> Void) {
        self.data = data
        self.choose = choose
        _date = State(initialValue: data.day)
    }

    var body: some View {
        FuelSheet(title: "fuel_home_calendar") {
            DatePicker(selection: $date, in: ...data.today, displayedComponents: .date) {
                Text("fuel_home_calendar", tableName: "Direction")
            }
            .datePickerStyle(.graphical)
            .environment(\.calendar, data.calendar)
            .environment(\.timeZone, data.calendar.timeZone)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 23))
            DirectionPrimaryButton("fuel_home_select") { choose(data.calendar.startOfDay(for: date)) }
            Button { choose(data.today) } label: {
                Text("fuel_home_today", tableName: "Direction").directionText(.bodyMStrong).frame(maxWidth: .infinity, minHeight: 44)
            }.buttonStyle(.plain)
        }
    }
}

struct FuelBalanceSheet: View {
    let data: FuelHomeData
    let actions: FuelHomeActions
    let macrosFirst: Bool
    let finish: (@escaping () -> Void) -> Void
    @Environment(\.locale) private var locale
    @State private var visible = false
    var motion = DirectionInteractionMotion()

    var body: some View {
        FuelSheet(title: "fuel_home_balance") {
            if macrosFirst { FuelMacros(data: data, visible: visible, action: nil) }
            energy
            if !macrosFirst { FuelMacros(data: data, visible: visible, action: nil) }
            if let active = data.activeEnergy, active.isFinite, active >= 0 {
                Text(String(DirectionDetailFormat.text("fuel_home_active", locale: locale, FuelFormat(locale: locale).number(active))))
                    .directionText(.bodyM)
            }
            link("fuel_home_goals", actions.goals)
            link("fuel_home_quality", actions.quality)
            link("fuel_home_score", actions.score)
            if let search = actions.search {
                DirectionPrimaryButton("fuel_home_add_meal") { finish { search(nil) } }
            }
        }
        .onAppear { visible = true }
    }

    private var energy: some View {
        let amount = data.energy
        let format = FuelFormat(locale: locale)
        let reduceMotion = motion.reduceMotion
        return VStack(spacing: 8) {
            ZStack {
                if let fraction = amount.fraction {
                    Circle().stroke(DirectionColor.scoreTrack, lineWidth: 10)
                    Circle().trim(from: 0, to: visible || reduceMotion ? fraction : 0)
                        .stroke(DirectionColor.fuelGreen, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(reduceMotion ? nil : DirectionMotion.Nutrition.ring, value: visible)
                }
                VStack(spacing: 2) {
                    Text("fuel_home_eaten", tableName: "Direction").directionText(.captionStrong)
                    Text(String(format.number(amount.actual))).directionText(.scoreS).monospacedDigit()
                    Text("fuel_home_kcal", tableName: "Direction").directionText(.labelStrong)
                }.padding(24)
            }
            .frame(minWidth: 144, minHeight: 144)
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 210)
            .padding(8)
            Text(String(DirectionDetailFormat.text("fuel_home_target", locale: locale, format.number(amount.goal))))
                .directionText(.bodyLMedium)
            if let delta = amount.remaining {
                let key = delta == 0 ? "fuel_home_reached" : delta > 0 ? "fuel_home_remaining" : "fuel_home_above"
                Text(String(DirectionDetailFormat.text(key, locale: locale, format.energy(amount)))).directionText(.cardTitle)
            }
        }
        .frame(maxWidth: .infinity)
        .fuelDarkCard()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func link(_ title: LocalizedStringKey, _ action: (() -> Void)?) -> some View {
        if let action {
            Button { finish(action) } label: {
                HStack {
                    Text(title, tableName: "Direction").directionText(.bodyMStrong)
                    Spacer()
                    DirectionIconView(.right, size: 15).accessibilityHidden(true)
                }
                .padding(14).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
            }.buttonStyle(.plain)
        }
    }
}

struct FuelWaterForm: View {
    let day: Date
    let calendar: Calendar
    let water: FuelAmount
    let busy: Bool
    var notice: String?
    var retry: (() -> Void)?
    let save: (Int) -> Void
    @Environment(\.locale) private var locale
    @State private var quantity = "250"
    @FocusState private var editing: Bool

    static func volume(_ input: String) -> Int? {
        guard let value = Int(input), (1...5000).contains(value) else { return nil }
        return value
    }

    var body: some View {
        FuelSheet(title: "fuel_home_add_water") {
            Text(String(DirectionDetailFormat.dayLabel(day, locale: locale, calendar: calendar)))
                .directionText(.bodyMStrong)
            FuelMetric(amount: water, water: true, visible: true, action: nil)
            if let notice { Text(String(notice)).directionText(.bodyM) }
            if let retry {
                DirectionPrimaryButton("fuel_home_retry", action: retry).disabled(busy)
            } else {
                let value = Self.volume(quantity)
                DirectionCard(radius: 23) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("fuel_home_amount", tableName: "Direction").directionText(.bodyMStrong)
                        HStack {
                            adjustment(-50)
                            TextField(text: $quantity) { Text("fuel_home_amount", tableName: "Direction") }
                                .keyboardType(.numberPad).focused($editing)
                                .multilineTextAlignment(.center).directionText(.titleSection)
                                .frame(minHeight: 44)
                            adjustment(50)
                        }
                        if value == nil { Text("fuel_home_range", tableName: "Direction").directionText(.bodyM) }
                    }.padding(14)
                }.disabled(busy)
                DirectionPrimaryButton("fuel_home_save") {
                    editing = false
                    if let value { save(value) }
                }.disabled(busy || value == nil)
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func adjustment(_ delta: Int) -> some View {
        let current = Self.volume(quantity) ?? 0
        let next = max(1, min(5000, current + delta))
        return Button {
            editing = false
            quantity = String(next)
        } label: {
            Text(String(delta < 0 ? "−" : "+")).directionText(.titleSection)
                .frame(width: 44, height: 44).background(DirectionColor.cloud, in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(next == current || current == 0)
        .accessibilityLabel(Text(delta < 0 ? "fuel_home_less" : "fuel_home_more", tableName: "Direction"))
    }
}

#if DEBUG
#Preview("Water") {
    FuelWaterForm(day: .now, calendar: .current, water: .init(value: 1250, target: 2000), busy: false, save: { _ in })
        .directionPresented()
}

#Preview("Balance") {
    FuelBalanceSheet(data: .orchardPreview, actions: FuelHomeActions(), macrosFirst: false, finish: { _ in })
        .directionPresented()
}

#Preview("Calendar") {
    FuelCalendar(data: .orchardPreview, choose: { _ in }).directionPresented()
}
#endif
