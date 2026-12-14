import SwiftUI

struct DirectionLoadingPage: View {
    let screen: DirectionLoadingScreen
    /// The status line and the Ryft Age placeholder's next update.
    let status: DirectionSyncStatus
    var ageNextUpdate = 0
    let close: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        switch screen {
        case .selectActivity, .muscleGroups, .profile:
            ScrollView {
                VStack(spacing: DirectionStateMetrics.coverContentGap) {
                    DirectionCoverHeader(screen.title, more: screen == .muscleGroups, close: close)
                    skeleton.padding(.horizontal, DirectionSpacing.cardPadding)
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
        DirectionSkeleton(screen: screen, status: status, ageNextUpdate: ageNextUpdate)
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
