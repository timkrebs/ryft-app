import SwiftUI
import UIKit

@MainActor
final class ProfileSearchResponder {
    weak var field: UITextField?
    var composing: Bool { field?.markedTextRange != nil }

    func clear() {
        field?.unmarkText()
        field?.text = ""
        field?.becomeFirstResponder()
    }

    func resign() { field?.resignFirstResponder() }
}

struct ProfileSearchField: View {
    @Binding var text: String
    @Binding var focused: Bool
    let responder: ProfileSearchResponder
    let identifier: String
    let submit: () -> Void
    let clear: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    private var motion = DirectionInteractionMotion()

    var body: some View {
        let reduceMotion = motion.reduceMotion
        let font = DirectionTextStyle.bodyL.uiFont(scaledSize: DirectionTextStyle.bodyL.scaledSize(for: size))
        HStack(spacing: 10) {
            DirectionIconView(.search, size: 19)
                .foregroundStyle(DirectionColor.carbon)
                .accessibilityHidden(true)
            ProfileSearchInput(text: $text, focused: $focused, responder: responder, identifier: identifier,
                               prompt: DirectionDetailFormat.text("profile_search_field", locale: locale), font: font,
                               submit: submit, clear: clear)
                .frame(height: max(46, font.lineHeight.rounded(.up) + 18))
            if !text.isEmpty {
                Button(action: clear) {
                    DirectionIconView(.x, size: 17)
                        .foregroundStyle(DirectionColor.muted)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("profile_search_clear", tableName: "Direction"))
                .accessibilityIdentifier(identifier + ".clear")
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, text.isEmpty ? 16 : 5)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(DirectionColor.carbon.opacity(focused ? 1 : 0), lineWidth: 2)
                .allowsHitTesting(false)
                .animation(reduceMotion ? nil : DirectionMotion.stateSwap, value: focused)
        }
    }
}

/// Keep native marked text intact, including composed input and hardware Escape.
/// Search never uses a shared search controller, restoration identifier or suggestions.
private struct ProfileSearchInput: UIViewRepresentable {
    @Binding var text: String
    @Binding var focused: Bool
    let responder: ProfileSearchResponder
    let identifier: String
    let prompt: String
    let font: UIFont
    let submit: () -> Void
    let clear: () -> Void

    final class Input: UITextField {
        var escape: (() -> Void)?

        override var keyCommands: [UIKeyCommand]? {
            let command = UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(escapeSearch))
            command.wantsPriorityOverSystemBehavior = true
            return [command]
        }

        @objc private func escapeSearch() { escape?() }

        override func accessibilityPerformEscape() -> Bool {
            guard isFirstResponder || text?.isEmpty == false else { return super.accessibilityPerformEscape() }
            escape?()
            return true
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: ProfileSearchInput

        init(_ parent: ProfileSearchInput) { self.parent = parent }

        @objc func changed(_ field: UITextField) {
            let next = field.text ?? ""
            if parent.text != next { parent.text = next }
        }

        func textFieldDidBeginEditing(_ textField: UITextField) { parent.focused = true }
        func textFieldDidEndEditing(_ textField: UITextField) { parent.focused = false }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            guard textField.markedTextRange == nil else { return false }
            parent.submit()
            return false
        }

        func escape() {
            if parent.text.isEmpty { parent.responder.resign() } else { parent.clear() }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> Input {
        let input = Input()
        input.autocapitalizationType = .none
        input.autocorrectionType = .no
        input.spellCheckingType = .no
        input.inlinePredictionType = .no
        input.smartQuotesType = .no
        input.smartDashesType = .no
        input.returnKeyType = .search
        input.enablesReturnKeyAutomatically = true
        input.textColor = UIColor(DirectionColor.carbon)
        input.tintColor = UIColor(DirectionColor.carbon)
        input.setContentHuggingPriority(.defaultLow, for: .horizontal)
        input.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        input.delegate = context.coordinator
        input.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        input.escape = { [weak coordinator = context.coordinator] in coordinator?.escape() }
        responder.field = input
        return input
    }

    func updateUIView(_ input: Input, context: Context) {
        context.coordinator.parent = self
        input.font = font
        input.accessibilityIdentifier = identifier
        input.accessibilityLabel = prompt
        input.attributedPlaceholder = NSAttributedString(string: prompt, attributes: [.foregroundColor: UIColor(DirectionColor.muted)])
        if input.markedTextRange == nil && input.text != text { input.text = text }
    }

    static func dismantleUIView(_ input: Input, coordinator: Coordinator) {
        input.delegate = nil
        input.escape = nil
        input.resignFirstResponder()
        input.text = nil
    }
}

#if DEBUG
#Preview("Profile search") {
    ProfileSearchField(text: .constant(""), focused: .constant(false), responder: ProfileSearchResponder(),
                       identifier: "profile.preview", submit: {}, clear: {})
        .padding().background(DirectionColor.cloud).directionPresented()
}
#endif
