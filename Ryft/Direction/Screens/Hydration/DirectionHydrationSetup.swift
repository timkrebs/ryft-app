import SwiftUI

struct DirectionHydrationSetup: View {
    struct Copy {
        let title, stickerID, name, drink, volume, mode, instant, ask, include, caffeine, logNow, hint: String
    }

    let copy: Copy
    let stickerID: String
    @Binding var name: String
    let drinks: [DirectionPromptAction]
    let selectedDrink: String
    @Binding var volume: String
    @Binding var ask: Bool
    @Binding var include: Bool
    @Binding var caffeine: String
    @Binding var logNow: Bool
    let editing: Bool
    var feedback: String?
    var problem: String?
    let write: DirectionPromptAction
    let save: DirectionPromptAction
    let close: () -> Void
    @Environment(\.dynamicTypeSize) private var size

    private var busy: Bool { write.busy || save.busy }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                header
                form.disabled(!editing || busy)
                if let feedback { DirectionPromptLabel(feedback, .bodyLMedium) }
                if let problem {
                    DirectionPromptLabel(problem, .bodyLMedium).accessibilityIdentifier("hydration.sticker.problem")
                }
                actions
            }
            .padding(.horizontal, DirectionSpacing.cardPadding)
            .padding(.bottom, DirectionSpacing.controlPadding)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(DirectionColor.carbon)
        .directionCoverSurface()
        .interactiveDismissDisabled(busy)
        .accessibilityAction(.escape) { if !busy { close() } }
    }

    private var header: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap))
            : AnyLayout(ZStackLayout(alignment: .leading))
        return layout {
            DirectionCircleButton(.x, label: "close", backdrop: DirectionColor.cloud, action: close)
                .disabled(busy).accessibilityIdentifier("hydration.setup.close")
            DirectionPromptLabel(copy.title, .button)
                .multilineTextAlignment(.center)
                .padding(.horizontal, size.isAccessibilitySize ? 0 : DirectionHeight.hitArea)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder private var form: some View {
        DirectionHydrationRow(label: copy.stickerID, value: String(stickerID.prefix(8)))
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(DirectionPromptCopy.label(copy.stickerID))
            .accessibilityValue(DirectionPromptCopy.label(stickerID))
            .accessibilityIdentifier("hydration.sticker.id")
        DirectionLabeledField(label: DirectionPromptCopy.label(copy.name), value: $name)
            .accessibilityIdentifier("hydration.sticker.name")
        section(copy.drink)
        drinkChoices
        DirectionLabeledField(label: DirectionPromptCopy.label(copy.volume), value: $volume, keyboard: .numberPad)
            .accessibilityIdentifier("hydration.sticker.volume")
        section(copy.mode)
        DirectionSelectRow(text: DirectionPromptCopy.label(copy.instant), kind: .radio, selected: !ask) { ask = false }
        DirectionSelectRow(text: DirectionPromptCopy.label(copy.ask), kind: .radio, selected: ask) { ask = true }
        VStack(spacing: 0) {
            toggle(copy.include, isOn: $include)
            DirectionColor.hairline.frame(height: DirectionStroke.hairline)
            toggle(copy.logNow, isOn: $logNow)
        }
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
        if include {
            DirectionLabeledField(label: DirectionPromptCopy.label(copy.caffeine), value: $caffeine, keyboard: .decimalPad)
        }
    }

    private func section(_ title: String) -> some View {
        DirectionPromptLabel(title, .labelMedium).foregroundStyle(DirectionColor.muted).accessibilityAddTraits(.isHeader)
    }

    private var drinkChoices: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.iconGap))
        let chips = layout {
            ForEach(drinks, id: \.identifier) { drink in
                DirectionFilterChip(DirectionPromptCopy.label(drink.title), selected: selectedDrink == drink.identifier,
                                    width: DirectionHeight.hitArea, action: drink.perform)
                    .accessibilityIdentifier("hydration.drink.\(drink.identifier)")
            }
        }
        return Group {
            if size.isAccessibilitySize {
                chips
            } else {
                ScrollView(.horizontal) { chips }.scrollIndicators(.hidden)
                    .padding(.vertical, (DirectionHeight.chip - DirectionHeight.hitArea) / 2)
            }
        }
    }

    private func toggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) { DirectionPromptLabel(title, .bodyLMedium) }
            .toggleStyle(DirectionToggleStyle())
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .frame(minHeight: DirectionControlMetrics.switchHeight + 30)
    }

    private var actions: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            DirectionPromptLabel(copy.hint, .caption)
                .foregroundStyle(DirectionColor.muted)
                .multilineTextAlignment(.center)
                .padding(.bottom, DirectionControlMetrics.tickGap)
            DirectionActionButton(text: DirectionPromptCopy.label(write.title), fill: DirectionColor.volt, ink: DirectionColor.carbon,
                                  busy: write.busy, action: write.perform)
                .disabled(!write.enabled || busy).accessibilityIdentifier(write.identifier)
            DirectionActionButton(text: DirectionPromptCopy.label(save.title), fill: .clear, ink: DirectionColor.muted,
                                  quiet: true, busy: save.busy, action: save.perform)
                .disabled(!save.enabled || busy).accessibilityIdentifier(save.identifier)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
        .padding(.top, DirectionSpacing.titlePadding)
    }
}

#if DEBUG
#Preview("Set up sticker") {
    DirectionHydrationSetup(copy: .init(title: "Set up sticker", stickerID: "Sticker ID", name: "Sticker name", drink: "Drink type",
                                       volume: "Custom volume (ml)", mode: "Logging mode", instant: "Instant", ask: "Ask (50 % or 100 %)",
                                       include: "Include caffeine", caffeine: "Caffeine (mg)", logNow: "Log a drink now",
                                       hint: "Hold your iPhone near the sticker."),
                            stickerID: "RY-4F2A", name: .constant("Desk bottle"),
                            drinks: ["Water", "Electrolytes", "Coffee", "Tea"].map { .init(title: $0, identifier: $0, perform: {}) },
                            selectedDrink: "Water", volume: .constant("500"), ask: .constant(false), include: .constant(false),
                            caffeine: .constant(""), logNow: .constant(false), editing: true,
                            write: .init(title: "Write sticker", identifier: "write", perform: {}),
                            save: .init(title: "Save", identifier: "save", perform: {}), close: {})
        .directionPresented()
}
#endif
