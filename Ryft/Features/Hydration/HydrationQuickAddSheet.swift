import SwiftUI

struct HydrationQuickAddSheet: View {
    let add: (Int) -> Void

    @Environment(\.locale) private var locale
    @State private var showsCustom = false
    @State private var customVolume = ""

    private var validVolume: Int? {
        guard let volume = Int(customVolume.trimmingCharacters(in: .whitespacesAndNewlines)),
              HydrationScanCoordinator.quickAddVolumeRange.contains(volume) else { return nil }
        return volume
    }

    var body: some View {
        SheetFrame(Text("Add water")) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                GroupedCard {
                    ForEach([250, 500, 750], id: \.self) { volume in
                        let amount = HydrationLabels.volume(volume, locale: locale)
                        GroupedRow.action(amount, systemImage: "plus") { add(volume) }
                            .accessibilityLabel(Text("Add \(amount) of water"))
                    }
                    GroupedRow.toggle(Text("Custom volume"), isOn: $showsCustom)
                    if showsCustom {
                        FormField(Text("Custom volume (ml)")) {
                            TextField("Custom volume (ml)", text: $customVolume)
                                .keyboardType(.numberPad)
                        }
                    }
                }
                if showsCustom {
                    if !customVolume.isEmpty, validVolume == nil {
                        InlineMessage(message: String(localized: "Enter a volume from 1 to 5,000 ml."),
                                      systemImage: "exclamationmark.circle")
                    }
                    PillButton(Text("Add water"), systemImage: PillButton.Icon.confirm) {
                        if let validVolume { add(validVolume) }
                    }
                    .disabled(validVolume == nil)
                }
            }
            .frame(maxWidth: SubpageSpec.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .sheetDetents()
    }
}

#Preview("Quick log · Add water") {
    DarkPreview {
        HydrationQuickAddSheet { _ in }
            .presentedRoot()
    }
}
