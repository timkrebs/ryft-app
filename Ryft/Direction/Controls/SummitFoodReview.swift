#if DEBUG
import SwiftUI

struct SummitFoodReview: View {
    let model: SummitModel
    @State private var replacing = false
    @State private var expanded = false
    @State private var announcement: String?
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    private var food: SummitFood { model.food }
    private var vertical: Bool { size >= .xxLarge }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let draft = food.draft {
                summary(draft.totals)
                ForEach(SummitFood.Item.allCases, id: \.self) { item in
                    if let grams = draft.grams[item] {
                        portion(item, grams)
                        Divider()
                    }
                }
                options(draft)
                Text(verbatim: summit(draft.valid ? "summit_food_check" : "summit_food_empty"))
                    .font(.footnote).foregroundStyle(DirectionColor.muted)
                SummitButton(title: summit(food.calories == nil ? "summit_food_save" : "summit_food_update")) {
                    guard model.current == .review, food.save() else { return }
                    replacing = false
                    model.present(.logged)
                }
                .disabled(!food.canSave || replacing)
                .accessibilityIdentifier("summit.food.save")
                if replacing {
                    SummitButton(title: summit("summit_food_confirm"), action: rescan)
                        .accessibilityIdentifier("summit.food.confirm")
                    foodLink(summit("summit_food_keep"), "keep") { replacing = false }
                } else {
                    foodLink(summit("summit_food_new"), "new") {
                        if food.dirty { replacing = true } else { rescan() }
                    }
                }
            }
        }
        .onAppear { if food.draft == nil { food.edit() } }
        .task(id: announcement) {
            guard let announcement, voiceOver else { return }
            do { try await Task.sleep(for: .milliseconds(260)) } catch { return }
            guard !Task.isCancelled, model.current == .review else { return }
            AccessibilityNotification.Announcement(announcement).post()
        }
    }

    private func rescan() {
        replacing = false
        food.discard()
        model.present(.camera)
    }

    private func summary(_ totals: SummitFood.Totals) -> some View {
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 10))
        return VStack(alignment: .leading, spacing: 7) {
            layout {
                Text(verbatim: summit("summit_food_estimate")).font(.headline)
                if !vertical { Spacer(minLength: 0) }
                number(summit("summit_food_kcal", totals.kcal), value: totals.kcal)
                    .font(.title.weight(.heavy)).tracking(-1)
                    .accessibilityIdentifier("summit.food.total")
            }
            Text(verbatim: totals.summary).font(.footnote).monospacedDigit().foregroundStyle(DirectionColor.scoreSecondary)
        }
        .summitCard(dark: true)
    }

    private func number(_ string: String, value: Int) -> some View {
        let reduceMotion = reduced || model.reduced || voiceOver
        return Text(verbatim: string).monospacedDigit()
            .contentTransition(reduceMotion ? .identity : .numericText(value: Double(value)))
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: value)
    }

    private func portion(_ item: SummitFood.Item, _ grams: Int) -> some View {
        let estimate = item.estimate(grams)
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 6))
        return layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: summit("summit_food_" + item.rawValue)).font(.subheadline)
                number(summit("summit_food_kcal", estimate.kcal), value: estimate.kcal)
                    .font(.footnote).foregroundStyle(DirectionColor.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 3) {
                adjust(item, grams, increase: false)
                number(summit("summit_food_grams", grams), value: grams).font(.subheadline.bold()).frame(minWidth: 52)
                adjust(item, grams, increase: true)
            }
        }
    }

    private func adjust(_ item: SummitFood.Item, _ grams: Int, increase: Bool) -> some View {
        let title = summit("summit_food_" + item.rawValue)
        let key = increase ? "plus" : "minus"
        return Button {
            food.adjust(item, by: increase ? 10 : -10)
            if let value = food.draft?.grams[item] {
                announcement = title + " · " + summit("summit_food_grams", value)
            }
        } label: {
            Text(verbatim: increase ? "+" : "−").font(.headline.bold())
                .frame(width: 36, height: 36).background(DirectionColor.cloud, in: Circle())
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(SummitPress())
        .disabled(increase && grams == 800)
        .accessibilityLabel(summit(!increase && grams == 10 ? "summit_food_remove" : "summit_food_" + key, title))
        .accessibilityIdentifier("summit.food." + item.rawValue + "." + key)
    }

    private func options(_ draft: SummitFood.Plate) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(SummitFood.Item.allCases, id: \.self) { item in
                if draft.grams[item] == nil {
                    foodLink(summit("summit_food_add", summit("summit_food_" + item.rawValue)), "add." + item.rawValue) { food.add(item) }
                }
            }
            DisclosureGroup(isExpanded: $expanded) {
                Picker(summit("summit_food_meal"), selection: Binding(get: { draft.meal }, set: food.setMeal)) {
                    ForEach(SummitFood.Meal.allCases, id: \.self) { meal in
                        Text(verbatim: summit("summit_food_" + meal.rawValue)).tag(meal)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                DatePicker(summit("summit_food_time"), selection: Binding(get: { draft.time }, set: food.setTime), displayedComponents: .hourAndMinute)
                    .frame(minHeight: 44)
                ForEach(SummitFood.Item.allCases, id: \.self) { item in
                    if draft.grams[item] != nil {
                        foodLink(summit("summit_food_remove", summit("summit_food_" + item.rawValue)),
                                 "remove." + item.rawValue) { food.remove(item) }
                    }
                }
            } label: {
                Text(verbatim: summit("summit_food_details")).font(.subheadline.bold()).frame(minHeight: 44)
            }
            .tint(DirectionColor.scoreSurface)
        }
    }
}

#Preview("Review") {
    let model = SummitModel()
    ScrollView {
        SummitFoodReview(model: model).padding()
            .onAppear {
                model.present(.review)
                if let token = model.food.beginScan() { _ = model.food.finish(token) }
            }
    }.directionPresented()
}
#endif
