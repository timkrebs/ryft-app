import SwiftUI

/// Only the live link responds. Its reading and navigation keep their own timing.
private struct DirectionFocusPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.88 : 1)
            .directionSelectionStep(configuration.isPressed)
    }
}

/// The scroll content of 116:494 and its state variants. The shell owns the scroll view so tabs keep their positions.
struct DirectionToday: View {
    #if DEBUG
    @Environment(\.companionSample) private var companion
    @State private var companionPresented = false
    #endif
    static let strainRoute: DirectionRoute = .trainLoad

    @Environment(\.locale) private var locale
    @Environment(\.directionOpen) private var open
    @Environment(\.directionDetailBackdrop) private var backdrop
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var minimumTileHeight = DirectionTodayMetrics.scoreHeight

    private let data: DirectionTodayData
    private let states: DirectionStateData?
    private let calendar: Calendar
    private let readStatus: DirectionReadStatus?
    private let catchUp: DirectionCatchUpData?
    private let showsEffort: Bool
    private let state: DirectionScreenState
    private let showsAnnouncement: Bool
    private let actions: DirectionTodayActions
    private let openFocus: ((DirectionFocusMetric) -> Void)?
    private let closeWelcome: (() -> Void)?
    private let isVisible: Bool
    private let noNight: DirectionNoNightDay?

    init(data: DirectionTodayData, states: DirectionStateData, state: DirectionScreenState, showsAnnouncement: Bool = false,
         actions: DirectionTodayActions = DirectionTodayActions()) {
        self.data = data
        self.states = states
        self.state = state
        self.showsAnnouncement = showsAnnouncement
        self.actions = actions
        calendar = DirectionDetailFormat.utcCalendar
        readStatus = nil
        catchUp = nil
        showsEffort = false
        openFocus = nil
        closeWelcome = nil
        isVisible = true
        noNight = nil
    }

    init(data: DirectionTodayData, calendar: Calendar, readStatus: DirectionReadStatus, showsEffort: Bool,
         catchUp: DirectionCatchUpData? = nil, openFocus: ((DirectionFocusMetric) -> Void)? = nil,
         closeWelcome: (() -> Void)? = nil, isVisible: Bool = true, noNight: DirectionNoNightDay? = nil) {
        self.data = data
        self.calendar = calendar
        self.readStatus = readStatus
        self.catchUp = catchUp
        self.showsEffort = showsEffort
        self.openFocus = openFocus
        self.closeWelcome = closeWelcome
        self.isVisible = isVisible
        self.noNight = noNight
        states = nil
        state = .device
        showsAnnouncement = false
        actions = DirectionTodayActions()
    }

    private var status: DirectionSyncStatus? {
        guard let states else { return nil }
        return switch state {
        case .calibrating: .calibrating(night: states.calibrationNight, nights: states.calibrationNights, day: data.day)
        case .offline: .offline(lastSync: states.lastSync)
        case .syncError: .syncError(lastSync: states.lastSync)
        default: nil
        }
    }

