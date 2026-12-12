#if DEBUG
import SwiftUI

struct DirectionCard<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.pure)
            .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
    }
}

#Preview {
    DirectionComponentSpecimen.card.preview
}
#endif
