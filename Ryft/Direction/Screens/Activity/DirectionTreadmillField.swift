import SwiftUI

struct DirectionTreadmillReading {
    let metres: Double?
    let unit: String
    let spokenUnit: String
    let invalid: Bool
    let tooFast: Bool
    let pace: String?
    let spokenPace: String?
}

struct DirectionTreadmillField: View {
    @Binding var text: String
    let reading: DirectionTreadmillReading
    let readOnly: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            if readOnly {
                DirectionLabeledField("recording_treadmill", readout: text + " " + reading.unit)
                    .accessibilityIdentifier("direction.recording.enteredDistance")
            } else {
                let prompt = DirectionDetailFormat.text("recording_treadmill_prompt", locale: locale, reading.unit)
                let spoken = text.isEmpty ? prompt : text + " " + reading.spokenUnit
                DirectionLabeledField("recording_treadmill", value: $text, prompt: Text(String(prompt)).foregroundColor(DirectionColor.muted),
                                      decimal: .init(unit: Text(String(reading.unit)), spokenValue: Text(String(spoken)),
                                                     identifier: "direction.recording.treadmill"))
            }
            if reading.invalid {
                Text("recording_treadmill_invalid", tableName: "Direction")
                    .directionText(.bodyMMedium)
                    .accessibilityIdentifier("direction.recording.invalidDistance")
            } else if reading.tooFast, !readOnly {
                Text("recording_treadmill_fast", tableName: "Direction").directionText(.bodyMMedium)
            } else if let pace = reading.pace {
                DirectionLabeledField("recording_treadmill_pace", readout: pace)
                    .accessibilityValue(Text(String(reading.spokenPace ?? pace)))
                    .accessibilityIdentifier("direction.recording.treadmillPace")
            }
        }
        .foregroundStyle(DirectionColor.carbon)
    }
}

#if DEBUG
#Preview("Treadmill") {
    @Previewable @State var distance = "5"
    DirectionTreadmillField(text: $distance,
                            reading: .init(metres: 5000, unit: "km", spokenUnit: "kilometres", invalid: false,
                                           tooFast: false, pace: "6:00 /km", spokenPace: nil), readOnly: false)
        .directionPresented()
}
#endif
