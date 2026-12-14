// The shake that opens the prototype's controls: a local responder inside Direction's own hierarchy (entry.md §3, T4).
// It extends no window class, so the current app's windows never change.
//
// It never takes the first responder from a text field. It claims the first responder only when no text input in its
// window holds it: when it appears, after a shell sheet dismisses, and after the keyboard hides. While a text field is typing, a shake
// reaches that field's responder chain (the system's Undo), not this one.
#if DEBUG
import SwiftUI
import UIKit

/// Each presented hierarchy owns its controls sheet and regains shake focus when that sheet closes.
struct DirectionShakeControls: ViewModifier {
    let store: DirectionScenarioStore
    @Environment(\.directionTypeface) private var typeface
    @State private var showsControls = false
    @State private var rearm = 0

    func body(content: Content) -> some View {
        content
            .background {
                DirectionShakeResponder(rearm: rearm) { showsControls = true }
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            .sheet(isPresented: $showsControls, onDismiss: { rearm += 1 }) {
                DirectionControlsSheet(store: store)
                    .environment(\.directionTypeface, typeface)
                    .directionPresented()
            }
    }
}

struct DirectionShakeResponder: UIViewControllerRepresentable {
    /// Bumped by the root from the shell sheet's `onDismiss`; each new value claims the first responder again.
    let rearm: Int
    let onShake: () -> Void

    func makeUIViewController(context: Context) -> DirectionShakeViewController {
        let controller = DirectionShakeViewController(onShake: onShake)
        controller.rearm = rearm
        return controller
    }

    func updateUIViewController(_ controller: DirectionShakeViewController, context: Context) {
        controller.onShake = onShake
        if controller.rearm != rearm {
            controller.rearm = rearm
            controller.claimIfFree()
        }
    }
}

final class DirectionShakeViewController: UIViewController {
    var onShake: () -> Void
    /// The last re-arm value seen from the root.
    var rearm = 0

    init(onShake: @escaping () -> Void) {
        self.onShake = onShake
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        nil
    }

    override var canBecomeFirstResponder: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardDidHide),
                                               name: UIResponder.keyboardDidHideNotification, object: nil)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        claimIfFree()
    }

    override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake {
            onShake()
        } else {
            super.motionEnded(motion, with: event)
        }
    }

    /// Becomes the first responder unless a text input in this window holds it.
    func claimIfFree() {
        guard !isFirstResponder, let window = view.window, !Self.textInputIsFirstResponder(in: window) else { return }
        becomeFirstResponder()
    }

    @objc private func keyboardDidHide() {
        claimIfFree()
    }

    private static func textInputIsFirstResponder(in view: UIView) -> Bool {
        if view.isFirstResponder, view is UIKeyInput {
            return true
        }
        return view.subviews.contains { textInputIsFirstResponder(in: $0) }
    }
}
#endif
