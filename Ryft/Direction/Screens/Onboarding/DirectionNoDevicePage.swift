import SwiftUI

/// One thing the app does without a watch: its card on the no-watch page.
struct DirectionNoDeviceFeature: Equatable, Identifiable {
    enum Kind: String, CaseIterable {
        case workouts, journal, sleep, checkIn = "check-in"
    }

    let kind: Kind
    /// Keys in the `Direction` table.
    let title: String
    let detail: String

    var id: String { kind.rawValue }
    var identifier: String { "wear.noDevice.works." + kind.rawValue }
}

/// What this account's app offers without a watch. Every value is an answer the caller reads for the account (the live shell's
/// own flags); the default is off, so a feature shows only when someone said it is on. Nothing here promises a later feature.
struct DirectionNoDeviceFeatures: Equatable {
    /// Strength workouts: sets and reps.
    var strength = false
    /// Logging an activity by hand.
    var activities = false
    var journal = false
    /// Entering a night's times by hand.
    var sleep = false
    var checkIn = false

    /// The cards in the order drawn (S15), only for what is on. Strength and activities share the first card, so four cards
    /// are the most and the page fits without scrolling.
    var rows: [DirectionNoDeviceFeature] {
        var rows: [DirectionNoDeviceFeature] = []
        switch (strength, activities) {
        case (true, true): rows.append(.init(kind: .workouts, title: "wear_works_workouts", detail: "wear_works_workouts_and_activities"))
        case (true, false): rows.append(.init(kind: .workouts, title: "wear_works_workouts", detail: "wear_works_workouts_detail"))
        case (false, true): rows.append(.init(kind: .workouts, title: "wear_works_activities", detail: "wear_works_activities_detail"))
        case (false, false): break
        }
        if journal { rows.append(.init(kind: .journal, title: "wear_works_journal", detail: "wear_works_journal_detail")) }
        if sleep { rows.append(.init(kind: .sleep, title: "wear_works_sleep", detail: "wear_works_sleep_detail")) }
        if checkIn { rows.append(.init(kind: .checkIn, title: "morning_check_in", detail: "a_readiness_estimate_from_three_questions")) }
        return rows
    }
}

/// "You can start without a watch." (S15 `377:5008`): what works, what is missing without measurements, and that a device can
/// be added later in Profile. The cards are information, not controls. "Continue" goes on; "Choose another device" and Back
/// return to the chooser.
struct DirectionNoDevicePage: View {
    private let works: [DirectionNoDeviceFeature]
    private let headingID: String?
    private let proceed: () -> Void
    private let chooseOther: () -> Void
    private let back: (() -> Void)?

    init(works: [DirectionNoDeviceFeature], headingID: String? = nil, proceed: @escaping () -> Void,
         chooseOther: @escaping () -> Void, back: (() -> Void)?) {
        self.works = works
        self.headingID = headingID
        self.proceed = proceed
        self.chooseOther = chooseOther
        self.back = back
    }

    var body: some View {
        let metrics = DirectionWearMetrics.self
        DirectionStagePage(indicator: (count: metrics.steps, current: metrics.sourceStep),
                           eyebrow: Text("wear_no_watch_eyebrow", tableName: "Direction"),
                           title: Text("wear_no_watch_title", tableName: "Direction"),
                           lead: Text("wear_no_watch_lead", tableName: "Direction"),
                           titleID: headingID ?? "direction.onboarding.no-device", backID: "firstRun.back", back: back) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(spacing: metrics.cardGap) {
                    ForEach(works) { feature in card(feature) }
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
                Text("wear_no_watch_note", tableName: "Direction")
                    .directionText(.bodyL, lineHeight: DirectionWeekMetrics.leadLine)
                    .foregroundStyle(DirectionColor.muted)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, DirectionSpacing.titlePadding)
                    .padding(.top, works.isEmpty ? 0 : metrics.noteTop(cards: works.count))
                    .accessibilityIdentifier("wear.noDevice.limits")
            }
        } actions: {
            DirectionStageActions(
                primary: DirectionStageAction(Text("continue", tableName: "Direction"), identifier: "wear.noDevice.continue", action: proceed),
                quiet: DirectionStageAction(Text("wear_choose_other", tableName: "Direction"), identifier: "wear.noDevice.other",
                                            action: chooseOther))
        }
    }

    private func card(_ feature: DirectionNoDeviceFeature) -> some View {
        DirectionWearCardLabel(title: Text(LocalizedStringKey(feature.title), tableName: "Direction"),
                               detail: Text(LocalizedStringKey(feature.detail), tableName: "Direction"))
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(feature.identifier)
    }
}

#if DEBUG
#Preview("No watch · as drawn") {
    DirectionNoDevicePage(works: DirectionOnboardingFixtures.noDeviceFeatures.rows, proceed: {}, chooseOther: {}, back: {})
        .directionPresented()
}

#Preview("No watch · everything on") {
    DirectionNoDevicePage(works: DirectionNoDeviceFeatures(strength: true, activities: true, journal: true, sleep: true, checkIn: true).rows,
                          proceed: {}, chooseOther: {}, back: {})
        .directionPresented()
}

#Preview("No watch · German, large type") {
    DirectionNoDevicePage(works: DirectionNoDeviceFeatures(journal: true, sleep: true).rows, proceed: {}, chooseOther: {}, back: {})
        .environment(\.locale, Locale(identifier: "de"))
        .dynamicTypeSize(.accessibility3)
        .directionPresented()
}
#endif
