import SwiftUI

struct FuelRemoval {
    let item: NutritionDraftItem
    let index: Int
    let remaining: [UUID]

    func canRestore(in current: [NutritionDraftItem]) -> Bool {
        (0...current.count).contains(index) && current.count < NutritionMealEditor.maximumItems
            && !remaining.contains(item.id) && current.map(\.id) == remaining
    }

    static func reveal(_ translation: CGSize) -> Bool? {
        guard abs(translation.width) >= 48, abs(translation.width) > 2 * abs(translation.height) else { return nil }
        return translation.width < 0
    }
}

/// The review stays on the editor's draft, including retry locks and the saved meal's time zone.
struct FuelMealFields: View {
    @Binding var items: [NutritionDraftItem]
    @Binding var name: String
    @Binding var consumedAt: Date
    @Binding var type: NutritionMealType
    @Binding var notes: String
    var canReuseOffline = false
    let zone: TimeZone
    let online: Bool
    let quantity: (NutritionDraftItem) -> Text
    let add: () -> Void
    var scan: (() -> Void)?
    @State private var revealed: UUID?
    @State private var removal: FuelRemoval?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled
    @Environment(\.locale) private var displayLocale
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Foods").directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                if let total = NutritionDraftItem.estimatedTotal(items) {
                    Text(verbatim: "≈ \(NutritionDisplay.number(total.rounded(), locale: displayLocale)) kcal")
                        .directionText(.bodyMStrong).monospacedDigit()
                        .accessibilityIdentifier("fuel.review.kcal")
                }
            }
            ForEach($items) { $item in
                Divider()
                HStack(spacing: 8) {
                    if item.selection.foodId != nil {
                        NavigationLink {
                            FuelMealQuantity(item: $item)
                        } label: {
                            row(item, editable: true)
                        }
                        .buttonStyle(DirectionPressStyle())
                        .accessibilityIdentifier("nutrition.meal.quantity")
                    } else {
                        row(item, editable: false)
                    }
                    Button(role: .destructive) {
                        remove(item)
                    } label: {
                        DirectionIconView(.x, size: 16)
                            .foregroundStyle(DirectionColor.carbon)
                            .frame(width: 32, height: 32).background(DirectionColor.cloud, in: Circle())
                            .frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(DirectionPressStyle())
                    .accessibilityLabel(Text("Remove \(item.name)"))
                    .accessibilityIdentifier("nutrition.meal.remove")
                }
                .contentShape(Rectangle())
                .simultaneousGesture(DragGesture(minimumDistance: 28).onEnded { drag in
                    guard enabled, let open = FuelRemoval.reveal(drag.translation) else { return }
                    revealed = open ? item.id : nil
                })
                if revealed == item.id {
                    HStack {
                        if item.selection.foodId != nil {
                            NavigationLink {
                                FuelMealQuantity(item: $item)
                            } label: {
                                Text("Edit amount").directionText(.bodyMStrong).frame(minHeight: 44)
                            }
                        }
                        Spacer(minLength: 8)
                        Button(role: .destructive) { remove(item) } label: {
                            Text("Remove \(item.name)").directionText(.bodyMStrong)
                                .multilineTextAlignment(.trailing).frame(minHeight: 44)
                        }
                    }
                    .buttonStyle(DirectionPressStyle())
                }
            }
            if let removal, removal.canRestore(in: items) {
                HStack {
                    Text("Removed \(removal.item.name)").directionText(.bodyM).lineLimit(2)
                    Spacer(minLength: 4)
                    Button {
                        guard removal.canRestore(in: items) else { return }
                        items.insert(removal.item, at: removal.index)
                        self.removal = nil
                    } label: {
                        Text("Undo").directionText(.bodyMStrong).frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(DirectionPressStyle())
                    .accessibilityIdentifier("fuel.meal.undo")
                }
            }
            if let scan {
                Button(action: scan) {
                    Label("Scan next product", systemImage: "barcode.viewfinder")
                        .directionText(.bodyMStrong).frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(DirectionColor.pure).background(DirectionColor.scoreSurface, in: Capsule())
                }
                .buttonStyle(DirectionPressStyle())
                .disabled(items.count >= NutritionMealEditor.maximumItems || !online)
                .accessibilityIdentifier("fuel.scan.next")
            }
            DirectionSecondaryButton("fuel_live_add", action: add)
                .disabled(items.count >= NutritionMealEditor.maximumItems || (!online && !canReuseOffline))
                .accessibilityIdentifier("nutrition.addFood")
        }.fuelMealCard()
        .animation(reduceMotion ? nil : DirectionMotion.Nutrition.update, value: revealed)
        .onChange(of: items.map(\.id)) { _, _ in
            if removal?.canRestore(in: items) == false { removal = nil }
        }

        VStack(alignment: .leading, spacing: 10) {
            Text("Meal details").directionText(.cardTitle).accessibilityAddTraits(.isHeader)
            FuelMealInput(title: Text("Name"), value: $name)
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                Text("Eaten at").directionText(.labelStrong).accessibilityHidden(true)
                if size < .xxLarge { Spacer(minLength: 0) }
                DatePicker("Eaten at", selection: $consumedAt)
                    .labelsHidden()
                    .environment(\.timeZone, zone)
                    .frame(minHeight: 44)
            }
            Divider()
            layout {
                Text("Meal type").directionText(.labelStrong).accessibilityHidden(true)
                if size < .xxLarge { Spacer(minLength: 0) }
                Picker("Meal type", selection: $type) {
                    ForEach(NutritionMealType.allCases) { entry in
                        Text((FuelSlot(rawValue: entry.rawValue) ?? .other).title, tableName: "Direction").tag(entry)
                    }
                }
                .labelsHidden().pickerStyle(.menu).frame(minHeight: 44)
                .accessibilityIdentifier("nutrition.meal.type")
            }
            FuelMealInput(title: Text("Notes"), value: $notes)
        }
        .tint(DirectionColor.carbon)
        .fuelMealCard()
    }

    private func remove(_ item: NutritionDraftItem) {
        guard enabled, let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        withAnimation(reduceMotion ? nil : DirectionMotion.Nutrition.update) {
            items.remove(at: index)
            removal = FuelRemoval(item: item, index: index, remaining: items.map(\.id))
            revealed = nil
        }
    }

    private func row(_ item: NutritionDraftItem, editable: Bool) -> some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: item.name).directionText(.bodyMStrong)
                quantity(item).directionText(.label).foregroundStyle(DirectionColor.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if editable { DirectionIconView(.right, size: 16).foregroundStyle(DirectionColor.chevron).accessibilityHidden(true) }
        }
        .multilineTextAlignment(.leading).frame(minHeight: 44).contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct FuelMealQuantity: View {
    @Binding var item: NutritionDraftItem
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var quantity = ""
    private func choose(_ value: Double) {
        quantity = NutritionDisplay.editableQuantity(value, locale: locale)
    }

    var body: some View {
        let proposed = item.previewChangingQuantity(quantity, locale: locale)
        FuelEditorPage(title: Text(verbatim: item.name), back: { dismiss() }) {
            VStack(alignment: .leading, spacing: 12) {
                if let energy = proposed?.estimatedEnergy {
                    Text(verbatim: "≈ \(NutritionDisplay.number(energy.rounded(), locale: locale)) kcal")
                        .directionText(.titleSection).monospacedDigit()
                        .accessibilityIdentifier("fuel.quantity.energy")
                }
                FuelMealInput(title: Text("Quantity"), value: $quantity)
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("nutrition.quantity.value")
                HStack {
                    Text("Unit").directionText(.labelStrong)
                    Spacer()
                    Text(verbatim: item.displayUnit).directionText(.bodyM)
                }.accessibilityElement(children: .combine)
                if let unit = item.selection.unit, unit == "g" || unit == "ml" {
                    FuelAmountChoices(unit: unit, quantity: proposed?.selection.quantity, choose: choose)
                }
                FuelAmountScale(current: proposed?.selection.quantity, original: item.selection.quantity, choose: choose)
                if proposed == nil && !quantity.isEmpty {
                    Text("Check the amount. Use a positive number with up to six decimal places.")
                        .directionText(.bodyM)
                }
            }.fuelMealCard()
        }
        .safeAreaInset(edge: .bottom) {
            DirectionPrimaryButton("fuel_apply_food") {
                guard let proposed else { return }
                item = proposed
                dismiss()
            }
            .disabled(proposed == nil)
            .accessibilityIdentifier("nutrition.quantity.apply")
            .padding(14).background(DirectionColor.cloud)
        }
        .onAppear { quantity = item.selection.quantity.map { NutritionDisplay.editableQuantity($0, locale: locale) } ?? "" }
    }
}

