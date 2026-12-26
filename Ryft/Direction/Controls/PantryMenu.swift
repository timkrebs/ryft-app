#if DEBUG
import SwiftUI

struct PantryMenu: View {
    let model: SummitModel
    private var flow: PantryFlow { model.pantry }
    private var draft: PantryDraft { flow.draft }
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { model.reduced || motion.reduceMotion }
    @AccessibilityFocusState private var mealFocus: Int?
    @State private var source: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            RaceWeekPair {
                Text(verbatim: draft.date(flow.phase, flow.day)).font(.title3.bold()).accessibilityAddTraits(.isHeader)
            } trailing: {
                Text(verbatim: summit(flow.accepted ? "pantry_menu_accepted" : "pantry_menu_draft"))
                    .font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 5)
                    .background(flow.accepted ? DirectionColor.volt : SummitInk.lavender, in: Capsule())
            }
            calendar
            preferences
            ForEach(draft.slots, id: \.self) { slot in
                let recipe = draft.recipe(flow.phase, flow.day, slot)
                Button {
                    source = slot
                    flow.detail = slot
                } label: {
                    PantryMealCard(draft: draft, phase: flow.phase, day: flow.day, slot: slot, recipe: recipe, quiet: reduceMotion)
                        .id(recipe)
                }
                .buttonStyle(SummitPress())
                .disabled(recipe < 0)
                .accessibilityIdentifier("pantry.meal.\(slot)")
                .accessibilityFocused($mealFocus, equals: slot)
                .id(slot)
            }
            PantryMenuReply(model: model, message: draft.explanation(flow.phase, flow.day))
            RaceWeekPair {
                chip(summit(draft.morning ? "pantry_menu_late" : "pantry_menu_early"), id: "move") {
                    flow.ask(summit(draft.morning ? "pantry_menu_evening" : "pantry_menu_morning"))
                }.disabled(!flow.ready)
            } trailing: {
                chip(summit("pantry_menu_ask", model.name), id: "ask") { flow.go(0) }
            }
        }
        .onChange(of: flow.detail) { old, new in
            if new == nil, let old { source = old; restoreFocus() }
        }
        .onAppear { restoreFocus() }
    }

    private func restoreFocus() {
        guard flow.detail == nil, let source else { return }
        mealFocus = source
        self.source = nil
    }

    private var calendar: some View {
        let start = draft.start(flow.day)
        return VStack(alignment: .leading, spacing: 6) {
            PantryMenuPhase(flow: flow)
            PantryDays(model: model)
            RaceWeekPair {
                Text(verbatim: draft.training(flow.phase, flow.day)).font(.subheadline.bold())
            } trailing: {
                Text(verbatim: start.isEmpty ? summit("pantry_data_day_\(flow.day)") : summit("pantry_menu_clock", start))
                    .font(.caption).foregroundStyle(DirectionColor.scoreSecondary)
            }
            .padding(.top, 5).accessibilityElement(children: .combine)
        }.padding(.top, -7).summitCard(dark: true)
    }

    private var preferences: some View {
        let diet = draft.diet == 0 && !draft.fish ? summit("pantry_menu_nofish") : summit("pantry_menu_diet_\(draft.diet)")
        let time = summit(draft.quick ? "pantry_menu_quick" : "pantry_menu_any")
        return RaceWeekPair {
            Text(verbatim: diet + " · " + time).font(.footnote.weight(.medium))
        } trailing: {
            chip(summit("pantry_menu_edit"), id: "preferences") { flow.editPreferences() }.disabled(!flow.ready)
        }
        .padding(.horizontal, 11).padding(.vertical, 4)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 19))
    }

    private func chip(_ title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title).font(.footnote.bold()).fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12).padding(.vertical, 9)
                .background(id == "preferences" ? DirectionColor.cloud : DirectionColor.pure, in: Capsule())
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(SummitPress())
        .accessibilityIdentifier("pantry." + id)
    }
}

struct PantryMenuPhase: View {
    let flow: PantryFlow