    var body: some View {
        let showsWelcome = closeWelcome != nil
        let welcomeAnimation = showsWelcome ? DirectionValueMotion.banner : DirectionValueMotion.collapse
        DirectionTabPage(.today, day: data.day, calendar: calendar, status: status, catchUp: catchUp) {
            VStack(spacing: DirectionSpacing.cardGap) {
                if let readStatus { readStatus }
                if let noNight, [.due, .saved, .waiting].contains(noNight.checkIn) {
                    DirectionCheckInBanner(status: noNight.checkIn, identifier: "direction.today.checkIn")
                } else if let states {
                    briefing(states)
                } else if noNight == nil {
                    liveBriefing
                } else if !data.briefingSubtitle.isEmpty {
                    morningBriefing
                }
                // 116:494 has no calibrating or date line: Today shows today only (round 4). Calibration is the state
                // frame 137:1701, and the Recovery detail keeps its progress title.
                if showsAnnouncement {
                    DirectionAnnouncementCard("bedtime_and_wake", badge: "new", detail: "set_when_you_want_to_go_to_bed_and_when_you_get_up",
                                              link: "take_a_look", open: { open(.bedtime) }, close: actions.dismissAnnouncement)
                }
                if let closeWelcome {
                    DirectionWelcomeCard(close: closeWelcome)
                        .transition(reduceMotion ? .identity : .asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
                }
                DirectionTodayTileLayout(stacked: typeSize >= .xxLarge, minimumHeight: minimumTileHeight) {
                    Group {
                        if let noNight {
                            DirectionTodayNoNightRecovery(input: noNight, minimumHeight: minimumTileHeight)
                        } else if state == .calibrating, let states {
                            DirectionCalibratingScore(night: states.calibrationNight, nights: states.calibrationNights)
                        } else {
                            let comparison = state == .offline || state == .syncError
                                ? "last_sync_delta_vs_days" : "delta_vs_days"
                            DirectionTodayScores(data: data, recovery: true, comparison: comparison, visible: isVisible && !backdrop)
                        }
                    }
                    .directionScoreRoute(.recoveryDetail, id: "direction.today.recovery")
                    DirectionTodayScores(data: data, recovery: false, visible: isVisible && !backdrop)
                        .directionScoreRoute(Self.strainRoute, id: "direction.today.strain")
                }
                sleep
                if states != nil || data.focus != nil { focus }
                if showsEffort {
                    DirectionScoreSource(route: .effort) { activate in
                        DirectionSettingsRow("live_effort", accessory: .chevron { activate() })
                            .accessibilityIdentifier("direction.today.effort")
                            .accessibilityHidden(backdrop)
                    }
                }
            }
            // A card already on Today is laid out with the page. Only changes while it is visible animate.
            .modifier(DirectionScoreEntrance(hasScore: (noNight == nil && state != .calibrating && data.recovery != nil)
                    || data.strain != nil || data.night.score != nil))
            .transaction(value: isVisible) { $0.animation = nil }
            .animation(reduceMotion ? nil : (isVisible ? welcomeAnimation : nil), value: showsWelcome)
        }
        #if DEBUG
        // The illustration disappears in Text Only and Off. Keep its editor on the stable page.
        .sheet(isPresented: $companionPresented) {
            if let companion { CompanionPanel(sample: companion).directionPresented() }
        }
        #endif
    }

    @ViewBuilder private var liveBriefing: some View {
        if data.noNight == .checkInOffered {
            DirectionBannerRow(DirectionUnwiredNotice.localized("morning_check_in", locale: locale),
                               subtitle: DirectionDetailFormat.text("three_questions_duration", 20),
                               icon: .sun, tint: DirectionColor.carbon, tile: DirectionDetailMetrics.sunTile,
                               action: { open(.morningCheckIn) })
                .accessibilityIdentifier("direction.today.checkin")
        } else if !data.briefingSubtitle.isEmpty {
            morningBriefing
        }
    }

    @ViewBuilder private var sleep: some View {
        if let noNight, !data.night.hasMeasurements {
            if let duration = noNight.enteredSleep {
                let night = DirectionNightData(score: nil, duration: duration, bedBy: data.night.bedBy, ticks: [], stages: [], estimated: true)
                DirectionTodaySleep(night: night)
                    .directionRoute(.addSleep, id: "direction.today.sleep")
            } else {
                DirectionTodayNoNightSleep().directionRoute(.addSleep, id: "direction.today.sleep")
            }
        } else {
            DirectionTodaySleep(night: data.night, dayCaption: data.measurementDayCaption,
                                noNight: data.noNight)
                .directionScoreRoute(DirectionTodaySleep.route(data.noNight, night: data.night), id: "direction.today.sleep")
        }
    }

    @ViewBuilder private func briefing(_ states: DirectionStateData) -> some View {
        switch state {
        case .calibrating:
            DirectionBannerRow(DirectionDetailFormat.text("building_your_baseline"),
                               subtitle: DirectionDetailFormat.text("recovery_appears_after_nights", states.calibrationNights),
                               tint: DirectionColor.strain, tile: DirectionQuickAddMetrics.warmTile, action: { open(.recoveryDetail) }) {
                DirectionGlyph.sunrise.frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
            }
        case .offline, .syncError:
            let subtitle: String.LocalizationValue = state == .offline
                ? "showing_your_last_sync_ryft_retries_on_its_o" : "showing_your_last_sync_tap_to_try_again"
            DirectionBannerRow(DirectionDetailFormat.text(state == .offline ? "you_re_offline" : "couldn_t_update"),
                               subtitle: DirectionDetailFormat.text(subtitle),
                               icon: .info, tint: state == .offline ? DirectionColor.muted : DirectionColor.carbon, tile: DirectionColor.cloud,
                               stateDot: status?.tint,
                               action: state == .syncError ? actions.retry : { open(.recoveryDetail) })
        default: morningBriefing
        }
    }

    @ViewBuilder private var morningBriefing: some View {
        #if DEBUG
        if let companion, companion.wrappedValue.showsIllustration(
            available: readStatus?.state == .device && readStatus?.data.offline == false
                && data.day == readStatus?.data.day && data.recovery != nil && isVisible,
            interrupted: noNight != nil || data.noNight != nil || data.calibration != nil || data.measurementDayCaption != nil
                || catchUp != nil || closeWelcome != nil || showsAnnouncement
        ) {
            CompanionBrief(sample: companion, subtitle: data.briefingSubtitle,
                           details: { companionPresented = true }, action: { open(.recoveryDetail) })
        } else {
            standardBriefing
        }
        #else
        standardBriefing
        #endif
    }

    private var standardBriefing: some View {
        DirectionBannerRow(DirectionDetailFormat.text("morning_briefing"), subtitle: data.briefingSubtitle,
                           tint: DirectionColor.strain, tile: DirectionQuickAddMetrics.warmTile, action: { open(.recoveryDetail) }) {
            DirectionGlyph.sunrise.frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
        }.accessibilityIdentifier("direction.today.briefing")
    }

    private var focus: some View {
        let liveFocus = states == nil ? data.focus : nil
        let metric = liveFocus?.metric ?? .hrv
        return DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("my_focus", tableName: "Direction").directionText(.cardTitle)
                    .frame(minHeight: DirectionTodayMetrics.focusTitleSlot, alignment: .topLeading)
                    .padding(.leading, DirectionSpacing.cardGap)
                if states != nil || liveFocus?.basedOnGoals == true {
                    Text("based_on_your_goals", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                        .frame(minHeight: DirectionTodayMetrics.focusSubtitleSlot, alignment: .topLeading)
                        .padding(.leading, DirectionSpacing.cardGap)
                }
                if let openFocus {
                    Button { openFocus(metric) } label: { focusRow(metric, reading: liveFocus?.reading).contentShape(Rectangle()) }
                        .buttonStyle(DirectionFocusPress())
                        .accessibilityHidden(backdrop)
                        .accessibilityIdentifier("direction.today.focus." + metric.rawValue)
                } else {
                    focusRow(metric, reading: liveFocus?.reading).accessibilityIdentifier("direction.today.focus." + metric.rawValue)
                }
            }
            .padding(.horizontal, DirectionTodayMetrics.titleInset)
            .padding(.top, DirectionSpacing.cardPadding)
            .frame(minHeight: DirectionTodayMetrics.focusHeight, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    private func focusRow(_ metric: DirectionFocusMetric, reading: DirectionHealthReading?) -> some View {
        HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            metric.icon(size: DirectionControlMetrics.circleIcon).accessibilityHidden(true)
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading))
                : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.unitGap))
            layout {
                Text(metric.measurementTitle, tableName: "Direction").directionText(.bodyMStrong)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                if let reading, metric == .sleep {
                    VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                        DirectionMeasurementText(value: reading.value).directionText(.cardTitle)
                        if let quality = reading.change {
                            Text(String(quality)).directionText(.small)
                                .accessibilityLabel(Text(String(reading.changeLabel ?? quality)))
                        }
                    }
                } else if let reading { focusMeasurement(reading) } else { hrvMeasurement }
            }
            if states != nil || openFocus != nil { DirectionIconView(.right).accessibilityHidden(true) }
        }
        .padding(.leading, DirectionSpacing.cardPadding)
        .padding(.trailing, DirectionTodayMetrics.focusChevronInset)
        .frame(minHeight: DirectionTodayMetrics.focusRowHeight)
        .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: DirectionControlMetrics.setRadius, style: .circular))
        .accessibilityElement(children: .combine)
    }

    private func focusMeasurement(_ reading: DirectionHealthReading) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
            DirectionMeasurementText(value: reading.value).directionText(.cardTitle)
            if let unit = reading.unit { Text(String(unit)).directionText(.small) }
            if let change = reading.change {
                HStack(spacing: DirectionControlMetrics.dotGap) {
                    Circle().fill(DirectionColor.recovery)
                        .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot).accessibilityHidden(true)
                    Text(String(change)).directionText(.small)
                        .accessibilityLabel(Text(String(reading.changeLabel ?? change)))
                }
            }
        }
    }

    private var hrvMeasurement: some View {
        HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
            DirectionMeasurementText(value: data.hrv.map { DirectionDetailFormat.integer($0, locale: locale) },
                                     numericValue: data.hrv.map(Double.init)).directionText(.cardTitle)
            if data.hrv != nil { Text(String(UnitDuration.milliseconds.symbol)).directionText(.small) }
            if let delta = data.hrvDelta {
                HStack(spacing: DirectionControlMetrics.dotGap) {
                    Circle().fill(DirectionColor.recovery)
                        .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot).accessibilityHidden(true)
                    let change = DirectionDetailFormat.percentChange(delta, locale: locale)
                    Text(String(change)).directionText(.small)
                        .accessibilityLabel(Text(String(DirectionDetailFormat.text("delta_vs_days", change, data.comparisonDays.formatted()))))
                }
            }
        }
    }
}

