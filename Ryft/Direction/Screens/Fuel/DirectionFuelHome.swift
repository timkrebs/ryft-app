import SwiftUI

struct DirectionFuelHome: View {
    private struct WaterFeedback: Equatable {
        var message: String?
        var logged: Double?
    }

    private enum Sheet: String, Identifiable {
        case calendar, balance, entry
        var id: String { rawValue }
    }

    let data: FuelHomeData
    let actions: FuelHomeActions
    #if DEBUG
    @Environment(\.ritualInput) private var rituals
    #endif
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
    private var canEnter: Bool { data.state == .ready && visible && !covered }
    private var waterAction: (() -> Void)? { data.canLogWater ? actions.water : nil }
    private var glassAction: (() -> Void)? { !data.waterReadOnly && data.canLogWater ? actions.glass : nil }
    private var canChoose: Bool { data.diary && actions.search != nil || waterAction != nil }

    var body: some View {
        VStack(spacing: 0) {
            DirectionTabHeader(tab: .fuel, day: data.day, calendar: data.calendar,
                               diary: .init(open: actions.day == nil ? nil : { sheet = .calendar }, busy: data.busy, swipe: changeDay))
            diaryContent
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
                case .balance:
                    FuelBalanceSheet(data: data, actions: actions, macrosFirst: false, finish: finish)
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

    private var diaryContent: some View {
        VStack(spacing: 9) {
            let mealHold = data.diary && data.readOnly && !data.mealConsent
            let waterHold = data.water != nil && data.waterReadOnly && !data.waterConsent
            if (mealHold || waterHold) && data.state == .ready {
                DirectionCard(radius: 23) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("fuel_read_only_title", tableName: "Direction").directionText(.bodyMStrong)
                        Text(mealHold ? (waterHold ? "fuel_read_only_both" : "fuel_read_only_meals")
                             : "fuel_read_only_water", tableName: "Direction")
                            .directionText(.bodyM).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("fuel.readOnly")
                }
            }
            if data.mealConsent || data.waterConsent {
                DirectionCard(radius: 23) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(data.mealConsent ? (data.waterConsent ? "fuel_consent_both" : "fuel_consent_meals")
                             : "fuel_live_water_consent", tableName: "Direction").directionText(.bodyM)
                        if let review = actions.reviewConsent { feedbackAction("fuel_consent_review", review) }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
                }.disabled(data.busy)
            }
            if let draft = data.waterDraft {
                DirectionCard(radius: 23) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("fuel_water_draft", tableName: "Direction").directionText(.bodyMStrong)
                        Text(String(draft)).directionText(.bodyM)
                        Text("fuel_water_draft_note", tableName: "Direction").directionText(.captionMedium)
                        if data.canSaveWaterDraft, let save = actions.saveWaterDraft {
                            DirectionPrimaryButton("fuel_water_draft_save", action: save)
                                .accessibilityIdentifier("fuel.waterDraft.save")
                        }
                        if let discard = actions.discardWaterDraft {
                            feedbackAction("fuel_live_discard", discard).accessibilityIdentifier("fuel.waterDraft.discard")
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
                }.disabled(data.busy)
            }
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
            KnowledgeSection(context: .fuel)
        }
    }

