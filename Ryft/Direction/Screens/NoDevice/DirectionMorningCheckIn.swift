import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

/// The dial names its clock when it differs from the phone's and explains where prefilled times came from.
struct DirectionCheckInTimes {
    enum Source {
        case entered, suggested
    }

    let zone: String?
    let source: Source?
    let elapsedMinutes: Int?
}

struct DirectionMorningCheckIn: View {
    /// The answers each rating offers.
    private let ratings: ClosedRange<Int>
    @Binding private var entry: DirectionNoDeviceEntry
    @Environment(\.directionFinishEntry) private var finish
    @Environment(\.locale) private var locale
    private let times: DirectionCheckInTimes?
    @State private var initial: DirectionNoDeviceEntry
    @State private var discardPrompt = false
    @State private var skipRequested = false
    private let saving: Bool
    private let canSave: Bool
    private let issue: Text?
    private let actions: (save: () -> Void, skip: () -> Void)?

    /// Pass `times` to show the editable bedtime and wake dial with its optional zone and source captions.
    init(ratings: ClosedRange<Int>, entry: Binding<DirectionNoDeviceEntry>, times: DirectionCheckInTimes? = nil, canSave: Bool = true,
         saving: Bool = false, issue: Text? = nil, actions: (save: () -> Void, skip: () -> Void)? = nil) {
        self.ratings = ratings
        _entry = entry
        _initial = State(initialValue: entry.wrappedValue)
        self.saving = saving
        self.times = times
        self.canSave = canSave
        self.issue = issue
        self.actions = actions
    }

