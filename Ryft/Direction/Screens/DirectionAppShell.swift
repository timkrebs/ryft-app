import SwiftUI

enum DirectionShellSheet: Hashable, Identifiable {
    case quickAdd, controls, whatsNew
    var id: Self { self }
}

/// The four tabs, their stacks, Quick Add and the covers. It renders `state` with `content` and reports through
/// `actions`; it keeps only its own navigation.
struct DirectionAppShell: View {
    static func refreshTarget(_ tab: DirectionTab, fuelAvailable: Bool) -> DirectionRefreshTarget? {
        switch tab {
        case .today: .today
        case .health: .health
        case .train: .train
        case .fuel: fuelAvailable ? .fuel : nil
        }
    }

    let content: DirectionShellContent
    let state: DirectionShellState
    @Binding var sheet: DirectionShellSheet?
    var launchFinished = true
    @Environment(\.directionLaunchCovered) private var covered
    @Environment(\.directionScoreHandoff) private var handoff
    @Environment(\.directionScorePlayback) private var scorePlayback
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var previewPlayback = DirectionScorePlayback()
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    var actions = DirectionShellActions()
    var selection: Binding<DirectionTab>?
    var profile: Binding<Bool>?
    private var train: DirectionTrainInput?
    private var workoutStart: DirectionWorkoutStartData?
    private var runningWorkout: DirectionWorkoutPill.Input?

    init(content: DirectionContent, state: DirectionShellState, sheet: Binding<DirectionShellSheet?>,
         launchFinished: Bool = true, selection: Binding<DirectionTab>? = nil,
         actions: DirectionShellActions = DirectionShellActions()) {
        self.content = .screens(content)
        self.state = state
        _sheet = sheet
        self.launchFinished = launchFinished
        self.selection = selection
        self.actions = actions
    }

    init(unwired: DirectionUnwiredContent, state: DirectionShellState, sheet: Binding<DirectionShellSheet?>,
         selection: Binding<DirectionTab>, profile: Binding<Bool>, actions: DirectionShellActions,
         liveProfile: DirectionProfileInput? = nil, measurements: DirectionMeasurements? = nil, train: DirectionTrainInput? = nil,
         workoutStart: DirectionWorkoutStartData? = nil, runningWorkout: DirectionWorkoutPill.Input? = nil) {
        content = .unwired(unwired, profile: liveProfile, measurements: measurements)
        self.state = state
        _sheet = sheet
        self.selection = selection
        self.profile = profile
        self.actions = actions
        self.train = train
        self.workoutStart = workoutStart
        self.runningWorkout = runningWorkout
    }

    var body: some View {
        DirectionTabShell(content: content, state: state, sheet: $sheet, launchFinished: launchFinished, actions: actions,
                          selection: selection, profile: profile, train: train, workoutStart: workoutStart, runningWorkout: runningWorkout)
            .id(state.generation)
            .trainingCompanionSelection()
            .environment(\.directionScorePlayback, scorePlayback ?? previewPlayback)
            .environment(\.directionScoresReleased, handoff == true || (launchFinished && !covered))
            .environment(\.directionQuietMotion, reduceMotion || voiceOver || lowPower)
            .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
    }
}

extension EnvironmentValues {
    @Entry var directionDetailExpanded: Binding<Bool>?
}

/// Report the navigation path once, independently of the destination's dock and sheet replicas.
struct DirectionTodayTrainLoadMounted: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

// A stable projection keeps SwiftUI's navigation binding attached to its own tab
// across redraws. Reading the initial empty path must not write into the dictionary.
private extension Dictionary where Key == DirectionTab, Value == [DirectionRoute] {
    subscript(stackFor tab: DirectionTab) -> [DirectionRoute] {
        get { self[tab] ?? [] }
        set { self[tab] = newValue }
    }
}

private struct DirectionTabShell: View {
    @State private var plans = false
    let content: DirectionShellContent
    let state: DirectionShellState
    let actions: DirectionShellActions
    private let selection: Binding<DirectionTab>?
    private let profile: Binding<Bool>?
    private let train: DirectionTrainInput?
    private let workoutStart: DirectionWorkoutStartData?
    private let runningWorkout: DirectionWorkoutPill.Input?
    @State private var pillHeight: CGFloat = 52
    private var pillInset: CGFloat { runningWorkout == nil ? 0 : pillHeight + 8 }
    /// The pill's top on a page without the tab bar, plus the frame's 8 pt gap; 0 without a running workout.
    private var profilePillClearance: CGFloat { runningWorkout == nil ? 0 : DirectionTodayMetrics.tabBottom + pillInset }
    private var showsTabBar: Bool { !profileShown && paths[active]?.last?.profilePage == nil }
    private var loading: DirectionLoading { state.loading }
    @Binding private var sheet: DirectionShellSheet?
    @Namespace private var trainingSources
    @State private var trainingOrigin: DirectionRoute?
    @Namespace private var scores
    @Environment(\.directionQuietMotion) private var quiet
    @State private var scoreOrigin: DirectionRoute?
    @State private var scoreDay: Date?

