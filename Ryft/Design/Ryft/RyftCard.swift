import SwiftUI

extension EnvironmentValues {
    @Entry var ryftCardDepth = 0
}

enum RyftCardSurface {
    case paper, panel

    init(depth: Int) { self = depth == 0 ? .paper : .panel }

    var fill: Color { self == .paper ? Theme.Ryft.paper : Theme.Ryft.panel }
    var hasLine: Bool { self == .paper }
}

struct RyftCard<Content: View>: View {
    @Environment(\.ryftCardDepth) private var depth
    @ViewBuilder var content: () -> Content

    var body: some View {
        let surface = RyftCardSurface(depth: depth)
        content()
            .environment(\.ryftSurface, true)
            .environment(\.ryftCardDepth, depth + 1)
            .foregroundStyle(Theme.Ryft.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            // Brief 97:523 has 16 pt of padding inside its border.
            .padding(Theme.Ryft.space(4) + (surface.hasLine ? Theme.Ryft.lineWidth : 0))
            .background(surface.fill)
            .overlay {
                if surface.hasLine { Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth) }
            }
    }
}

struct RyftSectionHeader<Trailing: View>: View {
    let title: Text
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: Theme.Ryft.space(2)) {
            title.ryftType(.cardTitle)
                .foregroundStyle(Theme.Ryft.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            trailing().ryftType(.utilityCaps).foregroundStyle(Theme.Ryft.muted)
        }
    }
}

#if DEBUG
#Preview("Card and section header") {
    RyftCard {
        VStack(spacing: Theme.Ryft.grid) {
            RyftSectionHeader(title: Text(verbatim: "Build")) { Text(verbatim: "Why") }
            RyftCard { Text(verbatim: "Training").ryftType(.body) }
        }
    }.ryftDesignPreview()
}
#endif
