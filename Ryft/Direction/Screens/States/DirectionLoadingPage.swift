#if DEBUG
import SwiftUI

struct DirectionLoadingPage: View {
    let screen: DirectionLoadingScreen
    let close: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        switch screen {
        case .selectActivity, .muscleGroups, .profile:
            ScrollView {
                VStack(spacing: DirectionStateMetrics.coverContentGap) {
                    DirectionCoverHeader(screen.title, more: screen == .muscleGroups, close: close)
                    DirectionSkeleton(screen: screen).padding(.horizontal, DirectionSpacing.cardPadding)
                }
            }
            .overlay(alignment: .bottom) {
                if screen == .selectActivity {
                    DirectionSkeletonCards(cards: [DirectionLoadingMetrics.activitySearch], height: DirectionCoverMetrics.searchHeight, screen: screen)
                        .padding(.horizontal, DirectionSpacing.cardPadding).padding(.bottom, DirectionCoverMetrics.searchBottom)
                }
            }
            .scrollIndicators(.hidden).ignoresSafeArea(.container, edges: .bottom).directionCoverSurface()
        case .trainLoad:
            DirectionDetailPage("train", section: "training_load", calendarBack: true, trailing: .more) {
                DirectionSkeleton(screen: screen)
            }
        default:
            DirectionDetailPage(screen.title, date: DirectionStateFixtures.status(.loading, locale: locale), statusTint: DirectionColor.inactive,
                                trailing: screen == .ryftAge ? .info : screen == .nutritionScore ? .calendar : nil) {
                DirectionSkeleton(screen: screen)
            }
        }
    }
}

#Preview("Recovery loading") {
    DirectionLoadingPage(screen: .recoveryDetail, close: {}).directionPresented()
}

#Preview("Activity loading") {
    DirectionLoadingPage(screen: .selectActivity, close: {}).directionPresented()
}
#endif