private struct FuelMealInput: View {
    let title: Text
    @Binding var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            title.directionText(.labelStrong)
            TextField("", text: $value, axis: .vertical)
                .font(.body).foregroundStyle(DirectionColor.carbon)
                .padding(.horizontal, 12).padding(.vertical, 8).frame(minHeight: 48)
                .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 14))
                .accessibilityLabel(title)
        }
    }
}

struct FuelMealProblem: View {
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            DirectionIconView(.info).accessibilityHidden(true)
            Text(verbatim: message).directionText(.bodyM)
        }
        .fuelMealCard()
        .onChange(of: message, initial: true) { AccessibilityNotification.Announcement(message).post() }
    }
}

private extension View {
    func fuelMealCard() -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 22))
    }
}

#if DEBUG
#Preview("Meal review") {
    let food = NutritionDraftItem(name: "Apple", inputMethod: "manual_entry",
                                  selection: NutritionMealSelection(foodId: UUID(), quantity: 150, unit: "g"))
    NavigationStack {
        FuelEditorPage(title: Text("Edit meal"), back: {}) {
            FuelMealFields(items: .constant([food]), name: .constant(""), consumedAt: .constant(.now),
                           type: .constant(.lunch), notes: .constant(""), zone: .current, online: true,
                           quantity: { _ in Text(verbatim: "150 g") }, add: {})
            FuelMealProblem(message: NutritionInputError.invalidNumber.localizedDescription)
        }
    }.directionPresented()
}

#Preview("Meal quantity") {
    let food = NutritionDraftItem(name: "Apple", inputMethod: "manual_entry",
                                  selection: NutritionMealSelection(foodId: UUID(), quantity: 150, unit: "g"))
    FuelMealQuantity(item: .constant(food)).directionPresented()
}
#endif
