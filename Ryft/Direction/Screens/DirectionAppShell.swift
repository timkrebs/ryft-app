#if DEBUG
import SwiftUI

enum DirectionShellSheet: Hashable, Identifiable {
    case quickAdd, controls, whatsNew
    var id: Self { self }
}

struct DirectionAppShell: View {
    let store: DirectionScenarioStore
    @Binding var sheet: DirectionShellSheet?
    var launchFinished = true

    var body: some View {
        DirectionTabShell(store: store, sheet: $sheet, launchFinished: launchFinished)
            .id(store.resetGeneration)
    }
}

private struct DirectionTabShell: View {
    let store: DirectionScenarioStore
    private var fixture: DirectionDeviceFixtures { DirectionDeviceFixtures.content(for: store.scenario) }
    @Binding private var sheet: DirectionShellSheet?
    @State private var shakeRearm = 0
    @State private var active = DirectionTab.today
    @State private var paths: [DirectionTab: [DirectionRoute]] = [:]
    @State private var cover: DirectionRoute?
    @State private var loggingOut = false
    @State private var pendingCover: DirectionRoute?
    @State private var detailBounds: [DirectionTab: [DirectionRoute: CGRect]] = [:]
    @State private var pageBounds: [DirectionTab: CGRect] = [:]
    @State private var healthMetric = DirectionFocusMetric.hrv
    @State private var barHeight = DirectionHeight.tabBar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.directionTypeface) private var typeface

    let launchFinished: Bool

    init(store: DirectionScenarioStore, sheet: Binding<DirectionShellSheet?>, launchFinished: Bool) {
        self.launchFinished = launchFinished
        self.store = store
        _sheet = sheet
    }

    var body: some View {
        GeometryReader { device in
            // Resolve the presenter's geometry here. The sheet evaluates its detent and backdrop in its own layout pass.
            let size = device.size
            let showsWhatsNew = presentedSheet.wrappedValue == .whatsNew
            let drawnHeight = showsWhatsNew ? DirectionAnnouncementMetrics.sheetHeight : DirectionQuickAddMetrics.height
            let inset: CGFloat = if #available(iOS 26, *) { DirectionQuickAddMetrics.floatingInset } else { 0 }
            let scale = size.width > 2 * inset ? (size.width - 2 * inset) / size.width : 1
            let height = (drawnHeight - inset) / scale - device.safeAreaInsets.bottom
            ZStack(alignment: .bottom) {
                ForEach(DirectionTab.allCases, id: \.self) { tab in
                    stack(tab, bottomInset: device.safeAreaInsets.bottom)
                        .onPreferenceChange(DirectionDetailBounds.self) { detailBounds[tab] = $0 }
                        .contentMargins(.bottom, barHeight + DirectionTodayMetrics.tabBottom + DirectionSpacing.cardGap, for: .scrollContent)
                        .scrollDisabled(active != tab)
                        .opacity(active == tab ? 1 : 0)
                        .allowsHitTesting(active == tab)
                        .accessibilityHidden(active != tab || showsWhatsNew)
                }
                if paths[active]?.last?.profilePage == nil {
                    DirectionTabBar(active: Binding(get: { active }, set: select), backdrop: glassBackdrop(width: size.width)) {
                        if cover == nil, pendingCover == nil, sheet == nil {
                            withTransaction(\.disablesAnimations, reduceMotion) { sheet = .quickAdd }
                        }
                    }
                    .overlay { focusCardCutout.blendMode(.destinationOut) }
                    .compositingGroup()
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { barHeight = $0 }
                    .padding(.leading, DirectionSpacing.cardPadding)
                    .padding(.trailing, DirectionTodayMetrics.tabTrailing)
                    .padding(.bottom, DirectionTodayMetrics.tabBottom)
                    .accessibilityHidden(true, isEnabled: showsWhatsNew)
                }
                if showsWhatsNew {
                    Button(action: dismissWhatsNew) {
                        DirectionQuickAddMetrics.dim.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("close", tableName: "Direction"))
                    .accessibilityIdentifier("direction.whatsNew.ground")
                    .ignoresSafeArea()
                }
            }
            .coordinateSpace(name: "DirectionShell")
            .ignoresSafeArea(.container, edges: .bottom)
            .background(DirectionColor.cloud.ignoresSafeArea())
            .background {
                DirectionShakeResponder(rearm: shakeRearm) {
                    if cover == nil, pendingCover == nil { sheet = .controls }
                }
                .accessibilityHidden(true).allowsHitTesting(false)
            }
            .fullScreenCover(item: $cover, onDismiss: {
                shakeRearm += 1
                if loggingOut { store.selectStart(.onboarding) }
            }) { route in
                statePage(route, visible: true)
                    .modifier(DirectionShakeControls(store: store))
                    .environment(store)
                    .environment(store.profile)
                    .environment(\.directionLogOut) {
                        withTransaction(\.disablesAnimations, reduceMotion) {
                            loggingOut = true
                            cover = nil
                        }
                    }
                    .environment(\.directionFinishEntry) { saved in
                        withTransaction(\.disablesAnimations, reduceMotion) {
                            if store.usesNoDeviceFrames {
                                paths[.today] = []
                            } else {
                                paths.removeAll()
                            }
                            store.returnFromNoDeviceEntry(saved: saved)
                            active = .today
                            cover = nil
                        }
                    }
                    .environment(\.directionFinishEffort) {
                        resetPath(.train)
                        active = .train
                        cover = nil
                    }
                    .environment(\.directionTypeface, typeface)
                    .directionPresented()
            }
            .sheet(item: presentedSheet, onDismiss: sheetDismissed) { item in
                Group {
                    switch item {
                    case .quickAdd: quickAdd.directionSheet(height: height, backdrop: sheetBackdrop(size: size, height: height))
                    case .whatsNew:
                        DirectionWhatsNewSheet(close: dismissWhatsNew)
                            .modifier(DirectionShakeControls(store: store))
                            .directionSheet(height: height, backdrop: sheetBackdrop(size: size, height: height))
                            .presentationBackgroundInteraction(.enabled)
                    case .controls: DirectionControlsSheet(store: store)
                    }
                }
                .environment(\.directionSheetHitArea, ceil(DirectionHeight.hitArea / scale))
                .environment(\.directionTypeface, typeface)
                .directionPresented()
            }
        }
    }

    private var presentedSheet: Binding<DirectionShellSheet?> {
        guard launchFinished else { return .constant(nil) }
        guard sheet == nil, store.showsWhatsNew else { return $sheet }
        return Binding(get: { store.showsWhatsNew ? .whatsNew : nil }, set: { item in
            if item == nil { dismissWhatsNew() }
        })
    }

    private func dismissWhatsNew() {
        guard store.showsWhatsNew else { return }
        withTransaction(\.disablesAnimations, reduceMotion) { store.scenario = .device }
    }

    private func select(_ tab: DirectionTab) {
        if tab == .today, store.scenario == .noDevice, active == .health || active == .today {
            store.scenario = .noDeviceCheckedIn
        }
        let leavesState: Bool = switch store.scenario {
        case .busy, .calibrating, .offline, .syncError: active == .today && tab != active
        case .empty: active != .today || paths[active]?.last == .sleepDetail
        case .pageError: paths[active]?.last == .recoveryDetail
        default: false
        }
        if leavesState { store.scenario = .device }
        if leavesState || active == tab || (tab == .today && store.usesNoDeviceFrames) { resetPath(tab) }
        active = tab
    }

    private func resetPath(_ tab: DirectionTab) {
        withTransaction(\.disablesAnimations, reduceMotion) { paths[tab] = [] }
    }

    private func sheetDismissed() {
        shakeRearm += 1
        if let pendingCover {
            withTransaction(\.disablesAnimations, reduceMotion) {
                cover = pendingCover
                self.pendingCover = nil
            }
        }
    }

    private func stack(_ tab: DirectionTab, bottomInset: CGFloat) -> some View {
        let path = Binding(get: { paths[tab, default: []] }, set: { paths[tab] = $0 })
        return NavigationStack(path: path) {
            page(tab)
                .padding(.top, -DirectionTodayMetrics.headerLift)
                .toolbar(.hidden, for: .navigationBar)
                .containerBackground(.clear, for: .navigation)
                .navigationDestination(for: DirectionRoute.self) { route in
                    statePage(route, visible: tab == active && paths[tab]?.last == route) { profileRoute in
                        withTransaction(\.disablesAnimations, reduceMotion) {
                            switch profileRoute {
                            case .appleHealth: paths[tab, default: []].append(.appleHealth)
                            case .advanced: paths[tab, default: []].append(.advanced)
                            default: break
                            }
                        }
                    }
                        .environment(store.profile)
                        .environment(\.directionDetailRoute, route)
                        .padding(.top, route.profilePage == nil ? -DirectionTodayMetrics.headerLift : 0)
                        .padding(.bottom, route.profilePage == nil ? 0 : bottomInset)
                        .background { DirectionBackSwipe().allowsHitTesting(false) }
                        .toolbar(.hidden, for: .navigationBar)
                }
        }
        .environment(\.directionOpen) { route in
            guard sheet == nil, cover == nil, pendingCover == nil else { return }
            if route.isCover {
                withTransaction(\.disablesAnimations, reduceMotion) { cover = route }
            } else {
                withTransaction(\.disablesAnimations, reduceMotion) { paths[tab, default: []].append(route) }
            }
        }
    }

    private var quickAdd: some View {
        DirectionQuickAdd(fixture: fixture) {
            withTransaction(\.disablesAnimations, reduceMotion) {
                active = .fuel
                paths[.fuel] = []
                sheet = nil
            }
        }
            .environment(\.directionOpen) { route in
                withTransaction(\.disablesAnimations, reduceMotion) {
                    pendingCover = route
                    sheet = nil
                }
            }
            .background {
                DirectionShakeResponder(rearm: 0) { sheet = .controls }
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
    }

    private func page(_ tab: DirectionTab) -> some View {
        let timing = store.timing
        let busy = tab == active && tab == .today && store.scenario == .busy
        let loading = loadingTab(tab)
        return pageContent(tab)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("DirectionShell")) } action: { pageBounds[tab] = $0 }
            .directionTabScroll()
            .task(id: busy ? ObjectIdentifier(timing) : nil) {
                guard busy else { return }
                await timing.countDown()
                if timing.secondsRemaining == 0, !Task.isCancelled, store.timing === timing, store.scenario == .busy {
                    store.retryLoading(.today)
                }
            }
            .task(id: loading == nil ? nil : ObjectIdentifier(timing)) {
                if let loading { await timing.appear(loading) }
            }
    }

    private func loadingTab(_ tab: DirectionTab) -> DirectionLoadingScreen? {
        guard store.scenario == .loading, tab == active, paths[tab, default: []].isEmpty,
              cover == nil, sheet == nil else { return nil }
        return DirectionLoadingScreen(rawValue: tab.rawValue)
    }

    @ViewBuilder private func statePage(_ route: DirectionRoute, visible: Bool, push: @escaping (DirectionProfileRoute) -> Void = { _ in }) -> some View {
        if store.scenario == .loading, let screen = DirectionLoadingScreen(rawValue: route.rawValue), store.timing.isLoading(screen) {
            let timing = store.timing
            DirectionLoadingPage(screen: screen) {
                withTransaction(\.disablesAnimations, reduceMotion) {
                    if route == .selectActivity || route == .profile {
                        paths[.today] = []
                        active = .today
                    }
                    cover = nil
                }
            }
            .task(id: visible ? ObjectIdentifier(timing) : nil) { if visible { await timing.appear(screen) } }
        } else if route == .recoveryDetail && store.scenario == .pageError {
            DirectionRecoveryError(back: returnToToday) { store.retryLoading(.recoveryDetail) }
        } else if route == .sleepDetail && store.scenario == .empty {
            DirectionEmptySleep(back: returnToToday) { store.retryLoading(.sleepDetail) }
        } else if route == .selectActivity && store.scenario == .empty {
            DirectionSelectActivity(noResults: true) {
                withTransaction(\.disablesAnimations, reduceMotion) {
                    returnToToday()
                    cover = nil
                }
            }
        } else { route.page(pushProfile: push) }
    }

    private func returnToToday() {
        store.scenario = .device
        paths[active] = []
        paths[.today] = []
        active = .today
    }

    @ViewBuilder private func pageContent(_ tab: DirectionTab) -> some View {
        if store.scenario == .loading, let screen = DirectionLoadingScreen(rawValue: tab.rawValue), store.timing.isLoading(screen) {
            DirectionTabPage(tab, fixture: fixture, status: .loading) { DirectionSkeleton(screen: screen) }
        } else if store.scenario == .busy && tab == .today {
            DirectionTabPage(.today, fixture: fixture) { DirectionBusy(timing: store.timing) }
        } else if store.scenario == .empty, let journal = DirectionEmptyJournal(rawValue: tab.rawValue) {
            DirectionTabPage(tab, fixture: fixture) { DirectionEmptyTab(tab: journal) { store.scenario = .device } }
        } else if tab == .today && !store.usesNoDeviceFrames {
            DirectionToday(fixture: fixture, store: store)
        } else {
            DirectionTabPage(tab, fixture: fixture) {
                switch tab {
                case .train: DirectionTrain(fixture: fixture)
                case .fuel: DirectionFuel(fixture: fixture.fuel)
                case .health:
                    if store.usesNoDeviceFrames { DirectionNoDeviceHealth() } else { DirectionHealth(fixture: fixture, selected: $healthMetric) }
                case .today: DirectionNoDeviceToday(checkedIn: store.scenario == .noDeviceCheckedIn)
                }
            }
        }
    }

    // In the Today frame the last card paints above the dock, including its shadow and Quick Add.
    // A taller page scrolls behind the controls. The cutout affects paint only.
    @ViewBuilder private var focusCardCutout: some View {
        if !store.usesNoDeviceFrames, store.scenario != .busy, active == .today, let todayBounds = pageBounds[.today], !todayBounds.isEmpty {
            GeometryReader { surface in
                let dock = surface.frame(in: .named("DirectionShell"))
                if todayBounds.height <= dock.minY + DirectionTodayMetrics.headerLift + DirectionTodayMetrics.focusDockOverlap {
                    let bottom = min(todayBounds.maxY, todayBounds.height - DirectionTodayMetrics.headerLift) - dock.minY
                    let inset = DirectionSpacing.cardPadding
                    let rect = CGRect(x: todayBounds.minX + inset - dock.minX, y: bottom - DirectionTodayMetrics.focusHeight,
                                      width: todayBounds.width - 2 * inset, height: DirectionTodayMetrics.focusHeight)
                    let card = Path(roundedRect: rect, cornerRadius: DirectionRadius.card)
                    if let edge = detailBounds[.today]?.values.map(\.minX).min() {
                        // Clip horizontally at the moving destination, including the shadow above the dock.
                        let visible = CGRect(x: rect.minX, y: rect.minY, width: max(0, edge - dock.minX - rect.minX), height: rect.height)
                        card.intersection(Path(visible)).fill(DirectionColor.pure)
                    } else {
                        card.fill(DirectionColor.pure)
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func glassBackdrop(width: CGFloat) -> some View {
        GeometryReader { surface in
            let origin = surface.frame(in: .named("DirectionShell")).origin
            backdrop(width: width, origin: origin)
        }
    }

    private func sheetBackdrop(size: CGSize, height: CGFloat) -> some View {
        let outset = DirectionEffect.sheet.backdropOutset
        let top = size.height - height
        return backdrop(width: size.width, origin: CGPoint(x: -outset, y: top - outset))
            .overlay(DirectionQuickAddMetrics.dim)
    }

    private func backdrop(width: CGFloat, origin: CGPoint) -> some View {
        DirectionColor.cloud.overlay(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                if let bounds = pageBounds[active] {
                    pageContent(active)
                        .frame(width: bounds.width)
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(x: bounds.minX - origin.x, y: bounds.minY - origin.y)
                }
                // During a swipe, each destination covers only its visible part of the sampled surface.
                ForEach(DirectionRoute.allCases) { route in
                    if let bounds = detailBounds[active]?[route] {
                        DirectionColor.cloud
                            .frame(width: width)
                            .overlay(alignment: .topLeading) {
                                statePage(route, visible: false)
                                    .environment(\.directionDetailBackdrop, true)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .offset(y: bounds.minY - origin.y)
                            }
                            .clipped()
                            .offset(x: bounds.minX - origin.x)
                    }
                }
            }
        }
        .clipped()
        // Sample only the paint. The duplicate page has no routing environment.
        .accessibilityElement(children: .ignore)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

private extension View {
    func directionSheet(height: CGFloat, backdrop: some View) -> some View {
        presentationDetents([.height(height)])
            .presentationDragIndicator(.hidden)
            .presentationCornerRadius(DirectionQuickAddMetrics.corner)
            .presentationBackground {
                Color.clear.directionEffect(.sheet, backdrop: backdrop, in: Rectangle())
            }
    }
}

#Preview {
    DirectionRoot(arguments: ["RYFT", "-DirectionStart", "app", DirectionLaunchOptions.fontArgument, "inter"])
}
#endif
