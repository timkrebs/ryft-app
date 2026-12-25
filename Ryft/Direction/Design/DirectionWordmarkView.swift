import SwiftUI

/// The artwork fills its viewBox. Specify the visible width and derive the height from the vector.
struct DirectionWordmarkView: View {
    // Preserve the ink widths of the former header and the 25 pt notification sample.
    static let notificationWidth: CGFloat = 24.33
    var width: CGFloat = 54.57

    var size: CGSize {
        let artwork = DirectionWordmark.size
        return CGSize(width: width, height: width * artwork.height / artwork.width)
    }

    var body: some View {
        DirectionWordmark().fill(DirectionColor.d3Ink).frame(width: size.width, height: size.height)
    }
}

#if DEBUG
#Preview {
    DirectionWordmarkView().directionPresented()
}
#endif
