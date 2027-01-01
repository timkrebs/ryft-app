import SwiftUI

/// The caller supplies one stable identity per recording and resets it after close.
struct DirectionRecordingPage: View {
    let input: DirectionRecordingInput
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.verticalSizeClass) private var height
    @Environment(\.scenePhase) private var scene
    @State private var reviewTime: Date?
    @State private var treadmillText = ""
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    private var motion = DirectionInteractionMotion()

    init(input: DirectionRecordingInput) {
        self.input = input
    }

    var body: some View {
        let started = input.startedAt() != nil
        let paused = input.paused()
        let reduceMotion = motion.shouldReduce(lowPower: lowPower)
        // Keep both start choices below the GPS explanation, even when the page needs to scroll.
        let inline = (!started && input.hasGPS) || height == .compact || size.isAccessibilitySize
        ScrollView {
            VStack(spacing: DirectionSpacing.controlPadding) {
                header(started: started)
                if !input.durable || input.checkpointFailed {
                    Text(input.checkpointFailed ? "recording_checkpoint_failed" : "recording_memory_only", tableName: "Direction")
                        .directionText(.bodyMMedium)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("direction.recording.storageWarning")
                }
                if started {
                    DirectionRecordingFace(input: input, paused: paused, ticking: scene == .active && reviewTime == nil)
                    if scene == .active, input.hasGPS {
                        DirectionRecordingRoute(trace: input.trace)
                    }
                } else {
                    TrainingTimerScene(input: input, seconds: 0, paused: false)
                    if let goal = input.goal {
                        DirectionRecordingGoal(minutes: goal, range: input.goalRange)
                    }
                    if let showsLiveActivity = input.showsLiveActivity {
                        liveActivityOption(showsLiveActivity)
                    }
                }
                DirectionFriendsEntry()
                if inline { controls(started: started, paused: paused) }
            }
            .padding(.horizontal, DirectionSpacing.cardPadding)
            .padding(.vertical, DirectionSpacing.controlPadding)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !inline {
                controls(started: started, paused: paused)
                    .padding(DirectionSpacing.controlPadding)
                    .background(DirectionColor.cloud)
            }
        }
        .animation(reduceMotion ? nil : DirectionMotion.overlay, value: paused)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
        .navigationBarBackButtonHidden()
        .interactiveDismissDisabled()
        .sheet(isPresented: reviewing) {
            if let reviewTime {
                DirectionRecordingFinish(input: input, requestedAt: reviewTime, treadmillText: $treadmillText) { showReview(at: nil) }
                    .presentationDetents([.large])
                    .presentationBackground(DirectionColor.cloud)
                    .interactiveDismissDisabled()
                    .directionPresented()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("direction.recording")
    }

    private func liveActivityOption(_ isOn: Binding<Bool>) -> some View {
        let detail = liveActivityDetail
        return DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("recording_consent_live", tableName: "Direction")
                    .directionText(.bodyM)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, DirectionSpacing.controlPadding)
                    .padding(.top, DirectionSpacing.cardPadding)
                    .accessibilityIdentifier("direction.recording.liveConsent")
                DirectionSettingsRow("recording_live_activity", subtitle: detail, accessory: .toggle(isOn))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHint(Text(String(detail)))
                    .accessibilityIdentifier("direction.recording.liveActivity")
            }
        }
    }

    private var liveActivityDetail: String {
        guard input.hasGPS else { return DirectionDetailFormat.text("recording_live_activity_time", locale: locale) }
        return DirectionDetailFormat.text(input.usesSpeed ? "recording_live_activity_speed" : "recording_live_activity_pace", locale: locale)
    }

    private var reviewing: Binding<Bool> {
        Binding(get: { reviewTime != nil }, set: { if !$0 { reviewTime = nil } })
    }

    private func showReview(at date: Date?) {
        withTransaction(\.disablesAnimations, motion.shouldReduce(lowPower: lowPower)) { reviewTime = date }
    }

    private func header(started: Bool) -> some View {
        Text(String(input.title(locale)))
            .directionText(.button)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, DirectionHeight.hitArea)
            .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
            .accessibilityAddTraits(.isHeader)
            .overlay(alignment: .leading) {
                if started, let minimize = input.minimize {
                    DirectionCircleButton(.left, label: "training_minimize", backdrop: DirectionColor.pure, action: minimize)
                        .accessibilityIdentifier("direction.recording.minimize")
                } else if !started {
                    DirectionCircleButton(closeLabel: "close") {
                        if input.startedAt() == nil { input.close() }
                    }
                    .accessibilityIdentifier("direction.recording.cancel")
                }
            }
    }

    @ViewBuilder private func controls(started: Bool, paused: Bool) -> some View {
        if started {
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout(spacing: DirectionSpacing.cardGap))
                : AnyLayout(HStackLayout(spacing: DirectionSpacing.controlPadding))
            layout {
                DirectionSecondaryButton("workout_finish_short") {
                    guard reviewTime == nil, input.startedAt() != nil else { return }
                    let time = input.now()
                    if !input.paused() { input.pause(time) }
                    showReview(at: time)
                }
                .accessibilityIdentifier("direction.recording.finish")
                DirectionPrimaryButton(paused ? "workout_resume" : "workout_pause") {
                    guard reviewTime == nil, paused == input.paused() else { return }
                    if paused { input.resume(input.now()) } else { input.pause(input.now()) }
                }
                .accessibilityIdentifier(paused ? "direction.recording.resume" : "direction.recording.pause")
            }
        } else if input.hasGPS {
            VStack(spacing: DirectionSpacing.cardGap) {
                Text("recording_consent_gps", tableName: "Direction")
                    .directionText(.bodyM)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("direction.recording.gpsConsent")
                DirectionPrimaryButton("recording_start_gps") { input.start(true, input.now()) }
                    .accessibilityIdentifier("direction.recording.gps")
                DirectionPrimaryButton("recording_start_without_gps") { input.start(false, input.now()) }
                    .accessibilityIdentifier("direction.recording.timer")
            }
        } else {
            DirectionPrimaryButton("activity_start") { input.start(false, input.now()) }
                .accessibilityIdentifier("direction.recording.timer")
        }
    }
}

