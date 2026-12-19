import SwiftUI

/// The tile stays at the screen centre, even when the caption wraps. The root supplies the existing
/// restore or first-run delay and clock. Neither splash opens the first-screen barrier.
struct DirectionSplash: View {
    let delay: Duration
    let fade: Animation
    let sleep: (Duration) async throws -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var waiting = false

    var body: some View {
        let caption = DirectionDetailFormat.text("splash_checking_account", locale: locale)
        // Two equal halves keep the tile at the screen centre; the caption hangs from the lower half's top.
        VStack(spacing: 0) {
            Color.clear
            Color.clear.overlay(alignment: .top) {
                if waiting {
                    Text(String(caption))
                        .directionText(.label)
                        .foregroundStyle(DirectionColor.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, DirectionLaunchMetrics.messageInset)
                        .padding(.top, DirectionLaunchMetrics.heldSide / 2 + DirectionLaunchMetrics.captionGap)
                        .transition(.opacity)
                        .accessibilityIdentifier("splash.caption")
                }
            }
        }
        .allowsHitTesting(false)
        .overlay {
            DirectionLaunchTile()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("splash_mark", tableName: "Direction"))
                .accessibilityIdentifier("splash.mark")
        }
        .background { DirectionPageBackground().accessibilityHidden(true) }
        .ignoresSafeArea()
        .task(id: delay) {
            guard !waiting else { return }
            do { try await sleep(delay) } catch { return }
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : fade) { waiting = true }
            AccessibilityNotification.Announcement(caption).post()
        }
    }
}

#if DEBUG
#Preview("Splash") {
    DirectionSplash(delay: .seconds(3), fade: .default, sleep: { _ in throw CancellationError() }).directionPresented()
}

#Preview("Splash · Checking your account") {
    DirectionSplash(delay: .zero, fade: .default, sleep: { _ in }).directionPresented()
}
#endif
