#if DEBUG
import SwiftUI

struct DirectionCard<Content: View>: View {
    private let content: Content

    private let radius: CGFloat

    init(radius: CGFloat = DirectionRadius.card, @ViewBuilder content: () -> Content) {
        self.radius = radius
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.pure)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .circular))
    }
}

#Preview {
    DirectionComponentSpecimen.card.preview
}
#endif
