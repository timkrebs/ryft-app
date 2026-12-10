#if DEBUG
import SwiftUI

struct RyftComponentsCatalog: View {
    /// Score Card 96:746's sample width, for the catalog's grid only (screens give tiles their row's width).
    private static let tileSampleWidth: CGFloat = 140

    @State private var choice = "Selected"
    @State private var reminder = true
    @State private var alarm = false
    @State private var firstChecked = false
    @State private var secondChecked = true

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Ryft.space(4)) {
            Card {
                VStack(alignment: .leading, spacing: Theme.Ryft.grid) {
                    RyftSectionHeader(title: Text(verbatim: "Build")) {
                        HStack(spacing: Theme.Ryft.grid) {
                            Text(verbatim: "Why")
                            Image(systemName: "chevron.right").accessibilityHidden(true)
                        }
                    }
                    Text(verbatim: "Training and recovery").ryftType(.bodySmall).foregroundStyle(Theme.Ryft.muted)
                    Card { Text(verbatim: "Training").ryftType(.body) }
                }
            }
            tiles
            buttons
            SegmentedPicker(selection: $choice, options: ["Standard", "Selected"], width: .content) { $0 }
            VStack(spacing: 0) {
                Toggle(isOn: $reminder) { Text(verbatim: "Reminder") }
                Toggle(isOn: $alarm) { Text(verbatim: "Alarm") }
            }.toggleStyle(.ryft)
            HStack(spacing: Theme.Ryft.space(4)) {
                check("First", checked: $firstChecked)
                check("Second", checked: $secondChecked)
            }
            VStack(alignment: .leading, spacing: Theme.Ryft.grid) {
                status(.measured, "Measured")
                status(.pending, "Pending")
                status(.missing, "Missing")
            }
            HStack(spacing: Theme.Ryft.space(4)) {
                ForEach([16, 24, 48], id: \.self) { width in
                    RyftPixelR().fill(Theme.Ryft.ink)
                        .frame(width: CGFloat(width), height: CGFloat(width) * 5 / 4)
                        .accessibilityHidden(true)
                }
                RyftLockup()
            }
        }
    }

    private var tiles: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: Self.tileSampleWidth), spacing: Theme.Ryft.space(2))],
                  alignment: .leading, spacing: Theme.Ryft.space(2)) {
            score(.recovery, "Recovery", "72", "%")
            score(.strain, "Strain", "8.4", "of 21")
            score(.sleep, "Sleep", "—", nil)
                .accessibilityLabel(Text(verbatim: "Sleep"))
                .accessibilityValue(Text(verbatim: "No data"))
            score(.workouts, "Workouts", "40", "min")
            // No Nutrition tile: Nutrition is a journal, never a score (ADR 0031 decision 6).
        }
    }

    private func score(_ topic: RyftTopic, _ label: String, _ value: String, _ unit: String?) -> some View {
        RyftScoreTile(topic: topic) {
            RyftScoreValue(label: Text(verbatim: label), value: Text(verbatim: value), unit: unit.map { Text(verbatim: $0) })
        }
    }

    private var buttons: some View {
        VStack(spacing: Theme.Ryft.space(2)) {
            PillButton(Text(verbatim: "Continue")) {}
            PillButton(Text(verbatim: "Not now"), style: .secondary) {}
            PillButton(Text(verbatim: "Disabled")) {}.disabled(true)
            PillButton(Text(verbatim: "Saving"), busy: true) {}
        }
    }

    private func check(_ label: String, checked: Binding<Bool>) -> some View {
        Button { checked.wrappedValue.toggle() } label: {
            RyftCheckmark(isChecked: checked.wrappedValue)
        }
        .buttonStyle(RyftButtonPressStyle())
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityAddTraits(checked.wrappedValue ? .isSelected : [])
    }

    // Brief 97:630, gap between the status mark and its label.
    private static let statusGap: CGFloat = 6

    private func status(_ state: RyftStatusMark.State, _ label: String) -> some View {
        HStack(spacing: Self.statusGap) {
            RyftStatusMark(state: state)
            Text(verbatim: label).ryftType(.utilityCaps).foregroundStyle(Theme.Ryft.muted)
        }
    }
}

#Preview("Ryft components") {
    ScrollView { RyftComponentsCatalog().padding(Theme.Ryft.screenPadding) }.ryftDesignPreview()
}
#endif
