import SwiftUI

struct DirectionRecordingRecovery: View {
    let title: String
    let seconds: Double
    let savedAt: Date
    let gps: Bool
    let now: () -> Date
    let canResume: () -> Bool
    var gpsBlocked = false
    let resume: () -> Void
    let save: () -> Bool
    let discard: () -> Bool
    @Environment(\.locale) private var locale
    @State private var confirmDiscard = false
    @State private var saveFailed = false
    @State private var discardFailed = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let gap = now().timeIntervalSince(savedAt)
            let resumable = canResume() && !saveFailed
            ScrollView {
                VStack(spacing: DirectionSpacing.controlPadding) {
                    Text(String(title)).directionText(.button)
                    Text("recording_recovery_title", tableName: "Direction")
                        .directionText(.titleSheet).multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    DirectionCard {
                        VStack(spacing: DirectionSpacing.cardGap) {
                            DirectionRecordingClock(seconds: seconds, paused: true)
                            detail("recording_recovery_last", value: DirectionDetailFormat.sourceStamp(savedAt, locale: locale))
                            if gap >= 0 {
                                let elapsed = Duration.seconds(Int(gap))
                                let units: Set<Duration.UnitsFormatStyle.Unit> = gap < 3600 ? [.minutes, .seconds] : [.days, .hours, .minutes]
                                detail("recording_recovery_gap", value: elapsed.formatted(.units(allowed: units, width: .wide).locale(locale)))
                                    .accessibilityIdentifier("direction.recording.gap")
                            }
                        }
                        .padding(DirectionSpacing.controlPadding)
                    }
                    Text(explanation(gap: gap, resumable: resumable), tableName: "Direction")
                        .directionText(.bodyL).fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.center)
                    if resumable {
                        DirectionPrimaryButton(gps ? "recording_resume_gps" : "workout_resume", action: resume)
                            .accessibilityIdentifier("direction.recording.recoverResume")
                    }
                    if seconds > 0, gap >= 0 {
                        DirectionSecondaryButton(saveFailed ? "workout_try_again" : "recording_save_partial") {
                            saveFailed = !save()
                        }
                        .accessibilityIdentifier("direction.recording.savePartial")
                    }
                    if discardFailed {
                        Text("recording_discard_failed", tableName: "Direction").directionText(.bodyMMedium)
                    }
                    DirectionQuietButton("workout_discard") { confirmDiscard = true }
                        .accessibilityIdentifier("direction.recording.discard")
                }
                .padding(DirectionSpacing.controlPadding)
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
        .alert(Text("recording_discard_question", tableName: "Direction"), isPresented: $confirmDiscard) {
            Button(role: .cancel) { confirmDiscard = false } label: { Text("cancel", tableName: "Direction") }
            Button(role: .destructive) { discardFailed = !discard() } label: { Text("workout_discard", tableName: "Direction") }
        }
    }

    private func explanation(gap: TimeInterval, resumable: Bool) -> LocalizedStringKey {
        if saveFailed { return "recording_save_failed" }
        if gap < 0 { return "recording_recovery_clock" }
        if gpsBlocked { return "recording_recovery_gps_blocked" }
        if seconds == 0 { return "recording_recovery_empty" }
        return resumable ? "recording_recovery_explanation" : "recording_recovery_expired"
    }

    private func detail(_ key: LocalizedStringKey, value: String) -> some View {
        VStack(spacing: DirectionSurfaceMetrics.lineGap) {
            DirectionColor.hairline.frame(height: DirectionStroke.hairline).padding(.bottom, DirectionSpacing.cardGap)
            Text(key, tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
            Text(String(value)).directionText(.bodyLMedium)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Recording interrupted") {
    DirectionRecordingRecovery(title: "Yoga", seconds: 600, savedAt: .now.addingTimeInterval(-180), gps: false, now: { .now },
                               canResume: { true }, resume: {}, save: { true }, discard: { true })
        .directionPresented()
}

#Preview("Recording interrupted · GPS unavailable") {
    DirectionRecordingRecovery(title: "Outdoor run", seconds: 600, savedAt: .now.addingTimeInterval(-180), gps: true, now: { .now },
                               canResume: { false }, gpsBlocked: true, resume: {}, save: { true }, discard: { true })
        .directionPresented()
}
#endif
