import SwiftUI

struct TodayRitual: View {
    let input: TodayChoices
    let save: (TodayChoices.Action) -> Void
    @Environment(\.directionOpen) private var open
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var zone
    @State private var expanded: Bool?
    @State private var breathing = false
    @State private var confirmClear = false
    @AccessibilityFocusState private var resultFocused: Bool

    private var showing: Bool { expanded ?? input.due }

    private var title: LocalizedStringKey {
        switch input.ritual {
        case .breathe, .putAway: "evening_goodnight"
        case .skipped: "evening_skipped"
        case nil: "daily_evening"
        }
    }

    private var question: LocalizedStringKey {
        switch input.previous {
        case .breathe: "evening_repeat_breath"
        case .putAway: "evening_repeat_phone"
        default: "evening_invitation"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { expanded = !showing } label: {
                HStack(spacing: 10) {
                    DirectionIconView(.moon, size: 18).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title, tableName: "Direction").directionText(.bodyMStrong)
                        if let bedtime = input.bedtime, input.ritual == nil {
                            let time = bedtime.formatted(DirectionDetailFormat.syncTime(locale: locale, timeZone: zone))
                            Text(String(DirectionDetailFormat.text("daily_bedtime", locale: locale, time)))
                                .directionText(.caption)
                        } else if let result = input.ritual, result != .skipped {
                            Text("evening_rest", tableName: "Direction").directionText(.caption)
                        }
                    }
                    Spacer(minLength: 4)
                    DirectionIconView(showing ? .up : .down, size: 16).accessibilityHidden(true)
                }
                .multilineTextAlignment(.leading)
                .frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle())
            }
            .buttonStyle(DirectionPressStyle())
            .accessibilityValue(Text(showing ? "daily_less" : "daily_more", tableName: "Direction"))
            .accessibilityIdentifier("today.ritual")
            .accessibilityFocused($resultFocused)
            if showing {
                if input.ritual == nil {
                    // Same decorative Pli as Today's greeting. No fabricated profile or level progression.
                    EveningPanorama(actor: .pli, resting: breathing)
                        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
                    Text(question, tableName: "Direction").directionText(.bodyLMedium)
                    EveningActions(phoneFirst: input.previous == .putAway, breathe: { breathing = true },
                                   phone: { finish(.putAway) }, skip: { finish(.skipped) })
                } else {
                    DirectionSecondaryButton("daily_reopen") { save(.ritual(nil)) }
                        .accessibilityIdentifier("today.ritual.reopen")
                }
                if input.bedtime != nil || input.automatic {
                    Toggle(isOn: Binding(get: { input.automatic }, set: { save(.automatic($0)) })) {
                        Text("daily_auto", tableName: "Direction").directionText(.bodyM)
                    }
                    .frame(minHeight: DirectionHeight.hitArea).accessibilityIdentifier("today.ritual.automatic")
                }
                if input.canPlan {
                    DirectionSettingsRow("bedtime_and_wake", accessory: .chevron { open(.bedtime) })
                        .accessibilityIdentifier("today.ritual.bedtime")
                }
                Text("daily_ritual_local", tableName: "Direction").directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
                if input.effort != nil || input.ritual != nil || input.previous != nil || input.automatic {
                    DirectionQuietButton("daily_clear") { confirmClear = true }
                        .accessibilityIdentifier("today.ritual.clear")
                        .confirmationDialog(Text("daily_confirm_clear", tableName: "Direction"),
                                            isPresented: $confirmClear, titleVisibility: .visible) {
                            Button(role: .destructive) { save(.clear) } label: { Text("daily_clear", tableName: "Direction") }
                            Button(role: .cancel) {} label: { Text("daily_cancel", tableName: "Direction") }
                        }
                }
            }
        }
        .onChange(of: input.due) { _, due in
            if due, !breathing { expanded = nil }
        }
        .onChange(of: input.ritual) { _, result in
            guard result != nil else { return }
            expanded = false
            resultFocused = true
        }
        .sheet(isPresented: $breathing) {
            HealthBreathSheet(eveningFinished: {
                guard breathing else { return }
                breathing = false
                finish(.breathe)
            }, close: { breathing = false })
                .environment(\.directionPageVisible, true)
                .directionPresented()
        }
    }

    private func finish(_ result: TodayChoices.Ritual) {
        save(.ritual(result))
    }
}

/// Shared artwork and actions for both the rehearsal and the signed-in flow.
struct EveningPanorama: View {
    let actor: CompanionKind?
    let resting: Bool
    @State private var onScreen = false
    private var motion = DirectionLoadingMotion()

    var body: some View {
        let still = !onScreen || motion.paused || resting || actor == nil
        TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 24, paused: still)) { tick in
            let time = still ? 2 : tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6)
            DirectionNightSky(seconds: 0, quiet: true)
                .overlay(alignment: .bottomLeading) {
                    if let actor {
                        CompanionPanoramaFigure(kind: actor, level: 1, pose: .night, seconds: time)
                            .aspectRatio(122.0 / 112, contentMode: .fit)
                            .padding(.leading, DirectionSpacing.cardPadding)
                    }
                }
        }
        .aspectRatio(350.0 / 170, contentMode: .fit)
        .accessibilityHidden(true)
        .onScrollVisibilityChange(threshold: 0.05) { onScreen = $0 }
    }
}

struct EveningActions: View {
    let phoneFirst: Bool
    let breathe: () -> Void
    let phone: () -> Void
    let skip: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            DirectionPrimaryButton(phoneFirst ? "evening_phone" : "health_lake_action", action: phoneFirst ? phone : breathe)
                .accessibilityIdentifier(phoneFirst ? "evening.phone" : "evening.breathe")
            DirectionSecondaryButton(phoneFirst ? "health_lake_action" : "evening_phone", action: phoneFirst ? breathe : phone)
                .accessibilityIdentifier(phoneFirst ? "evening.breathe" : "evening.phone")
            DirectionQuietButton("evening_skip", action: skip).accessibilityIdentifier("evening.skip")
        }.padding(.top, 6)
    }
}

#Preview("Tonight · wind down") {
    ScrollView {
        TodayRitual(input: TodayChoices(night: .now, bedtime: .now.addingTimeInterval(600), previous: .putAway,
                                        automatic: true, due: true, save: { _ in true }), save: { _ in })
    }
    .padding().directionPresented()
}
