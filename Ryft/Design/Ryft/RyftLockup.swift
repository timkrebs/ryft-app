import SwiftUI

/// The static brand mark. The animated launch stage owns its own orbit geometry.
struct RyftStaticMark: View {
    @Environment(\.usesRyftSurface) private var usesRyftSurface

    var body: some View {
        if usesRyftSurface {
            RyftPixelR().fill(Theme.Ryft.ink).accessibilityHidden(true)
        } else {
            RyftMark()
        }
    }
}

/// The header's brand mark with the Ryft light system: the pixel R alone (Ryft R 105:517, 16 × 20, `ink`), no wordmark
/// (owner, 2026-12-11). It keeps brand header 96:929's 26 pt wrapper, so the R sits where it sat in the lock-up (96:679)
/// and the launch's mark lands in the same box. Only `.mark` is a hand-off target: the launch keeps its wordmark on the
/// launch screen and fades it there (`LaunchStage.Move.landsWordmark`). VoiceOver reads "RYFT".
struct RyftLockup: View {
    var handOff = false

    static let wrapper: CGFloat = 26

    var body: some View {
        RyftPixelR().fill(Theme.Ryft.ink)
            .frame(width: Theme.Ryft.space(4), height: Theme.Ryft.space(5))
            .frame(width: Self.wrapper, height: Self.wrapper)
            .handOffTarget(.mark, if: handOff)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "RYFT"))
    }
}

/// The lowercase wordmark "ryft" (ADR 0031 §5), static.
struct RyftWordmark: View {
    var body: some View {
        Text(verbatim: "ryft").ryftType(.wordmark).foregroundStyle(Theme.Ryft.ink)
            .accessibilityLabel(Text(verbatim: "RYFT"))
    }
}

#if DEBUG
#Preview("Pixel R, static mark and lockup") {
    HStack {
        RyftPixelR().fill(Theme.Ryft.ink).frame(width: 16, height: 20)
        RyftStaticMark().frame(width: 24, height: 24)
        RyftLockup()
    }.ryftDesignPreview()
}
#endif
