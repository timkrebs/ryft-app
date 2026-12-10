#if DEBUG
import SwiftUI

struct RyftNavigationCatalog: View {
    private let items = RyftTabBar.appTabs(structureV2: true)

    var body: some View {
        VStack(spacing: Theme.Ryft.space(4)) {
            VStack(spacing: Theme.Ryft.space(4)) {
                ScreenHeader(title: Text(AppTab.strain.title(structureV2: true))) { HeaderActions() }
                ScreenHeader { HeaderActions() }
                SleepPageHeader(header: SleepHeaderContent(mode: .day, night: MockData.today, today: MockData.today,
                                                           marker: .scored, canStepBack: true, canStepForward: false),
                                step: { _ in })
            }
            .padding(.horizontal, Theme.Ryft.screenPadding)

            ForEach(items, id: \.tab) { active in
                RyftTabBar(items: items, selection: active.tab, select: { _ in })
            }
        }
    }
}

#Preview("Ryft navigation") {
    ScrollView { RyftNavigationCatalog() }
        .previewEnvironment(.preview(flags: [.structureV2: true, .designRyft: true]))
        .ryftDesignPreview()
}
#endif
