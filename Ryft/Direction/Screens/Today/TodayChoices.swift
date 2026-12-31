import SwiftUI

/// The values on the two tiles provide context for a personal intention, never a training prescription.
struct TodayChoices {
    enum Effort: String, CaseIterable, Codable {
        case planned, easy, rest

        var title: LocalizedStringKey {
            switch self {
            case .planned: "daily_planned"
            case .easy: "daily_easy"
            case .rest: "daily_rest"
            }
        }
    }

    enum Ritual: String, Codable { case breathe, putAway, skipped }

    enum Action: Equatable {
        case effort(Effort?)
        case ritual(Ritual?)
        case automatic(Bool)
        case clear
    }

    struct Readings: Equatable {
        let recovery: Int
        let strain: Double?
        let target: ClosedRange<Double>?
        let highLoad: Bool
    }

    let night: Date
    var readings: Readings?
    var effort: Effort?
    var bedtime: Date?
    var previous: Ritual?
    var ritual: Ritual?
    var canPlan = false
    var automatic = false
    var due = false
    var save: (Action) -> Bool

    static let lead: TimeInterval = 15 * 60

    static func canOffer(at now: Date, bedtime: Date?, optedIn: Bool, training: Bool) -> Bool {
        guard optedIn, !training, let bedtime else { return false }
        let remaining = bedtime.timeIntervalSince(now)
        return remaining > 0 && remaining <= lead
    }
}

extension EnvironmentValues {
    @Entry var todayChoices: TodayChoices?
}

/// One card before the agenda, independent of the selected history day and of the workout list.
struct TodayChoiceCard: View {
    let input: TodayChoices
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.directionOpen) private var open
    @State private var changing = false
    @State private var failed = false
    @State private var details = false

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 8) {
                decision
                Divider()
                TodayRitual(input: input, save: save)
                    .id(input.night)
                if failed {
                    Text("daily_save_failed", tableName: "Direction")
                        .directionText(.bodyM)
                        .accessibilityIdentifier("today.choice.error")
                }
            }
            .padding(.horizontal, DirectionSpacing.cardPadding)
            .padding(.vertical, 12)
        }
    }

    private func save(_ action: TodayChoices.Action) {
        failed = !input.save(action)
        if !failed { changing = false }
    }

    private var rangeStatus: LocalizedStringKey? {
        guard let data = input.readings else { return nil }
        switch DirectionScoreStatus.strain(data.strain, target: data.target) {
        case .above: return "daily_above"
        case .inRange: return "daily_in_range"
        default: return nil
        }
    }

    @ViewBuilder private var decision: some View {
        if let effort = input.effort, !changing {
            HStack(spacing: 10) {
                DirectionIconView(.check, size: 16).frame(width: 32, height: 32)
                    .background(DirectionColor.volt, in: Circle()).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("daily_chosen", tableName: "Direction").directionText(.caption)
                    Text(effort.title, tableName: "Direction").directionText(.bodyMStrong)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("today.choice.selected")
                Spacer(minLength: 0)
                Button { changing = true } label: { actionTitle("daily_change") }
                    .buttonStyle(DirectionPressStyle()).accessibilityIdentifier("today.choice.change")
            }
        } else {
            Text("daily_question", tableName: "Direction").directionText(.cardTitle)
                .accessibilityAddTraits(.isHeader)
            if let rangeStatus { Text(rangeStatus, tableName: "Direction").directionText(.bodyM) }
            if let readings = input.readings { context(readings) }
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
            layout {
                ForEach(TodayChoices.Effort.allCases, id: \.self) { effort in
                    Button { save(.effort(effort)) } label: {
                        Text(effort.title, tableName: "Direction").directionText(.labelStrong)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 4)
                            .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
                            .background(effort == input.effort ? DirectionColor.volt : DirectionColor.cloud, in: Capsule())
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(DirectionPressStyle())
                    .accessibilityAddTraits(effort == input.effort ? .isSelected : [])
                    .accessibilityIdentifier("today.choice." + effort.rawValue)
                }
            }
            Text("daily_local", tableName: "Direction").directionText(.caption)
                .foregroundStyle(DirectionColor.muted)
            if input.effort != nil {
                HStack {
                    Button { save(.effort(nil)) } label: { actionTitle("daily_remove") }
                        .accessibilityIdentifier("today.choice.remove")
                    Spacer()
                    Button { changing = false } label: { actionTitle("daily_cancel") }
                        .accessibilityIdentifier("today.choice.cancel")
                }.buttonStyle(DirectionPressStyle())
            }
        }
    }

    private func actionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title, tableName: "Direction").directionText(.labelStrong)
            .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
            .contentShape(Rectangle())
    }

    @ViewBuilder private func context(_ data: TodayChoices.Readings) -> some View {
        let recovery = DirectionDetailFormat.integer(data.recovery, locale: locale)
        let line = data.strain.map {
            DirectionDetailFormat.text("daily_readings", locale: locale, recovery, DirectionDetailFormat.decimal($0, locale: locale))
        } ?? DirectionDetailFormat.text("daily_recovery", locale: locale, recovery)
        Button { details.toggle() } label: {
            HStack {
                Text(String(line)).directionText(.bodyM)
                Spacer(minLength: 4)
                DirectionIconView(details ? .up : .down, size: 16).accessibilityHidden(true)
            }
            .frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle())
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityValue(Text(details ? "daily_less" : "daily_more", tableName: "Direction"))
        .accessibilityIdentifier("today.choice.context")
        if details {
            Text("daily_source", tableName: "Direction").directionText(.bodyM)
            if let range = data.target {
                let low = DirectionDetailFormat.decimal(range.lowerBound, locale: locale)
                let high = DirectionDetailFormat.decimal(range.upperBound, locale: locale)
                Text(String(DirectionDetailFormat.text("daily_range", locale: locale, low, high))).directionText(.bodyM)
                if data.highLoad { Text("daily_high_load", tableName: "Direction").directionText(.bodyM) }
            }
            Button { open(data.strain == nil ? .recoveryDetail : .strainDetail) } label: {
                actionTitle(data.strain == nil ? "daily_see_recovery" : "daily_see_load")
            }
            .buttonStyle(DirectionPressStyle())
        }
    }
}

#Preview("Today · personal decision") {
    TodayChoiceCard(input: TodayChoices(night: .now, readings: .init(recovery: 64, strain: 3.2,
                                                                     target: 8.2...12.2, highLoad: false), save: { _ in true }))
        .padding().background(DirectionColor.cloud).directionPresented()
}

#Preview("Today · without a tracker") {
    ScrollView {
        TodayChoiceCard(input: TodayChoices(night: .now, save: { _ in true }))
    }
    .dynamicTypeSize(.accessibility2).directionPresented()
}
