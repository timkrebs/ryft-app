import SwiftUI

/// The app and its previews observe the same per-scope appearance.
struct RyftDesignScope: ViewModifier {
    let flags: any FeatureFlagProvider

    func body(content: Content) -> some View {
        let on = flags.designRyftLatched
        content
            .environment(\.designRyft, on)
            .preferredColorScheme(RyftDesign.colorScheme(on))
            .tint(on ? Theme.Ryft.ink : Theme.textPrimary)
    }
}
