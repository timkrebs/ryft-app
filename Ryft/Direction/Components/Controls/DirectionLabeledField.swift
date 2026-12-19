import SwiftUI
import UIKit

struct DirectionLabeledField: View {
    struct DecimalEntry {
        let unit: Text
        let spokenValue: Text
        let identifier: String
    }

    private let title: Text
    private var keyboard: UIKeyboardType = .default
    @Binding private var value: String
    private let readout: Text?
    private var prompt: Text?
    private var decimal: DecimalEntry?
    private var requestsFocus = false
    @FocusState private var focused: Bool
    @ScaledMetric(relativeTo: .caption) private var decimalTop = DirectionControlMetrics.fieldHeight - DirectionHeight.hitArea

    init(_ title: LocalizedStringKey, value: Binding<String>, prompt: Text? = nil, decimal: DecimalEntry? = nil, requestsFocus: Bool = false) {
        self.title = Text(title, tableName: "Direction")
        readout = nil
        _value = value
        self.prompt = prompt
        self.decimal = decimal
        self.requestsFocus = requestsFocus
    }

    init(label: Text, value: Binding<String>, keyboard: UIKeyboardType = .default) {
        title = label
        readout = nil
        _value = value
        self.keyboard = keyboard
    }

    init(_ title: LocalizedStringKey, readout: String) {
        self.init(title, readout: Text(String(readout)))
    }

    init(_ title: LocalizedStringKey, readout: Text) {
        self.title = Text(title, tableName: "Direction")
        self.readout = readout
        _value = .constant("")
    }

    var body: some View {
        if let readout {
            field.accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue(readout)
        } else {
            field.onTapGesture { focused = true }
                .onChange(of: requestsFocus, initial: true) { _, requested in
                    if requested { focused = true }
                }
        }
    }

    private var field: some View {
        let label = title
        let shape = RoundedRectangle(cornerRadius: DirectionRadius.field, style: .circular)
        return Group {
            if let decimal {
                decimalEditor(decimal, label: label)
            } else {
                let labelSlot = readout == nil ? DirectionControlMetrics.fieldLabelSlot
                    : DirectionControlMetrics.fieldReadoutTop - DirectionControlMetrics.fieldLabelTop
                VStack(alignment: .leading, spacing: 0) {
                    fieldLabel(label).frame(minHeight: labelSlot, alignment: .top)
                    if let readout {
                        readout.directionText(.button).foregroundStyle(DirectionColor.carbon)
                    } else {
                        editor(label, keyboard: keyboard)
                    }
                }
                .padding(.horizontal, DirectionControlMetrics.textInset)
                .padding(.top, DirectionControlMetrics.fieldLabelTop)
                .frame(maxWidth: .infinity, minHeight: DirectionControlMetrics.fieldHeight, alignment: .topLeading)
            }
        }
        .background(DirectionColor.pure, in: shape)
        .overlay { shape.strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
        .contentShape(Rectangle())
    }

    private func fieldLabel(_ label: Text) -> some View {
        label.directionText(.smallMedium)
            .foregroundStyle(DirectionColor.muted)
            .accessibilityHidden(true)
    }

    private func decimalEditor(_ decimal: DecimalEntry, label: Text) -> some View {
        editor(label, keyboard: .decimalPad)
            .accessibilityIdentifier(decimal.identifier)
            .accessibilityLabel(label)
            .accessibilityValue(decimal.spokenValue)
            .frame(minHeight: DirectionHeight.hitArea)
            .overlay(alignment: .leading) {
                if !focused, !value.isEmpty {
                    HStack(spacing: DirectionControlMetrics.supportingGap) {
                        Text(String(value))
                        decimal.unit
                    }
                    .directionText(.button)
                    .foregroundStyle(DirectionColor.carbon)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .padding(.top, decimalTop)
            .padding(.horizontal, DirectionControlMetrics.textInset)
            .overlay(alignment: .topLeading) {
                fieldLabel(label)
                    .padding(.top, DirectionControlMetrics.fieldLabelTop)
                    .padding(.leading, DirectionControlMetrics.textInset)
                    .allowsHitTesting(false)
            }
    }

    private func editor(_ label: Text, keyboard: UIKeyboardType = .default) -> some View {
        TextField(text: $value, prompt: prompt) { label }
            .textFieldStyle(.plain)
            .directionText(.button)
            .foregroundStyle(decimal != nil && !focused && !value.isEmpty ? .clear : DirectionColor.carbon)
            .keyboardType(keyboard)
            .focused($focused)
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.inputField.preview
}
#endif
