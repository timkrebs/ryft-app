#if DEBUG
import SwiftUI

struct SummitFoodDetail: View {
    let model: SummitModel
    let route: SummitRoute
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.locale) private var locale

    private var food: SummitFood { model.food }

    @ViewBuilder var body: some View {
        switch route {
        case .nutrition: ideas
        case .camera: SummitFoodCamera(model: model)
        case .review: SummitFoodReview(model: model)
        case .logged: logged
        default: EmptyView()
        }
    }

    private var goalTitle: String { model.race.active?.title ?? model.plan.goalTitle(locale) }

    private var todaySession: String {
        guard let active = model.race.active else { return model.plan.session(4, 1, locale) }
        return active.session(4, 1) ?? summit("race_free")
    }

    private var rest: Bool {
        guard let active = model.race.active else { return model.plan.unit(4, 1) == .rest }
        return active.session(4, 1) == nil
    }

    private var explanation: String {
        if rest, food.window != .eve { return summit("summit_food_rest_tip") }
        switch food.window {
        case .before: return summit("summit_food_before_tip", goalTitle)
        case .after: return summit(food.plant ? "summit_food_after_plant_tip" : "summit_food_after_tip")
        case .eve: return summit("summit_food_eve_tip")
        }
    }

    private var ideas: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 7) {
                Text(verbatim: goalTitle.uppercased()).font(.caption2.bold()).tracking(1)
                Text(verbatim: todaySession).font(.title2.bold())
                Text(verbatim: summit("summit_food_today")).font(.footnote).foregroundStyle(DirectionColor.muted)
            }
            .foodPanel()
            windows
            PantryEntry(model: model)
            HStack(spacing: 10) {
                if model.kind != nil {
                    SummitAvatar(model: model, pose: .review, size: 38)
                        .background(DirectionColor.nightDuration, in: Circle())
                }
                Text(verbatim: summit(food.ideaKey)).font(.headline).accessibilityAddTraits(.isHeader)
            }
            Text(verbatim: explanation).font(.subheadline).foregroundStyle(DirectionColor.muted)
                .fixedSize(horizontal: false, vertical: true)
            Button { food.plant.toggle() } label: {
                Text(verbatim: summit(food.plant ? "summit_food_regular" : "summit_food_plant"))
                    .font(.subheadline.bold()).padding(.horizontal, 12).padding(.vertical, 8)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(DirectionColor.cloud, in: Capsule())
            }
            .buttonStyle(SummitPress())
            .accessibilityIdentifier("summit.food.plant")
            Text(verbatim: summit("summit_food_plate")).font(.headline).accessibilityAddTraits(.isHeader)
            Button {
                if food.saved != nil { food.edit(); model.present(.review) } else { model.present(.camera) }
            } label: {
                HStack(spacing: 10) {
                    SummitFoodImage().frame(width: 54, height: 54).clipShape(RoundedRectangle(cornerRadius: 13))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: summit(food.saved == nil ? "summit_food_sample" : "summit_food_edit")).font(.subheadline.bold())
                        if let totals = food.saved?.totals {
                            Text(verbatim: summit("summit_food_kcal", totals.kcal) + " · " + totals.summary)
                                .font(.footnote).foregroundStyle(DirectionColor.muted)
                        } else {
                            Text(verbatim: summit("summit_food_photo")).font(.footnote).foregroundStyle(DirectionColor.muted)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    DirectionIconView(.right, size: 16).accessibilityHidden(true)
                }
                .multilineTextAlignment(.leading)
            }
            .buttonStyle(SummitPress())
            .accessibilityIdentifier("summit.food.plate")
            foodLink(summit("summit_food_ask", model.name), "ask", ask)
        }
    }

    private var windows: some View {
        let layout = type >= .xxLarge ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 3))
        return layout {
            ForEach(SummitFood.Window.allCases, id: \.self) { window in
                let selected = food.window == window
                Button { food.window = window } label: {
                    Text(verbatim: summit("summit_food_" + window.rawValue)).font(.footnote.bold())
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(selected ? DirectionColor.pure : Color.clear, in: Capsule())
                }
                .buttonStyle(SummitPress())
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("summit.food.window." + window.rawValue)
            }
        }
        .padding(4).background(DirectionColor.inactive.opacity(0.35), in: RoundedRectangle(cornerRadius: 26))
    }

    @ViewBuilder private var logged: some View {
        if let total = food.saved?.totals {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: summit("summit_food_kcal", total.kcal)).font(.title2.bold()).monospacedDigit()
                    .accessibilityIdentifier("summit.food.logged")
                Text(verbatim: summit("summit_food_saved")).font(.subheadline).foregroundStyle(DirectionColor.muted)
            }
            .foodPanel()
            SummitButton(title: summit("summit_food_ask_saved", model.name), action: ask)
                .accessibilityIdentifier("summit.food.ask")
            foodLink(summit("summit_food_edit"), "edit") { food.edit(); model.present(.review) }
        }
        foodLink(summit("summit_food_new"), "new") { food.discard(); model.present(.camera) }
    }

    private func ask() {
        model.context = food.savedContext ?? summit("summit_food_idea_context", goalTitle, summit(food.ideaKey))
        model.present(.chat)
    }
}

extension SummitFood.Totals {
    var summary: String { summit("summit_food_macros", protein, carbs, fat) }
}

extension View {
    fileprivate func foodPanel() -> some View {
        self.padding(15).frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 24))
    }
}

func foodLink(_ title: String, _ id: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Text(verbatim: title).font(.subheadline.bold()).frame(maxWidth: .infinity, minHeight: 44)
    }
    .buttonStyle(SummitPress())
    .accessibilityIdentifier("summit.food." + id)
}

#Preview("Nutrition") {
    ScrollView { SummitFoodDetail(model: SummitModel(), route: .nutrition).padding() }.directionPresented()
}
#endif
