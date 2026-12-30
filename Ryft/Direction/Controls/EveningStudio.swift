#if DEBUG
import SwiftUI

/// A two-evening rehearsal. Only the previous explicit choice survives the next-evening control.
struct EveningRehearsal {
    enum Choice { case breathe, putAway }
    enum State: Equatable { case invite, breathing, goodNight(Choice), skipped }
    private(set) var state = State.invite
    private(set) var previous: Choice?

    static func canOffer(at now: Date, bedtime: Date?, optedIn: Bool, training: Bool) -> Bool {
        TodayChoices.canOffer(at: now, bedtime: bedtime, optedIn: optedIn, training: training)
    }

    mutating func choose(_ choice: Choice) {
        guard state == .invite else { return }
        state = choice == .putAway ? .goodNight(choice) : .breathing
    }

    mutating func closeBreak(completed: Bool) {
        guard state == .breathing else { return }
        state = completed ? .goodNight(.breathe) : .invite
    }

    mutating func skip() {
        if state == .invite { state = .skipped }
    }

    mutating func advance() {
        guard state != .breathing else { return }
        if case .goodNight(let choice) = state { previous = choice } else { previous = nil }
        state = .invite
    }
}

/// Isolated example. No reads from Sleep Planner, sensors, account storage or notification settings.
struct EveningStudio: View {
    @State private var rehearsal = EveningRehearsal()
    @State private var actor: CompanionKind? = .pli
    @State private var secondEvening = false
    @State private var hasPlan = true
    @Environment(\.locale) private var locale
    @AccessibilityFocusState private var focused: Bool

    private var bedtime: Date {
        // Fixed example nights in the fixture calendar.
        Date(timeIntervalSince1970: 1_797_033_600 + (secondEvening ? 86400 : 0) + 22 * 3600 + 30 * 60)
    }

    private var canOffer: Bool {
        EveningRehearsal.canOffer(at: bedtime.addingTimeInterval(-15 * 60), bedtime: hasPlan ? bedtime : nil,
                                  optedIn: true, training: false)
    }

    private var isBreathing: Binding<Bool> {
        Binding(get: { rehearsal.state == .breathing }, set: { if !$0 { rehearsal.closeBreak(completed: false) } })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardPadding) {
                HStack {
                    DirectionWordmarkView(width: 74).accessibilityHidden(true)
                    Spacer()
                    Text("evening_preview", tableName: "Direction").directionText(.captionStrong)
                        .padding(.horizontal, 12).padding(.vertical, 7).background(DirectionColor.pure, in: Capsule())
                }
                .padding(.horizontal, 8)
                Text(secondEvening ? "evening_tomorrow" : "evening_tonight", tableName: "Direction")
                    .directionText(.titleScreen).accessibilityAddTraits(.isHeader)
                    .padding(.leading, 8)
                DirectionCard {
                    VStack(alignment: .leading, spacing: 0) {
                        EveningPanorama(actor: actor, resting: rehearsal.state != .invite)
                        VStack(alignment: .leading, spacing: 10) {
                            message
                            if rehearsal.state == .invite || rehearsal.state == .breathing {
                                actions
                            }
                        }
                        .padding(18)
                    }
                }
                controls
            }
            .padding(DirectionSpacing.cardPadding)
        }
        .background { DirectionPageBackground() }
        .foregroundStyle(DirectionColor.carbon)
        .onChange(of: rehearsal.state) { _, step in
            if step != .breathing { focused = true }
        }
        .sheet(isPresented: isBreathing) {
            HealthBreathSheet(eveningFinished: { rehearsal.closeBreak(completed: true) },
                              close: { rehearsal.closeBreak(completed: false) })
                .directionPresented()
        }
        .directionPresented()
    }

    @ViewBuilder private var message: some View {
        switch rehearsal.state {
        case .goodNight:
            Text("evening_goodnight", tableName: "Direction").directionText(.titleSection)
                .accessibilityAddTraits(.isHeader).accessibilityIdentifier("evening.finished")
                .accessibilityFocused($focused)
            Text("evening_rest", tableName: "Direction").directionText(.bodyL)
        case .skipped:
            Text("evening_skipped", tableName: "Direction").directionText(.bodyL)
                .accessibilityIdentifier("evening.skipped").accessibilityFocused($focused)
        case .invite, .breathing:
            if canOffer {
                let time = bedtime.formatted(DirectionDetailFormat.syncTime(locale: locale, timeZone: .gmt))
                Text(String(DirectionDetailFormat.text("evening_bedtime", locale: locale, time)))
                    .directionText(.labelStrong).accessibilityIdentifier("evening.time")
            }
            Text(question, tableName: "Direction").directionText(.titleSection).accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("evening.question").accessibilityFocused($focused)
            if rehearsal.previous == nil { Text("evening_invitation", tableName: "Direction").directionText(.bodyM) }
        }
    }

    private var question: LocalizedStringKey {
        switch rehearsal.previous {
        case .breathe: "evening_repeat_breath"
        case .putAway: "evening_repeat_phone"
        case nil: "evening_question"
        }
    }

    private var actions: some View {
        EveningActions(phoneFirst: rehearsal.previous == .putAway, breathe: { rehearsal.choose(.breathe) },
                       phone: { rehearsal.choose(.putAway) }, skip: { rehearsal.skip() })
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 6) {
            if rehearsal.state == .invite {
                Text("evening_controls", tableName: "Direction").directionText(.captionStrong)
                Picker(selection: $actor) {
                    Text("evening_none", tableName: "Direction").tag(CompanionKind?.none)
                    ForEach(CompanionKind.allCases) { kind in Text(String(kind.name)).tag(Optional(kind)) }
                } label: { Text("evening_actor", tableName: "Direction") }
                .pickerStyle(.menu).frame(minHeight: DirectionHeight.hitArea).accessibilityIdentifier("evening.actor")
                Toggle(isOn: $hasPlan) { Text("evening_plan", tableName: "Direction") }
                    .frame(minHeight: DirectionHeight.hitArea).accessibilityIdentifier("evening.plan")
            }
            DirectionSecondaryButton(secondEvening ? "evening_reset" : "evening_next") {
                if secondEvening { rehearsal = EveningRehearsal() } else { rehearsal.advance() }
                secondEvening.toggle()
                focused = true
            }.accessibilityIdentifier("evening.advance")
        }
        .directionText(.bodyM)
        .padding(.horizontal, 8)
    }
}

#Preview("Abendritual · Beispiel") { EveningStudio().environment(\.locale, Locale(identifier: "de_DE")) }
#Preview("Evening · Large type") { EveningStudio().dynamicTypeSize(.accessibility2) }
#endif
