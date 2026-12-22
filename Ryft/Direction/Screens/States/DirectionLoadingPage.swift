import SwiftUI

struct DirectionLoadingPage: View {
    let screen: DirectionLoadingScreen
    let status: DirectionSyncStatus
    let close: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        switch screen {
        case .selectActivity, .muscleGroups, .profile:
            ScrollView {
                VStack(spacing: DirectionStateMetrics.coverContentGap) {
                    DirectionCoverHeader(screen.title, close: close)
                    skeleton.padding(.horizontal, DirectionSpacing.cardPadding)
                }
                .directionEscape(close)
            }
            .overlay(alignment: .bottom) {
                if screen == .selectActivity {
                    DirectionSkeletonCards(cards: [DirectionLoadingMetrics.activitySearch], height: DirectionCoverMetrics.searchHeight, screen: screen)
                        .padding(.horizontal, DirectionSpacing.cardPadding).padding(.bottom, DirectionCoverMetrics.searchBottom)
                }
            }
            .scrollIndicators(.hidden).ignoresSafeArea(.container, edges: .bottom).directionCoverSurface()
            .directionEscape(close)
        case .trainLoad:
            DirectionDetailPage("train", section: "training_load") {
                skeleton
            }
        default:
            DirectionDetailPage(screen.title, date: status.text(locale: locale), statusTint: DirectionColor.inactive,
                                trailing: screen == .ryftAge ? .info : screen == .nutritionScore ? .calendar : nil) {
                skeleton
            }
        }
    }

    private var skeleton: DirectionSkeleton {
        DirectionSkeleton(screen: screen, status: status)
    }
}

#if DEBUG
#Preview("Recovery loading") {
    DirectionLoadingPage(screen: .recoveryDetail, status: DirectionStateFixtures.data.updating, close: {}).directionPresented()
}

#Preview("Activity loading") {
    DirectionLoadingPage(screen: .selectActivity, status: DirectionStateFixtures.data.updating, close: {}).directionPresented()
}
#endif
