import SwiftUI

struct HydrationDuplicateSheet: View {
    let tag: HydrationTag
    let logAgain: () -> Void
    let changeLast: () -> Void
    let deleteLast: () -> Void
    var canChangeLast = true

    var body: some View {
        SheetFrame(Text("Already logged just now")) {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                if let name = tag.name {
                    Text(verbatim: name)
                        .font(.ryft(.headline))
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                PillButton(Text("Log again"), systemImage: "plus", action: logAgain)
                if canChangeLast {
                    PillButton(Text("Change the last one to 50 %"), style: .secondary, action: changeLast)
                }
                PillButton(Text("Delete the last one"), style: .destructive, action: deleteLast)
            }
            .frame(maxWidth: SubpageSpec.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .sheetDetents()
    }
}

struct HydrationPortionSheet: View {
    let tag: HydrationTag
    let choose: (Bool) -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        SheetFrame(Text("How much did you drink?")) {
            if let volume = tag.volumeMl {
                let half = HydrationStore.halfPortion(volumeMl: volume, caffeineMg: nil).volumeMl
                GroupedCard(tag.name.map { Text(verbatim: $0) }) {
                    GroupedRow.push(Text("50 %"), value: HydrationLabels.volume(half, locale: locale)) { choose(true) }
                    GroupedRow.push(Text("100 %"), value: HydrationLabels.volume(volume, locale: locale)) { choose(false) }
                }
                .frame(maxWidth: SubpageSpec.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
        }
        .sheetDetents()
    }
}

#Preview("Hydration duplicate sheet") {
    DarkPreview {
        HydrationDuplicateSheet(tag: HydrationMock.bottle, logAgain: {}, changeLast: {}, deleteLast: {})
    }
}

#Preview("Hydration portion sheet") {
    DarkPreview {
        HydrationPortionSheet(tag: HydrationMock.bottle) { _ in }
    }
}
