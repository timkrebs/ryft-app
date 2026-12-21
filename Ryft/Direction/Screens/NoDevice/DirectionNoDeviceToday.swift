import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

/// The shell supplies the shared date, wordmark, avatar and tab bar.
struct DirectionNoDeviceToday: View {
    private let prototype: DirectionNoDeviceData?
    private let live: DirectionNoDeviceReadings?
    let checkedIn: Bool
    @Environment(\.locale) private var locale
    @Environment(\.directionOpen) private var open
    @Environment(\.dynamicTypeSize) private var typeSize

    init(data: DirectionNoDeviceData, checkedIn: Bool) {
        prototype = data
        live = nil
        self.checkedIn = checkedIn
    }

    init(live: DirectionNoDeviceReadings) {
        prototype = nil
        self.live = live
        checkedIn = live.checkIn == .saved
    }

    var body: some View {
        if let live {
            liveBody(live)
        } else if let prototype {
            prototypeBody(prototype)
        }
    }

    private func prototypeBody(_ data: DirectionNoDeviceData) -> some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            banner(data)
            if checkedIn {
                readiness(data).directionRoute(.morningCheckIn, id: "direction.noDevice.readiness")
                sleepCard(data).directionRoute(.enteredSleep, id: "direction.noDevice.sleep")
            } else {
                readiness(data)
                sleepCard(data).directionRoute(.addSleep, id: "direction.noDevice.sleep")
            }
            DirectionDetailCard(height: DirectionHeight.featureRow) {
                heading("strain", tag: "from_logged_workouts", width: Metrics.strainBadgeWidth)
                    .frame(minHeight: Metrics.strainHeadingSlot, alignment: .top)
                Text(String(DirectionDetailFormat.text("yesterday_workout_duration_and_effort", locale: locale, data.workoutType,
                                                       DirectionDetailFormat.integer(data.workoutMinutes, locale: locale), data.exertion)))
                    .directionText(.label).foregroundStyle(DirectionColor.muted)
            }
            if checkedIn {
                DirectionNoDeviceHealth.deviceRow("for_measured_recovery_and_sleep_stages", action: { open(.devices) })
            } else {
                benefits.directionRoute(.devices, id: "direction.noDevice.devices")
            }
        }
    }

    private func banner(_ data: DirectionNoDeviceData) -> some View {
        DirectionBannerRow(DirectionDetailFormat.text(checkedIn ? "check_in_saved" : "morning_check_in", locale: locale),
                           subtitle: checkedIn ? DirectionDetailFormat.text("your_estimate_uses_it_until_tomorrow_morning", locale: locale)
                               : DirectionDetailFormat.text("three_questions_duration", locale: locale, data.checkInSeconds),
                           icon: checkedIn ? .check : .sun, tint: DirectionColor.carbon,
                           tile: checkedIn ? DirectionColor.recovery.opacity(Metrics.savedTileOpacity) : DirectionDetailMetrics.sunTile,
                           showsChevron: !checkedIn,
                           identifier: "direction.noDevice.banner", action: checkedIn ? nil : { open(.morningCheckIn) })
    }

    private func heading(_ title: LocalizedStringKey, tag: LocalizedStringKey, width: CGFloat) -> some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionControlMetrics.dotGap))
            : AnyLayout(HStackLayout(alignment: .top, spacing: DirectionControlMetrics.dotGap))
        return layout {
            Text(title, tableName: "Direction").directionText(.cardTitle)
                .offset(y: stacked ? 0 : -1)
            if !stacked { Spacer(minLength: 0) }
            DirectionCheckInBadge(title: tag, minimumWidth: width)
        }
    }

    private func readiness(_ data: DirectionNoDeviceData) -> some View {
        DirectionDetailCard(height: Metrics.readinessHeight) {
            heading("readiness", tag: "estimate", width: Metrics.estimateWidth)
                .frame(minHeight: checkedIn ? Metrics.badgeHeight : Metrics.morningReadinessHeadingSlot, alignment: .top)
            if checkedIn {
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
                layout {
                    Text(String(data.readiness.formatted())).directionText(.scoreXL)
                        .frame(minWidth: Metrics.scoreWidth, alignment: .leading)
                    Text(String(data.rangeLabel(locale: locale))).directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
                        .padding(.top, typeSize.isAccessibilitySize ? 0 : Metrics.rangeTop)
                }
                .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: Metrics.scoreSlot, alignment: .topLeading)
                DirectionRulerGauge("readiness_estimate", value: data.rangeLabel(locale: locale), fraction: data.needle,
                                    band: data.checkedBand, tint: DirectionColor.recovery)
                    .padding(.bottom, DirectionSpacing.cardPadding)
            } else {
                DirectionDetailState(data.readinessEstimate, tint: DirectionColor.recovery, style: .titleSheet)
                    .frame(minHeight: Metrics.bandTitleSlot, alignment: .topLeading)
                DirectionRulerGauge("readiness_estimate", value: data.readinessEstimate, fraction: 0,
                                    band: data.morningBand, tint: DirectionColor.recovery, indicator: .fill)
                ZStack {
                    Text("moderate", tableName: "Direction")
                    HStack {
                        Text("low", tableName: "Direction")
                        Spacer()
                        Text("high", tableName: "Direction")
                    }
                }
                .directionText(.micro).foregroundStyle(DirectionColor.muted)
                .padding(.top, DirectionOnboardingMetrics.smallGap).frame(minHeight: Metrics.bandLabelsSlot, alignment: .top)
            }
            Text(checkedIn ? "from_your_check_in_last_night_and_recent_tra" : "from_your_recent_sleep_and_training_check_in", tableName: "Direction")
                .directionText(.caption).foregroundStyle(DirectionColor.muted)
        }
    }

    private func sleepCard(_ data: DirectionNoDeviceData) -> some View {
        DirectionDetailCard(height: Metrics.sleepHeight) {
            if checkedIn {
                heading("sleep", tag: "entered_by_you", width: Metrics.enteredBadgeWidth).frame(minHeight: Metrics.sleepHeadingSlot, alignment: .top)
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading))
                        : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
                    layout {
                        Text(String(DirectionDetailFormat.duration(minutes: data.asleep, locale: locale))).directionText(.scoreS)
                            .frame(minWidth: Metrics.sleepValueSlot, alignment: .leading)
                        Text(String(data.sleepSummary(locale: locale))).directionText(.label).foregroundStyle(DirectionColor.muted)
                            .padding(.top, typeSize.isAccessibilitySize ? 0 : Metrics.sleepSummaryInset)
                    }
                    Spacer(minLength: 0)
                    DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon).foregroundStyle(DirectionColor.inactive).accessibilityHidden(true)
                }.padding(.leading, Metrics.sleepValueOutset).frame(minHeight: Metrics.sleepSummarySlot, alignment: .topLeading)
                Text("stages_and_a_sleep_score_need_a_device", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
            } else {
                Text("sleep", tableName: "Direction").directionText(.cardTitle).frame(minHeight: Metrics.morningSleepHeadingSlot, alignment: .top)
                if typeSize <= .large, locale.language.languageCode == .english {
                    // In 139:1272 the one-line label extends behind the opaque Add sleep pill.
                    inlineSleepPrompt
                } else {
                    VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
                        morningSleepCopy(inline: false)
                        sleepPill
                    }.padding(.bottom, DirectionSpacing.cardPadding)
                }
            }
        }
    }

    private func liveBody(_ input: DirectionNoDeviceReadings) -> some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            DirectionCheckInBanner(status: input.checkIn, identifier: "direction.noDevice")
            if checkedIn {
                liveReadiness(input).directionRoute(.morningCheckIn, id: "direction.noDevice.readiness")
            } else {
                liveReadiness(input)
            }
            if input.night != nil {
                liveSleep(input).directionRoute(.enteredSleep, id: "direction.noDevice.sleep")
            } else if input.canAddSleep {
                liveSleep(input).directionRoute(.addSleep, id: "direction.noDevice.sleep")
            } else {
                liveSleep(input)
            }
            DirectionDetailCard(height: DirectionHeight.featureRow) {
                heading("strain", tag: "from_logged_workouts", width: Metrics.strainBadgeWidth)
                    .frame(minHeight: Metrics.strainHeadingSlot, alignment: .top)
                if let workout = input.loggedWorkout {
                    Text(String(workout)).directionText(.label).foregroundStyle(DirectionColor.muted)
                } else {
                    Text("live_no_logged_workout", tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
                }
            }
            if checkedIn {
                DirectionNoDeviceHealth.deviceRow("for_measured_recovery_and_sleep_stages", action: { open(.devices) })
            } else {
                benefits.directionRoute(.devices, id: "direction.noDevice.devices")
            }
        }
    }

    private func liveReadiness(_ input: DirectionNoDeviceReadings) -> some View {
        DirectionDetailCard(height: Metrics.readinessHeight) {
            heading("readiness", tag: "estimate", width: Metrics.estimateWidth)
                .frame(minHeight: Metrics.badgeHeight, alignment: .top)
            if let value = input.readiness {
                Text(String(value.formatted())).directionText(.scoreXL).padding(.leading, -DirectionTodayMetrics.scoreOutset)
                    .accessibilityIdentifier("direction.noDevice.readiness.value")
                if let confidence = input.confidence {
                    Text(String(confidence)).directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
                }
                Text("from_check_ins", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
            } else {
                DirectionNoNightReadiness(offersCheckIn: input.checkIn == .due)
                    .padding(.top, DirectionSpacing.cardGap)
            }
        }
    }

    private func liveSleep(_ input: DirectionNoDeviceReadings) -> some View {
        DirectionDetailCard(height: Metrics.sleepHeight) {
            if let night = input.night {
                heading("sleep", tag: "entered_by_you", width: Metrics.enteredBadgeWidth)
                    .frame(minHeight: Metrics.sleepHeadingSlot, alignment: .top)
                Text("time_in_bed", tableName: "Direction").directionText(.caption)
                Text(String(DirectionDetailFormat.duration(minutes: night.minutes, locale: locale))).directionText(.scoreS)
                Text(String(DirectionEnteredSleep.times(night, locale: locale, calendar: input.calendar)))
                    .directionText(.label).foregroundStyle(DirectionColor.muted)
                if let quality = night.quality { Text(String(quality)).directionText(.caption).foregroundStyle(DirectionColor.muted) }
            } else {
                Text("sleep", tableName: "Direction").directionText(.cardTitle)
                    .frame(minHeight: Metrics.morningSleepHeadingSlot, alignment: .top)
                if input.canAddSleep, typeSize <= .large, locale.language.languageCode == .english {
                    inlineSleepPrompt
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            morningSleepCopy(inline: false)
                            Spacer(minLength: 0)
                            if input.canAddSleep { sleepPill }
                        }
                        VStack(alignment: .leading) {
                            morningSleepCopy(inline: false)
                            if input.canAddSleep { sleepPill }
                        }
                    }
                }
            }
        }
    }

    private var inlineSleepPrompt: some View {
        morningSleepCopy(inline: true)
            .frame(maxWidth: .infinity, minHeight: DirectionHeight.actionPill, alignment: .leading)
            .overlay(alignment: .trailing) { sleepPill }
    }

    private func morningSleepCopy(inline: Bool) -> some View {
        VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
            Text("nothing_recorded_for_last_night", tableName: "Direction").directionText(.bodyMMedium)
                .offset(y: inline ? 2 : 0)
            Text("add_it_by_hand_it_takes_two_taps", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
                .offset(y: inline ? 3 : 0)
        }
    }

    private var sleepPill: some View {
        DirectionAddSleepPill()
    }

    private var benefits: some View {
        DirectionDetailCard(height: Metrics.benefitsHeight) {
            Text("a_watch_or_ring_adds", tableName: "Direction").directionText(.cardTitle).frame(minHeight: Metrics.benefitsHeadingSlot, alignment: .top)
            ForEach(["recovery_measured_from_hrv", "sleep_stages_and_a_sleep_score", "strain_from_heart_rate"], id: \.self) { key in
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    DirectionIconView(.plus, size: Metrics.benefitIcon).foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
                    Text(LocalizedStringKey(key), tableName: "Direction").directionText(.label)
                }.frame(minHeight: Metrics.benefitRowHeight, alignment: .top)
            }
            HStack(spacing: DirectionSurfaceMetrics.unitGap) {
                Spacer()
                Text("add_a_device", tableName: "Direction").directionText(.labelStrong)
                DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
            }
        }
    }
}