struct DirectionTodayNoNightRecovery: View {
    let input: DirectionNoNightDay
    let minimumHeight: CGFloat
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                if let score = input.estimate {
                    estimate(score)
                } else {
                    title.frame(minHeight: DirectionTodayMetrics.noNightTitleSlot, alignment: .topLeading)
                    VStack(alignment: .leading, spacing: DirectionTodayMetrics.noNightCopyGap) {
                        Text("no_night_data", tableName: "Direction").directionText(.headline)
                        Text(input.offersCheckIn ? "no_night_instruction" : "no_night_wear_device", tableName: "Direction")
                            .directionText(.caption)
                            .foregroundStyle(DirectionColor.muted)
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.leading, DirectionTodayMetrics.noNightInset)
            .padding(.trailing, input.estimate == nil ? DirectionTodayMetrics.noNightInset : DirectionSurfaceMetrics.tileGap)
            .padding(.top, DirectionTodayMetrics.noNightTitleTop)
            .padding(.bottom, DirectionTodayMetrics.scoreTop)
            .frame(maxWidth: .infinity, minHeight: minimumHeight, maxHeight: .infinity, alignment: .topLeading)
        }
        .accessibilityElement(children: .combine)
    }

    private var title: some View {
        Text("recovery", tableName: "Direction").directionText(.bodyMStrong)
    }

    private func estimate(_ score: Int) -> some View {
        let stack = typeSize.isAccessibilitySize
        let heading = stack ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionTodayMetrics.noNightCopyGap))
            : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.lineGap))
        return VStack(alignment: .leading, spacing: 0) {
            heading {
                title
                if !stack { Spacer(minLength: 0) }
                DirectionCheckInBadge(title: "estimate", minimumWidth: DirectionNoDeviceMetrics.estimateWidth)
            }
            .frame(minHeight: DirectionTodayMetrics.estimateTitleSlot, alignment: .top)
            Text(String(DirectionDetailFormat.integer(score, locale: locale)))
                .directionText(.scoreXL)
                .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: stack ? nil : DirectionTodayMetrics.estimateScoreSlot, alignment: .topLeading)
            Text("from_your_check_in_last_night_and_recent_tra", tableName: "Direction")
                .directionText(.caption)
                .foregroundStyle(DirectionColor.muted)
        }
    }
}

