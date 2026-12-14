// The Direction presentation root: the light scheme as a named value (D-L11 O4, after the app's RyftDesignScope), and
// `directionPresented()`, which the Direction root and every sheet, cover and popover content ends with
// (DirectionPresentedRootTests mirrors that).
import SwiftUI

enum DirectionTheme {
    /// Direction is light only. Named so no call site spells the scheme.
    static let colorScheme: ColorScheme = .light
    /// The tint of system controls (a toggle's track, a text field's cursor): Carbon, the selected state.
    static let tint = DirectionColor.carbon
}

extension View {
    /// The presentation root: the light scheme and the Direction tint.
    func directionPresented() -> some View {
        modifier(DirectionPresentedRoot())
    }
}

private struct DirectionPresentedRoot: ViewModifier {
    func body(content: Content) -> some View {
        content
            .tint(DirectionTheme.tint)
            .environment(\.colorScheme, DirectionTheme.colorScheme)
            .preferredColorScheme(DirectionTheme.colorScheme)
    }
}
