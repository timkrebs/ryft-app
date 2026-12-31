#if DEBUG
import SwiftUI

struct JourneyPage: View {
    let input: JourneyInput
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var choice: CompanionKind? = .pli
    @State private var choosing = false
    @State private var editing = false
    @State private var ascent: CrewAscent?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    Text("journey_demo", tableName: "Direction").directionText(.captionStrong)
                    notices
                    if let week = input.current {
                        overview(week)
                    } else if !input.saveFailed {
                        welcome
                    }
                }.padding(DirectionSpacing.cardPadding)
            }
            .background(DirectionColor.cloud)
            .foregroundStyle(DirectionColor.carbon)
            .navigationTitle(input.title(locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Text("journey_close", tableName: "Direction").frame(minHeight: 44)
                    }
                }
            }
        }
        .sheet(isPresented: $choosing) {
            CompanionChoice(selection: $choice, back: { choosing = false }, finish: { next in
                choice = next
                if input.current != nil { input.send(.select(next, next == nil ? .off : .illustrated)) }
                choosing = false
            }, level: input.level).directionPresented()
        }
        .sheet(isPresented: $editing) {
            ScrollView {
                JourneyPlanner(plan: input.scheduled ?? input.regular) { plan in
                    input.send(.schedule(plan))
                    editing = false
                }.padding()
            }
            .background(DirectionColor.cloud)
            .presentationDragIndicator(.visible)
            .directionPresented()
        }
        .sheet(item: $ascent) { change in
            AscentSheet(change: change, motion: !reduceMotion)
                .onAppear { input.send(.acknowledge) }
                .directionPresented()
        }
        .onChange(of: input.ascent, initial: true) { _, change in
            if let change { ascent = change }
        }
    }

    @ViewBuilder private var notices: some View {
        if input.pending || input.saveFailed {
            VStack(alignment: .leading, spacing: 6) {
                Text(input.saveFailed ? "journey_error" : "journey_pending", tableName: "Direction").directionText(.bodyMStrong)
                if !input.offline {
                    DirectionSecondaryButton("journey_retry") { input.send(.retry) }
                }
            }.journeyCard()
        }
        if input.rejected {
            VStack(alignment: .leading) {
                Text("journey_rejected", tableName: "Direction").directionText(.labelMedium)
                DirectionSecondaryButton("journey_ok") { input.send(.dismissIssue) }
            }.journeyCard()
        }
    }

    @ViewBuilder private var welcome: some View {
        if let choice {
            CompanionDetailHero(kind: choice, level: 1, enabled: !choosing, responsive: true) { choosing = true }
            Text("journey_hello", tableName: "Direction").directionText(.bodyM)
                .padding(.horizontal, 4)
        } else {
            DirectionSecondaryButton("journey_choose") { choosing = true }
        }
        JourneyPlanner(plan: nil, remainingDays: input.remainingDays) { plan in input.send(.begin(choice, plan)) }
        if choice != nil {
            DirectionSecondaryButton("journey_solo") { choice = nil }
        }
    }

    @ViewBuilder private func overview(_ week: JourneyWeekInput) -> some View {
        if let kind = input.illustrated {
            CompanionDetailHero(kind: kind, level: input.level, enabled: ascent == nil && !editing && !choosing,
                                responsive: true, confirmed: week.paid) {
                choice = kind
                choosing = true
            }.disabled(!input.canConfigure)
        }
        if input.mode != .off { progress }
        if input.paused {
            DirectionPrimaryButton("journey_resume") { input.send(.pause(false)) }.disabled(!input.canConfigure)
        }
        JourneyWeekCard(input: input, week: week, previous: false)
        if input.illustrated == .pli { JourneyLake(input: input) }
        if let previous = input.previous {
            JourneyWeekCard(input: input, week: previous, previous: true)
        }
        preferences
        simulation
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(String(DirectionDetailFormat.text("companion_progress", locale: locale, input.level))).directionText(.cardTitle)
            let points = input.xp.formatted(.number.locale(DirectionDetailFormat.readingLocale(locale)).servedPrecision(.fractionLength(0...2)))
            let goal = input.next.map { " / " + String($0) } ?? ""
            Text(String(points + goal + " XP")).directionText(.bodyMStrong)
            ProgressView(value: input.fraction)
                .tint(DirectionColor.crewLime)
                .accessibilityHidden(true)
                .animation(reduceMotion ? nil : DirectionMotion.detailProgress, value: input.fraction)
            Text(input.next == nil ? "journey_max" : "journey_xp", tableName: "Direction").directionText(.captionMedium)
        }
        .foregroundStyle(DirectionColor.pure)
        .padding(DirectionSpacing.controlPadding)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: DirectionRadius.card))
        .accessibilityElement(children: .combine)
    }

    private var preferences: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let plan = input.scheduled {
                Text("journey_scheduled", tableName: "Direction").directionText(.bodyMStrong)
                Text(String(plan.slots.map { DirectionDetailFormat.text("journey_" + $0.rawValue, locale: locale) }.joined(separator: " · ")))
                    .directionText(.labelMedium)
            }
            DirectionSecondaryButton("journey_monday") { editing = true }
            if !input.paused { DirectionSecondaryButton("journey_pause") { input.send(.pause(true)) } }
            if input.illustrated == nil {
                DirectionSecondaryButton("journey_choose") { choice = input.kind; choosing = true }
            }
            if let kind = input.kind {
                Picker(selection: Binding(get: { input.mode }, set: { input.send(.select(kind, $0)) })) {
                    ForEach(CompanionMode.allCases, id: \.self) { mode in
                        Text(String(DirectionDetailFormat.text("journey_" + mode.rawValue, locale: locale))).tag(mode)
                    }
                } label: { Text("journey_mode", tableName: "Direction") }
                    .pickerStyle(.menu).frame(minHeight: 44)
                Text("journey_modes", tableName: "Direction").directionText(.labelParagraph)
            }
        }.disabled(!input.canConfigure).journeyCard()
    }

    private var simulation: some View {
        DisclosureGroup {
            Toggle(isOn: Binding(get: { input.offline }, set: { input.send(.offline($0)) })) {
                Text("journey_offline", tableName: "Direction")
            }.frame(minHeight: 44)
            Toggle(isOn: Binding(get: { input.loseNextReply }, set: { _ in input.send(.loseNextReply) })) {
                Text("journey_lost", tableName: "Direction")
            }.frame(minHeight: 44)
            DirectionSecondaryButton("journey_tomorrow") { input.send(.nextDay) }.accessibilityIdentifier("journey.nextDay")
        } label: { Text("journey_simulation", tableName: "Direction").directionText(.bodyMStrong).frame(minHeight: 44) }
            .journeyCard()
    }
}

#Preview("Meet Pli") {
    JourneyPage(input: JourneyInput()).directionPresented()
}
#endif
