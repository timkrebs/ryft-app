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

    init(mode: OrbitGaugeMode, showsBand: Bool, showsMissingReadinessNote: Bool, checkin: RecoveryStatus?) {
        self.mode = mode
        caption = OrbitGauge.Caption(title: String(localized: "Overall readiness"), showsBand: showsBand,
                                     speaksReadinessScale: true)
        switch mode {
        case .scored(let values, _):
            if let readiness = values.readiness {
                centre = .numeral(readiness)
            } else {
                centre = showsMissingReadinessNote && checkin?.needsCheckin == true ? .checkIn : .pending
            }
        case .pending: centre = .pending
        case .calibrating: centre = .baselines
        }
    }

    var showsCheckIn: Bool { centre == .checkIn }

    /// C5's inputs as Today reads them: the missing-readiness note counts only for the check-in's own day (the ring's
    /// wake day is the shown score's), and the check-in offered only while its card says it is due.
    static func checkinInputs(note: TodayPresentation.Note?, ringDay: String, scoreDay: String,
                              card: RecoveryCheckinStore.CardState?, status: RecoveryStatus?)
        -> (showsMissingReadinessNote: Bool, checkin: RecoveryStatus?) {
        (note == .noReadiness && ringDay == scoreDay, card == .due ? status : nil)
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
