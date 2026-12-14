import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

/// The shell supplies the shared date, wordmark, avatar and tab bar.
struct DirectionNoDeviceToday: View {
    private let data: DirectionNoDeviceData
    let checkedIn: Bool
    @Environment(\.locale) private var locale
    @Environment(\.directionOpen) private var open
    @Environment(\.dynamicTypeSize) private var typeSize

    init(data: DirectionNoDeviceData, checkedIn: Bool) {
        self.data = data
        self.checkedIn = checkedIn
    }

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            banner
            if checkedIn {
                readiness.directionRoute(.morningCheckIn, id: "direction.noDevice.readiness")
                sleepCard.directionRoute(.enteredSleep, id: "direction.noDevice.sleep")
            } else {
                readiness
                sleepCard.directionRoute(.addSleep, id: "direction.noDevice.sleep")
            }
            DirectionDetailCard(height: DirectionHeight.featureRow) {
                heading("strain", tag: "from_logged_workouts", width: Metrics.strainBadgeWidth)
                    .frame(minHeight: Metrics.strainHeadingSlot, alignment: .top)
                Text(String(DirectionDetailFormat.text("yesterday_workout_duration_and_effort", data.workoutType,
                                                       data.workoutMinutes.formatted(), data.exertion)))
                    .directionText(.label).foregroundStyle(DirectionColor.muted)
            }
            if checkedIn {
                DirectionNoDeviceHealth.deviceRow("for_measured_recovery_and_sleep_stages", action: { open(.devices) })
            } else {
                benefits.directionRoute(.devices, id: "direction.noDevice.devices")
            }
        }
    }

    private var banner: some View {
        DirectionBannerRow(DirectionDetailFormat.text(checkedIn ? "check_in_saved" : "morning_check_in"),
                           subtitle: checkedIn ? DirectionDetailFormat.text("your_estimate_uses_it_until_tomorrow_morning")
                               : DirectionDetailFormat.text("three_questions_duration", data.checkInSeconds),
                           icon: checkedIn ? .check : .sun, tint: DirectionColor.carbon,
                           tile: checkedIn ? DirectionColor.recovery.opacity(Metrics.savedTileOpacity) : DirectionDetailMetrics.sunTile,
                           showsChevron: !checkedIn, stateDot: checkedIn ? DirectionColor.recovery : nil, action: checkedIn ? nil : { open(.morningCheckIn) })
            .accessibilityIdentifier("direction.noDevice.banner")
    }

    private func heading(_ title: LocalizedStringKey, tag: LocalizedStringKey, width: CGFloat, state: Bool = false) -> some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionControlMetrics.dotGap))
            : AnyLayout(HStackLayout(alignment: .top, spacing: DirectionControlMetrics.dotGap))
        return layout {
            Text(title, tableName: "Direction").directionText(.cardTitle)
                .offset(y: stacked ? 0 : -1)
            if !stacked { Spacer(minLength: 0) }
            HStack(spacing: DirectionControlMetrics.dotGap) {
                if state { DirectionStateDot(DirectionColor.recovery, alignedTo: .microMedium) }
                Text(tag, tableName: "Direction").directionText(.microMedium)
            }
            .foregroundStyle(state ? DirectionColor.carbon : DirectionColor.muted)
            .padding(.horizontal, DirectionControlMetrics.dotGap)
            .frame(minWidth: width, minHeight: Metrics.badgeHeight)
            .background(DirectionColor.cloud, in: Capsule())
            .fixedSize(horizontal: stacked && state, vertical: true)
        }
    }

    private var readiness: some View {
        DirectionDetailCard(height: Metrics.readinessHeight) {
            heading("readiness", tag: "estimate", width: Metrics.estimateWidth, state: true)
                .frame(minHeight: checkedIn ? Metrics.badgeHeight : Metrics.morningReadinessHeadingSlot, alignment: .top)
            if checkedIn {
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
                layout {
                    Text(String(data.readiness.formatted())).directionText(.scoreXL)
                        .frame(minWidth: Metrics.scoreWidth, alignment: .leading)
                    Text(String(data.rangeLabel)).directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
                        .padding(.top, typeSize.isAccessibilitySize ? 0 : Metrics.rangeTop)
                }
                .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: Metrics.scoreSlot, alignment: .topLeading)
                DirectionRulerGauge("readiness", value: data.rangeLabel, fraction: data.needle,
                                    band: data.checkedBand, tint: DirectionColor.recovery)
                    .padding(.bottom, DirectionSpacing.cardPadding)
            } else {
                DirectionDetailState(data.readinessEstimate, tint: DirectionColor.recovery, style: .titleSheet)
                    .frame(minHeight: Metrics.bandTitleSlot, alignment: .topLeading)
                DirectionRulerGauge("readiness", value: data.readinessEstimate, fraction: 0,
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

    private var sleepCard: some View {
        DirectionDetailCard(height: Metrics.sleepHeight) {
            if checkedIn {
                heading("sleep", tag: "entered_by_you", width: Metrics.enteredBadgeWidth).frame(minHeight: Metrics.sleepHeadingSlot, alignment: .top)
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading))
                        : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
                    layout {
                        Text(String(DirectionDetailFormat.duration(minutes: data.asleep, locale: locale))).directionText(.scoreS)
                            .frame(minWidth: Metrics.sleepValueSlot, alignment: .leading)
                        Text(String(data.sleepSummary)).directionText(.label).foregroundStyle(DirectionColor.muted)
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
                    morningSleepCopy(inline: true)
                        .frame(maxWidth: .infinity, minHeight: DirectionHeight.actionPill, alignment: .leading)
                        .overlay(alignment: .trailing) { sleepPill }
                } else {
                    VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
                        morningSleepCopy(inline: false)
                        sleepPill
                    }.padding(.bottom, DirectionSpacing.cardPadding)
                }
            }
        }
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
        Text("add_sleep", tableName: "Direction").directionText(.labelStrong)
            .frame(minWidth: Metrics.sleepActionWidth, minHeight: DirectionHeight.actionPill).background(DirectionColor.volt, in: Capsule())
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

#if DEBUG
#Preview("Morning Today") { DirectionRoot(arguments: ["RYFT", "-DirectionStart", "app", "-DirectionScenario", "noDevice"]).directionPresented() }
#Preview("Checked-in Today") { DirectionRoot(arguments: ["RYFT", "-DirectionStart", "app", "-DirectionScenario", "noDeviceCheckedIn"]).directionPresented() }
#endif
