import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

struct DirectionAddSleep: View {
    @Binding private var entry: DirectionNoDeviceEntry
    @Environment(\.directionFinishEntry) private var finish
    @Environment(\.locale) private var locale

    private let days: (String, String)?
    private let elapsedMinutes: Int?
    private let timeError: String?
    private let issue: String?
    private let onDevice: Bool
    private let canSave: Bool
    private let save: (() -> Void)?
    @State private var initial: DirectionNoDeviceEntry
    @State private var discardPrompt = false
    @State private var edit: DirectionSleepTimeEdit?

    init(entry: Binding<DirectionNoDeviceEntry>, days: (String, String)? = nil, elapsedMinutes: Int? = nil, timeError: String? = nil,
         issue: String? = nil, onDevice: Bool = false, canSave: Bool = true, save: (() -> Void)? = nil) {
        _entry = entry
        _initial = State(initialValue: entry.wrappedValue)
        self.days = days
        self.elapsedMinutes = elapsedMinutes
        self.timeError = timeError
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
                    DirectionSleepEntryDial(bedtime: $entry.bedtime, wake: $entry.wake, edit: $edit, elapsedMinutes: elapsedMinutes,
                                            days: displayedDays, timeError: timeError)
                        .padding(.horizontal, DirectionSpacing.cardPadding).padding(.top, DirectionDetailMetrics.sectionGap)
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
        .directionRevealIssue(edit == nil ? issue : nil)
        .interactiveDismissDisabled(hasChanges)
        .directionDiscardChanges($discardPrompt) {
            if save == nil { entry = initial }
            finish(false)
        }
        .directionEscape { close() }
    }

    private var displayedDays: (String, String)? {
        guard timeError == nil else { return nil }
        return days ?? (DirectionDetailFormat.text(entry.bedtime > entry.wake ? "fri" : "sat", locale: locale),
                        DirectionDetailFormat.text("sat", locale: locale))
    }

    private var hasChanges: Bool {
        initial != entry || edit?.hasChanges == true
    }

    private func close() {
        if hasChanges { discardPrompt = true } else { finish(false) }
    }

    private var footer: some View {
        DirectionPrimaryButton("save_sleep") {
            if let save { save() } else { finish(true) }
        }.disabled(!canSave || edit != nil).padding(.horizontal, DirectionSpacing.controlPadding)
            .accessibilityIdentifier("direction.sleep.save")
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