private struct DirectionTodayNoNightSleep: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("sleep", tableName: "Direction").directionText(.cardTitle)
                    .frame(minHeight: DirectionTodayMetrics.noNightSleepTitleSlot, alignment: .topLeading)
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
                        reason
                        DirectionAddSleepPill()
                    }
                } else {
                    HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                        reason
                        Spacer(minLength: 0)
                        DirectionAddSleepPill()
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, DirectionTodayMetrics.cardInset)
            .padding(.vertical, DirectionSpacing.cardPadding)
            .frame(minHeight: DirectionTodayMetrics.noNightSleepHeight, alignment: .topLeading)
        }
        .accessibilityElement(children: .combine)
    }

    private var reason: some View {
        Text("no_sleep_recorded", tableName: "Direction").directionText(.bodyMMedium)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Give each tile the same width before measuring it, then use one height for both surfaces.
private struct DirectionTodayTileLayout: Layout {
    let stacked: Bool
    let minimumHeight: CGFloat
    private let gap = DirectionSpacing.cardGap

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil }
            ?? DirectionStateMetrics.referenceWidth - 2 * DirectionSpacing.cardPadding
        let tile = tileSize(width: width, subviews: subviews)
        return CGSize(width: width, height: stacked ? tile.height * 2 + gap : tile.height)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let tile = tileSize(width: bounds.width, subviews: subviews)
        for (index, subview) in subviews.enumerated() {
            let x = stacked ? bounds.minX : bounds.minX + CGFloat(index) * (tile.width + gap)
            let y = stacked ? bounds.minY + CGFloat(index) * (tile.height + gap) : bounds.minY
            subview.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(tile))
        }
    }

    private func tileSize(width: CGFloat, subviews: Subviews) -> CGSize {
        let tileWidth = stacked ? width : max(0, (width - gap) / 2)
        let proposal = ProposedViewSize(width: tileWidth, height: nil)
        let height = subviews.map { $0.sizeThatFits(proposal).height }.max() ?? 0
        return CGSize(width: tileWidth, height: max(minimumHeight, height))
    }
}

