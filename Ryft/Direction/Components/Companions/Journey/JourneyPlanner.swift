#if DEBUG
import SwiftUI

extension View {
    func journeyCard() -> some View {
        padding(DirectionSpacing.controlPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card))
    }
}

struct JourneyPlanner: View {
    let remainingDays: Int
    let editing: Bool
    let save: (JourneyPlan) -> Void
    @State private var count: Int
    @State private var specific: Bool
    @State private var tasks: [JourneyTask]
    @Environment(\.locale) private var locale

    init(plan: JourneyPlan?, remainingDays: Int = 7, save: @escaping (JourneyPlan) -> Void) {
        self.remainingDays = remainingDays
        self.save = save
        editing = plan != nil
        _count = State(initialValue: plan?.slots.count ?? 3)
        _specific = State(initialValue: plan?.flexible == false)
        _tasks = State(initialValue: (plan?.flexible == false ? plan?.slots ?? [] : [.strength, .strength, .run])
            + Array(repeating: .walk, count: 7))
    }

    private var plan: JourneyPlan? {
        JourneyPlan(specific ? Array(tasks.prefix(count)) : Array(repeating: .move, count: count))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            VStack(alignment: .leading, spacing: 12) {
                Text(editing ? "journey_monday" : "journey_pick", tableName: "Direction").directionText(.titleSection)
                Stepper(value: $count, in: 1...7) {
                    Text(String(DirectionDetailFormat.text("journey_days", locale: locale, count)))
                        .directionText(.bodyLMedium)
                }.frame(minHeight: 44)
                Toggle(isOn: $specific) {
                    Text("journey_specific", tableName: "Direction").directionText(.bodyMStrong)
                }.frame(minHeight: 44)
                if specific {
                    ForEach(0..<count, id: \.self) { slot in
                        Picker(selection: $tasks[slot]) {
                            ForEach(JourneyTask.allCases, id: \.self) { task in
                                Text(String(DirectionDetailFormat.text("journey_" + task.rawValue, locale: locale))).tag(task)
                            }
                        } label: {
                            Text(String(DirectionDetailFormat.text("journey_slot", locale: locale, slot + 1)))
                        }.pickerStyle(.menu).frame(minHeight: 44).labelsHidden()
                            .accessibilityLabel(DirectionDetailFormat.text("journey_slot", locale: locale, slot + 1))
                    }
                }
                Text(specific ? "journey_slots_hint" : "journey_flex_hint", tableName: "Direction").directionText(.labelParagraph)
                if plan == nil {
                    Text("journey_rest_limit", tableName: "Direction").directionText(.labelStrong)
                }
                if count > remainingDays {
                    Text(String(DirectionDetailFormat.text("journey_partial", locale: locale, remainingDays, count)))
                        .directionText(.labelStrong)
                }
            }.journeyCard()
            DirectionPrimaryButton(editing ? "journey_save" : "journey_begin") {
                if let plan {
                    save(plan)
                }
            }.disabled(plan == nil).accessibilityIdentifier("journey.save")
        }
    }
}

#Preview("First short week") {
    ScrollView { JourneyPlanner(plan: nil, remainingDays: 2) { _ in }.padding() }
        .background(DirectionColor.cloud).directionPresented()
}
#endif
