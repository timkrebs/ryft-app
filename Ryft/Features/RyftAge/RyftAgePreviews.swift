import SwiftUI

/// The Insights card's states, stacked (`-RyftScreen age-cards`): on Insights the card sits under the insight cards.
struct AgeCardStatesCapture: View {
    private let ages = [MockRyftAge.ok, MockRyftAge.checkInOnly, MockRyftAge.preliminary,
                        MockRyftAge.lockedNotEnoughData, MockRyftAge.lockedBirthYearMissing]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ForEach(ages.indices, id: \.self) { index in
                    AgeEntryCard(presentation: RyftAgePreview.presentation(ages[index]))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
        .background(Theme.background)
    }
}

@MainActor
enum RyftAgePreview {
    static func presentation(_ age: RyftAge, stale: Bool = false) -> RyftAgePresentation {
        let updatedAt = Calendar.current.date(bySettingHour: 14, minute: 5, second: 0, of: .now) ?? .now
        guard let presentation = RyftAgePresentation(age, at: updatedAt, isStale: stale) else {
            preconditionFailure("An age preview needs a visible answer")
        }
        return presentation
    }

    static func screen(_ age: RyftAge, stale: Bool = false, locale: Locale = english) -> some View {
        NavigationStack {
            RyftAgeView(presentation: presentation(age, stale: stale))
        }
        .previewEnvironment(online: false)
        .environment(\.locale, locale)
    }

    static func card(_ age: RyftAge, stale: Bool = false) -> some View {
        DarkPreview { AgeEntryCard(presentation: presentation(age, stale: stale)) }.environment(\.locale, english)
    }

    static func method(_ age: RyftAge) -> some View {
        AgeMethodSheet(presentation: presentation(age)).previewEnvironment(online: false).environment(\.locale, english)
    }

    static var rebuilding: RyftAge {
        var age = MockRyftAge.ok
        age.history = []
        return age
    }

    static var lockedWithHistory: RyftAge {
        var age = MockRyftAge.lockedNotEnoughData
        age.history = MockRyftAge.ok.history
        return age
    }

    nonisolated static let german = Locale(identifier: "de_DE")
    nonisolated static let english = Locale(identifier: "en_GB")
}

#Preview("RYFT Age · full") { RyftAgePreview.screen(MockRyftAge.ok) }
#Preview("RYFT Age · preliminary") { RyftAgePreview.screen(MockRyftAge.preliminary) }
#Preview("RYFT Age · check-in only") { RyftAgePreview.screen(MockRyftAge.checkInOnly) }
#Preview("RYFT Age · no sex or weight") { RyftAgePreview.screen(MockRyftAge.noSexOrWeight) }
#Preview("RYFT Age · limited heart rate") { RyftAgePreview.screen(MockRyftAge.limitedHeartZones) }
#Preview("RYFT Age · floor") { RyftAgePreview.screen(MockRyftAge.floor) }
#Preview("RYFT Age · stale") { RyftAgePreview.screen(MockRyftAge.ok, stale: true) }
#Preview("RYFT Age · history rebuilding") { RyftAgePreview.screen(RyftAgePreview.rebuilding) }
#Preview("RYFT Age · locked, not enough data") { RyftAgePreview.screen(MockRyftAge.lockedNotEnoughData) }
#Preview("RYFT Age · progress unavailable") {
    RyftAgePreview.screen(RyftAge(status: .locked, locked: .init(reason: .notEnoughData, progress: nil)))
}
#Preview("RYFT Age · locked, birth year") { RyftAgePreview.screen(MockRyftAge.lockedBirthYearMissing) }
#Preview("RYFT Age · locked, stored weeks") { RyftAgePreview.screen(RyftAgePreview.lockedWithHistory) }