#if DEBUG
private struct DirectionTodayFocusPreview: View {
    let basedOnGoals: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        let calendar = DirectionPackageRFixtures.calendar
        let data = DirectionPackageRFixtures.today(basedOnGoals: basedOnGoals, locale: locale)
        let read = DirectionUnwiredContent(day: data.day, calendar: calendar, staleSince: nil, requestID: nil)
        let status = DirectionReadStatus(state: .device, data: read, seconds: 0, retry: {})
        DirectionToday(data: data, calendar: calendar, readStatus: status, showsEffort: false, openFocus: { _ in })
            .directionTabScroll()
            .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
            .directionPresented()
    }
}

#Preview("Today · Goal-based resting heart rate") {
    DirectionTodayFocusPreview(basedOnGoals: true)
}

#Preview("Today · HRV without a goal") {
    DirectionTodayFocusPreview(basedOnGoals: false)
}

#Preview("Recovery tile without a night") {
    DirectionTodayNoNightRecovery(input: .init(checkIn: .due, estimate: nil), minimumHeight: DirectionTodayMetrics.scoreHeight)
        .frame(width: (DirectionStateMetrics.referenceWidth - 2 * DirectionSpacing.cardPadding - DirectionSpacing.cardGap) / 2)
        .padding()
        .background(DirectionColor.cloud)
        .directionPresented()
}

#Preview("Sleep tile without a night") {
    DirectionTodayNoNightSleep()
        .padding()
        .background(DirectionColor.cloud)
        .directionPresented()
}

#Preview("Tracker Today without a night") { trackerNoNightPreview(.init(checkIn: .due, estimate: nil)) }

#Preview("Tracker Today after check-in") { trackerNoNightPreview(.init(checkIn: .saved, estimate: 68)) }

@MainActor private func trackerNoNightPreview(_ noNight: DirectionNoNightDay) -> some View {
    let fixture = DirectionDeviceFixtures.device.today
    let night = DirectionNightData(score: nil, duration: nil, bedBy: nil, ticks: [], stages: [])
    let data = DirectionTodayData(day: fixture.day, recovery: nil, strain: fixture.strain, strainTarget: fixture.strainTarget,
                                  hrv: fixture.hrv, hrvDelta: fixture.hrvDelta, comparisonDays: fixture.comparisonDays,
                                  hrvBars: fixture.hrvBars, night: night)
    let read = DirectionUnwiredContent(day: data.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil, requestID: nil)
    return DirectionToday(data: data, calendar: read.calendar, readStatus: DirectionReadStatus(state: .device, data: read, seconds: 0) {},
                          showsEffort: false, noNight: noNight)
        .directionTabScroll()
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}

#Preview("Today loaded") {
    ScrollView {
        DirectionToday(data: DirectionDeviceFixtures.device.today, states: DirectionStateFixtures.data, state: .device)
    }
        .background(DirectionColor.cloud)
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}

#Preview("Today loading") {
    let states = DirectionStateFixtures.data
    ScrollView {
        DirectionTabPage(.today, day: states.day, status: states.updating) {
            DirectionSkeleton(screen: .today, status: states.updating)
        }
    }
    .background(DirectionColor.cloud)
    .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
    .directionPresented()
}

