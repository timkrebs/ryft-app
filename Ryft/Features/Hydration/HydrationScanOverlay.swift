import SwiftUI

struct HydrationScanOverlay: ViewModifier {
    let store: HydrationStore
    let coordinator: HydrationScanCoordinator

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                Group {
                    if let banner = coordinator.banner {
                        ViewThatFits(in: .vertical) {
                            bannerView(banner)
                                .fixedSize(horizontal: false, vertical: true)
                            ScrollView { bannerView(banner) }
                        }
                        .padding(Theme.Metrics.itemSpacing)
                        .frame(maxWidth: SubpageSpec.maxContentWidth)
                        .id(banner.logID)
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: -Theme.Metrics.itemSpacing)))
                    }
                }
                .animation(Theme.Motion.standard, value: coordinator.banner?.logID)
            }
            .sensoryFeedback(.success, trigger: coordinator.hapticTrigger)
            .sheet(item: Binding(get: { coordinator.presented }, set: { if $0 == nil { coordinator.dismissPresentation() } })) {
                sheet($0).presentedRoot()
            }
            .onChange(of: store.scanAvailable) { _, available in
                if !available {
                    coordinator.dismissPresentation()
                    coordinator.dismissBanner()
                }
            }
    }

    private func bannerView(_ banner: HydrationScanCoordinator.Banner) -> some View {
        HydrationLogBanner(banner: banner, adjust: coordinator.adjustToHalf, undo: coordinator.undo,
                           dismiss: coordinator.dismissBanner)
    }

    @ViewBuilder private func sheet(_ presentation: HydrationScanCoordinator.Presentation) -> some View {
        switch presentation {
        case .setup(let id, let revision):
            NFCTagSetupSheet(store: store, tagID: id, mode: revision.map { .restore($0) } ?? .setup,
                             preset: store.deletedTagSnapshot(id), didSave: coordinator.finishSetup)
        case .duplicate(let tag, _):
            HydrationDuplicateSheet(tag: tag, logAgain: coordinator.logAgain, changeLast: coordinator.changeLastToHalf,
                                   deleteLast: coordinator.deleteLast)
        case .askPortion(let tag):
            HydrationPortionSheet(tag: tag, choose: coordinator.choose)
        }
    }
}

struct HydrationLogBanner: View {
    let banner: HydrationScanCoordinator.Banner
    let adjust: () -> Void
    let undo: () -> Void
    let dismiss: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let name = banner.tagName.map { Text(verbatim: $0) } ?? HydrationLabels.drink("water")
        let amount = HydrationLabels.volume(banner.volumeMl, locale: locale)
        let progress = HydrationDashboardPresentation.progressText(totalMl: banner.todayTotalMl, goalMl: banner.goalMl, locale: locale)
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: GroupedListSpec.detailGap))
            : AnyLayout(HStackLayout(spacing: Theme.Metrics.itemSpacing))

        VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
            Text("\(name) · \(amount)")
                .font(.ryft(.headline))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Today \(progress)")
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            layout {
                PillButton(Text("Adjust to 50 %"), style: .secondary, action: adjust)
                PillButton(Text("Undo"), style: .secondary, action: undo)
            }
        }
        .padding(CardSpec.padding)
        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: UndoToast.radius))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Drink logged"))
        .accessibilityAction(.escape) { dismiss() }
        .onAppear {
            let drink = banner.tagName ?? HydrationDrinkType.displayName(for: "water")
            let volume = HydrationDashboardPresentation.number(banner.volumeMl, locale: locale)
            let announcement = String(localized: "Logged \(drink), \(volume) ml. Today \(progress).", locale: locale)
            AccessibilityNotification.Announcement(announcement).post()
        }
    }
}

#Preview("Logged drink banner") {
    DarkPreview {
        HydrationLogBanner(banner: HydrationMock.banner, adjust: {}, undo: {}, dismiss: {})
    }
}

#Preview("Logged drink banner · AX5") {
    DarkPreview {
        HydrationLogBanner(banner: HydrationMock.banner, adjust: {}, undo: {}, dismiss: {})
    }
    .dynamicTypeSize(.accessibility5)
}

#Preview("Hydration overlay") {
    HydrationMock.overlay()
}
