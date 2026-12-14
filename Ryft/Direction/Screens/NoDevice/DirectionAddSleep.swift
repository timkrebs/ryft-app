import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

struct DirectionAddSleep: View {
    @Binding private var entry: DirectionNoDeviceEntry
    @Environment(\.directionFinishEntry) private var finish

    init(entry: Binding<DirectionNoDeviceEntry>) { _entry = entry }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    DirectionCoverHeader("add_sleep") { finish(false) }
                    VStack(spacing: DirectionSpacing.cardGap) {
                        DirectionCard {
                            DirectionSleepDial(bedtime: $entry.bedtime, wake: $entry.wake, diameter: Metrics.dialDiameter)
                                .frame(maxWidth: .infinity).padding(.vertical, DirectionProfileMetrics.dialInset)
                        }
                        DirectionDetailPair {
                            clockTile("bedtime", icon: .moon, minutes: entry.bedtime,
                                      day: entry.bedtime > entry.wake ? "fri" : "sat")
                            clockTile("wake", icon: .sun, minutes: entry.wake, day: "sat")
                        }
                    }.padding(.horizontal, DirectionSpacing.cardPadding).padding(.top, DirectionDetailMetrics.sectionGap)
                    Text("how_was_it", tableName: "Direction").directionText(.cardTitle).offset(y: -1).accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, DirectionSpacing.titlePadding).padding(.top, DirectionSpacing.titlePadding)
                        .frame(minHeight: Metrics.qualityHeadingSlot, alignment: .topLeading)
                    DirectionEntryChips(options: DirectionSleepQuality.allCases, widths: Metrics.qualityWidths, selection: $entry.quality)
                    Text("drag_the_handles_or_tap_a_time_to_type_it", tableName: "Direction").directionText(.caption)
                        .foregroundStyle(DirectionColor.muted)
                        .padding(.horizontal, DirectionSpacing.titlePadding).padding(.top, DirectionSpacing.controlPadding)
                    Spacer(minLength: DirectionSpacing.controlPadding)
                    DirectionPrimaryButton("save_sleep") { finish(true) }.padding(.horizontal, DirectionSpacing.controlPadding)
                        .accessibilityIdentifier("direction.sleep.save")
                }.frame(minHeight: proxy.size.height)
            }.scrollIndicators(.hidden)
        }.directionCoverSurface()
    }

    private func clockTile(_ title: LocalizedStringKey, icon: DirectionIcon, minutes: Int, day: String.LocalizationValue) -> some View {
        DirectionMetricTile(title, icon: icon, value: DirectionDetailFormat.clock(minutes: minutes), unit: "", delta: DirectionDetailFormat.text(day),
                            state: nil)
    }
}

#if DEBUG
#Preview("Add sleep") {
    @Previewable @State var entry = DirectionNoDeviceFixtures.entry
    DirectionAddSleep(entry: $entry).directionPresented()
}
#endif
