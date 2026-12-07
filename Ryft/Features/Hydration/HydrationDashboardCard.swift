import SwiftUI

struct HydrationDashboardCard: View {
    let store: HydrationStore
    let coordinator: HydrationScanCoordinator

    @Environment(\.locale) private var locale
    @Environment(\.appEnvironment) private var env
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showsStickers = false

    var body: some View {
        let presentation = HydrationDashboardPresentation(totalMl: store.todayTotalMl, goal: store.goal(for: store.today))
        let actions = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Theme.Metrics.itemSpacing))
            : AnyLayout(HStackLayout(spacing: Theme.Metrics.itemSpacing))

        Card {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                CardHeader(title: "Hydration")
                progress(presentation)
                DisclosureGroup {
                    Text("This is a guide value. It is not a medical recommendation.")
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, GroupedListSpec.detailGap)
                } label: {
                    let guide = presentation.guideText(locale: locale)
                    let parts = [guide, presentation.trainingText(locale: locale)].compactMap { $0 }
                    PartsLine(parts)
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .tint(Theme.textPrimary)

                if store.hasOfflineWrites {
                    InlineMessage(message: String(localized: "Saved on this iPhone, syncs when online"),
                                  systemImage: "wifi.slash", announces: false, readsAsOne: true)
                }
                actions {
                    quickAdd(250)
                    quickAdd(500)
                }
                GroupedRow.push(Text("Stickers"), icon: "wave.3.right", identifier: "hydration.stickers") {
                    showsStickers = true
                }
            }
        }
        .accessibilityIdentifier("hydration.dashboard")
        .task(id: AccountBinding(env)) { await store.refresh() }
        .onChange(of: env.connectivity.isOnline) { _, online in
            if online { Task { await store.refreshDaily() } }
        }
        .sheet(isPresented: $showsStickers) {
            NFCTagListView(store: store).presentedRoot()
        }
        .onChange(of: AccountBinding(env)) { _, _ in showsStickers = false }
    }

    private func progress(_ presentation: HydrationDashboardPresentation) -> some View {
        let value = presentation.progressText(locale: locale)
        return VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
            Text("Today \(value)")
                .font(.ryft(.metric))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            ImportProgressBar(fraction: presentation.fraction)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Today's hydration"))
        .accessibilityValue(Text(verbatim: value))
    }

    private func quickAdd(_ volume: Int) -> some View {
        let amount = HydrationLabels.volume(volume, locale: locale)
        return PillButton(amount, style: .secondary) { coordinator.quickAdd(volumeMl: volume) }
            .accessibilityLabel(Text("Add \(amount) of water"))
    }
}

#Preview("Hydration card") {
    HydrationMock.card()
}

#Preview("Hydration card · No weight") {
    HydrationMock.card(.fallback)
}

#Preview("Hydration card · Queued offline") {
    HydrationMock.card(.offline)
}

#Preview("Hydration card · AX5") {
    HydrationMock.card()
        .dynamicTypeSize(.accessibility5)
}
