import SwiftUI

/// The splash's numbers (PR 6 A §A-14).
enum SplashSpec {
    /// The mark: 64, centred, as on the launch screen, so nothing jumps between the two.
    static let markSide: CGFloat = 64
    /// "Checking your account…" appears once the wait has lasted this long (a restore usually takes under a second; the first
    /// run waits up to the coordinator's `checkTimeout`).
    static let captionDelay: Duration = .seconds(3)
    static let firstRunCaptionDelay: Duration = .seconds(1.5)

    static func captionDelay(firstRun: Bool) -> Duration { firstRun ? firstRunCaptionDelay : captionDelay }
    /// The caption's top edge 50 below the mark's centre: its first line centres about 58 below it. The mark never moves.
    static let captionTop: CGFloat = 50
}

/// While the SDK reads the Keychain, and while the first run waits for the platform's answer: the mark on `background`,
/// like the launch screen. After a short delay a caption says why it is still here ("Checking your account…", 13 pt
/// `textSecondary`, faded in with `Theme.Motion.quick`, at once under Reduce Motion, and announced). The wait is the
/// environment's clock, so a test decides when it ends.
struct SplashView: View {
    var firstRun = false
    @Environment(\.appEnvironment) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.designRyft) private var designRyft
    @State var waiting = false

    var body: some View {
        RyftStaticMark()
            .frame(width: SplashSpec.markSide, height: SplashSpec.markSide)
            .foregroundStyle(Theme.textPrimary)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "RYFT"))
            .accessibilityIdentifier("splash.mark")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // An overlay, so the caption takes no part in the mark's layout: the mark stays where the launch screen put it.
            // The lower half starts at the mark's centre; the caption hangs 50 below that.
            .overlay {
                VStack(spacing: 0) {
                    Color.clear
                    Color.clear.overlay(alignment: .top) {
                        if waiting {
                            Text("Checking your account…")
                                .modifier(SplashCaptionStyle(designRyft: designRyft))
                                .foregroundStyle(designRyft ? Theme.Ryft.muted : Theme.textSecondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, Theme.Metrics.screenPadding)
                                .padding(.top, SplashSpec.captionTop)
                                .transition(.opacity)
                                .accessibilityIdentifier("splash.caption")
                        }
                    }
                }
                .allowsHitTesting(false)
            }
            .environment(\.ryftSurface, designRyft)
            .background((designRyft ? Theme.Ryft.paper : Theme.background).ignoresSafeArea())
            .task(id: firstRun) {
                guard !waiting else { return }
                do { try await env.clock.sleep(for: SplashSpec.captionDelay(firstRun: firstRun)) } catch { return }
                guard !Task.isCancelled else { return }
                withAnimation(Theme.Motion.respecting(reduceMotion, Theme.Motion.quick)) { waiting = true }
                AccessibilityNotification.Announcement(String(localized: "Checking your account…")).post()
            }
    }
}

private struct SplashCaptionStyle: ViewModifier {
    let designRyft: Bool

    func body(content: Content) -> some View {
        if designRyft { content.ryftType(.utility) } else { content.font(.ryft(.label)) }
    }
}

// Dark only (NOCTURNE_STYLE §1). The caption appears after 3 s.
#Preview("Splash") {
    SplashView()
        .environment(\.appEnvironment, .preview())
        .preferredColorScheme(.dark)
}

#Preview("Splash · AX3") {
    SplashView()
        .environment(\.appEnvironment, .preview())
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Splash · first run waiting") {
    SplashView(firstRun: true, waiting: true)
        .environment(\.appEnvironment, .preview())
        .preferredColorScheme(.dark)
}
