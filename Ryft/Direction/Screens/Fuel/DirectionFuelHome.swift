import SwiftUI

struct DirectionFuelHome: View {
    private struct WaterFeedback: Equatable {
        var message: String?
        var logged: Double?
    }

    private enum Sheet: String, Identifiable {
        case calendar, balance, macros, entry
        var id: String { rawValue }
    }

    let data: FuelHomeData
    let actions: FuelHomeActions
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.directionLaunchCovered) private var covered
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var entered = false
    @State private var sheet: Sheet?
    @State private var afterSheet: (() -> Void)?
    var motion = DirectionLoadingMotion()
    #if DEBUG
    @Environment(\.companionSample) private var sample
    @Environment(\.companionDay) private var day
    #endif

    private var reduceMotion: Bool { motion.paused }
    private var wideText: Bool { size >= .xxLarge }
    private var pair: AnyLayout { wideText ? AnyLayout(VStackLayout(spacing: 9)) : AnyLayout(HStackLayout(alignment: .top, spacing: 9)) }
    private var canEnter: Bool { data.state == .ready && visible && !covered }
    private var waterAction: (() -> Void)? { data.canLogWater ? actions.water : nil }
    private var glassAction: (() -> Void)? { data.canLogWater ? actions.glass : nil }
    private var canChoose: Bool { data.diary && actions.search != nil || waterAction != nil }

    var body: some View {
        VStack(spacing: 9) {
            header
            feedback
            switch data.state {
            case .loading:
                ProgressView { Text("fuel_home_loading", tableName: "Direction") }.padding()
            case .failed:
                VStack(spacing: 10) {
                    Text("fuel_home_failed", tableName: "Direction").directionText(.bodyM)
                    if let retry = actions.retry { DirectionPrimaryButton("fuel_home_retry", action: retry) }
                }.padding()
            case .ready:
                contents.disabled(data.busy)
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .animation(reduceMotion ? nil : DirectionMotion.banner, value: data.notice)
        .onChange(of: canEnter, initial: true) { _, enter in if enter { entered = true } }
        .onChange(of: WaterFeedback(message: data.notice, logged: data.water?.actual)) { _, feedback in
            if voiceOver, visible, sheet == nil, let message = feedback.message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
        .onChange(of: data.balanceRequest) { _, request in if request != nil, data.diary { sheet = .balance } }
        .onChange(of: data.entryRequest) { _, request in if request != nil, canChoose { sheet = .entry } }
        .sheet(item: $sheet, onDismiss: {
            let action = afterSheet
            afterSheet = nil
            action?()
        }) { destination in
            Group {
                switch destination {
                case .calendar:
                    FuelCalendar(data: data) { date in finish { actions.day?(date) } }
                case .balance, .macros:
                    FuelBalanceSheet(data: data, actions: actions, macrosFirst: destination == .macros, finish: finish)
                case .entry:
                    FuelSheet(title: "fuel_home_entry") { entryChoices }
                }
            }
            .directionPresented()
        }
    }

    private func finish(_ action: @escaping () -> Void) {
        afterSheet = action
        sheet = nil
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text(String(DirectionDetailFormat.dayLabel(data.day, locale: locale, calendar: data.calendar)))
                    .directionText(.captionStrong).foregroundStyle(DirectionColor.muted)
                Text("fuel_home_title", tableName: "Direction").directionText(.titleScreen).accessibilityAddTraits(.isHeader)
                    .directionRefreshAccessibilityAction()
            }
            Spacer(minLength: 4)
            if actions.day != nil {
                Button { sheet = .calendar } label: {
                    DirectionIconView(.calendar).frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("fuel_home_calendar", tableName: "Direction"))
                .accessibilityIdentifier("fuel.calendar")
                .disabled(data.busy)
            }
        }.padding(.horizontal, 4)
    }

    @ViewBuilder private var feedback: some View {
        let retryDiary = data.state == .ready && !data.diary && actions.retry != nil
        if retryDiary || data.notice != nil || data.pending || actions.retryWater != nil || actions.undo != nil {
            DirectionCard(radius: 23) {
                VStack(alignment: .leading, spacing: 4) {
                    if let notice = data.notice { Text(String(notice)).directionText(.bodyM) }
                    if retryDiary, let retry = actions.retry {
                        Text("fuel_home_failed", tableName: "Direction").directionText(.bodyM)
                        feedbackAction("fuel_home_retry", retry)
                    }
                    if let retry = actions.retryWater {
                        feedbackAction("fuel_retry_water", retry).accessibilityIdentifier("fuel.retryWater")
                    }
                    if let undo = actions.undo {
                        feedbackAction("fuel_undo_water", undo).accessibilityIdentifier("fuel.undoWater")
                    }
                    if data.pending, let pending = actions.pending { feedbackAction("fuel_home_pending", pending) }
                }.padding(14)
            }
            .disabled(data.busy)
        }
    }

    private func feedbackAction(_ text: LocalizedStringKey, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text, tableName: "Direction").directionText(.bodyMStrong).frame(minHeight: 44)
        }.buttonStyle(.plain)
    }

    private var contents: some View {
        VStack(spacing: 9) {
            panorama.fuelGroup(0, visible: entered, reduceMotion: reduceMotion)
            pair {
                if data.diary {
                    FuelMetric(amount: data.energy, water: false, visible: entered, action: { sheet = .balance })
                        .fuelGroup(1, visible: entered, reduceMotion: reduceMotion)
                }
                if let water = data.water {
                    FuelMetric(amount: water, water: true, visible: entered, action: waterAction)
                        .fuelGroup(2, visible: entered, reduceMotion: reduceMotion)
                }
            }
            .id(data.calendar.startOfDay(for: data.day))
            if let guide = data.waterGuide, !guide.isEmpty {
                Text(String(guide)).directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
            }
            if data.diary {
                FuelMacros(data: data, visible: entered, action: { sheet = .macros })
                    .id(data.calendar.startOfDay(for: data.day)).fuelGroup(3, visible: entered, reduceMotion: reduceMotion)
                shortcuts.fuelGroup(4, visible: entered, reduceMotion: reduceMotion)
                Grid(horizontalSpacing: 9, verticalSpacing: 9) {
                    ForEach(0..<(wideText ? data.slots.count : (data.slots.count + 1) / 2), id: \.self) { row in
                        GridRow {
                            let index = row * (wideText ? 1 : 2)
                            meal(index)
                            if !wideText && index + 1 < data.slots.count { meal(index + 1) }
                        }
                    }
                }
                .id(data.calendar.startOfDay(for: data.day))
            }
        }
    }

    private var hint: LocalizedStringKey {
        guard glassAction != nil || waterAction != nil else {
            return data.diary && actions.search != nil ? "fuel_home_add_meal" : "fuel_home_day"
        }
        guard let remaining = data.water?.remaining else { return "fuel_home_add_water" }
        if remaining <= 0 { return "fuel_home_hydrated" }
        #if DEBUG
        if let sample, sample.wrappedValue.mode != .off { return "fuel_home_break" }
        #endif
        return "fuel_home_add_water"
    }

    private var panorama: some View {
        let stacked = size >= .xLarge
        return VStack(spacing: 0) {
            if stacked { message.padding(16).frame(maxWidth: .infinity, alignment: .leading) }
            HStack(spacing: 0) {
                if !stacked {
                    message.padding(.leading, 16).padding(.vertical, 11)
                        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
                }
                Color.clear.frame(maxWidth: .infinity).frame(height: stacked ? 150 : 1)
            }
            .background { FuelOrchard(paused: sheet != nil, sunUp: entered) }
        }
        .background(DirectionColor.fuelSky[0])
        .clipShape(RoundedRectangle(cornerRadius: 23))
    }

    private var message: some View {
        VStack(alignment: .leading, spacing: 5) {
            #if DEBUG
            if let sample, sample.wrappedValue.mode == .illustrated, let kind = sample.wrappedValue.kind {
                let level = day.previewLevel ?? sample.wrappedValue.level
                Text(String(DirectionDetailFormat.text("fuel_home_level", locale: locale, kind.name, level)))
                    .directionText(.captionMedium)
            }
            #endif
            Text(hint, tableName: "Direction").directionText(.titleSection, lineHeight: 24)
                .fixedSize(horizontal: false, vertical: true)
            if let glassAction {
                heroAction("fuel_home_glass", .drop, glassAction)
            } else if let waterAction {
                heroAction("fuel_home_water", .drop, waterAction)
            } else if data.diary, let search = actions.search {
                heroAction("fuel_home_search", .search) { search(nil) }
            }
        }
    }

    private func heroAction(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                DirectionIconView(icon, size: 16).accessibilityHidden(true)
                Text(title, tableName: "Direction").directionText(.labelStrong).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 9).padding(.vertical, 6).frame(minHeight: 44)
            .foregroundStyle(DirectionColor.pure).background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("fuel.panorama.action")
    }

    private var shortcuts: some View {
        let layout = size > .large ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
        return layout {
            if let scan = actions.scan { shortcut("fuel_home_scan", .scan, scan) }
            if let search = actions.search { shortcut("fuel_home_search", .search) { search(nil) } }
            if canChoose { shortcut("fuel_home_entry", .plus) { sheet = .entry } }
        }
    }

    private func shortcut(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                DirectionIconView(icon, size: 18).accessibilityHidden(true)
                Text(title, tableName: "Direction").directionText(.labelStrong).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(DirectionColor.pure, in: Capsule())
        }.buttonStyle(.plain)
    }

    @ViewBuilder private var entryChoices: some View {
        if data.diary, let search = actions.search {
            ForEach(FuelSlot.allCases.filter { $0 != .other }, id: \.self) { slot in
                Button { finish { search(slot) } } label: {
                    HStack {
                        FuelMealArt(slot: slot)
                        Text(slot.title, tableName: "Direction").directionText(.cardTitle)
                        Spacer()
                        DirectionIconView(.plus).accessibilityHidden(true)
                    }.padding(12).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
                }.buttonStyle(.plain)
            }
        }
        if let waterAction { DirectionPrimaryButton("fuel_home_add_water") { finish(waterAction) } }
    }

    private func meal(_ index: Int) -> some View {
        let slot = data.slots[index]
        let summary = data.meals[slot]
        let filled = (summary?.count ?? 0) > 0
        let action: (() -> Void)? = filled ? actions.meal.map { open in { open(slot) } } : actions.search.map { search in { search(slot) } }
        return FuelTile(action: action) {
            DirectionCard(radius: 23) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        FuelMealArt(slot: slot)
                        Spacer(minLength: 4)
                        if action != nil {
                            if filled { DirectionIconView(.right, size: 14).accessibilityHidden(true) }
                            else { DirectionIconView(.plus).frame(width: 29, height: 29).background(DirectionColor.volt, in: Circle()).accessibilityHidden(true) }
                        }
                    }.padding(.bottom, 2)
                    Text(slot.title, tableName: "Direction").directionText(.cardTitle)
                    Group {
                        if let summary, filled {
                            Text(String(FuelFormat(locale: locale).count(summary)))
                                .fuelNumber(summary, reduceMotion: reduceMotion)
                        } else {
                            Text(action == nil ? "fuel_home_empty" : "fuel_home_log", tableName: "Direction")
                        }
                    }
                    .directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 9).padding(.horizontal, 14)
            }
        }
        .fuelConfirmation(summary, color: DirectionColor.fuelGreen, reduceMotion: reduceMotion)
        .fuelGroup(index + 5, visible: entered, reduceMotion: reduceMotion)
        .accessibilityIdentifier("fuel.meal." + slot.rawValue)
    }
}

#if DEBUG
extension FuelHomeData {
    static var orchardPreview: FuelHomeData {
        FuelHomeData(day: .now, today: .now, calendar: .current, state: .ready,
                     energy: FuelAmount(value: 1420, target: 2200), protein: FuelAmount(value: 92, target: 140),
                     carbs: FuelAmount(value: 155, target: 230), fat: FuelAmount(value: 48, target: 80),
                     water: FuelAmount(value: 1250, target: 2000),
                     meals: [.breakfast: .init(count: 1, kcal: 460), .lunch: .init(count: 1, kcal: 710), .snack: .init(count: 1, kcal: 250)])
    }
}

#Preview {
    ScrollView {
        DirectionFuelHome(data: .orchardPreview,
                          actions: FuelHomeActions(day: { _ in }, search: { _ in }, scan: {}, meal: { _ in }, water: {}, glass: {}))
            .padding(.horizontal, 14)
    }
    .background(DirectionColor.cloud)
    .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
    .directionPresented()
}
#endif