private struct DirectionRecordingFace: View {
    let input: DirectionRecordingInput
    let paused: Bool
    let ticking: Bool
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        if ticking {
            TimelineView(.periodic(from: .now, by: 1)) { _ in readings(at: input.now()) }
        } else {
            readings(at: input.now())
        }
    }

    @ViewBuilder private func readings(at date: Date) -> some View {
        if let reading = input.reading(date) {
            TrainingTimerScene(input: input, seconds: reading.seconds, paused: paused)
            if let key = reading.signal.message {
                let message = DirectionDetailFormat.text(key, locale: locale)
                Text(String(message))
                    .directionText(.labelMedium)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("direction.recording.signal")
                    .onChange(of: reading.signal, initial: true) { _, signal in
                        if signal != .requesting { AccessibilityNotification.Announcement(message).post() }
                    }
            }
            if input.hasGPS, reading.signal != .off || reading.distance != nil {
                let layout = size >= .xxLarge ? AnyLayout(VStackLayout(spacing: DirectionSpacing.cardGap))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: DirectionSpacing.cardGap))
                layout {
                    metric(reading.partialGPS ? "recording_partial_distance" : "workout_distance",
                           icon: input.usesSpeed ? .bike : .run, value: reading.length(locale))
                        .accessibilityIdentifier("direction.recording.distance")
                    metric(input.usesSpeed ? "recording_speed" : "workout_pace", icon: .gauge,
                           value: reading.rate(speed: input.usesSpeed, locale: locale))
                        .accessibilityIdentifier("direction.recording.rate")
                }
            }
            DirectionRecordingStats(reading: reading)
            if let mark = input.markLap {
                DirectionSecondaryButton("recording_mark_lap") { mark(input.now()) }
                    .disabled(paused || reading.openLap < 1)
                    .accessibilityIdentifier("direction.recording.lap")
            }
        }
    }

    private func metric(_ key: LocalizedStringKey, icon: DirectionIcon, value: DirectionRecordingReading.Metric?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(key, tableName: "Direction").directionText(.labelStrong)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(String(value?.value ?? "—")).directionText(.scoreM).monospacedDigit()
                Text(String(value?.unit ?? "")).directionText(.labelStrong)
            }
            .foregroundStyle(icon == .gauge ? DirectionColor.pure : DirectionColor.trainingGreen)
            .lineLimit(1).minimumScaleFactor(0.5)
        }
        .padding(16).frame(maxWidth: .infinity, minHeight: 103, alignment: .leading)
        .foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(key, tableName: "Direction"))
            .accessibilityValue(value.map { Text(String($0.spoken)) } ?? Text("live_not_available", tableName: "Direction"))
    }
}

