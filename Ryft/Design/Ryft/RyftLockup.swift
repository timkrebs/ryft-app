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

struct RyftLockup: View {
    var handOff = false

    // Brand header 96:929: 16 × 20 R inside a 26 pt wrapper, 10 pt to the wordmark.
    private static let wrapper: CGFloat = 26, gap: CGFloat = 10

    var body: some View {
        HStack(spacing: Self.gap) {
            RyftPixelR().fill(Theme.Ryft.ink)
                .frame(width: Theme.Ryft.space(4), height: Theme.Ryft.space(5))
                .frame(width: Self.wrapper, height: Self.wrapper)
                .handOffTarget(.mark, if: handOff)
            RyftWordmark()
                .handOffTarget(.wordmark, if: handOff)
        }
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