    private func changeDay(_ drag: DragGesture.Value) {
        guard let change = actions.day, !data.busy, sheet == nil,
              abs(drag.translation.width) > max(56, abs(drag.translation.height) * 2),
              let next = data.calendar.date(byAdding: .day, value: drag.translation.width < 0 ? 1 : -1, to: data.day),
              data.calendar.startOfDay(for: next) <= data.calendar.startOfDay(for: data.today) else { return }
        change(next)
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
            #if DEBUG
            if let rituals {
                RitualHero(input: rituals, scene: .nutrition)
            }
            #endif
            if data.diary {
                calories.fuelGroup(0, visible: entered, reduceMotion: reduceMotion)
                shortcuts.fuelGroup(1, visible: entered, reduceMotion: reduceMotion)
                diary.fuelGroup(2, visible: entered, reduceMotion: reduceMotion)
            } else {
                #if DEBUG
                if rituals == nil {
                    panorama.fuelGroup(0, visible: entered, reduceMotion: reduceMotion)
                } else { message }
                #else
                panorama.fuelGroup(0, visible: entered, reduceMotion: reduceMotion)
                #endif
            }
            if let water = data.water {
                FuelMetric(amount: water, water: true, readOnly: data.waterReadOnly, visible: entered, action: waterAction)
                    .fuelGroup(3, visible: entered, reduceMotion: reduceMotion)
                if data.diary, let glassAction { heroAction("fuel_home_glass", .drop, glassAction) }
            }
            if let guide = data.waterGuide, !guide.isEmpty {
                Text(String(guide)).directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
            }
        }
        .id(data.calendar.startOfDay(for: data.day))
    }

    private var calories: some View {
        let amount = data.energy
        let format = FuelFormat(locale: locale)
        return FuelTile(action: { sheet = .balance }) {
            DirectionCard {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("fuel_home_eaten", tableName: "Direction").directionText(.bodyMStrong)
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text(String(format.number(amount.actual))).directionText(.scoreM)
                                    .monospacedDigit().fuelNumber(amount.actual, reduceMotion: reduceMotion)
                                Text("fuel_home_kcal", tableName: "Direction").directionText(.labelStrong)
                            }
                        }
                        .padding(DirectionSpacing.cardPadding)
                        Spacer(minLength: 0)
                    }
                    #if DEBUG
                    .orchardHeader(stacked: size > .large, paused: sheet != nil, hasRitual: rituals != nil)
                    #else
                    .orchardHeader(stacked: size > .large, paused: sheet != nil)
                    #endif
                    progress
                }
            }
        }
        .accessibilityIdentifier("fuel.energy")
    }

    private var progress: some View {
        let amount = data.energy
        let format = FuelFormat(locale: locale)
        let layout = wideText ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return VStack(spacing: 8) {
            if let fraction = amount.fraction {
                Capsule().fill(DirectionColor.cloud)
                    .overlay {
                        Capsule().fill(DirectionColor.carbon)
                            .scaleEffect(x: fraction, anchor: .leading)
                            .animation(reduceMotion ? nil : DirectionMotion.Nutrition.update, value: fraction)
                    }
                    .frame(height: 8).accessibilityHidden(true)
            }
            layout {
                if amount.goal != nil {
                    Text(String(DirectionDetailFormat.text("fuel_home_target", locale: locale, format.number(amount.goal))))
                        .directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
                } else {
                    Text("fuel_home_goals", tableName: "Direction").directionText(.bodyMStrong)
                }
                if !wideText { Spacer(minLength: 0) }
                if let delta = amount.remaining {
                    let key = delta == 0 ? "fuel_home_reached" : delta > 0 ? "fuel_home_remaining" : "fuel_home_above"
                    Text(String(DirectionDetailFormat.text(key, locale: locale, format.energy(amount))))
                        .directionText(.captionStrong)
                }
                if !wideText { DirectionIconView(.right, size: 14).accessibilityHidden(true) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.padding(DirectionSpacing.cardPadding)
    }

    private var hint: LocalizedStringKey {
        if data.waterReadOnly { return data.readOnly || !data.diary ? "fuel_home_day" : "fuel_home_add_meal" }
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
            .background { FuelOrchard(paused: sheet != nil) }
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
        let layout = wideText ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            if let search = actions.search { shortcut("fuel_diary_search", .search, "search") { search(nil) } }
            if let barcode = actions.barcode { shortcut("fuel_diary_barcode", .readCode, "barcode", barcode) }
            if let manual = actions.manual { shortcut("fuel_diary_manual", .plus, "manual", manual) }
            if let scan = actions.scan { shortcut("fuel_diary_photo", .sparkle, "photo", scan) }
        }
    }

    private func shortcut(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                DirectionIconView(icon, size: DirectionControlMetrics.tabIcon).accessibilityHidden(true)
                Text(title, tableName: "Direction").directionText(.captionMedium).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: DirectionFuelMetrics.shortcutHeight)
            .background(icon == .sparkle ? DirectionColor.volt : DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.banner))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("fuel.add." + id)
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
        if !data.waterReadOnly, let waterAction { DirectionPrimaryButton("fuel_home_add_water") { finish(waterAction) } }
    }

    private var diary: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("meals", tableName: "Direction").directionText(.cardTitle).padding(.bottom, 6)
                if data.slots.allSatisfy({ (data.meals[$0]?.count ?? 0) < 1 }), let search = actions.search, !data.readOnly, !data.pending {
                    Button { search(nil) } label: {
                        HStack(spacing: 8) {
                            DirectionIconView(.plus, size: 16).accessibilityHidden(true)
                            Text("fuel_home_add_meal", tableName: "Direction").directionText(.bodyMStrong)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(DirectionColor.cloud, in: Capsule())
                    }
                    .buttonStyle(DirectionPressStyle())
                    .accessibilityIdentifier("fuel.meal.first")
                    .padding(.bottom, 6)
                }
                ForEach(data.slots, id: \.self) { slot in
                    if slot != data.slots.first { Divider().padding(.leading, DirectionFuelMetrics.mealIconSlot) }
                    meal(slot)
                }
            }
            .padding(.horizontal, DirectionSpacing.cardPadding).padding(.vertical, 12)
        }
    }

    private func meal(_ slot: FuelSlot) -> some View {
        let summary = data.meals[slot]
        let filled = (summary?.count ?? 0) > 0
        let action: (() -> Void)?
        if filled {
            action = actions.meal.map { open in { open(slot) } }
        } else {
            action = data.readOnly ? nil : actions.search.map { search in { search(slot) } }
        }
        return HStack(spacing: 4) {
            mealContent(slot, summary: summary, filled: filled, action: action)
            if filled, let search = actions.search, !data.readOnly, !data.pending {
                Button { search(slot) } label: {
                    DirectionIconView(.plus, size: 16)
                        .frame(width: 36, height: 36)
                        .background(DirectionColor.cloud, in: Circle())
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(DirectionPressStyle())
                .accessibilityLabel(Text("fuel_home_add_meal", tableName: "Direction"))
                .accessibilityValue(Text(slot.title, tableName: "Direction"))
                .accessibilityIdentifier("fuel.meal.add." + slot.rawValue)
            }
        }
    }

    private func mealContent(_ slot: FuelSlot, summary: FuelMealSummary?, filled: Bool, action: (() -> Void)?) -> some View {
        FuelTile(action: action) {
            HStack(spacing: 10) {
                DirectionIconView(slot.icon).accessibilityHidden(true)
                let layout = wideText ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                layout {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(slot.title, tableName: "Direction").directionText(.bodyMStrong)
                        if let summary, filled {
                            Text(String(summary.foods.isEmpty ? FuelFormat(locale: locale).count(summary) : summary.foods.joined(separator: ", ")))
                                .directionText(.small).foregroundStyle(DirectionColor.muted).lineLimit(wideText ? nil : 2)
                        } else {
                            Text(action == nil ? "fuel_home_empty" : "fuel_home_log", tableName: "Direction")
                                .directionText(.small).foregroundStyle(DirectionColor.muted)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if filled, let kcal = summary?.kcal {
                        DirectionJournalBadge(DirectionDetailFormat.text("energy_kcal", locale: locale, FuelFormat(locale: locale).number(kcal)),
                                              energyMinWidth: 64)
                            .fixedSize(horizontal: !wideText, vertical: true)
                    }
                }
                if action != nil {
                    DirectionIconView(filled ? .right : .plus, size: 16).accessibilityHidden(true)
                }
            }
            .padding(.vertical, 6).frame(minHeight: DirectionHeight.listRow)
        }
        .fuelConfirmation(summary, color: DirectionColor.fuelGreen, reduceMotion: reduceMotion)
        .accessibilityIdentifier("fuel.meal." + slot.rawValue)
    }
}

#if DEBUG
extension FuelHomeData {
    static var readOnlyPreview: Self {
        var data = orchardPreview
        data.readOnly = true
        data.waterReadOnly = true
        return data
    }

    static var orchardPreview: FuelHomeData {
        FuelHomeData(day: .now, today: .now, calendar: .current, state: .ready,
                     energy: FuelAmount(value: 1420, target: 2200), protein: FuelAmount(value: 92, target: 140),
                     carbs: FuelAmount(value: 155, target: 230), fat: FuelAmount(value: 48, target: 80),
                     water: FuelAmount(value: 1250, target: 2000),
                     meals: [.breakfast: .init(count: 1, kcal: 460, foods: ["Skyr", "Müsli"]),
                             .lunch: .init(count: 1, kcal: 710, foods: ["Reis", "Brokkoli", "Tofu"]),
                             .snack: .init(count: 1, kcal: 250, foods: ["Apfel", "Mandeln"])])
    }
}

#Preview("Fuel · Water draft") {
    let data: FuelHomeData = {
        var data = FuelHomeData.orchardPreview
        data.waterDraft = "250 ml · 30.12.2026, 08:35"
        data.canSaveWaterDraft = true
        return data
    }()
    ScrollView {
        DirectionFuelHome(data: data, actions: .init(saveWaterDraft: {}, discardWaterDraft: {})).padding(.horizontal, 14)
    }.background(DirectionColor.cloud).directionPresented()
}

#Preview("Fuel · Read only") {
    ScrollView {
        DirectionFuelHome(data: .readOnlyPreview, actions: FuelHomeActions(day: { _ in }, search: { _ in }, barcode: {}, meal: { _ in }, water: {}))
            .padding(.horizontal, 14)
    }
    .background(DirectionColor.cloud)
    .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
    .directionPresented()
}

#Preview {
    ScrollView {
        DirectionFuelHome(data: .orchardPreview,
                          actions: FuelHomeActions(day: { _ in }, search: { _ in }, manual: {}, barcode: {}, scan: {}, meal: { _ in }, water: {}, glass: {}))
            .padding(.horizontal, 14)
    }
    .background(DirectionColor.cloud)
    .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
    .directionPresented()
}
#endif
