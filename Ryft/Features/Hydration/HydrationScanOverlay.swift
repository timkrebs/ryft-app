import SwiftUI

struct HydrationScanOverlay: ViewModifier {
    let store: HydrationStore
    let coordinator: HydrationScanCoordinator

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var surfaceID = UUID()
    @State private var showsScanSheet = false

    private var isActive: Bool { coordinator.activeSurface == surfaceID }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                Group {
                    if isActive, !showsScanSheet, let banner = coordinator.banner {
                        ViewThatFits(in: .vertical) {
                            bannerView(banner)
                                .fixedSize(horizontal: false, vertical: true)
                            ScrollView { bannerView(banner) }
                        }
                        .padding(Theme.Metrics.itemSpacing)
                        .frame(maxWidth: SubpageSpec.maxContentWidth)
                        .id(banner.logID)
                        .onAppear { coordinator.bannerAppeared() }
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: -Theme.Metrics.itemSpacing)))
                    } else if isActive, !showsScanSheet, let notice = coordinator.notice {
                        ViewThatFits(in: .vertical) {
                            noticeView(notice).fixedSize(horizontal: false, vertical: true)
                            ScrollView { noticeView(notice) }
                        }
                        .padding(Theme.Metrics.itemSpacing)
                        .frame(maxWidth: SubpageSpec.maxContentWidth)
                    }
                }
                .animation(Theme.Motion.respecting(reduceMotion, Theme.Motion.standard), value: coordinator.banner?.logID)
            }
            .onAppear { coordinator.surfaceAppeared(surfaceID) }
            .onDisappear { coordinator.surfaceDisappeared(surfaceID) }
            .sensoryFeedback(.success, trigger: coordinator.hapticTrigger) { _, _ in isActive }
            .sheet(item: Binding(get: { isActive ? coordinator.presented : nil },
                                 set: { if isActive, $0 == nil { coordinator.dismissPresentation() } }),
                   onDismiss: { showsScanSheet = false }) {
                scanContent($0).presentedRoot().onAppear { showsScanSheet = true }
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
                           dismiss: coordinator.dismissBanner,
                           canAdjust: store.canAdjustToHalf(banner.logID, serving: banner.serving))
    }

    private func noticeView(_ notice: HydrationScanCoordinator.Notice) -> some View {
        let failedSave = notice == .saveFailed
        let message = failedSave
            ? String(localized: "This couldn't be saved on your iPhone. Free up some storage and try again.")
            : String(localized: "Couldn't read the sticker yet. Scan it again.")
        return VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
            InlineMessage(message: message, systemImage: "exclamationmark.circle")
            if failedSave {
                PillButton(Text("Try again"), style: .secondary, action: coordinator.retrySave)
            }
            PillButton(Text("Dismiss"), style: .secondary, action: coordinator.dismissNotice)
        }
        .padding(CardSpec.padding)
        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: UndoToast.radius))
        .accessibilityAction(.escape) { coordinator.dismissNotice() }
    }

    /// Not named `sheet(_:)`: `PresentedRootTests`' scan would read a call to it as a presentation.
    @ViewBuilder private func scanContent(_ presentation: HydrationScanCoordinator.Presentation) -> some View {
        switch presentation {
        case .setup(let id, let revision):
            NFCTagSetupSheet(store: store, tagID: id, mode: revision.map { .restore($0) } ?? .setup,
                             source: .nfc, preset: store.deletedTagSnapshot(id), didSave: coordinator.finishSetup)
        case .duplicate(let tag, _):
            HydrationDuplicateSheet(tag: tag, logAgain: coordinator.logAgain, changeLast: coordinator.changeLastToHalf,
                                   deleteLast: coordinator.deleteLast, canChangeLast: coordinator.canChangeLastToHalf)
        case .askPortion(let tag):
            HydrationPortionSheet(tag: tag, choose: coordinator.choose)
        }
    }
}

private struct HydrationScanEnvironmentKey: EnvironmentKey {
    static var defaultValue: HydrationScanCoordinator? { nil }
}

extension EnvironmentValues {
    var hydrationScan: HydrationScanCoordinator? {
        get { self[HydrationScanEnvironmentKey.self] }
        set { self[HydrationScanEnvironmentKey.self] = newValue }
    }
}

private struct HydrationScanSurface: ViewModifier {
    @Environment(\.hydrationScan) private var coordinator
    @Environment(\.appEnvironment) private var env
    let writer: any NFCTagWriter

    func body(content: Content) -> some View {
        if let coordinator, env.flags.designDirectionLatched {
            content.modifier(DirectionLiveHydration(coordinator: coordinator, writer: writer))
        } else if let coordinator {
            content.modifier(HydrationScanOverlay(store: coordinator.store, coordinator: coordinator))
        } else {
            content
        }
    }
}

extension View {
    func hydrationScanSurface(writer: any NFCTagWriter = NFCTagWriterService()) -> some View {
        modifier(HydrationScanSurface(writer: writer))
    }
}

struct HydrationLogBanner: View {
    let banner: HydrationScanCoordinator.Banner
    let adjust: () -> Void
    let undo: () -> Void
    let dismiss: () -> Void
    var canAdjust = true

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
                if canAdjust {
                    PillButton(Text("Adjust to 50 %"), style: .secondary, action: adjust)
                }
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