    var body: some View {
        RaceWeekPair {
            Text(verbatim: summit("pantry_menu_phase_\(flow.phase)")).font(.headline).accessibilityAddTraits(.isHeader)
        } trailing: {
            Button(action: flow.changePhase) {
                Text(verbatim: summit("pantry_menu_switch_\(flow.phase)")).font(.footnote.bold()).underline()
                    .foregroundStyle(DirectionColor.volt).frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(SummitPress())
            .accessibilityIdentifier("pantry.phase")
        }
    }
}

private struct PantryDays: View {
    let model: SummitModel
    private var flow: PantryFlow { model.pantry }
    private var motion = DirectionInteractionMotion()
    @ScaledMetric(relativeTo: .caption) private var minimum: CGFloat = 38

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: max(44, minimum)), spacing: 0)], spacing: 4) {
            ForEach(0 ..< 7, id: \.self) { day in
                let selected = flow.day == day
                let active = !flow.draft.start(day).isEmpty
                let reduceMotion = motion.reduceMotion || model.reduced
                Button { flow.showDay(day) } label: {
                    VStack(spacing: 3) {
                        Text(verbatim: summit("pantry_menu_day_\(day)")).font(.caption)
                        Text(verbatim: String((flow.phase == 0 ? 11 : 22) + day)).font(.footnote.bold())
                        Circle().fill(selected ? DirectionColor.scoreSurface : DirectionColor.volt)
                            .frame(width: 4, height: 4).opacity(active ? 1 : 0)
                    }
                    .foregroundStyle(selected ? DirectionColor.scoreSurface : DirectionColor.pure)
                    .padding(.vertical, 6).frame(maxWidth: .infinity, minHeight: 44)
                    .background(selected ? DirectionColor.volt : DirectionColor.scoreTrack, in: RoundedRectangle(cornerRadius: 13))
                    .padding(.horizontal, 2).contentShape(Rectangle())
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: selected)
                }
                .buttonStyle(SummitPress())
                .accessibilityLabel(flow.draft.date(flow.phase, day))
                .accessibilityValue(flow.draft.training(flow.phase, day))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("pantry.day.\(day)")
                .id(day + 100)
            }
        }
    }
}

private struct PantryMealCard: View {
    let draft: PantryDraft
    let phase: Int
    let day: Int
    let slot: Int
    let recipe: Int
    let quiet: Bool
    @Environment(\.dynamicTypeSize) private var type
    @State private var shown = false

    var body: some View {
        let reduceMotion = quiet
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 9)) : AnyLayout(HStackLayout(spacing: 11))
        let link = draft.link(phase, day, slot)
        layout {
            if recipe >= 0 {
                PantryPlate(recipe: recipe, entrance: 0).frame(width: 47, height: 47)
                    .frame(width: 53, height: 53).background(PantryPlate.tone(recipe), in: RoundedRectangle(cornerRadius: 16))
            }
            HStack(spacing: 7) {
                VStack(alignment: .leading, spacing: 3) {
                    if recipe >= 0 {
                        let time = draft.time(day, slot)
                        let duration = summit("pantry_menu_minutes", PantryDraft.minutes(recipe))
                        Text(verbatim: [time, summit("pantry_menu_slot_\(slot)"), duration].joined(separator: " · "))
                            .font(.caption.weight(.medium)).foregroundStyle(DirectionColor.muted)
                        Text(verbatim: PantryDraft.name(recipe)).font(.subheadline.bold())
                        if !link.isEmpty {
                            Text(verbatim: link).font(.caption.weight(.semibold)).foregroundStyle(DirectionColor.scoreTrack)
                        }
                    } else {
                        Text(verbatim: summit("pantry_menu_unavailable")).font(.footnote)
                    }
                }
                .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                if recipe >= 0 { DirectionIconView(.right, size: 16).accessibilityHidden(true) }
            }
        }
        .padding(.vertical, 9).padding(.horizontal, 11)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 20))
        .opacity(reduceMotion || shown ? 1 : 0.2).offset(y: reduceMotion || shown ? 0 : 7)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: shown)
        .onAppear { shown = true }
    }
}

#Preview {
    ScrollView { PantryMenu(model: SummitModel()).padding(14) }.background(DirectionColor.cloud).directionPresented()
}
#endif
