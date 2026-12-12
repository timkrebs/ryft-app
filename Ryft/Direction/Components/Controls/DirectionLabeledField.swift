#if DEBUG
import SwiftUI

struct DirectionLabeledField: View {
    private let title: LocalizedStringKey
    @Binding private var value: String
    @FocusState private var focused: Bool

    init(_ title: LocalizedStringKey, value: Binding<String>) {
        self.title = title
        _value = value
    }

    var body: some View {
        let label = Text(title, tableName: "Direction")
        let shape = RoundedRectangle(cornerRadius: DirectionRadius.field, style: .circular)
        VStack(alignment: .leading, spacing: 0) {
            label.directionText(.smallMedium)
                .foregroundStyle(DirectionColor.muted)
                .frame(minHeight: DirectionControlMetrics.fieldLabelSlot, alignment: .top)
                .accessibilityHidden(true)
            TextField(text: $value) { label }
                .textFieldStyle(.plain)
                .directionText(.button)
                .foregroundStyle(DirectionColor.carbon)
                .focused($focused)
        }
        .padding(.horizontal, DirectionControlMetrics.textInset)
        .padding(.top, DirectionControlMetrics.fieldLabelTop)
        .frame(maxWidth: .infinity, minHeight: DirectionControlMetrics.fieldHeight, alignment: .topLeading)
        .background(DirectionColor.pure, in: shape)
        .overlay { shape.strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
    }
}

#Preview {
    DirectionComponentSpecimen.inputField.preview
}
#endif