struct DirectionCheckInBanner: View {
    let status: DirectionNoDeviceReadings.CheckIn
    let identifier: String
    @Environment(\.locale) private var locale
    @Environment(\.directionOpen) private var open

    var body: some View {
        switch status {
        case .due:
            DirectionBannerRow(DirectionDetailFormat.text("morning_check_in", locale: locale),
                               subtitle: DirectionDetailFormat.text("three_questions_duration", locale: locale, 20),
                               icon: .sun, tint: DirectionColor.carbon, tile: DirectionDetailMetrics.sunTile,
                               identifier: identifier + ".banner", action: { open(.morningCheckIn) })
        case .saved, .waiting:
            DirectionBannerRow(DirectionDetailFormat.text(status == .saved ? "check_in_saved" : "check_in_queued", locale: locale),
                               subtitle: DirectionDetailFormat.text(status == .saved ? "your_estimate_uses_it_until_tomorrow_morning"
                                   : "check_in_queue_note", locale: locale),
                               icon: status == .saved ? .check : .clock, tint: DirectionColor.carbon,
                               tile: DirectionColor.recovery.opacity(Metrics.savedTileOpacity), showsChevron: false,
                               identifier: identifier + (status == .saved ? ".saved" : ".waiting"), action: nil)
        case .unavailable, .skipped:
            EmptyView()
        }
    }
}