#Preview("RYFT Age · AX3") {
    RyftAgePreview.screen(MockRyftAge.ok).environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("RYFT Age · preliminary · AX3") {
    RyftAgePreview.screen(MockRyftAge.preliminary).environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("RYFT Age · check-in only · AX3") {
    RyftAgePreview.screen(MockRyftAge.checkInOnly).environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("RYFT Age · full · German") { RyftAgePreview.screen(MockRyftAge.ok, locale: RyftAgePreview.german) }
#Preview("RYFT Age · preliminary · German") { RyftAgePreview.screen(MockRyftAge.preliminary, locale: RyftAgePreview.german) }
#Preview("RYFT Age · check-in only · German") { RyftAgePreview.screen(MockRyftAge.checkInOnly, locale: RyftAgePreview.german) }
#Preview("RYFT Age · German · AX3") {
    RyftAgePreview.screen(MockRyftAge.ok, locale: RyftAgePreview.german).environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("RYFT Age · preliminary · German · AX3") {
    RyftAgePreview.screen(MockRyftAge.preliminary, locale: RyftAgePreview.german)
        .environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("RYFT Age · check-in only · German · AX3") {
    RyftAgePreview.screen(MockRyftAge.checkInOnly, locale: RyftAgePreview.german)
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("RYFT Age · How this is calculated") { RyftAgePreview.method(MockRyftAge.ok) }
#Preview("RYFT Age · How this is calculated · locked") { RyftAgePreview.method(MockRyftAge.lockedBirthYearMissing) }
#Preview("RYFT Age · How this is calculated · AX3") {
    RyftAgePreview.method(MockRyftAge.ok).environment(\.dynamicTypeSize, .accessibility3)
}

private struct AgeInputRowPreview: View {
    @Environment(\.locale) private var locale

    private var examples: [RyftAgeComponent] {
        let steps = RyftAgeComponent(input: .steps, value: 8500, unit: "steps_per_day", years: -0.3,
                                     state: .ok, quality: .measured, source: .appleHealth, needs: [])
        let measuredBoth = RyftAgeComponent(input: .sleepDuration, value: 450, unit: "min", years: 0,
                                            state: .ok, quality: .measured, source: .both, needs: [])
        let estimatedBoth = RyftAgeComponent(input: .sleepDuration, value: 450, unit: "min", years: 0,
                                             state: .ok, quality: .estimated, source: .both, needs: [.watchSleep])
        let watchSleep = missing(.sleepDuration, [.watchSleep])
        let moreDays = missing(.heartZoneMinutes, [.moreDays])
        let sex = missing(.vo2max, [.sex])
        let weight = missing(.vo2max, [.weight])
        let consent = missing(.vo2max, [.consent])
        var vo2WithoutExpected = MockRyftAge.limitedHeartZones.components.first { $0.input == .vo2max }
        vo2WithoutExpected?.expected = nil

        return [steps, measuredBoth, estimatedBoth] + MockRyftAge.checkInOnly.components
            + MockRyftAge.limitedHeartZones.components + MockRyftAge.noSexOrWeight.components.filter { $0.input == .vo2max }
            + [watchSleep, moreDays, sex, weight, consent, missing(.sleepRegularity, [.moreNights]), missing(.steps, [])]
            + [vo2WithoutExpected].compactMap { $0 }
    }

    var body: some View {
        let copy = RyftAgeCopy(locale: locale)
        let examples = examples
        ScrollView {
            DarkPreview {
                GroupedCard {
                    ForEach(examples.indices, id: \.self) { index in
                        let component = examples[index]
                        if let row = copy.inputRow(component) {
                            AgeInputRow(row: row, input: component.input)
                        }
                    }
                }
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private func missing(_ input: RyftAgeInput, _ needs: [RyftAgeNeed]) -> RyftAgeComponent {
        RyftAgeComponent(input: input, value: nil, unit: "min", years: 0, state: .missing, quality: .missing, source: nil, needs: needs)
    }
}

#Preview("AgeInputRow · every state") { AgeInputRowPreview() }
#Preview("AgeInputRow · every state · AX3") { AgeInputRowPreview().environment(\.dynamicTypeSize, .accessibility3) }

#Preview("AgeOptionRow") {
    DarkPreview {
        GroupedCard {
            ForEach(MockRyftAge.preliminary.options, id: \.input) { AgeOptionRow(option: $0) }
        }
    }
}

#Preview("AgeHistoryRow") {
    DarkPreview {
        GroupedCard {
            ForEach(MockRyftAge.ok.history, id: \.weekEnd) { AgeHistoryRow(week: $0) }
        }
    }
}
