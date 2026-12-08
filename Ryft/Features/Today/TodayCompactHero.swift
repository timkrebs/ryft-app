import SwiftUI

struct TodayCompactHeroContent {
    enum Centre: Equatable {
        case numeral(Int)
        case pending
        case baselines
        case checkIn
    }

    let mode: OrbitGaugeMode
    let centre: Centre
    let caption: OrbitGauge.Caption
    let checkinDay: String?
    let showsPendingCopy: Bool
    let showsNote: Bool
    let spokenNote: String?

    init(_ day: TodayContent, card: RecoveryCheckinStore.CardState?, status: RecoveryStatus?, ringDay: String) {
        mode = day.orbit
        caption = OrbitGauge.Caption(title: String(localized: "Overall readiness"), showsBand: day.showsReadinessBand,
                                     speaksReadinessScale: true)
        checkinDay = Self.canOpenCheckin(on: ringDay, card: card, status: status, ringDay: ringDay) ? ringDay : nil
        let emptyCentre: Centre = checkinDay != nil && !day.hero.isImporting ? .checkIn : .pending
        if case .calibrating = mode {
            centre = .baselines
        } else {
            centre = mode.drawnValues?.readiness.map(Centre.numeral) ?? emptyCentre
        }
        showsPendingCopy = day.hero.isPending
        let note = day.gaugeNote
        let replacesNote = note == .noReadiness && checkinDay == day.facts.scores.day
        // Pending shows its own copy in the note's place, as before C5.
        showsNote = !showsPendingCopy && note != nil && !replacesNote
        spokenNote = showsPendingCopy ? day.pendingSpokenNote : (showsNote ? day.gaugeSpokenNote : nil)
    }

    var centreIsAction: Bool { centre == .checkIn }
    var checkinBelowRingDay: String? { centreIsAction ? nil : checkinDay }

    /// Check the current offer both on render and when its button is tapped.
    static func canOpenCheckin(on day: String, card: RecoveryCheckinStore.CardState?, status: RecoveryStatus?,
                               ringDay: String) -> Bool {
        card == .due && status?.date == day && ringDay == day
    }
}

struct TodayOrbitCheckinButton: View {
    let action: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: action) {
            Text(String(localized: "coach.lever.checkIn.action", defaultValue: "Check in", bundle: .strings(for: locale),
                        locale: locale, comment: "Coach: the link that opens the morning check-in."))
                .font(.ryft(.button))
                .foregroundStyle(Theme.textPrimary)
                .underline()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                // Inside the ring, like the centre label: capped so it never shrinks to half at AX5.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .frame(minWidth: 96, minHeight: Theme.Metrics.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityHint(Text("Opens your morning check-in"))
        .accessibilityIdentifier("today.hero.checkin")
    }
}