    private var sourceDay: Date? {
        switch content {
        case .screens(let screens): screens.data.today.day
        case .unwired(_, _, let measurements): measurements?.day?.today.day
        }
    }
    @State private var shakeRearm = 0
    @State private var localSelection = DirectionTab.today
    @Environment(\.directionFuelAccess) private var fuelAccess
    @State private var fuelRequest: FuelEntryPoint?
    @State private var pendingFuel: FuelEntryPoint?
    @State private var startsWorkoutOnDismiss = false
    @State private var logsActivity = false
    // Keep the host callback that owns this Start intent. A changed grant while the picker
    // is open must not turn a recording selection into a manual entry.
    @State private var startPickerChoice: ((String, Bool) -> Void)?
    @State private var workoutStartPresentation: UUID?
    @State private var afterActivityPicker: (() -> Void)?
    private var active: DirectionTab {
        get { selection?.wrappedValue ?? localSelection }
        nonmutating set {
            if let selection { selection.wrappedValue = newValue } else { localSelection = newValue }
        }
    }

    private var profileShown: Bool { profile?.wrappedValue == true }
    @State private var paths: [DirectionTab: [DirectionRoute]] = [:]
    @State private var focusReopens: [DirectionTab: [DirectionRoute: UUID]] = [:]
    @State private var expandedDetails: Set<DetailKey> = []
    @State private var cover: DirectionRoute?
    @State private var effortRowID: String?
    @State private var loggingOut = false
    @State private var pendingCover: DirectionRoute?
    @State private var geometry = DirectionShellGeometry()
    @State private var healthFocusDay: Date?
    @State private var healthWeek = false
    @State private var healthMetric = DirectionFocusMetric.hrv
    @State private var barHeight = DirectionHeight.tabBar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.directionHostControls) private var hostControls
    @Environment(\.directionLiveAge) private var age

    let launchFinished: Bool

    init(content: DirectionShellContent, state: DirectionShellState, sheet: Binding<DirectionShellSheet?>, launchFinished: Bool,
         actions: DirectionShellActions, selection: Binding<DirectionTab>?, profile: Binding<Bool>?, train: DirectionTrainInput?,
         workoutStart: DirectionWorkoutStartData?, runningWorkout: DirectionWorkoutPill.Input?) {
        self.selection = selection
        self.profile = profile
        self.train = train
        self.workoutStart = workoutStart
        self.runningWorkout = runningWorkout
        self.launchFinished = launchFinished
        self.content = content
        self.state = state
        self.actions = actions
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
            // Entry pages retain the device safe area. Only the tab canvas extends under the home indicator.
            ZStack {
                ZStack(alignment: .bottom) {
                    ForEach(DirectionTab.allCases, id: \.self) { tab in
                        stack(tab, bottomInset: device.safeAreaInsets.bottom)
                            // Keep visited stacks mounted behind Fuel, which has no read status of its own.
                            .environment(\.directionShowsReadStatus, active != .fuel)
                            .onPreferenceChange(DirectionDetailBounds.self) { geometry.details[tab] = $0 }
                            .contentMargins(.bottom, barHeight + DirectionTodayMetrics.tabBottom + DirectionSpacing.cardGap + pillInset,
                                            for: .scrollContent)
                            .scrollDisabled(active != tab)
                            .opacity(active == tab ? 1 : 0)
                            .allowsHitTesting(active == tab && !showsWhatsNew && !profileShown && entryOverlay == nil)
                            .accessibilityHidden(active != tab || showsWhatsNew || profileShown || entryOverlay != nil)
                            .modifier(DirectionTabLifetime(needed: tab == .today || tab == active || paths[tab]?.isEmpty == false))
                    }
                    if paths[active]?.last?.profilePage == nil {
                        DirectionTabBar(active: Binding(get: { active }, set: select),
                                        comingSoon: state.comingSoon.contains(.fuel) ? [.fuel] : []) {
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
                        .allowsHitTesting(!showsWhatsNew && !profileShown && entryOverlay == nil)
                        .accessibilityHidden(true, isEnabled: showsWhatsNew || profileShown || entryOverlay != nil)
                    }
                    if profileShown, case let .unwired(_, liveProfile, _) = content {
                        if let liveProfile {
                            // Its own NavigationStack: its pages' fixed footers (Open Health) end above the pill too, not
                            // only the scroll content (second review, owner round 2).
                            DirectionProfile(profile: liveProfile, onClose: {
                                withAnimation(reduceMotion ? nil : DirectionMotion.presentation) {
                                    profile?.wrappedValue = false
                                }
                            })
                            .padding(.bottom, profilePillClearance)
                            .background { DirectionPageBackground() }
                            .transition(reduceMotion ? .identity : .move(edge: .bottom))
                        } else {
                            DirectionUnwiredRoute(.profile, state: state, actions: actions) { profile?.wrappedValue = false }
                                .background { DirectionPageBackground() }
                        }
                    }
                    if let runningWorkout {
                        DirectionWorkoutPill(input: runningWorkout)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { pillHeight = $0 }
                            .padding(.horizontal, DirectionSpacing.cardPadding)
                            .padding(.bottom, DirectionTodayMetrics.tabBottom + (showsTabBar ? barHeight + 8 : 0))
                            .allowsHitTesting(!showsWhatsNew && entryOverlay == nil)
                            .accessibilityHidden(showsWhatsNew || entryOverlay != nil)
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
                    if let hostControls {
                        hostControls.detector(shakeRearm) {
                            if cover == nil, pendingCover == nil { sheet = .controls }
                        }
                        .accessibilityHidden(true).allowsHitTesting(false)
                    }
                }
                if let route = entryOverlay {
                    statePage(route, visible: true)
                        .background(DirectionPageBackground())
                        .environment(\.directionFinishEntry) { _ in
                            if route == .morningCheckIn { active = .today }
                            presentCover(nil, replacing: route)
                        }
                        .directionPresented()
                        .transition(reduceMotion || route == .journal ? .opacity : .move(edge: .bottom))
                }
            }
            .fullScreenCover(item: nativeCover, onDismiss: {
                effortRowID = nil
                shakeRearm += 1
                if loggingOut { actions.logOut() }
                let choose = afterActivityPicker
                afterActivityPicker = nil
                startPickerChoice = nil
                logsActivity = false
                workoutStartPresentation = nil
                choose?()
            }) { route in
                statePage(route, visible: true)
                    .modifier(DirectionHostControlsModifier())
                    .environment(\.directionHostControls, hostControls)
                    .environment(\.directionLoading, loading)
                    .environment(\.directionLogOut) {
                        withTransaction(\.disablesAnimations, reduceMotion) {
                            loggingOut = true
                            cover = nil
                        }
                    }
                    .environment(\.directionFinishEntry) { saved in
                        withTransaction(\.disablesAnimations, reduceMotion) {
                            if state.screen.usesNoDeviceFrames {
                                paths[.today] = []
                            } else {
                                paths.removeAll()
                            }
                            if case .screens = content {
                                actions.finishEntry(saved)
                                active = .today
                            }
                            if route == .morningCheckIn { active = .today }
                            cover = nil
                        }
                    }
                    .environment(\.directionFinishEffort) {
                        if case .screens = content {
                            resetPath(.train)
                            active = .train
                        }
                        cover = nil
                    }
                    .directionPresented()
            }
            .sheet(item: presentedSheet, onDismiss: sheetDismissed) { item in
                Group {
                    switch item {
                    case .quickAdd: quickAdd.directionSheet(height: height, backdrop: sheetBackdrop(size: size, height: height))
                    case .whatsNew:
                        if let whatsNewInput {
                            DirectionWhatsNewSheet(input: whatsNewInput)
                                .modifier(DirectionHostControlsModifier())
                                .directionSheet(height: height, backdrop: sheetBackdrop(size: size, height: height))
                                .presentationBackgroundInteraction(.enabled)
                        }
                    case .controls: if let hostControls { hostControls.content() }
                    }
                }
                .environment(\.directionSheetHitArea, ceil(DirectionHeight.hitArea / scale))
                .environment(\.directionHostControls, hostControls)
                .directionPresented()
            }
            .transaction {
                if reduceMotion, showsWhatsNew {
                    $0.animation = nil
                    $0.disablesAnimations = true
                }
            }
        }
        .environment(\.directionLoading, loading)
        .environment(\.directionProfileInitials, content.profileInitials)
        .environment(\.directionComingSoon, state.comingSoon)
        .preference(key: DirectionTodayTrainLoadMounted.self,
                    value: train != nil && (paths[.today]?.last == .trainLoad || paths[.today]?.last == .strainDetail))
        .onChange(of: mountedDetails) { _, mounted in
            expandedDetails.formIntersection(mounted)
        }
        .onChange(of: age?.visibility) { _, visibility in
            if let visibility, visibility != .available, paths[.health]?.contains(.ryftAge) == true {
                resetPath(.health)
            }
        }
    }

    private var entryOverlay: DirectionRoute? { cover.flatMap { usesEntryOverlay($0) ? $0 : nil } }

    private func usesEntryOverlay(_ route: DirectionRoute) -> Bool {
        guard case .unwired = content else { return false }
        return route == .morningCheckIn || route == .addSleep || route == .journal
    }

    private var nativeCover: Binding<DirectionRoute?> {
        Binding(get: { entryOverlay == nil ? cover : nil }, set: { cover = $0 })
    }

    private func presentCover(_ route: DirectionRoute?, replacing dismissed: DirectionRoute? = nil) {
        if let page = route ?? dismissed, usesEntryOverlay(page) {
            withAnimation(reduceMotion ? nil : DirectionMotion.presentation) { cover = route }
        } else {
            withTransaction(\.disablesAnimations, reduceMotion) { cover = route }
        }
    }

    private var presentedSheet: Binding<DirectionShellSheet?> {
        guard launchFinished else { return .constant(nil) }
        guard sheet == nil, state.showsWhatsNew, content.profileInput?.releaseNotes != nil else { return $sheet }
        let showsWhatsNew = state.showsWhatsNew
        return Binding(get: { showsWhatsNew ? .whatsNew : nil }, set: { item in
            if item == nil { dismissWhatsNew() }
        })
    }

    private var whatsNewInput: DirectionWhatsNewInput? {
        guard let profile = content.profileInput, let notes = profile.releaseNotes else { return nil }
        return DirectionWhatsNewInput(versionTitle: profile.releaseVersionTitle, highlights: notes.highlights,
                                      onContinue: dismissWhatsNew, close: dismissWhatsNew)
    }

    private func dismissWhatsNew() {
        guard state.showsWhatsNew else { return }
        withTransaction(\.disablesAnimations, reduceMotion) { actions.settle(.whatsNew) }
    }

    private var todayWeight: DirectionProfileEdit? {
        guard let live = content.profileInput?.live, live.isCurrentAccount() else { return nil }
        return TodayActions.weightEditor(in: live.body)
    }

    private func select(_ tab: DirectionTab) {
        var screen = state.screen
        if case .screens = content, tab == .today, screen == .noDevice, active == .health || active == .today {
            actions.checkIn()
            screen = .noDeviceCheckedIn
        }
        let leavesState: Bool = switch screen {
        case .busy, .calibrating, .offline, .syncError: active == .today && tab != active
        case .empty: active != .today || paths[active]?.last == .sleepDetail
        case .pageError: paths[active]?.last == .recoveryDetail
        default: false
        }
        if leavesState { actions.settle(.state) }
        if paths[active]?.last == .ryftAge {
            resetPath(active)
            if tab != active { resetPath(tab) }
        } else if leavesState || active == tab || (tab == .today && screen.usesNoDeviceFrames) {
            resetPath(tab)
        }
        active = tab
    }

    private func resetPath(_ tab: DirectionTab) {
        withTransaction(\.disablesAnimations, reduceMotion) { paths[tab] = [] }
    }

    private func sheetDismissed() {
        shakeRearm += 1
        if let pendingFuel {
            self.pendingFuel = nil
            if active == .fuel, fuelAccess != nil { fuelRequest = pendingFuel }
        }
        if startsWorkoutOnDismiss {
            startsWorkoutOnDismiss = false
            (train?.resume ?? actions.startWorkout)?()
        }
        if let pendingCover {
            self.pendingCover = nil
            // Logging can be switched off while Quick Add closes; its picker would then have nothing to log. This runs on the
            // copy of the shell that presented Quick Add, so ask the live catalog, which reads the flags now, not `state`.
            if pendingCover == .selectActivity, logsActivity, train?.catalog?("", nil, true)?.available == false {
                logsActivity = false
                return
            }
            presentCover(pendingCover)
        }
    }

    /// Only the visible destination and its glass sample share a disclosure. A parallel
    /// stack can show the same route independently. The shell's identity follows its owner.
    private struct DetailKey: Hashable {
        let tab: DirectionTab
        let route: DirectionRoute
        let day: Date
    }

    private func detailKey(_ route: DirectionRoute, in tab: DirectionTab) -> DetailKey? {
        let day: Date?
        switch (route, content) {
        case (.sleepDetail, .screens(let screens)): day = screens.data.sleep.day
        case (.trainLoad, .screens(let screens)): day = screens.data.today.day
        case (.sleepDetail, .unwired(_, _, let measurements)), (.enteredSleep, .unwired(_, _, let measurements)):
            day = measurements?.day?.sleep.day
        case (.trainLoad, .unwired): day = train?.day
        default: return nil
        }
        return day.map { DetailKey(tab: tab, route: route, day: $0) }
    }

    private var mountedDetails: Set<DetailKey> {
        Set(paths.flatMap { tab, routes in routes.compactMap { detailKey($0, in: tab) } })
    }

    private func expansion(_ route: DirectionRoute, in tab: DirectionTab) -> Binding<Bool>? {
        guard let key = detailKey(route, in: tab) else { return nil }
        return Binding(get: { expandedDetails.contains(key) }, set: { open in
            if open { expandedDetails.insert(key) } else { expandedDetails.remove(key) }
        })
    }

    private func stack(_ tab: DirectionTab, bottomInset: CGFloat) -> some View {
        NavigationStack(path: $paths[stackFor: tab]) {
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
                        .id(focusReopens[tab]?[route])
                        .environment(\.directionPageVisible, tab == active && paths[tab]?.last == route && !profileShown
                                     && cover == nil && pendingCover == nil && presentedSheet.wrappedValue == nil)
                        .environment(\.directionDetailRoute, route)
                        .environment(\.directionDetailExpanded, expansion(route, in: tab))
                        .padding(.top, route.profilePage == nil ? -DirectionTodayMetrics.headerLift : 0)
                        // A profile page ends 8 pt above the running-workout pill, as the tab pages do: its fixed
                        // footers (Apple Health's Open Health) stay tappable (Codex review, owner round 2).
                        .padding(.bottom, route.profilePage == nil ? 0 : max(bottomInset, profilePillClearance))
                        .background { DirectionBackSwipe().allowsHitTesting(false) }
                        .toolbar(.hidden, for: .navigationBar)
                        .directionScoreDestination(!reduceMotion && !quiet && (tab == .train ? trainingOrigin == route :
                            tab == .today && scoreOrigin == route && scoreDay == sourceDay), route: route, in: tab == .train ? trainingSources : scores)
                }
        }
        .environment(\.healthDetailDate, tab == .health ? healthFocusDay : nil)
        .environment(\.directionScoreActivities, train?.data.scoreActivities ?? [])
        .environment(\.todayActions, TodayActions(log: {
            guard active == .today, sheet == nil, cover == nil, pendingCover == nil, train != nil else { return }
            logsActivity = true
            presentCover(.selectActivity)
        }, resume: runningWorkout == nil ? train?.resume : nil, meal: fuelAccess?.meals == true ? { openFuel(.entry) } : nil,
           water: fuelAccess?.water == true ? { openFuel(.water) } : nil,
           weight: todayWeight, select: { select($0) }))
        .environment(\.directionOpen) { open($0, from: tab) }
    }

    private func open(_ route: DirectionRoute, from tab: DirectionTab, fromScore: Bool = false) {
        guard active == tab, sheet == nil, cover == nil, pendingCover == nil else { return }
        if tab == .today, paths[tab, default: []].isEmpty {
            scoreDay = sourceDay
            scoreOrigin = !quiet && !reduceMotion && fromScore ? route : nil
        } else if tab == .train, paths[tab, default: []].isEmpty {
            trainingOrigin = !quiet && !reduceMotion && fromScore ? route : nil
        } else if fromScore {
            return
        } else if route.panoramaSource, let index = paths[tab]?.firstIndex(of: route) {
            withTransaction(\.disablesAnimations, reduceMotion) {
                // An explicit metric link starts a fresh local selection. Back keeps the existing destination.
                if route.focusMetric != nil { focusReopens[tab, default: [:]][route] = UUID() }
                paths[tab] = Array(paths[tab, default: []].prefix(index + 1))
            }
            return
        }
        if route == .profile, let profile {
            profile.wrappedValue = true
        } else if route.isCover {
            if route == .selectActivity {
                if let resume = train?.resume { resume(); return }
                prepareActivityStart()
                workoutStartPresentation = workoutStart == nil ? nil : UUID()
            }
            presentCover(route)
        } else {
            withTransaction(\.disablesAnimations, reduceMotion) { paths[tab, default: []].append(route) }
        }
    }

    private func openFuel(_ entry: FuelEntryPoint) {
        guard pendingFuel == nil else { return }
        withTransaction(\.disablesAnimations, reduceMotion) {
            pendingFuel = entry
            active = .fuel
            paths[.fuel] = []
            sheet = nil
        }
    }

    private var quickAdd: some View {
        DirectionQuickAdd(data: content.quickAdd, startWorkout: quickStart, addActivity: train == nil ? nil : {
            logsActivity = true
            pendingCover = .selectActivity
            sheet = nil
        }, fuel: fuelAccess == nil ? nil : openFuel) {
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
                if let hostControls {
                    hostControls.detector(0) { sheet = .controls }
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
    }

    private func prepareActivityStart() {
        logsActivity = false
        startPickerChoice = workoutStart == nil && train?.resume == nil ? train?.choose : nil
    }

    private var quickStart: (() -> Void)? {
        guard actions.startWorkout != nil || train?.resume != nil || workoutStart != nil || train?.catalog != nil else { return nil }
        return {
            withTransaction(\.disablesAnimations, quiet || reduceMotion) {
                if train?.resume != nil || (workoutStart == nil && actions.startWorkout != nil) {
                    startsWorkoutOnDismiss = true
                } else {
                    // With recording available the host omits the strength overlay. Start at the sport picker.
                    prepareActivityStart()
                    workoutStartPresentation = workoutStart == nil ? nil : UUID()
                    pendingCover = .selectActivity
                }
                sheet = nil
            }
        }
    }

    private func page(_ tab: DirectionTab) -> some View {
        let busy = tab == active && tab == .today && state.screen == .busy
        let loadingTab = loadingTab(tab)
        let refresh = DirectionAppShell.refreshTarget(tab, fuelAvailable: fuelAccess != nil)
        let isVisible = tab == active && paths[tab, default: []].isEmpty && !profileShown
            && cover == nil && pendingCover == nil && presentedSheet.wrappedValue == nil
        let zoom = DirectionScoreZoom(namespace: tab == .train ? trainingSources : scores) { open($0, from: tab, fromScore: true) }
        let content = pageContent(tab, isVisible: isVisible)
            .environment(\.directionPageVisible, isVisible)
            .environment(\.d3TodayVisible, tab == .today && isVisible)
            .environment(\.directionScoreZoom, tab == .today || tab == .train ? zoom : nil)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("DirectionShell")) } action: { geometry.pages[tab] = $0 }
            .directionTabScroll(refresh: refresh)
        return Group {
            if tab == .health {
                ScrollViewReader { proxy in
                    content.environment(\.healthNavigation, HealthNavigation(focusDay: $healthFocusDay, week: $healthWeek, reveal: {
                        withAnimation(reduceMotion ? nil : DirectionMotion.select) { proxy.scrollTo("health.week", anchor: .bottom) }
                    }, active: tab == active))
                }
            } else { content }
        }
            .task(id: busy ? loading.run : nil) {
                guard busy else { return }
                await actions.countDown()
            }
            .task(id: loadingTab == nil ? nil : loading.run) {
                if let loadingTab { await loading.appear(loadingTab) }
            }
    }

    private func loadingTab(_ tab: DirectionTab) -> DirectionLoadingScreen? {
        guard state.screen == .loading, tab == active, paths[tab, default: []].isEmpty,
              cover == nil, sheet == nil else { return nil }
        return DirectionLoadingScreen(rawValue: tab.rawValue)
    }

    private func openTrainEffort(_ id: String) {
        guard active == .train, sheet == nil, cover == nil, pendingCover == nil else { return }
        effortRowID = id
        presentCover(.effort)
    }

    private func trainDestination(_ id: String) -> DirectionTrainActivity.Destination? {
        let data: DirectionTrainData
        if let train {
            data = train.data
        } else if case .screens(let screens) = content {
            data = screens.data.train
        } else {
            return nil
        }
        return data.activities.first { $0.id == id }?.destination
    }

    @ViewBuilder private func statePage(_ route: DirectionRoute, visible: Bool, push: @escaping (DirectionProfileRoute) -> Void = { _ in }) -> some View {
        if route == .effort, let effortRowID {
            switch trainDestination(effortRowID) {
            case .effort(let input): DirectionEffort(input: input).id(input.id)
            case .preview(let data): DirectionEffort(data: data)
            case nil: Color.clear.onAppear { cover = nil }
            }
        } else if let train, route == .trainLoad || route == .muscleGroups || route == .selectActivity {
            trainPage(route, input: train)
        } else {
            liveOrPrototypePage(route, visible: visible, push: push)
        }
    }

    @ViewBuilder private func liveOrPrototypePage(_ route: DirectionRoute, visible: Bool, push: @escaping (DirectionProfileRoute) -> Void) -> some View {
        switch content {
        case let .unwired(read, profile, measurements):
            if let profile, route == .profile {
                DirectionProfile(profile: profile)
            } else if let profile, let page = route.profilePage, route == .devices || route == .appleHealth || route == .help {
                DirectionProfilePage(page, profile: profile, push: push)
            } else if route == .ryftAge, let age {
                if let page = age.page {
                    DirectionRyftAge(page: page, openMethod: age.openMethod, openBirthYear: age.openBirthYear, retry: age.retry)
                }
            } else if let measurements {
                DirectionMeasurementPages(data: measurements, read: read, state: state, actions: actions).page(route)
            } else {
                DirectionUnwiredRoute(route, state: state, actions: actions)
            }
        case .screens(let content): screenPage(route, content: content, visible: visible, push: push)
        }
    }

    @ViewBuilder private func trainPage(_ route: DirectionRoute, input: DirectionTrainInput) -> some View {
        switch route {
        case .trainLoad:
            if input.status == .loading {
                DirectionLoadingPage(screen: .trainLoad, status: .liveUpdating(syncedTo: nil), close: {})
            } else {
                DirectionTrainLoad(data: input.load, day: input.day)
            }
        case .muscleGroups:
            DirectionMuscleGroups(data: input.muscles)
        case .selectActivity:
            ZStack {
                DirectionSelectActivity(catalog: { input.catalog?($0, $1, logsActivity) }, choose: { id in
                    let log = logsActivity
                    if !log, let startPickerChoice {
                        leaveActivityPicker { startPickerChoice(id, false) }
                    } else if id == "strength", !log, input.resume == nil, workoutStart != nil {
                        setWorkoutStart(true)
                    } else {
                        leaveActivityPicker { input.choose(id, log) }
                    }
                }, close: { leaveActivityPicker() })
                    .accessibilityHidden(workoutStartPresentation != nil)
                    .allowsHitTesting(workoutStartPresentation == nil)
                if let presentation = workoutStartPresentation, let workoutStart {
                    DirectionWorkoutStart(data: workoutStart, sports: input.catalog?("", nil, false), chooseSport: { id in
                        leaveActivityPicker { input.choose(id, false) }
                    }, logActivity: input.catalog?("", nil, true)?.available == true ? {
                        logsActivity = true
                        setWorkoutStart(false)
                    } : nil, dismissStart: { leaveActivityPicker() }, leave: { start in
                        guard cover == .selectActivity, workoutStartPresentation == presentation else { return }
                        leaveActivityPicker(start)
                    }, close: {
                        guard workoutStartPresentation == presentation else { return }
                        setWorkoutStart(false)
                    })
                    // Reopening during the fade must get a fresh start decision and task.
                    .environment(\.directionPageVisible, true)
                    .id(presentation)
                    .transition(.opacity)
                }
            }
        default:
            EmptyView()
        }
    }

    private func setWorkoutStart(_ shown: Bool) {
        withAnimation(reduceMotion ? nil : DirectionMotion.overlay) { workoutStartPresentation = shown ? UUID() : nil }
    }

    private func leaveActivityPicker(_ action: (() -> Void)? = nil) {
        afterActivityPicker = action
        withTransaction(\.disablesAnimations, reduceMotion) { cover = nil }
    }

    private func trainTab(_ input: DirectionTrainInput) -> some View {
        let updating: DirectionSyncStatus = .liveUpdating(syncedTo: nil)
        return DirectionTabPage(.train, day: input.day, calendar: input.calendar, status: input.status == .loading ? updating : nil) {
            TrainingHero(data: input.data, running: input.resume != nil).padding(.bottom, 10)
            if let inputs = input.data.planInputs {
                Button { plans = true } label: {
                    HStack {
                        Text("week_plans", tableName: "Direction").font(.headline)
                        Spacer()
                        DirectionIconView(.plus).font(.title2)
                    }.weekCard()
                }.buttonStyle(.plain).accessibilityIdentifier("week.open")
                    .fullScreenCover(isPresented: $plans) { WeekHost(load: inputs).directionPresented() }
            }
            switch input.status {
            case .loading:
                DirectionSkeleton(screen: .train, status: updating)
            case .loaded, .empty:
                DirectionTrain(data: input.data, includesHero: false, openEffort: openTrainEffort)
            case .failed:
                VStack(spacing: DirectionSpacing.cardGap) {
                    if let section = input.data.activitySection { section() }
                    DirectionEmptyState(title: Text("couldn_t_load_this_page", tableName: "Direction"),
                                        message: Text("live_sync_error", tableName: "Direction"), icon: .info,
                                        layout: .error, action: ("try_again", input.retry))
                }
            }
        }
        .trainingWeek(data: input.data)
    }

    @ViewBuilder private func screenPage(_ route: DirectionRoute, content: DirectionContent, visible: Bool,
                                         push: @escaping (DirectionProfileRoute) -> Void) -> some View {
        let data = content.data
        if let screen = DirectionLoadingScreen(rawValue: route.rawValue), loading.isLoading(screen) {
            DirectionLoadingPage(screen: screen, status: data.states.updating) {
                withTransaction(\.disablesAnimations, reduceMotion) {
                    if route == .selectActivity || route == .profile {
                        paths[.today] = []
                        active = .today
                    }
                    cover = nil
                }
            }
            .task(id: visible ? loading.run : nil) { if visible { await loading.appear(screen) } }
        } else if route == .recoveryDetail && state.screen == .pageError {
            DirectionRecoveryError(day: data.states.day, requestID: data.states.requestID, back: returnToToday) { actions.retry(.recoveryDetail) }
        } else if route == .sleepDetail && state.screen == .empty {
            DirectionEmptySleep(states: data.states, back: returnToToday) { actions.retry(.sleepDetail) }
        } else if route == .selectActivity && state.screen == .empty {
            DirectionSelectActivity(data: data.activities, effort: data.effort, query: data.states.searchQuery, noResults: true) {
                withTransaction(\.disablesAnimations, reduceMotion) {
                    returnToToday()
                    cover = nil
                }
            }
        } else { route.page(content, pushProfile: push) }
    }

    private func returnToToday() {
        actions.settle(.state)
        paths[active] = []
        paths[.today] = []
        active = .today
    }

    @ViewBuilder private func pageContent(_ tab: DirectionTab, isVisible: Bool = false) -> some View {
        if tab == .train, let train {
            trainTab(train)
        } else {
            liveOrPrototypeTab(tab, isVisible: isVisible)
        }
    }

    @ViewBuilder private func liveOrPrototypeTab(_ tab: DirectionTab, isVisible: Bool) -> some View {
        switch content {
        case .unwired(let read, _, let measurements):
            if tab == .fuel, let fuelAccess {
                fuelAccess.host(isVisible, $fuelRequest)
            } else if tab == .fuel {
                DirectionTabPage(.fuel, day: read.day, calendar: read.calendar) {
                    DirectionFuel(data: .comingSoon, isComingSoon: true)
                }
            } else if let measurements {
                let pages = DirectionMeasurementPages(data: measurements, read: read, state: state, actions: actions)
                pages.tab(tab, selected: $healthMetric, isVisible: isVisible) {
                    open(.focusDetail($0), from: tab)
                }
            } else {
                DirectionUnwiredTab(tab: tab, data: read, state: state, actions: actions)
            }
        case .screens(let content): screenTab(tab, data: content.data)
        }
    }

    @ViewBuilder private func screenTab(_ tab: DirectionTab, data: DirectionAppData) -> some View {
        let day = data.today.day
        if let screen = DirectionLoadingScreen(rawValue: tab.rawValue), loading.isLoading(screen) {
            DirectionTabPage(tab, day: day, status: data.states.updating) {
                DirectionSkeleton(screen: screen, status: data.states.updating)
            }
        } else if state.screen == .busy && tab == .today {
            DirectionTabPage(.today, day: day) {
                DirectionBusy(secondsRemaining: state.busySecondsRemaining, totalSeconds: data.states.busySeconds, requestID: data.states.requestID)
            }
        } else if state.screen == .empty, let journal = DirectionEmptyJournal(rawValue: tab.rawValue) {
            DirectionTabPage(tab, day: day) {
                DirectionEmptyTab(tab: journal, trainData: data.train, fuelData: data.fuel, emptyCount: data.states.emptyCount) { actions.settle(.state) }
            }
        } else if tab == .today && !state.screen.usesNoDeviceFrames {
            DirectionToday(data: data.today, states: data.states, state: state.screen, showsAnnouncement: state.showsAnnouncement,
                           openFocus: { open(.focusDetail($0), from: tab) },
                           actions: DirectionTodayActions(dismissAnnouncement: actions.dismissAnnouncement, retry: { actions.retry(.today) },
                                                          claimSleepIntro: actions.claimSleepIntro))
        } else {
            DirectionTabPage(tab, day: day, showsWeek: tab == .health && !state.screen.usesNoDeviceFrames) {
                switch tab {
                case .train: DirectionTrain(data: data.train, openEffort: openTrainEffort).trainingWeek(data: data.train)
                case .fuel: DirectionFuel(data: data.fuel)
                case .health:
                    if state.screen.usesNoDeviceFrames {
                        DirectionNoDeviceHealth(data: data.noDevice)
                    } else {
                        DirectionHealth(data: data.health, selected: $healthMetric)
                    }
                case .today: DirectionNoDeviceToday(data: data.noDevice, checkedIn: state.screen == .noDeviceCheckedIn)
                }
            }
        }
    }

    // In the Today frame the last card paints above the dock, including its shadow and Quick Add.
    // A taller page scrolls behind the controls. The cutout affects paint only.
    @ViewBuilder private var focusCardCutout: some View {
        if case .screens = content, !state.screen.usesNoDeviceFrames, state.screen != .busy, active == .today {
            DirectionFocusCutout(geometry: geometry)
        }
    }

    private struct DirectionFocusCutout: View {
        let geometry: DirectionShellGeometry

        var body: some View {
            if let todayBounds = geometry.pages[.today], !todayBounds.isEmpty {
                GeometryReader { surface in
                    let dock = surface.frame(in: .named("DirectionShell"))
                    if todayBounds.height <= dock.minY + DirectionTodayMetrics.headerLift + DirectionTodayMetrics.focusDockOverlap {
                        let bottom = min(todayBounds.maxY, todayBounds.height - DirectionTodayMetrics.headerLift) - dock.minY
                        let inset = DirectionSpacing.cardPadding
                        let rect = CGRect(x: todayBounds.minX + inset - dock.minX, y: bottom - DirectionTodayMetrics.focusHeight,
                                          width: todayBounds.width - 2 * inset, height: DirectionTodayMetrics.focusHeight)
                        let card = Path(roundedRect: rect, cornerRadius: DirectionRadius.card)
                        if let edge = geometry.details[.today]?.values.map(\.minX).min() {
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
                DirectionPageSample(geometry: geometry, tab: active, origin: origin, content: pageContent(active))
                    .environment(\.directionPullTarget, DirectionAppShell.refreshTarget(active, fuelAvailable: fuelAccess != nil))
                    .environment(\.directionDetailBackdrop, true)
                DirectionDetailSamples(geometry: geometry, tab: active, origin: origin, width: width) { route in
                    statePage(route, visible: false)
                        .environment(\.directionDetailExpanded, expansion(route, in: active))
                        .environment(\.directionDetailBackdrop, true)
                }
            }
        }
        .clipped()
        // Sample only the paint. The duplicate page has no routing environment.
        .accessibilityRepresentation { EmptyView() }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Today owns the launch target and shared read status even when a link opens another tab.
/// The selected stack and routed destinations also mount immediately. Retain each opened tab
/// across switches, including its scroll offset, editor state and pending sheet callbacks.
private struct DirectionTabLifetime: ViewModifier {
    let needed: Bool
    @State private var mounted = false

    func body(content: Content) -> some View {
        if mounted || needed {
            content.onAppear { mounted = true }.transition(.identity)
        }
    }
}

/// Geometry changes on every scroll tick. The tab shell writes these values but never reads them.
@MainActor
@Observable
final class DirectionShellGeometry {
    var pages: [DirectionTab: CGRect] = [:]
    var details: [DirectionTab: [DirectionRoute: CGRect]] = [:]
}

/// Retain the page value across scroll ticks. Only the sampled position under the glass changes.
struct DirectionPageSample<Content: View>: View {
    let geometry: DirectionShellGeometry
    let tab: DirectionTab
    let origin: CGPoint
    let content: Content

    var body: some View {
        if let bounds = geometry.pages[tab] {
            content
                .frame(width: bounds.width)
                .fixedSize(horizontal: false, vertical: true)
                .offset(x: bounds.minX - origin.x, y: bounds.minY - origin.y)
        }
    }
}

/// During a swipe, each destination covers only its visible part of the sampled surface.
private struct DirectionDetailSamples<Content: View>: View {
    let geometry: DirectionShellGeometry
    let tab: DirectionTab
    let origin: CGPoint
    let width: CGFloat
    @ViewBuilder let content: (DirectionRoute) -> Content

    var body: some View {
        let details = geometry.details[tab] ?? [:]
        // A scroll usually has no detail or a single destination. Build only visible samples,
        // keeping declaration order while two destinations overlap during an interactive pop.
        let routes = details.count < 2 ? Array(details.keys) : DirectionRoute.allCases.filter { details[$0] != nil }
        ForEach(routes) { route in
            if let bounds = details[route] {
                DirectionColor.cloud
                    .frame(width: width)
                    .overlay(alignment: .topLeading) {
                        content(route)
                            .fixedSize(horizontal: false, vertical: true)
                            .offset(y: bounds.minY - origin.y)
                    }
                    .clipped()
                    .offset(x: bounds.minX - origin.x)
            }
        }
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

#if DEBUG
#Preview {
    DirectionRoot(arguments: ["RYFT", "-DirectionStart", "app"])
}
#endif
