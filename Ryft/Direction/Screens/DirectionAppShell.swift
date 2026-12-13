#if DEBUG
import SwiftUI

enum DirectionShellSheet: Hashable, Identifiable {
    case quickAdd, controls
    var id: Self { self }
}

struct DirectionAppShell: View {
    private let store: DirectionScenarioStore
    private var fixture: DirectionDeviceFixtures { DirectionDeviceFixtures.content(for: store.scenario) }
    @Binding private var sheet: DirectionShellSheet?
    private let onSheetDismiss: () -> Void
    @State private var active = DirectionTab.today
    @State private var todayBounds: CGRect = .zero
    @State private var barHeight = DirectionHeight.tabBar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.directionTypeface) private var typeface

    init(store: DirectionScenarioStore, sheet: Binding<DirectionShellSheet?>, onSheetDismiss: @escaping () -> Void) {
        self.store = store
        _sheet = sheet
        self.onSheetDismiss = onSheetDismiss
    }

    var body: some View {
        GeometryReader { device in
            ZStack(alignment: .bottom) {
                ForEach(DirectionTab.allCases, id: \.self) { tab in
                    page(tab)
                        .contentMargins(.bottom, barHeight + DirectionTodayMetrics.tabBottom + DirectionSpacing.cardGap, for: .scrollContent)
                        .scrollDisabled(active != tab)
                        .opacity(active == tab ? 1 : 0)
                        .allowsHitTesting(active == tab)
                        .accessibilityHidden(active != tab)
                }
                DirectionTabBar(active: $active, backdrop: glassBackdrop(width: device.size.width)) { sheet = .quickAdd }
                    .overlay { focusCardCutout.blendMode(.destinationOut) }
                    .compositingGroup()
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { barHeight = $0 }
                    .padding(.leading, DirectionSpacing.cardPadding)
                    .padding(.trailing, DirectionTodayMetrics.tabTrailing)
                    .padding(.bottom, DirectionTodayMetrics.tabBottom)
            }
            .coordinateSpace(name: "DirectionShell")
            .padding(.top, -DirectionTodayMetrics.headerLift)
            .ignoresSafeArea(.container, edges: .bottom)
            .background(alignment: .topLeading) {
                DirectionColor.cloud
                    .overlay(alignment: .topLeading) {
                        if active == .today {
                            Ellipse().fill(DirectionColor.pure)
                                .frame(width: DirectionTodayMetrics.lightSize.width, height: DirectionTodayMetrics.lightSize.height)
                                .blur(radius: DirectionTodayMetrics.lightBlur)
                                .offset(x: DirectionTodayMetrics.lightOrigin.x, y: DirectionTodayMetrics.lightOrigin.y)
                        }
                    }
                    .ignoresSafeArea()
            }
            .sheet(item: $sheet, onDismiss: onSheetDismiss) { item in
                Group {
                    switch item {
                    case .quickAdd: quickAdd(device: device)
                    case .controls: DirectionControlsSheet(store: store)
                    }
                }
                .environment(\.directionTypeface, typeface)
                .directionPresented()
            }
        }
    }

    private func quickAdd(device: GeometryProxy) -> some View {
        let height = sheetHeight(device: device)
        return DirectionQuickAdd(fixture: fixture) {
            withTransaction(\.disablesAnimations, reduceMotion) {
                active = .fuel
                sheet = nil
            }
        }
            .background {
                DirectionShakeResponder(rearm: 0) { sheet = .controls }
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
            .presentationDetents([.height(height)])
            .presentationDragIndicator(.hidden)
            .presentationCornerRadius(DirectionQuickAddMetrics.corner)
            .presentationBackground {
                Color.clear.directionEffect(.sheet, backdrop: sheetBackdrop(device: device, height: height), in: Rectangle())
            }
    }

    @ViewBuilder private func page(_ tab: DirectionTab) -> some View {
        if tab == .today {
            let scroll = ScrollView {
                DirectionToday(fixture: fixture)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("DirectionShell")) } action: { todayBounds = $0 }
            }
            .scrollIndicators(.hidden)
            if #available(iOS 26, *) {
                scroll.scrollEdgeEffectHidden(true, for: .top)
            } else {
                scroll
            }
        } else {
            DirectionTabPage(tab, fixture: fixture) {
                switch tab {
                case .train: DirectionTrain(fixture: fixture)
                case .fuel: DirectionFuel(fixture: fixture.fuel)
                case .health: DirectionHealth(fixture: fixture)
                case .today: EmptyView() // Handled above.
                }
            }
        }
    }

    // In the Today frame the last card paints above the dock, including its shadow and Quick Add.
    // A taller page scrolls behind the controls. The cutout affects paint only.
    @ViewBuilder private var focusCardCutout: some View {
        if active == .today, !todayBounds.isEmpty {
            GeometryReader { surface in
                let dock = surface.frame(in: .named("DirectionShell"))
                if todayBounds.height <= dock.minY + DirectionTodayMetrics.focusDockOverlap {
                    let bottom = min(todayBounds.maxY, todayBounds.height) - dock.minY
                    let inset = DirectionSpacing.cardPadding
                    let rect = CGRect(x: todayBounds.minX + inset - dock.minX, y: bottom - DirectionTodayMetrics.focusHeight,
                                      width: todayBounds.width - 2 * inset, height: DirectionTodayMetrics.focusHeight)
                    Path(roundedRect: rect, cornerRadius: DirectionRadius.card)
                        .fill(DirectionColor.pure)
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

    private func sheetHeight(device: GeometryProxy) -> CGFloat {
        var height = DirectionQuickAddMetrics.height
        if #available(iOS 26, *) {
            let inset = DirectionQuickAddMetrics.floatingInset
            let scale = (device.size.width - 2 * inset) / max(device.size.width, 1)
            if scale > 0 { height = (height - inset) / scale }
        }
        return height - device.safeAreaInsets.bottom
    }

    private func sheetBackdrop(device: GeometryProxy, height: CGFloat) -> some View {
        let outset = DirectionEffect.sheet.backdropOutset
        let top = device.size.height + DirectionTodayMetrics.headerLift - height
        return backdrop(width: device.size.width, origin: CGPoint(x: -outset, y: top - outset))
            .overlay(DirectionQuickAddMetrics.dim)
    }

    private func backdrop(width: CGFloat, origin: CGPoint) -> some View {
        DirectionColor.cloud.overlay(alignment: .topLeading) {
            if active == .today {
                DirectionToday(fixture: fixture)
                    .frame(width: width)
                    .fixedSize(horizontal: false, vertical: true)
                    .offset(x: -origin.x, y: todayBounds.minY - origin.y)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

#Preview {
    DirectionRoot(arguments: ["RYFT", DirectionLaunchOptions.fontArgument, "inter"])
}
#endif
