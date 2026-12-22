import SwiftUI

struct DirectionCoverHeader: View {
    private let showsSync: Bool
    private let title: LocalizedStringKey?
    private let back: Bool
    private let close: () -> Void

    init(_ title: LocalizedStringKey? = nil, back: Bool = false, showsSync: Bool = false, close: @escaping () -> Void) {
        self.showsSync = showsSync
        self.back = back
        self.title = title
        self.close = close
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                if let title {
                    Text(title, tableName: "Direction").directionText(.button)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, DirectionHeight.hitArea)
                        .accessibilityAddTraits(.isHeader)
                }
                HStack {
                    DirectionCircleButton(back ? .left : .x, label: back ? "back" : "close", backdrop: DirectionColor.cloud, action: close)
                    Spacer()
                }
            }
            if showsSync { DirectionSyncBannerSlot(edge: .top) }
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }
}

extension View {
    func directionCoverSurface() -> some View {
        padding(.top, -DirectionCoverMetrics.headerLift)
            .foregroundStyle(DirectionColor.carbon)
            .background { DirectionPageBackground() }
    }
}
