import SwiftUI

struct DirectionLabeledField: View {
    private let title: LocalizedStringKey
    @Binding private var value: String
    private let readOnly: Bool
    @FocusState private var focused: Bool

    init(_ title: LocalizedStringKey, value: Binding<String>) {
        self.title = title
        readOnly = false
        _value = value
    }

    init(_ title: LocalizedStringKey, readout: String) {
        self.title = title
        readOnly = true
        _value = .constant(readout)
    }

    var body: some View {
        if readOnly {
            field.accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(title, tableName: "Direction"))
                .accessibilityValue(Text(String(value)))
        } else {
            field.onTapGesture { focused = true }
        }
    }

    private var field: some View {
        let label = Text(title, tableName: "Direction")
        let shape = RoundedRectangle(cornerRadius: DirectionRadius.field, style: .circular)
        let labelSlot = readOnly ? DirectionControlMetrics.fieldReadoutTop - DirectionControlMetrics.fieldLabelTop : DirectionControlMetrics.fieldLabelSlot
        return VStack(alignment: .leading, spacing: 0) {
            label.directionText(.smallMedium)
                .foregroundStyle(DirectionColor.muted)
                .frame(minHeight: labelSlot, alignment: .top)
                .accessibilityHidden(true)
            if readOnly {
                Text(String(value)).directionText(.button).foregroundStyle(DirectionColor.carbon)
            } else {
                TextField(text: $value) { label }
                    .textFieldStyle(.plain)
                    .directionText(.button)
                    .foregroundStyle(DirectionColor.carbon)
                    .focused($focused)
            }
        }
        .padding(.horizontal, DirectionControlMetrics.textInset)
        .padding(.top, DirectionControlMetrics.fieldLabelTop)
        .frame(maxWidth: .infinity, minHeight: DirectionControlMetrics.fieldHeight, alignment: .topLeading)
        .background(DirectionColor.pure, in: shape)
        .overlay { shape.strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
        .contentShape(Rectangle())
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.inputField.preview
}
#endif
