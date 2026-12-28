import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

struct DirectionAddSleep: View {
    @Binding private var entry: DirectionNoDeviceEntry
    @Environment(\.directionFinishEntry) private var finish
    @Environment(\.locale) private var locale

    private let days: (String, String)?
    private let issue: String?
    private let onDevice: Bool
    private let canSave: Bool
    private let save: (() -> Void)?
    @State private var initial: DirectionNoDeviceEntry
    @State private var discardPrompt = false
    @State private var editedTime: EditedTime?
    @State private var typedTime = ""

    private enum EditedTime { case bed, wake }

    init(entry: Binding<DirectionNoDeviceEntry>, days: (String, String)? = nil, issue: String? = nil,
         onDevice: Bool = false, canSave: Bool = true, save: (() -> Void)? = nil) {
        _entry = entry
        _initial = State(initialValue: entry.wrappedValue)
        self.days = days
        self.issue = issue
        self.onDevice = onDevice
        self.canSave = canSave
        self.save = save
    }

    var body: some View {
        VStack(spacing: 0) {
            DirectionCoverHeader("add_sleep") { close() }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(spacing: DirectionSpacing.cardGap) {
                        DirectionCard {
                            DirectionSleepDial(bedtime: $entry.bedtime, wake: $entry.wake, diameter: Metrics.dialDiameter)
                                .frame(maxWidth: .infinity).padding(.vertical, DirectionProfileMetrics.dialInset)
                        }
                        DirectionDetailPair {
                            timeTile("bedtime", icon: .moon, minutes: entry.bedtime,
                                     day: days?.0 ?? DirectionDetailFormat.text(entry.bedtime > entry.wake ? "fri" : "sat", locale: locale), editing: .bed)
                            timeTile("wake", icon: .sun, minutes: entry.wake, day: days?.1 ?? DirectionDetailFormat.text("sat", locale: locale), editing: .wake)
                        }
                    }.padding(.horizontal, DirectionSpacing.cardPadding).padding(.top, DirectionDetailMetrics.sectionGap)
                    if let editedTime {
                        VStack(spacing: DirectionSpacing.cardGap) {
                            DirectionLabeledField(editedTime == .bed ? "bedtime" : "wake", value: $typedTime)
                            if parsedTime == nil {
                                Text("sleep_time_format", tableName: "Direction").directionText(.bodyM)
                                    .accessibilityIdentifier("direction.sleep.format")
                            }
                            DirectionSecondaryButton("workout_done") { applyTime(editedTime) }.disabled(parsedTime == nil)
                            DirectionQuietButton("cancel") { self.editedTime = nil }
                                .accessibilityIdentifier("direction.sleep.cancelTime")
                        }.padding(.horizontal, DirectionSpacing.controlPadding).padding(.top, DirectionSpacing.cardGap)
                    }
                    Text("how_was_it", tableName: "Direction").directionText(.cardTitle).offset(y: -1).accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, DirectionSpacing.titlePadding).padding(.top, DirectionSpacing.titlePadding)
                        .frame(minHeight: Metrics.qualityHeadingSlot, alignment: .topLeading)
                    DirectionEntryChips(options: DirectionSleepQuality.allCases, widths: Metrics.qualityWidths, selection: $entry.quality)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("drag_the_handles_or_tap_a_time_to_type_it", tableName: "Direction")
                        if onDevice {
                            Text("sleep_stays_on_iphone", tableName: "Direction")
                                .accessibilityIdentifier("direction.sleep.localOnly")
                        }
                    }
                    .directionText(.caption).foregroundStyle(DirectionColor.muted)
                    .padding(.horizontal, DirectionSpacing.titlePadding).padding(.top, DirectionSpacing.controlPadding)
                    if let issue {
                        Text(String(issue)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                            .directionIssueAnchor()
                            .padding(.horizontal, DirectionSpacing.titlePadding).padding(.top, DirectionSpacing.cardGap)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, DirectionSpacing.controlPadding)
                .directionEscape { close() }
            }
            .scrollIndicators(.hidden)
            .clipped()
            footer
        }
        .directionCoverSurface()
        .directionRevealIssue(editedTime == nil ? issue : nil)
        .interactiveDismissDisabled(hasChanges)
        .directionDiscardChanges($discardPrompt) {
            if save == nil { entry = initial }
            finish(false)
        }
        .directionEscape { close() }
    }

    private var hasChanges: Bool {
        guard initial == entry else { return true }
        guard let editedTime else { return false }
        return parsedTime != (editedTime == .bed ? entry.bedtime : entry.wake)
    }

    private func close() {
        if hasChanges { discardPrompt = true } else { finish(false) }
    }

    private var footer: some View {
        DirectionPrimaryButton("save_sleep") {
            if let save { save() } else { finish(true) }
        }.disabled(!canSave || editedTime != nil).padding(.horizontal, DirectionSpacing.controlPadding)
            .accessibilityIdentifier("direction.sleep.save")
    }

    @ViewBuilder private func timeTile(_ title: LocalizedStringKey, icon: DirectionIcon, minutes: Int, day: String, editing: EditedTime) -> some View {
        if onDevice || save != nil {
            Button {
                guard editedTime == nil else { return }
                typedTime = DirectionDetailFormat.clock(minutes: minutes)
                editedTime = editing
            } label: { clockTile(title, icon: icon, minutes: minutes, day: day) }
                .buttonStyle(.plain)
                .disabled(editedTime != nil)
                .accessibilityIdentifier(editing == .bed ? "direction.sleep.bedtime" : "direction.sleep.wake")
        } else {
            clockTile(title, icon: icon, minutes: minutes, day: day)
        }
    }

    private var parsedTime: Int? {
        Self.minutes(typedTime)
    }

    static func minutes(_ input: String) -> Int? {
        let parts = input.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, (1...2).contains(parts[0].count), parts[1].count == 2,
              parts.allSatisfy({ $0.allSatisfy(\.isNumber) }), let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        return hour * 60 + minute
    }

    private func applyTime(_ time: EditedTime) {
        guard let minutes = parsedTime else { return }
        if time == .bed { entry.bedtime = minutes } else { entry.wake = minutes }
        editedTime = nil
    }

    private func clockTile(_ title: LocalizedStringKey, icon: DirectionIcon, minutes: Int, day: String) -> some View {
        DirectionMetricTile(title, icon: icon, value: DirectionDetailFormat.clock(minutes: minutes), unit: "", delta: day,
                            state: nil)
    }
}

#if DEBUG
#Preview("Add sleep") {
    @Previewable @State var entry = DirectionNoDeviceFixtures.entry
    DirectionAddSleep(entry: $entry).directionPresented()
}

#Preview("Add sleep · On this iPhone") {
    @Previewable @State var entry = DirectionNoDeviceFixtures.entry
    DirectionAddSleep(entry: $entry, onDevice: true).directionPresented()
}
#endif