struct DirectionCheckInBadge: View {
    let title: LocalizedStringKey
    let minimumWidth: CGFloat

    var body: some View {
        Text(title, tableName: "Direction").directionText(.microMedium)
            .foregroundStyle(DirectionColor.muted)
            .padding(.horizontal, DirectionControlMetrics.dotGap)
            .frame(minWidth: minimumWidth, minHeight: Metrics.badgeHeight)
            .background(DirectionColor.cloud, in: Capsule())
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct DirectionAddSleepPill: View {
    var body: some View {
        Text("add_sleep", tableName: "Direction").directionText(.labelStrong)
            .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
            .frame(minWidth: Metrics.sleepActionWidth, minHeight: DirectionHeight.actionPill)
            .background(DirectionColor.volt, in: Capsule())
    }
}

struct DirectionNoNightReadiness: View {
    let offersCheckIn: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            Text("no_night_data", tableName: "Direction").directionText(.cardTitle)
            if offersCheckIn {
                Text("no_device_check_in_estimate", tableName: "Direction").directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
            }
        }
    }
}

#if DEBUG
#Preview("Morning check-in banner") {
    VStack(spacing: DirectionSpacing.cardGap) {
        DirectionCheckInBanner(status: .due, identifier: "direction.preview.checkIn")
        DirectionCheckInBanner(status: .saved, identifier: "direction.preview.checkIn")
    }
    .padding()
    .background(DirectionColor.cloud)
    .directionPresented()
}

#Preview("Check-in estimate badge") { DirectionCheckInBadge(title: "estimate", minimumWidth: Metrics.estimateWidth).directionPresented() }

#Preview("Add sleep pill") { DirectionAddSleepPill().directionPresented() }

#Preview("Readiness without a night") { DirectionNoNightReadiness(offersCheckIn: true).directionPresented() }
#Preview("Morning Today") { DirectionRoot(arguments: ["RYFT", "-DirectionStart", "app", "-DirectionScenario", "noDevice"]).directionPresented() }
#Preview("Checked-in Today") { DirectionRoot(arguments: ["RYFT", "-DirectionStart", "app", "-DirectionScenario", "noDeviceCheckedIn"]).directionPresented() }
#endif