    var body: some View {
        VStack(spacing: 0) {
            DirectionCoverHeader { leave() }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("morning_check_in", tableName: "Direction").directionText(.titleLarge)
                            .accessibilityAddTraits(.isHeader).frame(minHeight: Metrics.introTitleSlot, alignment: .topLeading)
                        Text("your_answers_give_today_a_number_instead_of_", tableName: "Direction").directionText(.bodyLParagraph)
                            .foregroundStyle(DirectionColor.muted).frame(minHeight: Metrics.introCopySlot, alignment: .topLeading)
                    }.padding(.horizontal, DirectionSpacing.titlePadding).padding(.top, DirectionSpacing.controlPadding)
                    if let times { sleepTimes(times) }
                    rating("how_did_you_sleep", id: "sleep", low: "poorly", high: "very_well", answer: $entry.sleep)
                    rating("how_rested_do_you_feel", id: "rested", low: "drained", high: "fresh", answer: $entry.rested)
                    question("any_muscle_soreness")
                    DirectionEntryChips(options: DirectionSoreness.allCases, widths: Metrics.sorenessWidths, selection: $entry.soreness)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, DirectionSpacing.controlPadding)
                .directionEscape { leave() }
            }
            .scrollIndicators(.hidden)
            .clipped()
            footer
        }
        .directionCoverSurface()
        .interactiveDismissDisabled(saving || initial != entry)
        .directionDiscardChanges($discardPrompt) { completeExit(skip: skipRequested) }
        .directionEscape { leave() }
    }

    private func leave(skip: Bool = false) {
        guard !saving else { return }
        if initial == entry { completeExit(skip: skip) } else {
            skipRequested = skip
            discardPrompt = true
        }
    }

    private func completeExit(skip: Bool) {
        if actions == nil, entry != initial { entry = initial }
        if skip, let actions { actions.skip() } else { finish(false) }
    }

    private func sleepTimes(_ times: DirectionCheckInTimes) -> some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            question("bedtime_and_wake")
            DirectionCard {
                DirectionSleepDial(bedtime: $entry.bedtime, wake: $entry.wake, elapsedMinutes: times.elapsedMinutes, diameter: Metrics.dialDiameter)
                    .frame(maxWidth: .infinity).padding(.vertical, DirectionProfileMetrics.dialInset)
            }.padding(.horizontal, DirectionSpacing.cardPadding)
            if let zone = times.zone {
                Text(String(DirectionDetailFormat.text("times_in_zone", locale: locale, zone))).directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
                    .padding(.horizontal, DirectionSpacing.titlePadding)
                    .accessibilityIdentifier("direction.checkIn.zone")
            }
            if let source = times.source {
                Text(source == .entered ? "times_from_added_sleep" : "times_suggested", tableName: "Direction")
                    .directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, DirectionSpacing.titlePadding)
                    .accessibilityIdentifier("direction.checkIn.timesSource")
            }
        }.padding(.bottom, DirectionSpacing.controlPadding)
    }

    private var footer: some View {
        VStack(spacing: DirectionOnboardingMetrics.smallGap) {
            if let issue {
                issue.directionText(.caption).foregroundStyle(DirectionColor.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            DirectionActionButton(text: Text(saving ? "live_saving" : "save_check_in", tableName: "Direction"),
                                  fill: DirectionColor.volt, ink: DirectionColor.carbon, busy: saving) {
                if let actions { actions.save() } else { finish(true) }
            }.disabled(!canSave).accessibilityIdentifier("direction.checkIn.save")
            DirectionQuietButton("skip_today") {
                leave(skip: true)
            }.accessibilityIdentifier("direction.checkIn.skip")
        }.padding(.horizontal, DirectionSpacing.controlPadding)
    }

    private func question(_ key: LocalizedStringKey) -> some View {
        Text(key, tableName: "Direction").directionText(.cardTitle)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, DirectionSpacing.titlePadding)
            .frame(minHeight: Metrics.questionTitleSlot, alignment: .topLeading)
    }

    private func rating(_ title: LocalizedStringKey, id: String, low: LocalizedStringKey, high: LocalizedStringKey, answer: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            question(title)
            HStack(spacing: DirectionOnboardingMetrics.rowGap) {
                ForEach(ratings, id: \.self) { number in
                    Button { answer.wrappedValue = number } label: {
                        Text(String(number.formatted())).directionText(.headline)
                            .foregroundStyle(answer.wrappedValue == number ? DirectionColor.pure : DirectionColor.carbon)
                            .frame(minWidth: DirectionHeight.hitArea, maxWidth: .infinity, minHeight: DirectionHeight.listRow)
                            .background(answer.wrappedValue == number ? DirectionColor.carbon : DirectionColor.pure,
                                        in: RoundedRectangle(cornerRadius: DirectionControlMetrics.setRadius, style: .circular))
                            .directionSelectionStep(answer.wrappedValue == number)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(title, tableName: "Direction"))
                    .accessibilityValue(Text(String(number.formatted())))
                    .accessibilityAddTraits(answer.wrappedValue == number ? .isSelected : [])
                    .accessibilityIdentifier("direction.checkIn." + id + "." + String(number))
                }
            }.padding(.leading, DirectionSpacing.controlPadding).padding(.trailing, Metrics.ratingTrailing)
            HStack {
                Text(low, tableName: "Direction")
                Spacer()
                Text(high, tableName: "Direction")
            }.directionText(.small).foregroundStyle(DirectionColor.muted)
                .padding(.horizontal, DirectionSpacing.titlePadding).padding(.top, DirectionDetailMetrics.sectionGap)
        }.frame(minHeight: Metrics.questionSlot, alignment: .topLeading)
    }
}

/// 40 pt pills in both entry forms. At larger sizes the vertical alternative keeps each choice reachable.
struct DirectionEntryChips<Option: RawRepresentable & Hashable>: View where Option.RawValue == String {
    let options: [Option]
    let widths: [CGFloat]
    @Binding var selection: Option

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DirectionOnboardingMetrics.rowGap) { chips }.fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 0) { chips }
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.top, Metrics.chipTop)
    }

    private var chips: some View {
        ForEach(Array(zip(options, widths)), id: \.0) { option, width in
            let title = Text(LocalizedStringKey(option.rawValue), tableName: "Direction")
            DirectionFilterChip(title, selected: selection == option,
                                width: width, large: true, height: DirectionHeight.actionPill) { selection = option }
                .accessibilityIdentifier("direction.entry." + option.rawValue)
        }
    }
}

#if DEBUG
#Preview("Morning check-in") {
    @Previewable @State var entry = DirectionNoDeviceFixtures.entry
    DirectionMorningCheckIn(ratings: DirectionNoDeviceFixtures.data.ratings, entry: $entry,
                            times: DirectionCheckInTimes(zone: nil, source: .entered, elapsedMinutes: nil))
        .directionPresented()
}

#Preview("Soreness") {
    DirectionEntryChips(options: DirectionSoreness.allCases, widths: Metrics.sorenessWidths, selection: .constant(DirectionNoDeviceFixtures.entry.soreness))
        .directionPresented()
}
#endif
