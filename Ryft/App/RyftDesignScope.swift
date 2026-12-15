import SwiftUI

/// The app and its previews observe the same per-scope appearance.
///
/// A scope inside another one (a capture fixture's `previewEnvironment`, such as `-RyftScreen nutrition`, which brings
/// its own mock flags) keeps an enclosing root's `app.design_ryft`: the fixture's flags can turn the look on, never off,
/// so a capture with `-RyftFlags app.design_ryft` compares the light system (ADR 0031 §8).
struct RyftDesignScope: ViewModifier {
    let flags: any FeatureFlagProvider
    var usesDirection = false
    @Environment(\.designRyft) private var inherited

    func body(content: Content) -> some View {
        let on = Self.isOn(inherited: inherited, latched: flags.designRyftLatched)
        if usesDirection {
            content
        } else {
            content
                .environment(\.designRyft, on)
                .preferredColorScheme(RyftDesign.colorScheme(on))
                .tint(on ? Theme.Ryft.ink : Theme.textPrimary)
        }
    }

    static func isOn(inherited: Bool, latched: Bool) -> Bool {
        inherited || latched
    }
}
