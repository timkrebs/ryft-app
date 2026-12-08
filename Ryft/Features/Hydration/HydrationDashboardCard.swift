import SwiftUI

struct HydrationDashboardCard: View {
    let store: HydrationStore
    let coordinator: HydrationScanCoordinator
    var healthSync: HealthKitHydrationSync? = nil

    @Environment(\.locale) private var locale
    @Environment(\.appEnvironment) private var env
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var showsStickers = false

    var body: some View {
        let presentation = HydrationDashboardPresentation(totalMl: store.todayTotalMl, healthMl: store.todayHealthMl,
                                                           goal: store.goal(for: store.today))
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

                if store.hasUnsavedWrites {
                    InlineMessage(message: String(localized: "This couldn't be saved on your iPhone. Free up some storage and try again."),
                                  systemImage: "exclamationmark.circle", announces: false, readsAsOne: true)
                } else if store.hasOfflineWrites {
                    InlineMessage(message: String(localized: "Saved on this iPhone, syncs when online"),
                                  systemImage: "wifi.slash", announces: false, readsAsOne: true)
                } else if case .failed(let message) = store.syncState {
                    VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
                        InlineMessage(message: message, systemImage: "exclamationmark.circle",
                                      announces: false, readsAsOne: true)
                        actions {
                            PillButton(Text("Try again"), style: .secondary) {
                                Task { await store.retrySync() }
                            }
                            .accessibilityIdentifier("hydration.retry")
                        }
                    }
                }
                if let problem = store.lastProblem, problem == .conflictResolved {
                    InlineMessage(message: problem.message, systemImage: "exclamationmark.circle", readsAsOne: true)
                }
                ForEach(store.unresolvedDrinks, id: \.clientLogId) { drink in
                    if let date = drink.loggedAt.flatMap(DateParsing.rfc3339) {
                        let time = date.formatted(.dateTime.hour().minute().locale(locale))
                        VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
                            InlineMessage(message: String(localized: "A drink from \(time) may not have saved."),
                                          systemImage: "exclamationmark.circle", announces: false, readsAsOne: true)
                            actions {
                                PillButton(Text("Log again"), style: .secondary) {
                                    store.resendUnresolvedDrink(drink.clientLogId)
                                }
                                PillButton(Text("Discard"), style: .secondary) {
                                    store.discardUnresolvedDrink(drink.clientLogId)
                                }
                            }
                        }
                    }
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
        .analyticsScreen(.hydration)
        .accessibilityIdentifier("hydration.dashboard")
        .task(id: AccountBinding(env)) {
            async let externalWater: Void = store.refreshExternalWater()
            await store.refresh()
            await externalWater
        }
        .onChange(of: env.connectivity.isOnline) { _, online in
            if online {
                Task {
                    async let externalWater: Void = store.refreshExternalWater()
                    await store.refreshDaily()
                    await externalWater
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await store.refreshExternalWater() } }
        }
        .sheet(isPresented: $showsStickers) {
            NFCTagListView(store: store, healthSync: healthSync).hydrationScanSurface().presentedRoot()
        }
        .onChange(of: AccountBinding(env)) { _, _ in showsStickers = false }
    }

    private func progress(_ presentation: HydrationDashboardPresentation) -> some View {
        let value = presentation.progressText(locale: locale)
        let health = presentation.healthText(locale: locale)
        return VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
            Text("Today \(value)")
                .font(.ryft(.metric))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            ImportProgressBar(fraction: presentation.fraction)
            if let health {
                Text(verbatim: health)
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(health.map { Text("Today's hydration, \($0)") } ?? Text("Today's hydration"))
        .accessibilityValue(Text(verbatim: value))
    }

    private func quickAdd(_ volume: Int) -> some View {
        let amount = HydrationLabels.volume(volume, locale: locale)
        return PillButton(amount, style: .secondary) { coordinator.quickAdd(volumeMl: volume, source: .card) }
            .accessibilityLabel(Text("Add \(amount) of water"))
    }
}

#Preview("Hydration card") {
    HydrationMock.card()
}

#Preview("Hydration card · No weight") {
    HydrationMock.card(.fallback)
}

#Preview("Hydration card · Apple Health") {
    HydrationMock.card(externalWaterMl: 400)
}

#Preview("Hydration card · Queued offline") {
    HydrationMock.card(.offline)
}

#Preview("Hydration card · AX5") {
    HydrationMock.card()
        .dynamicTypeSize(.accessibility5)
}
