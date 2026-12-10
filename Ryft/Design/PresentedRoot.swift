// The root's control styles for presented content (T5.7, PR 5 review S1).
import SwiftUI

extension View {
    /// The window root's tint and toggle style again, for content the app presents: every `.sheet`, `.fullScreenCover` and
    /// `.popover` content closure in `Ryft/` ends its view with it (one line at the presenter).
    ///
    /// `RyftApp` sets `.tint(Theme.textPrimary)` (teal is recovery only, design.md §P5-1) and `.toggleStyle(.ryft)`
    /// (§P5-1.4) once, on the window's root. On iOS 27.2 the toggle style doesn't reach what that root presents: the
    /// integrated app showed stock switches in the import cover, and Report a problem, pushed in the error card's Details
    /// sheet, did too. Previews and hosted tests that set the style on the presented view itself never show it. The tint
    /// does cross today; it goes along so that a presented root never depends on that (what nothing tints falls back to the
    /// app's global accent, the `AccentColor` asset, also the ink). A screen that wants another tint or toggle style still
    /// sets its own inside. `PresentedRootTests` pins what crosses a sheet, renders presented roots through their real
    /// presenters, and fails for a presentation in `Ryft/` that goes without it.
    func presentedRoot() -> some View {
        environment(\.ryftScope, false)
            .environment(\.ryftSurface, false)
            .environment(\.isRyftTodaySheet, false)
            .environment(\.isRyftSheetCommit, false)
            .modifier(PresentedTint())
            .toggleStyle(.ryft)
            .modifier(TrackTabPresentation())
    }
}

/// The root's ink: Nocturne's `textPrimary`, or `Theme.Ryft.ink` with the Ryft light system on (ADR 0031,
/// `RyftDesignScope`), so a sheet never tints its controls near-white on light chrome.
private struct PresentedTint: ViewModifier {
    @Environment(\.designRyft) private var designRyft

    func body(content: Content) -> some View {
        content.tint(designRyft ? Theme.Ryft.ink : Theme.textPrimary)
            .presentationCornerRadius(designRyft ? 0 : nil)
    }
}

@MainActor
@Observable
final class TabPresentations {
    fileprivate var visible: Set<UUID> = []
    var isOccupied: Bool { !visible.isEmpty }
}

private struct TabPresentationsKey: EnvironmentKey {
    static let defaultValue: TabPresentations? = nil
}

extension EnvironmentValues {
    var tabPresentations: TabPresentations? {
        get { self[TabPresentationsKey.self] }
        set { self[TabPresentationsKey.self] = newValue }
    }
}

private struct TrackTabPresentation: ViewModifier {
    @Environment(\.tabPresentations) private var presentations
    @State private var id = UUID()

    func body(content: Content) -> some View {
        // The request can clear before the modal finishes closing.
        content
            .onAppear { presentations?.visible.insert(id) }
            .onDisappear { presentations?.visible.remove(id) }
    }
}
