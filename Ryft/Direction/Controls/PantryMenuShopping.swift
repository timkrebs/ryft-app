#if DEBUG
import SwiftUI

struct PantryShopping: View {
    let model: SummitModel
    private var flow: PantryFlow { model.pantry }
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { model.reduced || motion.reduceMotion }

    var body: some View {
        let items = flow.draft.shopping(flow.phase)
        let ids = items.keys.sorted {
            PantryDraft.ingredient($0).localizedStandardCompare(PantryDraft.ingredient($1)) == .orderedAscending
        }
        let done = Set(ids.filter { flow.isChecked($0) })
        let left = items.count - done.count
        VStack(alignment: .leading, spacing: 9) {
            overview(total: items.count, checked: done.count)
            if !ids.isEmpty {
                PantryMenuReply(model: model, message: summit("pantry_menu_explain"))
                VStack(spacing: 0) {
                    ForEach(ids, id: \.self) { ingredient in
                        if ingredient != ids.first { Divider() }
                        row(ingredient, uses: items[ingredient, default: 0], checked: done.contains(ingredient), left: left)
                    }
                }.padding(.vertical, -8).summitCard()
            }
        }
    }

    private func status(_ left: Int) -> String {
        switch left {
        case 0: summit("pantry_menu_done")
        case 1: summit("pantry_menu_one")
        default: summit("pantry_menu_left", left)
        }
    }

    private func overview(total: Int, checked: Int) -> some View {
        let fraction = total > 0 ? Double(checked) / Double(total) : 0
        return VStack(alignment: .leading, spacing: 8) {
            PantryMenuPhase(flow: flow)
            VStack(alignment: .leading, spacing: 9) {
                Text(verbatim: total > 0 ? status(total - checked) : summit("pantry_menu_empty"))
                    .font(.title.bold()).tracking(-0.7).fixedSize(horizontal: false, vertical: true)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: checked)
                Capsule().fill(DirectionColor.scoreTrack)
                    .overlay(alignment: .leading) {
                        Capsule().fill(DirectionColor.volt).scaleEffect(x: fraction, anchor: .leading)
                            .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: fraction)
                    }
                    .frame(height: 8).accessibilityHidden(true)
                if total > 0 {
                    Text(verbatim: summit("pantry_menu_progress", checked, total, flow.draft.slots.count * 7))
                        .font(.footnote).foregroundStyle(DirectionColor.scoreSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("pantry.progress")
        }
        .padding(.top, -7).summitCard(dark: true)
    }

    private func row(_ ingredient: Int, uses: Int, checked: Bool, left: Int) -> some View {
        let name = PantryDraft.ingredient(ingredient)
        let review = flow.needsReview(ingredient)
        let state = review ? summit("pantry_menu_check") : summit(checked ? "pantry_menu_checked" : "pantry_menu_open")
        return Button {
            flow.toggle(ingredient)
            if checked != flow.isChecked(ingredient) {
                AccessibilityNotification.Announcement(status(left + (checked ? 1 : -1))).post()
            }
        } label: {
            HStack(spacing: 11) {
                RoundedRectangle(cornerRadius: 7)
                    .fill(checked ? DirectionColor.volt : DirectionColor.pure)
                    .overlay {
                        RoundedRectangle(cornerRadius: 7).strokeBorder(DirectionColor.scoreTrack, lineWidth: 1.4)
                        if checked {
                            Path { path in
                                path.addLines([CGPoint(x: 5, y: 11), CGPoint(x: 9, y: 15), CGPoint(x: 17, y: 7)])
                            }
                            .stroke(DirectionColor.scoreSurface, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                        }
                    }
                    .frame(width: 22, height: 22)
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: name).strikethrough(checked).font(.subheadline.weight(.medium))
                        .foregroundStyle(checked ? DirectionColor.muted : DirectionColor.scoreSurface)
                    if review { Text(verbatim: state).font(.caption.bold()) }
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Text(verbatim: String(uses) + "×").font(.footnote.weight(.medium))
                    .foregroundStyle(DirectionColor.scoreTrack).fixedSize()
            }
            .padding(.vertical, 7).frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(SummitPress())
        .accessibilityLabel(name + ", " + summit("pantry_menu_uses", uses))
        .accessibilityValue(state)
        .accessibilityAddTraits(checked ? .isSelected : [])
        .accessibilityIdentifier("pantry.check.\(ingredient)")
    }
}

#Preview {
    ScrollView { PantryShopping(model: SummitModel()).padding(14) }.background(DirectionColor.cloud).directionPresented()
}
#endif
