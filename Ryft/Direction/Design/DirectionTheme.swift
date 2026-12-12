// The Direction prototype's presentation root: the light scheme as a named value (D-L11 O4, after the app's
// RyftDesignScope), and `directionPresented()`, which the Direction root and every sheet, cover and popover content
// ends with (DirectionPresentedRootTests mirrors that).
#if DEBUG
import SwiftUI

enum DirectionTheme {
    /// The prototype is light only. Named so no call site spells the scheme.
    static let colorScheme: ColorScheme = .light
    /// The tint of system controls (a toggle's track, a text field's cursor): Carbon, the selected state.
    static let tint = DirectionColor.carbon
}

extension View {
    /// The presentation root: the light scheme, the typeface of the presenting view carried into the presented
    /// content, and the Direction tint.
    func directionPresented() -> some View {
        modifier(DirectionPresentedRoot(typeface: nil))
    }

    /// The presentation root with an explicit typeface (the root, which owns the typeface switch).
    func directionPresented(typeface: DirectionTypeface) -> some View {
        modifier(DirectionPresentedRoot(typeface: typeface))
    }
}

private struct DirectionPresentedRoot: ViewModifier {
    let typeface: DirectionTypeface?
    @Environment(\.directionTypeface) private var inherited

    func body(content: Content) -> some View {
        content
            .environment(\.directionTypeface, typeface ?? inherited)
            .tint(DirectionTheme.tint)
            .environment(\.colorScheme, DirectionTheme.colorScheme)
            .preferredColorScheme(DirectionTheme.colorScheme)
    }
}
#endif
