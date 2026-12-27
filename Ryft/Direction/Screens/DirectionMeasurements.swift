import SwiftUI

struct DirectionDayPages {
    let today: DirectionTodayData
    let recovery: DirectionRecoveryData
    let sleep: DirectionSleepDetailData
}

/// The connected tabs and their detail routes, with read state supplied by the shell.
struct DirectionMeasurements {
    let hasTracker: Bool
    let day: DirectionDayPages?
    let health: DirectionHealthData?
    let showsEffort: Bool
    let effort: DirectionEffortInput?
    let noDevice: DirectionNoDeviceReadings?
    let noNight: DirectionNoNightDay?
    let todayPending: DirectionTodayPending?
    let closeWelcome: (() -> Void)?
    let entryPage: ((DirectionRoute) -> AnyView?)?

    init(hasTracker: Bool, day: DirectionDayPages?, health: DirectionHealthData?, showsEffort: Bool, effort: DirectionEffortInput?,
         noDevice: DirectionNoDeviceReadings? = nil, noNight: DirectionNoNightDay? = nil, todayPending: DirectionTodayPending? = nil,
         closeWelcome: (() -> Void)? = nil, entryPage: ((DirectionRoute) -> AnyView?)? = nil) {
        self.hasTracker = hasTracker
        self.day = day
        self.health = health
        self.showsEffort = showsEffort
        self.effort = effort
        self.noDevice = noDevice
        self.noNight = noNight
        self.todayPending = todayPending
        self.closeWelcome = closeWelcome
        self.entryPage = entryPage
    }
}

struct DirectionMeasurementPages {
    let data: DirectionMeasurements
    let read: DirectionUnwiredContent
    let state: DirectionShellState
    let actions: DirectionShellActions

    @ViewBuilder func tab(_ tab: DirectionTab, selected: Binding<DirectionFocusMetric>, isVisible: Bool = true,
                          openFocus: ((DirectionFocusMetric) -> Void)? = nil) -> some View {
        switch tab {
        case .today: today(openFocus: data.health == nil ? nil : openFocus, isVisible: isVisible)
        case .health:
            if !data.hasTracker, let noDevice = data.noDevice {
                DirectionTabPage(.health, day: read.day, calendar: read.calendar) {
                    status(.health)
                    DirectionNoDeviceHealth(live: noDevice)
                }
            } else if let health = data.health {
                DirectionTabPage(.health, day: read.day, calendar: read.calendar, showsWeek: true) {
                    status(.health)
                    DirectionHealth(data: health, selected: selected)
                }
            } else {
                DirectionUnwiredTab(tab: tab, data: read, state: state, actions: actions, connected: true)
            }
        default:
            DirectionUnwiredTab(tab: tab, data: read, state: state, actions: actions)
        }
    }

    @ViewBuilder private func today(openFocus: ((DirectionFocusMetric) -> Void)?, isVisible: Bool) -> some View {
        if !data.hasTracker, let noDevice = data.noDevice {
            DirectionTabPage(.today, day: read.day, calendar: read.calendar) {
                status(.today)
                TodayPanorama(calendar: read.calendar, subtitle: "", visible: isVisible)
                DirectionNoDeviceToday(live: noDevice)
                DirectionTodayWeek()
                TodaySummaryCards()
            }
        } else if data.hasTracker, let today = data.day?.today, today.hasMeasurements || today.noNight != nil || data.noNight != nil {
            DirectionToday(data: today, calendar: read.calendar, readStatus: status(.today), showsEffort: data.showsEffort,
                           catchUp: read.catchUp, openFocus: openFocus, closeWelcome: data.closeWelcome, isVisible: isVisible,
                           noNight: data.noNight, actions: DirectionTodayActions(claimSleepIntro: actions.claimSleepIntro))
        } else if data.hasTracker, state.screen == .loading || read.catchUp != nil || data.todayPending != nil {
            // 137:1033 draws the tracker layout; a no-device Today keeps its own page while it loads.
            let updating = data.todayPending.map(DirectionSyncStatus.todayPending) ?? .liveUpdating(syncedTo: read.catchUp?.syncedTo)
            DirectionTabPage(.today, day: read.day, calendar: read.calendar, status: updating, catchUp: read.catchUp) {
                DirectionSkeleton(screen: .today, status: updating, liveToday: true)
                    .environment(\.directionLoading, .liveToday)
                DirectionTodayWeek()
                TodaySummaryCards()
            }
        } else {
            DirectionUnwiredTab(tab: .today, data: read, state: state, actions: actions, connected: data.hasTracker)
        }
    }

    @ViewBuilder func page(_ route: DirectionRoute) -> some View {
        switch route {
        #if DEBUG
        case .companionDetail:
            if let day = data.day { CompanionDetail(data: day.today) }
            else { DirectionUnwiredRoute(route, state: state, actions: actions) }
        #endif
        case .focusHRV, .focusPulse, .focusSleep, .focusOxygen:
            DirectionFocusDetail(metric: route.focusMetric ?? .hrv, health: data.health, calendar: read.calendar, readStatus: status(.health))
        case .strainDetail:
            if let day = data.day {
                DirectionStrainDetail(today: day.today, recovery: day.recovery, calendar: read.calendar, readStatus: status(.today))
            } else {
                DirectionDetailPage("strain", refresh: .today) { status(.today, keepsValues: false) }
            }
        case .recoveryDetail:
            if let day = data.day {
                DirectionRecoveryDetail(data: day.recovery, calendar: read.calendar, readStatus: status(.recoveryDetail),
                                        dayCaption: data.noNight == nil ? day.today.measurementDayCaption : nil, noNight: data.noNight)
            } else {
                DirectionDetailPage("recovery", refresh: .recovery) {
                    status(.recoveryDetail, keepsValues: false)
                    if let noNight = data.noNight { DirectionNoNightRecovery(input: noNight) }
                }
            }
        case .morningCheckIn, .addSleep, .journal:
            if let page = data.entryPage?(route) {
                page
            } else {
                DirectionUnwiredRoute(route, state: state, actions: actions)
            }
        case .enteredSleep, .sleepDetail:
            // The navigation stack survives a source change while this night is open.
            if !data.hasTracker, let noDevice = data.noDevice {
                DirectionEnteredSleep(live: noDevice)
            } else if let day = data.day {
                DirectionSleepDetail(data: day.sleep, calendar: read.calendar, readStatus: status(.sleepDetail),
                                     dayCaption: day.today.measurementDayCaption)
            } else {
                DirectionDetailPage("sleep", refresh: .sleep) { status(.sleepDetail, keepsValues: false) }
            }
        case .effort:
            DirectionEffort(input: data.effort)
                .id(data.effort?.id)
        default:
            DirectionUnwiredRoute(route, state: state, actions: actions)
        }
    }

    private func status(_ screen: DirectionLoadingScreen, keepsValues: Bool = true) -> DirectionReadStatus {
        let pageState: DirectionScreenState = if !keepsValues, state.screen == .device || state.screen == .calibrating {
            .empty
        } else {
            state.screen
        }
        return DirectionReadStatus(state: pageState, data: read, seconds: state.busySecondsRemaining, keepsValues: keepsValues) {
            actions.retry(screen)
        }
    }
}