#Preview("Today without sleep stages") {
    let fixture = DirectionDeviceFixtures.device
    let night = DirectionNightData(score: fixture.sleepScore, duration: fixture.sleepDuration,
                                   bedBy: fixture.bedBy, ticks: [], stages: [])
    let data = DirectionTodayData(day: fixture.day, briefingSubtitle: fixture.today.briefingSubtitle,
                                  recovery: fixture.recovery, strain: Double(fixture.strain), strainTarget: fixture.today.strainTarget,
                                  hrv: fixture.hrv, hrvDelta: fixture.delta, comparisonDays: fixture.comparisonDays,
                                  hrvBars: fixture.barHeights, night: night)
    ScrollView {
        DirectionToday(data: data, states: DirectionStateFixtures.data, state: .device)
    }
    .background(DirectionColor.cloud)
    .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
    .directionPresented()
}
#endif

#if DEBUG
#Preview("Today sync states") {
    @Previewable @State var index = 0
    let cached = DirectionDeviceFixtures.device.today
    let syncedAt = cached.day.addingTimeInterval(7 * 3600 + 12 * 60)
    let updatedAt = cached.day.addingTimeInterval(8 * 3600 + 17 * 60)
    let states: [DirectionSyncLine] = [
        .synced(syncedAt), .updating(lastSynced: syncedAt), .synced(updatedAt),
        .scoresPending(lastSynced: updatedAt), .stale(lastSynced: updatedAt), .stale(lastSynced: nil),
        .catchingUp(syncedTo: updatedAt, fraction: 0.6), .offline(lastSynced: updatedAt), .error(lastSynced: updatedAt),
    ]
    let night = index < 2 ? cached.night : DirectionNightData(
        score: 91, duration: .seconds(29_280), bedBy: cached.night.bedBy, ticks: cached.night.ticks, stages: cached.night.stages)
    let day = DirectionTodayData(day: cached.day, briefingSubtitle: cached.briefingSubtitle,
                                 recovery: index < 2 ? cached.recovery : 88, strain: cached.strain, strainTarget: cached.strainTarget,
                                 hrv: index < 2 ? cached.hrv : 100, hrvDelta: cached.hrvDelta, comparisonDays: cached.comparisonDays,
                                 hrvBars: index < 2 ? cached.hrvBars : cached.hrvBars.dropLast() + [DirectionTodayMetrics.barSize.height], night: night)
    let content = DirectionUnwiredContent(day: cached.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil, requestID: nil)
    DirectionToday(data: day, calendar: content.calendar, readStatus: DirectionReadStatus(state: .device, data: content, seconds: 0) {},
                   showsEffort: false)
        .directionTabScroll()
        .safeAreaInset(edge: .bottom) {
            DirectionSecondaryButton("continue") { index = (index + 1) % states.count }
                .padding(.horizontal, DirectionSpacing.controlPadding)
        }
        .environment(\.directionSyncHeader, DirectionSyncHeader(line: states[index], now: { updatedAt }))
        .environment(\.timeZone, content.calendar.timeZone)
        .directionPresented()
}
#endif

#if DEBUG
#Preview("Today · score arcs") {
    let fixture = DirectionDeviceFixtures.device
    ScrollView {
        VStack(spacing: DirectionSpacing.cardGap) {
            ForEach(0..<6, id: \.self) { index in
                let score = [82, 60, 33, 100, 68, 0][index]
                let source = index == 4 ? "Check-in" : nil
                let row = DirectionTodayData(day: fixture.day, recovery: index == 5 ? nil : score,
                                             strain: [6.5, 11.7, 17.4, 21, 0, 13.7][index], strainTarget: index == 3 ? nil : 9.7...13.7,
                                             hrv: index < 4 ? fixture.hrv : nil, hrvDelta: index < 4 ? fixture.delta : nil,
                                             comparisonDays: fixture.comparisonDays, hrvBars: [], night: fixture.night,
                                             recoveryBand: index < 4 ? DirectionRecoveryBand.from(score: score).rawValue : nil,
                                             recoverySource: source, noNight: index == 5 ? .wearDevice : nil)
                DirectionTodayTileLayout(stacked: false, minimumHeight: DirectionTodayMetrics.scoreHeight) {
                    DirectionTodayScores(data: row, recovery: true)
                    DirectionTodayScores(data: row, recovery: false)
                }
            }
        }
        .padding(DirectionSpacing.cardPadding)
    }
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
