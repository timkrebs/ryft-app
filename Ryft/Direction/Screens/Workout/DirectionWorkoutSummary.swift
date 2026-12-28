import SwiftUI

struct DirectionWorkoutSummary: View {
    private let data: DirectionWorkoutSummaryData
    private let actions: DirectionWorkoutActions
    private let workout: DirectionWorkoutData
    private let date: Date
    @Environment(\.locale) private var locale

    init(data: DirectionWorkoutSummaryData, actions: DirectionWorkoutActions, workout: DirectionWorkoutData, date: Date) {
        self.workout = workout
        self.date = date
        self.data = data
        self.actions = actions
    }

    var body: some View {
        VStack(spacing: 0) {
            DirectionCoverHeader("workout_summary", close: actions.done)
                .padding(.horizontal, 2)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if workout.timed == nil {
                        DirectionStrengthReview(workout: workout, date: date, summary: data)
                        if actions.effort != nil || data.effort != nil { effortTile }
                    } else {
                        title
                        tiles
                    }
                    if !data.records.isEmpty { records }
                    if data.sync != .saved {
                        DirectionCard {
                            DirectionWorkoutSyncLine(sync: data.sync, retry: actions.retry)
                                .padding(.horizontal, 16)
                        }
                    }
                    if data.scoring { scoring }
                    if let health = data.health {
                        DirectionCard(radius: 20) {
                            Toggle(isOn: Binding(get: { health }, set: actions.health)) {
                                Text("workout_apple_health", tableName: "Direction")
                            }
                            .toggleStyle(DirectionToggleStyle())
                            .padding(.horizontal, 16)
                            .frame(minHeight: 52)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
                .directionEscape(actions.done)
            }
            .scrollIndicators(.hidden)
            DirectionPrimaryButton("workout_done", action: actions.done)
                .accessibilityIdentifier("direction.workout.done")
                .padding(.horizontal, 16)
                .padding(.bottom, 48)
        }
        .directionEscape(actions.done)
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(data.title)).directionText(.titleLarge)
                .accessibilityAddTraits(.isHeader)
            Text(String(data.date)).directionText(.label).foregroundStyle(DirectionColor.muted)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var effortTile: some View {
        let effort = DirectionMetricTile("workout_effort", icon: .gauge, value: number(data.effort),
                                         unit: data.effort == nil ? "" : DirectionWorkoutFormat.text("workout_effort_unit", locale: locale),
                                         delta: "", state: nil)
        if let open = actions.effort {
            Button(action: open) { effort }.buttonStyle(.plain)
        } else {
            effort
        }
    }

    private var tiles: some View {
        VStack(spacing: 10) {
            HStack(spacing: 9) {
                DirectionMetricTile("workout_duration", icon: .clock, value: DirectionWorkoutFormat.count(data.minutes, locale: locale),
                                    unit: "min", delta: "", state: nil)
                effortTile
            }
            HStack(spacing: 9) {
                DirectionMetricTile("workout_total_sets", icon: .dumbbell, value: DirectionWorkoutFormat.count(data.sets, locale: locale),
                                    unit: "", delta: "", state: nil)
                DirectionMetricTile("workout_volume", icon: .scale, value: number(data.volume),
                                    unit: data.volume == nil ? "" : "kg", delta: "", state: nil)
            }
        }
    }

    private var records: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("workout_records", tableName: "Direction").directionText(.cardTitle)
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 6)
                    .accessibilityAddTraits(.isHeader)
                ForEach(data.records) { record in
                    if record.id != data.records.first?.id {
                        DirectionWorkoutDivider().padding(.leading, 58).padding(.trailing, 16)
                    }
                    DirectionWorkoutRow(icon: .star, title: Text(String(record.title)), value: Text(String(record.detail)))
                }
            }
        }
    }

    private var scoring: some View {
        DirectionCard(radius: 20) {
            HStack(spacing: 12) {
                DirectionIconView(.pulse, size: 20)
                    .foregroundStyle(DirectionColor.strain)
                    .frame(width: 38, height: 38)
                    .background(DirectionColor.strain.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("workout_scoring", tableName: "Direction").directionText(.bodyMStrong)
                    Text("workout_scoring_detail", tableName: "Direction").directionText(.small)
                        .foregroundStyle(DirectionColor.muted)
                }
            }
            .padding(10)
            .accessibilityElement(children: .combine)
        }
    }

    private func number(_ number: Double?) -> String {
        number.map { DirectionWorkoutFormat.number($0, locale: locale) } ?? "—"
    }
}

struct DirectionWorkoutSyncLine: View {
    let sync: DirectionWorkoutSync
    let retry: () -> Void

    init(sync: DirectionWorkoutSync, retry: @escaping () -> Void) {
        self.sync = sync
        self.retry = retry
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            status
            if sync == .failed { retryButton }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var status: some View {
        Text(label, tableName: "Direction").directionText(.caption)
            .foregroundStyle(DirectionColor.muted)
            .frame(minHeight: DirectionHeight.hitArea)
    }

    private var retryButton: some View {
        DirectionSecondaryButton("workout_try_again", action: retry)
            .accessibilityIdentifier("direction.workout.retrySync")
    }

    private var label: LocalizedStringKey {
        switch sync {
        case .failed: "workout_sync_failed"
        case .offline: "workout_offline_sets"
        case .pending, .saved: "workout_sync_pending"
        }
    }
}

#if DEBUG
#Preview("Summary") { DirectionWorkoutFixtures.screen(summary: true) }
#Preview("Couldn’t sync") { DirectionWorkoutFixtures.screen(failed: true) }
#Preview("Offline sets") { DirectionWorkoutFixtures.screen(offline: true) }
#endif