struct DirectionRecordingClock: View {
    let seconds: Double
    let paused: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        let duration = Duration.seconds(Int(seconds)).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale))
        let label: LocalizedStringKey = paused ? "workout_paused" : "recording_active_time"
        VStack(spacing: DirectionSurfaceMetrics.lineGap) {
            Text(String(DirectionWorkoutFormat.clock(seconds, padded: true)))
                .directionText(.scoreXL).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.35)
            Text(label, tableName: "Direction").directionText(.label)
                .foregroundStyle(DirectionColor.carbon)
        }
        .frame(maxWidth: .infinity, minHeight: 98)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityValue(Text(String(duration)))
        .accessibilityIdentifier("direction.recording.elapsed")
    }
}

private struct DirectionRecordingFinish: View {
    let input: DirectionRecordingInput
    let requestedAt: Date
    @Binding var treadmillText: String
    let keepGoing: () -> Void
    @Environment(\.locale) private var locale
    @State private var review = DirectionRecordingReview()
    @State private var discarding = false
    @State private var discardFailed = false
    @AccessibilityFocusState private var failureFocused: Bool

    private var heading: LocalizedStringKey {
        if review.saved {
            return input.durable && !input.preview ? "recording_saved_device" : "recording_temporary_result"
        }
        return review.endedAt != nil ? "recording_save_failed" : "workout_finish_question"
    }

    var body: some View {
        let failed = review.endedAt != nil && !review.saved
        let result = input.reading(requestedAt)
        let distance = review.treadmill ?? input.treadmill?(treadmillText, locale, result?.seconds ?? 0)
        ScrollView {
            VStack(spacing: DirectionSpacing.cardGap) {
                Text(String(input.title(locale))).directionText(.button)
                Text(heading, tableName: "Direction")
                    .directionText(.titleSheet)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($failureFocused)
                    .accessibilityIdentifier(review.saved ? "direction.recording.saved" : "direction.recording.review")
                if input.localOnly && input.durable && review.endedAt == nil {
                    Text("activity_local_save", tableName: "Direction")
                        .directionText(.bodyM).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("direction.recording.localOnly")
                }
                if let result {
                    TrainingTimerScene(input: input, seconds: result.seconds, paused: true, review: true)
                    DirectionRecordingStats(reading: result, summary: true, usesSpeed: input.usesSpeed)
                }
                if let distance, review.endedAt == nil || distance.metres != nil {
                    DirectionTreadmillField(text: $treadmillText, reading: distance, readOnly: review.endedAt != nil)
                }
                if review.saved {
                    DirectionPrimaryButton("workout_done") { review.close(input) }
                        .accessibilityIdentifier("direction.recording.done")
                } else {
                    DirectionPrimaryButton(failed ? "workout_try_again" : "recording_save_workout") {
                        review.confirm(input, at: requestedAt, distance: distance)
                        failureFocused = true
                    }
                    .disabled(distance?.invalid == true)
                    .accessibilityIdentifier(failed ? "direction.recording.retry" : "direction.recording.confirm")
                    if !failed {
                        DirectionSecondaryButton("workout_keep_going", action: keepGoing)
                            .accessibilityIdentifier("direction.recording.keep")
                    }
                    if discardFailed {
                        Text("recording_discard_failed", tableName: "Direction").directionText(.bodyMMedium)
                    }
                    DirectionQuietButton("workout_discard") { discarding = true }
                        .accessibilityIdentifier("direction.recording.discard")
                }
                if let result, !result.lapSeconds.isEmpty {
                    DirectionRecordingLaps(times: result.finalLaps)
                    Text("recording_laps_note", tableName: "Direction")
                        .directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
                }
            }
            .padding(DirectionSpacing.controlPadding)
            .padding(.top, DirectionSpacing.cardGap)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(DirectionColor.carbon)
        .alert(Text("recording_discard_question", tableName: "Direction"), isPresented: $discarding) {
            Button(role: .cancel) { discarding = false } label: { Text("cancel", tableName: "Direction") }
            Button(role: .destructive) {
                if input.discard() { review.close(input) } else { discardFailed = true }
            } label: { Text("workout_discard", tableName: "Direction") }
        }
    }
}
